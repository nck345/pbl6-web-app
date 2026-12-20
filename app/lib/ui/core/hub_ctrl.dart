import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../../data/models/app_models.dart';
import '../../data/services/api_svc.dart';
import '../../data/services/ptt_svc.dart';
class HubCtrl extends ChangeNotifier{
	final ApiSvc api=ApiSvc();
	late final PttSvc ptt=PttSvc(api);
	bool ready=false;
	bool isDark=true;
	UserMod? user;
	String authNotice='';
	String tab='live';
	TelMod tel=TelMod.empty();
	int unreadAlerts=0;
	bool wsConnected=false;
	Uint8List? liveFrame;
	List<LogMod> recentLogs=[];
	int speakerVolume=85;
	OtaMod ota=const OtaMod(current:'v2.3.1',latest:'v2.4.0',size:'18.4 MB',sha256:'',status:'',pct:0,step:0);
	WebSocketChannel? _telWs;
	StreamSubscription? _telSub;
	Timer? _reconnTmr;
	Timer? _frmTmr;
	bool _frmBusy=false;
	bool _kicking=false;
	Future<void> init() async{
		await api.init();
		api.onAuthExpired=(msg)=>_forceLogout(msg);
		ptt.onKicked=(msg)=>_forceLogout(msg);
		final sp=await SharedPreferences.getInstance();
		isDark=sp.getBool('bnv_dark')??true;
		if(api.token.isNotEmpty){
			try{
				final r=await api.getJson('/api/auth/me');
				user=UserMod.fromJson(Map<String,dynamic>.from(r['user'] as Map));
				_startLive();
			}catch(e){
				await api.setTok('');
				final txt='$e'.replaceFirst('Exception: ','');
				if(txt.contains('thiết bị khác')) authNotice=txt;
			}
		}
		ready=true;
		notifyListeners();
	}
	Future<void> toggleTheme() async{
		isDark=!isDark;
		notifyListeners();
		final sp=await SharedPreferences.getInstance();
		await sp.setBool('bnv_dark',isDark);
	}
	void setTab(String t){
		if(tab==t) return;
		tab=t;
		notifyListeners();
	}
	void clearNotice(){
		if(authNotice.isEmpty) return;
		authNotice='';
		notifyListeners();
	}
	Future<void> setSession(String token,UserMod u) async{
		authNotice='';
		await api.setTok(token);
		user=u;
		_startLive();
		notifyListeners();
	}
	Future<void> logout() async{
		if(api.token.isNotEmpty){
			try{
				await api.postJson('/api/auth/logout');
			}catch(_){}
		}
		await _stopLive();
		await api.setTok('');
		user=null;
		tab='live';
		notifyListeners();
	}
	Future<void> _forceLogout(String msg) async{
		if(_kicking||user==null) return;
		_kicking=true;
		try{
			await _stopLive();
			await api.setTok('');
			user=null;
			tab='live';
			authNotice=msg.isNotEmpty?msg:'Tài khoản này vừa được đăng nhập trên một thiết bị khác.';
			notifyListeners();
		}finally{
			_kicking=false;
		}
	}
	Future<void> updateServerUrl(String url) async{
		await api.setUrl(url);
		if(user!=null){
			await _stopLive();
			_startLive();
		}
		notifyListeners();
	}
	Future<void> sendTts(String txt) async{
		final t=txt.trim();
		if(t.isEmpty) return;
		await api.postJson('/api/tts',{'text':t});
	}
	Future<void> setSpeakerVolume(int vol,{bool sync=true}) async{
		final v=vol.clamp(0,100);
		speakerVolume=v;
		notifyListeners();
		if(sync){
			await api.putJson('/api/config',{'audio':{'speaker_volume':v}});
		}
	}
	Future<void> triggerScenario(String scn) async{
		await api.postJson('/api/scenario',{'scenario':scn});
		final st=await api.getJson('/api/state');
		if(st['telemetry'] is Map){
			tel=TelMod.fromJson(Map<String,dynamic>.from(st['telemetry'] as Map));
			unreadAlerts=((st['unread_alerts']??unreadAlerts) as num).toInt();
			notifyListeners();
		}
	}
	Future<String?> captureFrame() async{
		final r=await api.postJson('/api/capture');
		return r['snapshot_url'] as String?;
	}
	void setUnread(int n){
		unreadAlerts=n;
		notifyListeners();
	}
	void setOta(OtaMod o){
		ota=o;
		notifyListeners();
	}
	void setUser(UserMod u){
		user=u;
		notifyListeners();
	}
	void _startLive(){
		_connectTel();
		_startFrames();
		ptt.checkReady(requestPerm:false);
		api.getJson('/api/ota/status').then((r){
			if(r['ota'] is Map){
				ota=OtaMod.fromJson(Map<String,dynamic>.from(r['ota'] as Map));
				notifyListeners();
			}
		}).catchError((_){});
		api.getJson('/api/config').then((r){
			final aud=r['audio'];
			if(aud is Map&&aud['speaker_volume']!=null){
				speakerVolume=((aud['speaker_volume']) as num).toInt().clamp(0,100);
				notifyListeners();
			}
		}).catchError((_){});
	}
	Future<void> _stopLive() async{
		_reconnTmr?.cancel();
		_reconnTmr=null;
		_frmTmr?.cancel();
		_frmTmr=null;
		await _telSub?.cancel();
		_telSub=null;
		try{
			await _telWs?.sink.close();
		}catch(_){}
		_telWs=null;
		wsConnected=false;
	}
	void _connectTel(){
		_reconnTmr?.cancel();
		_telSub?.cancel();
		if(api.token.isEmpty) return;
		try{
			final ch=api.openTel();
			_telWs=ch;
			_telSub=ch.stream.listen(
				(raw){
					if(raw is! String) return;
					try{
						final obj=jsonDecode(raw);
						if(obj is Map&&obj['type']=='session_kicked'){
							_forceLogout('${obj['message']??'Tài khoản này vừa được đăng nhập trên một thiết bị khác.'}');
							return;
						}
						if(obj is Map&&obj['type']=='telemetry'){
							wsConnected=true;
							if(obj['data'] is Map) tel=TelMod.fromJson(Map<String,dynamic>.from(obj['data'] as Map));
							if(obj['unread_alerts']!=null) unreadAlerts=((obj['unread_alerts']) as num).toInt();
							if(obj['logs'] is List) recentLogs=(obj['logs'] as List).whereType<Map>().map((m)=>LogMod.fromJson(Map<String,dynamic>.from(m))).toList();
							notifyListeners();
						}
					}catch(_){}
				},
				onError:(_)=>_schedReconn(),
				onDone:(){
					if(ch.closeCode==4001){
						_forceLogout('Tài khoản này vừa được đăng nhập trên một thiết bị khác.');
						return;
					}
					_schedReconn();
				},
			);
		}catch(_){
			_schedReconn();
		}
	}
	void _schedReconn(){
		wsConnected=false;
		notifyListeners();
		_reconnTmr?.cancel();
		if(user==null||api.token.isEmpty) return;
		_reconnTmr=Timer(const Duration(seconds:2),(){
			if(user!=null&&api.token.isNotEmpty) _connectTel();
		});
	}
	void _startFrames(){
		_frmTmr?.cancel();
		_frmTmr=Timer.periodic(const Duration(milliseconds:160),(_) async{
			if(user==null||tab!='live'||_frmBusy||api.token.isEmpty) return;
			_frmBusy=true;
			try{
				final jpg=await api.getSnap();
				if(jpg!=null){
					liveFrame=jpg;
					notifyListeners();
				}
			}finally{
				_frmBusy=false;
			}
		});
	}
	@override
	void dispose(){
		_stopLive();
		ptt.dispose();
		super.dispose();
	}
}
