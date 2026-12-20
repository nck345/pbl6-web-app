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
	final _srvUrl=TextEditingController();
	final _gfLbl=TextEditingController();
	final _gfRad=TextEditingController();
	final _usEmg=TextEditingController();
	final _sosName=TextEditingController();
	final _sosPhone=TextEditingController();
	final _sosRel=TextEditingController();
	bool _notifyAlerts=true;
	bool _soundAlerts=true;
	bool _trackLoc=true;
	bool _pttPre=true;
	bool _gfOn=true;
	int _volPct=85;
	String _mode='edge_live';
	String _mdl='yolov8n';
	String _imgSz='320';
	String _lang='vi';
	String _msg='';
	bool _isErr=false;
	bool _showSosForm=false;
	int? _editSosId;
	List<Map<String,dynamic>> _sosList=[];
	DevMod? _dev;
	String _tokOut='';
	@override
	void initState(){
		super.initState();
		_srvUrl.text=widget.ctrl.api.baseUrl;
		final u=widget.ctrl.user;
		if(u!=null){
			_name.text=u.name;
			_phone.text=u.phone;
			_email.text=u.email;
		}
		_load();
	}
	@override
	void dispose(){
		for(final c in [_name,_phone,_email,_pwd,_srvUrl,_gfLbl,_gfRad,_usEmg,_sosName,_sosPhone,_sosRel]) c.dispose();
		super.dispose();
	}
	Future<void> _load() async{
		try{
			final cfg=await widget.ctrl.api.getJson('/api/config');
			final sys=Map<String,dynamic>.from((cfg['system'] as Map?)??{});
			final mdl=Map<String,dynamic>.from((cfg['model'] as Map?)??{});
			final us=Map<String,dynamic>.from((cfg['ultrasonic'] as Map?)??{});
			final aud=Map<String,dynamic>.from((cfg['audio'] as Map?)??{});
			final gps=Map<String,dynamic>.from((cfg['gps'] as Map?)??{});
			final prefs=Map<String,dynamic>.from((cfg['device_prefs'] as Map?)??{});
			_mode='${sys['mode']??'edge_live'}';
			_mdl='${mdl['name']??'yolov8n'}';
			_imgSz='${mdl['imgsz']??320}';
			_usEmg.text='${us['emergency_distance_m']??1.0}';
			_lang='${aud['language']??'vi'}';
			_volPct=((aud['speaker_volume']??85) as num).toInt().clamp(0,100);
			_pttPre=aud['ptt_preempt']!=false;
			_gfLbl.text='${gps['geofence_label']??'KTX & ĐH Bách Khoa'}';
			_gfRad.text='${gps['geofence_radius_m']??250}';
			_gfOn=gps['geofence_enabled']!=false;
			_notifyAlerts=prefs['notify_alerts']!=false;
			_soundAlerts=prefs['sound_alerts']!=false;
			_trackLoc=prefs['track_location']!=false;
		}catch(_){}
		try{
			final sr=await widget.ctrl.api.getJson('/api/sos-contacts');
			_sosList=((sr['contacts'] as List?)??[]).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList();
		}catch(_){}
		try{
			final dr=await widget.ctrl.api.getJson('/api/devices');
			if(dr['device'] is Map) _dev=DevMod.fromJson(Map<String,dynamic>.from(dr['device'] as Map));
		}catch(_){}
		if(mounted) setState((){});
	}
	Future<void> _save() async{
		try{
			if(_srvUrl.text.trim()!=widget.ctrl.api.baseUrl) await widget.ctrl.updateServerUrl(_srvUrl.text.trim());
			final body={
				'system':{'mode':_mode},
				'model':{'name':_mdl,'imgsz':int.tryParse(_imgSz)??320},
				'ultrasonic':{'emergency_distance_m':double.tryParse(_usEmg.text.trim())??1.0},
				'audio':{'language':_lang,'speaker_volume':_volPct,'ptt_preempt':_pttPre},
				'gps':{'geofence_label':_gfLbl.text.trim(),'geofence_radius_m':double.tryParse(_gfRad.text.trim())??250.0,'geofence_enabled':_gfOn},
				'device_prefs':{'notify_alerts':_notifyAlerts,'sound_alerts':_soundAlerts,'track_location':_trackLoc},
			};
			final r=await widget.ctrl.api.putJson('/api/config',body);
			await widget.ctrl.setSpeakerVolume(_volPct,sync:false);
			if(widget.ctrl.user!=null&&widget.ctrl.user!.id>0){
				final ur=await widget.ctrl.api.putJson('/api/auth/profile',{'name':_name.text.trim(),'phone':_phone.text.trim(),'new_password':_pwd.text.trim()});
				if(ur['user'] is Map) widget.ctrl.setUser(UserMod.fromJson(Map<String,dynamic>.from(ur['user'] as Map)));
				_pwd.clear();
			}
			setState((){_isErr=false;_msg=r['pushed_to_edge']==true?'Đã lưu và đồng bộ xuống Pi 4.':'Đã lưu cài đặt thành công.';});
		}catch(e){
			setState((){_isErr=true;_msg='$e'.replaceFirst('Exception: ','');});
		}
	}
	Future<void> _saveSos() async{
		final n=_sosName.text.trim();
		final ph=_sosPhone.text.trim();
		final rel=_sosRel.text.trim();
		if(n.isEmpty||ph.isEmpty) return;
		try{
			if(_editSosId==null){
				await widget.ctrl.api.postJson('/api/sos-contacts',{'name':n,'phone':ph,'relation':rel});
			}else{
				await widget.ctrl.api.putJson('/api/sos-contacts/$_editSosId',{'name':n,'phone':ph,'relation':rel});
			}
			_sosName.clear();
			_sosPhone.clear();
			_sosRel.clear();
			_editSosId=null;
			_showSosForm=false;
			await _load();
		}catch(e){
			setState((){_isErr=true;_msg='$e'.replaceFirst('Exception: ','');});
		}
	}
	Future<void> _delSos(int id) async{
		await widget.ctrl.api.delJson('/api/sos-contacts/$id');
		await _load();
	}
	Future<void> _rotTok({bool clear=false}) async{
		final id=_dev?.deviceId??'BlindNav-Pi4-01';
		try{
			final r=await widget.ctrl.api.postJson('/api/devices/$id/token',{'clear':clear});
			setState(()=>_tokOut='${r['device_token']??''}');
			await _load();
		}catch(_){}
	}
	Widget _secHead(BnvPal p,IconData icon,Color tint,String title,String sub,{Widget? trailing})=>Padding(
		padding:const EdgeInsets.only(bottom:14),
		child:Row(children:[
			Container(
				width:40,height:40,
				decoration:BoxDecoration(color:tint.withValues(alpha:0.15),borderRadius:BorderRadius.circular(12)),
				child:Icon(icon,color:tint,size:20),
			),
			const SizedBox(width:12),
			Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
				Text(title,style:TextStyle(fontSize:15,fontWeight:FontWeight.w800,color:p.txStrong)),
				Text(sub,style:TextStyle(fontSize:12,color:p.dim)),
			])),
			if(trailing!=null) trailing,
		]),
	);
	Widget _toggleRow(BnvPal p,IconData icon,Color tint,String title,String sub,bool val,ValueChanged<bool> onChg)=>Padding(
		padding:const EdgeInsets.symmetric(vertical:6),
		child:Row(children:[
			Container(
				width:36,height:36,
				decoration:BoxDecoration(color:tint.withValues(alpha:0.14),borderRadius:BorderRadius.circular(10)),
				child:Icon(icon,color:tint,size:18),
			),
			const SizedBox(width:12),
			Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
				Text(title,style:TextStyle(fontSize:13.4,fontWeight:FontWeight.w700,color:p.txStrong)),
				Text(sub,style:TextStyle(fontSize:11.6,color:p.dim)),
			])),
			Switch(value:val,onChanged:onChg),
		]),
	);
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		final padH=MediaQuery.sizeOf(context).width>=860?22.0:14.0;
		return LayoutBuilder(builder:(ctx,con){
			final twoCol=con.maxWidth>=780;
			Widget pairRow(Widget a,Widget b)=>twoCol
				?Row(children:[Expanded(child:a),const SizedBox(width:12),Expanded(child:b)])
				:Column(children:[a,const SizedBox(height:10),b]);
			return SingleChildScrollView(
				padding:EdgeInsets.fromLTRB(padH,8,padH,34),
				child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
					Row(mainAxisAlignment:MainAxisAlignment.end,children:[
						GradBtn(label:'Lưu thay đổi',icon:Icons.save_outlined,compact:true,onTap:_save),
					]),
					if(_msg.isNotEmpty)...[
						const SizedBox(height:10),
						Container(
							padding:const EdgeInsets.symmetric(horizontal:13,vertical:10),
							decoration:BoxDecoration(color:_isErr?p.dngDim:p.priDim,borderRadius:BorderRadius.circular(12),border:Border.all(color:_isErr?p.dngBd:p.priBd)),
							child:Text(_msg,style:TextStyle(color:_isErr?p.dngTx:p.priTx,fontWeight:FontWeight.w600,fontSize:12.5)),
						),
					],
					const SizedBox(height:14),
					GlassCard(radius:20,padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
						_secHead(p,Icons.person_outline_rounded,const Color(0xFF818CF8),'Thông tin người dùng','Cập nhật hồ sơ tài khoản'),
						pairRow(
							TextField(controller:_name,decoration:const InputDecoration(labelText:'Họ và tên')),
							TextField(controller:_phone,decoration:const InputDecoration(labelText:'Số điện thoại')),
						),
						const SizedBox(height:10),
						pairRow(
							TextField(controller:_email,readOnly:true,decoration:const InputDecoration(labelText:'Email')),
							TextField(controller:_pwd,obscureText:true,decoration:const InputDecoration(labelText:'Mật khẩu mới (để trống nếu giữ nguyên)')),
						),
					])),
					const SizedBox(height:14),
					GlassCard(radius:20,padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
						_secHead(
							p,Icons.phone_in_talk_rounded,const Color(0xFFEF4444),'Liên hệ SOS','Danh sách người nhận khi cần hỗ trợ khẩn cấp',
							trailing:SoftBtn(label:'+ Thêm',tone:'ok',onTap:()=>setState((){_editSosId=null;_sosName.clear();_sosPhone.clear();_sosRel.clear();_showSosForm=!_showSosForm;})),
						),
						if(_showSosForm)...[
							Container(
								margin:const EdgeInsets.only(bottom:12),
								padding:const EdgeInsets.all(12),
								decoration:BoxDecoration(color:p.shell,borderRadius:BorderRadius.circular(12),border:Border.all(color:p.bd)),
								child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
									twoCol
										?Row(children:[
											Expanded(child:TextField(controller:_sosName,decoration:const InputDecoration(labelText:'Họ tên'))),
											const SizedBox(width:8),
											Expanded(child:TextField(controller:_sosPhone,decoration:const InputDecoration(labelText:'Số điện thoại'))),
											const SizedBox(width:8),
											Expanded(child:TextField(controller:_sosRel,decoration:const InputDecoration(labelText:'Quan hệ (vd: Con trai)'))),
										])
										:Column(children:[
											TextField(controller:_sosName,decoration:const InputDecoration(labelText:'Họ tên')),
											const SizedBox(height:8),
											TextField(controller:_sosPhone,decoration:const InputDecoration(labelText:'Số điện thoại')),
											const SizedBox(height:8),
											TextField(controller:_sosRel,decoration:const InputDecoration(labelText:'Quan hệ (vd: Con trai)')),
										]),
									const SizedBox(height:10),
									Row(mainAxisAlignment:MainAxisAlignment.end,children:[
										SoftBtn(label:'Hủy',onTap:()=>setState(()=>_showSosForm=false)),
										const SizedBox(width:8),
										GradBtn(label:_editSosId==null?'Thêm':'Cập nhật',compact:true,onTap:_saveSos),
									]),
								]),
							),
						],
						if(_sosList.isEmpty) Text('Chưa có liên hệ SOS nào.',style:TextStyle(fontSize:12.5,color:p.dim))
						else for(var i=0;i<_sosList.length;++i)...[
							Builder(builder:(_){
								final s=_sosList[i];
								return Padding(
									padding:const EdgeInsets.symmetric(vertical:6),
									child:Row(children:[
										Container(width:30,height:30,alignment:Alignment.center,decoration:BoxDecoration(color:p.infoDim,shape:BoxShape.circle,border:Border.all(color:const Color(0x4D3B82F6))),child:Text('${i+1}',style:TextStyle(fontWeight:FontWeight.w800,color:p.info,fontSize:12))),
										const SizedBox(width:12),
										Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
											Text('${s['name']}',style:TextStyle(fontSize:13.5,fontWeight:FontWeight.w700,color:p.txStrong)),
											Text('${s['phone']}${'${s['relation']??''}'.isNotEmpty?' • ${s['relation']}':''}',style:TextStyle(fontSize:11.8,color:p.dim)),
										])),
										IconButton(
											onPressed:()=>setState((){_editSosId=(s['id'] as num).toInt();_sosName.text='${s['name']}';_sosPhone.text='${s['phone']}';_sosRel.text='${s['relation']??''}';_showSosForm=true;}),
											icon:Icon(Icons.edit_outlined,size:18,color:p.wrn),
										),
										IconButton(
											onPressed:()=>_delSos((s['id'] as num).toInt()),
											icon:Icon(Icons.delete_outline_rounded,size:18,color:p.dng),
										),
									]),
								);
							}),
						],
					])),
					const SizedBox(height:14),
					GlassCard(radius:20,padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
						_secHead(p,Icons.settings_input_antenna_rounded,const Color(0xFF3B82F6),'Cài đặt thiết bị','Tùy chỉnh âm thanh, cảnh báo và kết nối Raspberry Pi 4'),
						_toggleRow(p,Icons.notifications_active_rounded,const Color(0xFFF59E0B),'Thông báo cảnh báo','Nhận thông báo khi có vật cản ở gần',_notifyAlerts,(v)=>setState(()=>_notifyAlerts=v)),
						_toggleRow(p,Icons.volume_up_rounded,const Color(0xFF6366F1),'Âm thanh cảnh báo','Phát tiếng bíp và giọng nói tiếng Việt trên loa',_soundAlerts,(v)=>setState(()=>_soundAlerts=v)),
						_toggleRow(p,Icons.location_on_rounded,const Color(0xFFEC4899),'Theo dõi vị trí','Cho phép theo dõi tọa độ GPS liên tục',_trackLoc,(v)=>setState(()=>_trackLoc=v)),
						_toggleRow(p,Icons.mic_rounded,p.pri,'Cho phép ngắt TTS khi đàm thoại','Ưu tiên giọng nói người thân qua micro',_pttPre,(v)=>setState(()=>_pttPre=v)),
						const SizedBox(height:10),
						Container(
							padding:const EdgeInsets.symmetric(horizontal:12,vertical:6),
							decoration:BoxDecoration(color:p.srfIn,borderRadius:BorderRadius.circular(12),border:Border.all(color:p.inBd)),
							child:Row(children:[
								Icon(_volPct==0?Icons.volume_off_rounded:Icons.volume_up_rounded,color:p.pri,size:20),
								const SizedBox(width:8),
								Text('Âm lượng loa',style:TextStyle(fontSize:12.5,fontWeight:FontWeight.w600,color:p.mt)),
								Expanded(child:Slider(value:_volPct.toDouble(),min:0,max:100,divisions:20,activeColor:p.pri,onChanged:(v)=>setState(()=>_volPct=v.round()))),
								SizedBox(width:40,child:Text('$_volPct%',textAlign:TextAlign.right,style:monoStyle(size:12,weight:FontWeight.w700,color:p.txStrong))),
							]),
						),
						const SizedBox(height:12),
						pairRow(
							DropdownButtonFormField<String>(
								initialValue:_mode,
								decoration:const InputDecoration(labelText:'Nguồn dữ liệu'),
								items:const [
									DropdownMenuItem(value:'edge_live',child:Text('Raspberry Pi 4 thật (Live)')),
									DropdownMenuItem(value:'simulation',child:Text('Mô phỏng (Simulation)')),
								],
								onChanged:(v)=>setState(()=>_mode=v??_mode),
							),
							TextField(controller:_srvUrl,decoration:const InputDecoration(labelText:'URL Backend API')),
						),
						const SizedBox(height:10),
						pairRow(
							DropdownButtonFormField<String>(
								initialValue:_mdl,
								decoration:const InputDecoration(labelText:'Mô hình YOLO'),
								items:const [
									DropdownMenuItem(value:'yolov8n',child:Text('YOLOv8n')),
									DropdownMenuItem(value:'yolov9t',child:Text('YOLOv9t')),
									DropdownMenuItem(value:'yolov12n',child:Text('YOLO12n')),
									DropdownMenuItem(value:'yolov26n',child:Text('YOLO26n')),
								],
								onChanged:(v)=>setState(()=>_mdl=v??_mdl),
							),
							DropdownButtonFormField<String>(
								initialValue:_imgSz,
								decoration:const InputDecoration(labelText:'Kích thước ảnh AI'),
								items:const [
									DropdownMenuItem(value:'320',child:Text('320 x 320')),
									DropdownMenuItem(value:'640',child:Text('640 x 640')),
								],
								onChanged:(v)=>setState(()=>_imgSz=v??_imgSz),
							),
						),
						const SizedBox(height:10),
						pairRow(
							TextField(controller:_usEmg,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Ngưỡng siêu âm khẩn cấp (m)')),
							DropdownButtonFormField<String>(
								initialValue:_lang,
								decoration:const InputDecoration(labelText:'Ngôn ngữ giọng đọc'),
								items:const [
									DropdownMenuItem(value:'vi',child:Text('Tiếng Việt (vi)')),
									DropdownMenuItem(value:'en',child:Text('English (en)')),
								],
								onChanged:(v)=>setState(()=>_lang=v??_lang),
							),
						),
						const SizedBox(height:10),
						pairRow(
							TextField(controller:_gfLbl,decoration:const InputDecoration(labelText:'Tên vùng an toàn GPS')),
							TextField(controller:_gfRad,keyboardType:TextInputType.number,decoration:const InputDecoration(labelText:'Bán kính cảnh báo (m)')),
						),
						const SizedBox(height:12),
						Wrap(spacing:8,runSpacing:6,children:[
							SoftBtn(label:(_dev?.hasToken==true)?'Đổi Device Token':'Bật Device Token',icon:Icons.key,onTap:()=>_rotTok()),
							if(_dev?.hasToken==true) SoftBtn(label:'Tắt xác thực token',tone:'dng',onTap:()=>_rotTok(clear:true)),
						]),
						if(_tokOut.isNotEmpty)...[
							const SizedBox(height:8),
							SelectableText('Token cho config.yaml trên Pi 4: $_tokOut',style:monoStyle(size:11,color:p.pri)),
						],
					])),
					const SizedBox(height:14),
					GlassCard(radius:20,padding:const EdgeInsets.all(18),child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
						_secHead(p,Icons.shield_outlined,p.pri,'Thông tin tài khoản','Phiên đăng nhập hiện tại (1 thiết bị tại một thời điểm)'),
						Container(
							padding:const EdgeInsets.symmetric(horizontal:14,vertical:12),
							decoration:BoxDecoration(color:p.srfIn,borderRadius:BorderRadius.circular(10),border:Border.all(color:p.inBd)),
							child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
								Text('Email',style:TextStyle(fontSize:12.5,color:p.mt)),
								Flexible(child:Text(_email.text,style:monoStyle(size:12.5,weight:FontWeight.w700,color:p.txStrong),overflow:TextOverflow.ellipsis)),
							]),
						),
					])),
				]),
			);
		});
	}
}
