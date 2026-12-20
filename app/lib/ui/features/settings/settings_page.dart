import 'package:flutter/material.dart';
import '../../../data/models/app_models.dart';
import '../../core/app_theme.dart';
import '../../core/hub_ctrl.dart';
import '../../core/shared_widgets.dart';
class SettingsPage extends StatefulWidget{
	final HubCtrl ctrl;
	const SettingsPage({super.key,required this.ctrl});
	@override
	State<SettingsPage> createState()=>_SettingsPageState();
}
class _SettingsPageState extends State<SettingsPage>{
	final _name=TextEditingController();
	final _phone=TextEditingController();
	final _email=TextEditingController();
	final _pwd=TextEditingController();
	final _devName=TextEditingController();
	final _srvUrl=TextEditingController();
	final _edgeHost=TextEditingController();
	final _edgePort=TextEditingController();
	final _sos1=TextEditingController();
	final _sos2=TextEditingController();
	final _gfLbl=TextEditingController();
	final _gfRad=TextEditingController();
	final _alrCd=TextEditingController();
	final _usEmg=TextEditingController();
	int _volPct=85;
	bool _twoFa=true;
	bool _loginAlr=true;
	bool _autoReconn=true;
	bool _sosGps=true;
	bool _gfOn=true;
	bool _pushWeb=true;
	bool _mailZalo=true;
	bool _autoClr=true;
	bool _hideIn=false;
	bool _pttPre=true;
	String _mode='edge_live';
	String _netMode='auto';
	String _reboot='off';
	String _retDays='30';
	String _mdl='yolov8n';
	String _imgSz='320';
	String _lang='vi';
	String _msg='';
	bool _isErr=false;
	@override
	void initState(){
		super.initState();
		_srvUrl.text=widget.ctrl.api.baseUrl;
		final u=widget.ctrl.user;
		if(u!=null){
			_name.text=u.name;
			_phone.text=u.phone;
			_email.text=u.email;
			_twoFa=u.twoFa;
			_loginAlr=u.loginAlert;
		}
		_load();
	}
	@override
	void dispose(){
		for(final c in [_name,_phone,_email,_pwd,_devName,_srvUrl,_edgeHost,_edgePort,_sos1,_sos2,_gfLbl,_gfRad,_alrCd,_usEmg]) c.dispose();
		super.dispose();
	}
	Future<void> _load() async{
		try{
			final cfg=await widget.ctrl.api.getJson('/api/config');
			final sys=Map<String,dynamic>.from((cfg['system'] as Map?)??{});
			final edg=Map<String,dynamic>.from((cfg['edge'] as Map?)??{});
			final mdl=Map<String,dynamic>.from((cfg['model'] as Map?)??{});
			final us=Map<String,dynamic>.from((cfg['ultrasonic'] as Map?)??{});
			final aud=Map<String,dynamic>.from((cfg['audio'] as Map?)??{});
			final gps=Map<String,dynamic>.from((cfg['gps'] as Map?)??{});
			final sos=Map<String,dynamic>.from((cfg['sos'] as Map?)??{});
			final prv=Map<String,dynamic>.from((cfg['privacy'] as Map?)??{});
			_devName.text='${sys['device_name']??'BlindNav-Pi4-01'}';
			_mode='${sys['mode']??'edge_live'}';
			_netMode='${sys['network_mode']??'auto'}';
			_reboot='${sys['reboot_schedule']??'off'}';
			_autoReconn=sys['auto_reconnect']!=false;
			_edgeHost.text='${edg['edge_host']??'192.168.1.50'}';
			_edgePort.text='${edg['edge_port']??8080}';
			_sos1.text='${sos['phone_1']??''}';
			_sos2.text='${sos['phone_2']??''}';
			_gfLbl.text='${gps['geofence_label']??'KTX & ĐH Bách Khoa'}';
			_gfRad.text='${gps['geofence_radius_m']??250}';
			_gfOn=gps['geofence_enabled']!=false;
			_sosGps=gps['sos_send_gps']!=false;
			_retDays='${prv['retention_days']??30}';
			_alrCd.text='${prv['alert_cooldown_s']??10}';
			_pushWeb=prv['push_web']!=false;
			_mailZalo=prv['notify_email_zalo']!=false;
			_autoClr=prv['auto_cleanup']!=false;
			_hideIn=prv['hide_indoor_loc']==true;
			_mdl='${mdl['name']??'yolov8n'}';
			_imgSz='${mdl['imgsz']??320}';
			_usEmg.text='${us['emergency_distance_m']??1.0}';
			_lang='${aud['language']??'vi'}';
			_volPct=((aud['speaker_volume']??85) as num).toInt().clamp(0,100);
			_pttPre=aud['ptt_preempt']!=false;
			if(mounted) setState((){});
		}catch(_){}
	}
	Future<void> _save() async{
		try{
			if(_srvUrl.text.trim()!=widget.ctrl.api.baseUrl) await widget.ctrl.updateServerUrl(_srvUrl.text.trim());
			final body={
				'system':{'device_name':_devName.text.trim(),'mode':_mode,'network_mode':_netMode,'reboot_schedule':_reboot,'auto_reconnect':_autoReconn},
				'edge':{'edge_host':_edgeHost.text.trim(),'edge_port':int.tryParse(_edgePort.text.trim())??8080},
				'model':{'name':_mdl,'imgsz':int.tryParse(_imgSz)??320},
				'ultrasonic':{'emergency_distance_m':double.tryParse(_usEmg.text.trim())??1.0},
				'audio':{'language':_lang,'speaker_volume':_volPct,'ptt_preempt':_pttPre},
				'gps':{'geofence_label':_gfLbl.text.trim(),'geofence_radius_m':double.tryParse(_gfRad.text.trim())??250.0,'geofence_enabled':_gfOn,'sos_send_gps':_sosGps},
				'sos':{'phone_1':_sos1.text.trim(),'phone_2':_sos2.text.trim()},
				'privacy':{'retention_days':int.tryParse(_retDays)??30,'alert_cooldown_s':int.tryParse(_alrCd.text.trim())??10,'push_web':_pushWeb,'notify_email_zalo':_mailZalo,'auto_cleanup':_autoClr,'hide_indoor_loc':_hideIn},
			};
			final r=await widget.ctrl.api.putJson('/api/config',body);
			await widget.ctrl.setSpeakerVolume(_volPct,sync:false);
			if(widget.ctrl.user!=null&&widget.ctrl.user!.id>0){
				final ur=await widget.ctrl.api.putJson('/api/auth/profile',{'name':_name.text.trim(),'phone':_phone.text.trim(),'two_fa':_twoFa,'login_alert':_loginAlr,'new_password':_pwd.text.trim()});
				if(ur['user'] is Map) widget.ctrl.setUser(UserMod.fromJson(Map<String,dynamic>.from(ur['user'] as Map)));
				_pwd.clear();
			}
			setState((){
				_isErr=false;
				_msg=r['pushed_to_edge']==true?'Đã lưu và đẩy cấu hình xuống Pi 4 thành công.':'Đã lưu cài đặt hệ thống vào cơ sở dữ liệu.';
			});
		}catch(e){
			setState((){
				_isErr=true;
				_msg='$e'.replaceFirst('Exception: ','');
			});
		}
	}
	Future<void> _reset() async{
		await widget.ctrl.api.postJson('/api/config/reset');
		await _load();
		setState((){_isErr=false;_msg='Đã khôi phục thông số mặc định.';});
	}
	Widget _sw(String lbl,bool val,ValueChanged<bool> onChg)=>SwitchListTile(
		contentPadding:EdgeInsets.zero,
		dense:true,
		title:Text(lbl,style:const TextStyle(fontSize:12.5)),
		value:val,
		onChanged:onChg,
	);
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		final g1=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
			const CardHead(title:'1. Hồ sơ & Bảo mật tài khoản'),
			TextField(controller:_name,decoration:const InputDecoration(labelText:'Họ và tên')),
			const SizedBox(height:10),
			TextField(controller:_phone,decoration:const InputDecoration(labelText:'Số điện thoại')),
			const SizedBox(height:10),
			TextField(controller:_email,readOnly:true,decoration:const InputDecoration(labelText:'Email đăng nhập')),
			const SizedBox(height:10),
			TextField(controller:_pwd,obscureText:true,decoration:const InputDecoration(labelText:'Đổi mật khẩu mới (để trống nếu không đổi)')),
			const SizedBox(height:6),
			_sw('Bật xác thực 2 bước (2FA)',_twoFa,(v)=>setState(()=>_twoFa=v)),
			_sw('Cảnh báo đăng nhập lạ',_loginAlr,(v)=>setState(()=>_loginAlr=v)),
		]));
		final g2=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
			const CardHead(title:'2. Thiết bị, Nguồn dữ liệu & Mạng'),
			TextField(controller:_devName,decoration:const InputDecoration(labelText:'Tên thiết bị')),
			const SizedBox(height:10),
			DropdownButtonFormField<String>(
				initialValue:_mode,
				decoration:const InputDecoration(labelText:'Nguồn dữ liệu'),
				items:const [
					DropdownMenuItem(value:'simulation',child:Text('Mô phỏng (Simulation)')),
					DropdownMenuItem(value:'edge_live',child:Text('Raspberry Pi 4 thật (Live)')),
				],
				onChanged:(v)=>setState(()=>_mode=v??_mode),
			),
			const SizedBox(height:10),
			TextField(controller:_srvUrl,decoration:const InputDecoration(labelText:'URL Backend API')),
			const SizedBox(height:10),
			Row(children:[
				Expanded(flex:2,child:TextField(controller:_edgeHost,decoration:const InputDecoration(labelText:'IP Pi 4 (dự phòng LAN)'))),
				const SizedBox(width:8),
				Expanded(child:TextField(controller:_edgePort,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Cổng LAN'))),
			]),
			const SizedBox(height:10),
			DropdownButtonFormField<String>(
				initialValue:_netMode,
				decoration:const InputDecoration(labelText:'Chế độ mạng'),
				items:const [
					DropdownMenuItem(value:'auto',child:Text('Tự động (Wi-Fi / 4G fallback)')),
					DropdownMenuItem(value:'wifi',child:Text('Chỉ Wi-Fi')),
					DropdownMenuItem(value:'4g',child:Text('Chỉ 4G LTE')),
				],
				onChanged:(v)=>setState(()=>_netMode=v??_netMode),
			),
			const SizedBox(height:10),
			DropdownButtonFormField<String>(
				initialValue:_reboot,
				decoration:const InputDecoration(labelText:'Lịch tự khởi động lại'),
				items:const [
					DropdownMenuItem(value:'off',child:Text('Tắt')),
					DropdownMenuItem(value:'daily',child:Text('03:00 sáng mỗi ngày')),
					DropdownMenuItem(value:'weekly',child:Text('Chủ nhật hàng tuần')),
				],
				onChanged:(v)=>setState(()=>_reboot=v??_reboot),
			),
			const SizedBox(height:6),
			_sw('Tự kết nối lại Cloud khi mất mạng',_autoReconn,(v)=>setState(()=>_autoReconn=v)),
		]));
		final g3=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
			const CardHead(title:'3. Liên hệ khẩn cấp (SOS) & Geofence'),
			TextField(controller:_sos1,decoration:const InputDecoration(labelText:'Số SOS ưu tiên 1')),
			const SizedBox(height:10),
			TextField(controller:_sos2,decoration:const InputDecoration(labelText:'Số SOS ưu tiên 2')),
			const SizedBox(height:10),
			TextField(controller:_gfLbl,decoration:const InputDecoration(labelText:'Vùng an toàn chính')),
			const SizedBox(height:10),
			TextField(controller:_gfRad,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Bán kính cảnh báo (m)')),
			const SizedBox(height:6),
			_sw('Tự gửi link GPS khi bấm SOS',_sosGps,(v)=>setState(()=>_sosGps=v)),
			_sw('Cảnh báo khi rời vùng an toàn',_gfOn,(v)=>setState(()=>_gfOn=v)),
		]));
		final g4=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
			const CardHead(title:'4. Kênh cảnh báo & Quyền riêng tư'),
			DropdownButtonFormField<String>(
				initialValue:_retDays,
				decoration:const InputDecoration(labelText:'Thời gian lưu ảnh/log'),
				items:const [
					DropdownMenuItem(value:'7',child:Text('7 ngày')),
					DropdownMenuItem(value:'30',child:Text('30 ngày')),
					DropdownMenuItem(value:'90',child:Text('90 ngày')),
				],
				onChanged:(v)=>setState(()=>_retDays=v??_retDays),
			),
			const SizedBox(height:10),
			TextField(controller:_alrCd,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Chống lặp cảnh báo (giây)')),
			const SizedBox(height:6),
			_sw('Thông báo đẩy (Push Web)',_pushWeb,(v)=>setState(()=>_pushWeb=v)),
			_sw('Báo qua Email / Zalo OA',_mailZalo,(v)=>setState(()=>_mailZalo=v)),
			_sw('Tự xóa ảnh cũ khi đầy bộ nhớ',_autoClr,(v)=>setState(()=>_autoClr=v)),
			_sw('Ẩn vị trí khi ở trong nhà',_hideIn,(v)=>setState(()=>_hideIn=v)),
		]));
		final g5=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
			const CardHead(title:'5. Camera AI, Siêu âm HC-SR04 & Loa PAM8403'),
			Wrap(spacing:12,runSpacing:10,children:[
				SizedBox(width:210,child:DropdownButtonFormField<String>(
					initialValue:_mdl,
					decoration:const InputDecoration(labelText:'Mô hình YOLO'),
					items:const [
						DropdownMenuItem(value:'yolov8n',child:Text('YOLOv8n')),
						DropdownMenuItem(value:'yolov9t',child:Text('YOLOv9t')),
						DropdownMenuItem(value:'yolov12n',child:Text('YOLO12n')),
						DropdownMenuItem(value:'yolov26n',child:Text('YOLO26n')),
					],
					onChanged:(v)=>setState(()=>_mdl=v??_mdl),
				)),
				SizedBox(width:170,child:DropdownButtonFormField<String>(
					initialValue:_imgSz,
					decoration:const InputDecoration(labelText:'Kích thước ảnh'),
					items:const [
						DropdownMenuItem(value:'320',child:Text('320 x 320')),
						DropdownMenuItem(value:'640',child:Text('640 x 640')),
					],
					onChanged:(v)=>setState(()=>_imgSz=v??_imgSz),
				)),
				SizedBox(width:190,child:TextField(controller:_usEmg,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Ngưỡng khẩn cấp (m)'))),
				SizedBox(width:190,child:DropdownButtonFormField<String>(
					initialValue:_lang,
					decoration:const InputDecoration(labelText:'Ngôn ngữ giọng đọc'),
					items:const [
						DropdownMenuItem(value:'vi',child:Text('Tiếng Việt (vi)')),
						DropdownMenuItem(value:'en',child:Text('English (en)')),
					],
					onChanged:(v)=>setState(()=>_lang=v??_lang),
				)),
				SizedBox(width:280,child:Container(
					padding:const EdgeInsets.symmetric(horizontal:10,vertical:4),
					decoration:BoxDecoration(color:p.srfIn,borderRadius:BorderRadius.circular(10),border:Border.all(color:p.bd)),
					child:Row(children:[
						Icon(_volPct==0?Icons.volume_off:Icons.volume_up,size:18,color:p.pri),
						const SizedBox(width:6),
						Text('Âm lượng',style:TextStyle(fontSize:11.5,color:p.mt,fontWeight:FontWeight.w600)),
						Expanded(child:Slider(value:_volPct.toDouble(),min:0,max:100,divisions:20,activeColor:p.pri,onChanged:(v)=>setState(()=>_volPct=v.round()))),
						SizedBox(width:38,child:Text('$_volPct%',textAlign:TextAlign.right,style:monoStyle(size:11.5,weight:FontWeight.w700,color:p.tx))),
					]),
				)),
			]),
			const SizedBox(height:8),
			_sw('Cho phép người thân ngắt TTS',_pttPre,(v)=>setState(()=>_pttPre=v)),
		]));
		return LayoutBuilder(builder:(ctx,con)=>SingleChildScrollView(
			padding:const EdgeInsets.fromLTRB(18,16,18,32),
			child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
				Wrap(alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,spacing:10,runSpacing:10,children:[
					Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
						Text('Cài đặt hệ thống',style:TextStyle(fontSize:19,fontWeight:FontWeight.w800,color:p.tx)),
						Text('Thiết lập tài khoản, thiết bị, mạng, SOS, Geofence, AI và quyền riêng tư.',style:TextStyle(fontSize:12,color:p.mt)),
					]),
					Wrap(spacing:8,children:[
						SoftBtn(label:'Khôi phục mặc định',onTap:_reset),
						GradBtn(label:'Lưu tất cả cài đặt',compact:true,onTap:_save),
					]),
				]),
				if(_msg.isNotEmpty)...[
					const SizedBox(height:12),
					Container(
						padding:const EdgeInsets.symmetric(horizontal:13,vertical:10),
						decoration:BoxDecoration(color:(_isErr?p.dng:p.ok).withValues(alpha:0.14),borderRadius:BorderRadius.circular(10),border:Border.all(color:(_isErr?p.dng:p.ok).withValues(alpha:0.35))),
						child:Text(_msg,style:TextStyle(color:_isErr?p.dng:p.ok,fontWeight:FontWeight.w600,fontSize:12.5)),
					),
				],
				const SizedBox(height:14),
				con.maxWidth>=900
					?Column(children:[
						Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(child:g1),const SizedBox(width:16),Expanded(child:g2)]),
						const SizedBox(height:16),
						Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(child:g3),const SizedBox(width:16),Expanded(child:g4)]),
					])
					:Column(children:[g1,const SizedBox(height:16),g2,const SizedBox(height:16),g3,const SizedBox(height:16),g4]),
				const SizedBox(height:16),
				g5,
			]),
		));
	}
}
