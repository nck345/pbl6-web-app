import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:record/record.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import 'api_svc.dart';
enum PttState{checking,ready,recording,locked}
class PttSvc extends ChangeNotifier{
	final ApiSvc api;
	AudioRecorder? _rec;
	WebSocketChannel? _ws;
	StreamSubscription? _wsSub;
	StreamSubscription<Uint8List>? _micSub;
	Timer? _durTmr;
	DateTime? _t0;
	PttState state=PttState.checking;
	String errMsg='';
	double vuLevel=0;
	double durSec=0;
	bool wsOk=false;
	bool micOk=false;
	void Function(String msg)? onKicked;
	PttSvc(this.api);
	bool get isReady=>state==PttState.ready||state==PttState.recording;
	bool get isRecording=>state==PttState.recording;
	Future<void> checkReady({bool requestPerm=false}) async{
		state=PttState.checking;
		errMsg='';
		notifyListeners();
		await _closeWs();
		try{
			final ch=api.openPtt();
			await ch.ready.timeout(const Duration(seconds:3));
			_ws=ch;
			wsOk=true;
			_wsSub=ch.stream.listen(
				(msg){
					if(msg is String){
						try{
							final obj=jsonDecode(msg);
							if(obj is Map&&obj['type']=='session_kicked'){
								final m='${obj['message']??'Tài khoản này vừa được đăng nhập trên một thiết bị khác.'}';
								onKicked?.call(m);
								return;
							}
							if(obj is Map&&obj['type']=='vu'){
								vuLevel=((obj['level']??0) as num).toDouble().clamp(0,100);
								notifyListeners();
							}
						}catch(_){}
					}
				},
				onError:(_)=>_lock('Mất kết nối WebSocket âm thanh (/ws/ptt). Hãy kiểm tra lại server.'),
				onDone:(){
					wsOk=false;
					if(ch.closeCode==4001){
						onKicked?.call('Tài khoản này vừa được đăng nhập trên một thiết bị khác.');
						return;
					}
					if(state!=PttState.locked) _lock('WebSocket âm thanh (/ws/ptt) đã ngắt kết nối.');
				},
			);
		}catch(e){
			wsOk=false;
			_lock('Không kết nối được WebSocket /ws/ptt tới ${api.wsBase}. Hãy kiểm tra server và bấm kiểm tra lại.');
			return;
		}
		if(kIsWeb){
			final h=Uri.base.host;
			final secure=Uri.base.scheme=='https'||h=='localhost'||h=='127.0.0.1';
			if(!secure){
				micOk=false;
				_lock('Trình duyệt chặn micro trên HTTP không bảo mật (${Uri.base.origin}). Hãy mở bằng HTTPS hoặc localhost.');
				return;
			}
		}
		try{
			_rec??=AudioRecorder();
			final ok=await _rec!.hasPermission(request:requestPerm);
			micOk=ok;
			if(!ok){
				_lock(requestPerm
					?'Quyền truy cập micro bị từ chối hoặc thiết bị không có micro. Hãy cấp quyền rồi kiểm tra lại.'
					:'Chưa được cấp quyền micro. Bấm "Kiểm tra lại quyền / kết nối" để cấp quyền.');
				return;
			}
		}catch(e){
			micOk=false;
			_lock(_fmtErr(e));
			return;
		}
		state=PttState.ready;
		errMsg='';
		notifyListeners();
	}
	Future<void> startTalk() async{
		if(state==PttState.recording) return;
		if(_ws==null||!wsOk){
			_lock('WebSocket /ws/ptt chưa sẵn sàng. Bấm kiểm tra lại kết nối.');
			return;
		}
		try{
			_rec??=AudioRecorder();
			final hasP=await _rec!.hasPermission(request:true);
			if(!hasP){
				micOk=false;
				_lock('Quyền truy cập micro bị từ chối. Không thể ghi âm PTT.');
				return;
			}
			micOk=true;
			final stream=await _rec!.startStream(const RecordConfig(
				encoder:AudioEncoder.pcm16bits,
				sampleRate:16000,
				numChannels:1,
				echoCancel:true,
				noiseSuppress:true,
			));
			_ws?.sink.add(jsonEncode({'type':'ptt_start'}));
			state=PttState.recording;
			errMsg='';
			_t0=DateTime.now();
			durSec=0;
			vuLevel=0;
			_durTmr?.cancel();
			_durTmr=Timer.periodic(const Duration(milliseconds:100),(_){
				if(_t0!=null){
					durSec=DateTime.now().difference(_t0!).inMilliseconds/1000.0;
					notifyListeners();
				}
			});
			_micSub?.cancel();
			_micSub=stream.listen(
				(bytes){
					if(bytes.isEmpty) return;
					try{
						_ws?.sink.add(bytes);
						vuLevel=_calcVu(bytes);
						notifyListeners();
					}catch(_){
						stopTalk();
						_lock('Mất kết nối khi đang truyền âm thanh PCM16 qua /ws/ptt.');
					}
				},
				onError:(e){
					stopTalk();
					_lock(_fmtErr(e));
				},
			);
			notifyListeners();
		}catch(e){
			await stopTalk();
			_lock(_fmtErr(e));
		}
	}
	Future<void> stopTalk() async{
		_durTmr?.cancel();
		_durTmr=null;
		await _micSub?.cancel();
		_micSub=null;
		try{
			if(_rec!=null&&await _rec!.isRecording()) await _rec!.stop();
		}catch(_){}
		if(state==PttState.recording){
			try{
				_ws?.sink.add(jsonEncode({'type':'ptt_stop'}));
			}catch(_){}
			state=wsOk&&micOk?PttState.ready:PttState.locked;
		}
		vuLevel=0;
		_t0=null;
		notifyListeners();
	}
	void _lock(String msg){
		_durTmr?.cancel();
		_durTmr=null;
		_micSub?.cancel();
		_micSub=null;
		state=PttState.locked;
		errMsg=msg;
		vuLevel=0;
		notifyListeners();
	}
	double _calcVu(Uint8List b){
		if(b.length<2) return 0;
		final bd=ByteData.sublistView(b);
		var sum=0.0;
		final n=b.length~/2;
		for(var i=0;i<n;++i){
			final s=bd.getInt16(i*2,Endian.little).toDouble();
			sum+=s*s;
		}
		return (sqrt(sum/n)/220.0).clamp(0,100);
	}
	String _fmtErr(Object e){
		final t='$e'.toLowerCase();
		if(t.contains('notfound')||t.contains('no device')||t.contains('microphone')) return 'Không tìm thấy micro trên thiết bị này.';
		if(t.contains('notallowed')||t.contains('permission')||t.contains('denied')) return 'Quyền truy cập micro bị từ chối. Hãy cho phép micro trong cài đặt thiết bị/trình duyệt.';
		if(t.contains('notsupported')) return 'Trình duyệt hoặc thiết bị không hỗ trợ ghi âm PCM16 16kHz.';
		return 'Lỗi micro PTT: $e';
	}
	Future<void> _closeWs() async{
		await _wsSub?.cancel();
		_wsSub=null;
		try{
			await _ws?.sink.close();
		}catch(_){}
		_ws=null;
		wsOk=false;
	}
	@override
	void dispose(){
		_durTmr?.cancel();
		_micSub?.cancel();
		_closeWs();
		_rec?.dispose();
		super.dispose();
	}
}
