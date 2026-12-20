import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:latlong2/latlong.dart';
import '../../../data/services/ptt_svc.dart';
import '../../core/app_theme.dart';
import '../../core/hub_ctrl.dart';
import '../../core/shared_widgets.dart';
class LivePage extends StatefulWidget{
	final HubCtrl ctrl;
	const LivePage({super.key,required this.ctrl});
	@override
	State<LivePage> createState()=>_LivePageState();
}
class _LivePageState extends State<LivePage>{
	final _ttsCtl=TextEditingController();
	final _ttsFocus=FocusNode();
	final _kbFocus=FocusNode();
	bool _spaceDown=false;
	bool _camOn=true;
	@override
	void initState(){
		super.initState();
		_ttsFocus.addListener((){
			if(_ttsFocus.hasFocus&&_spaceDown){
				_spaceDown=false;
				widget.ctrl.ptt.stopTalk();
			}
		});
	}
	@override
	void dispose(){
		_ttsCtl.dispose();
		_ttsFocus.dispose();
		_kbFocus.dispose();
		super.dispose();
	}
	Future<void> _sendTts([String? preset]) async{
		final txt=(preset??_ttsCtl.text).trim();
		if(txt.isEmpty) return;
		try{
			await widget.ctrl.sendTts(txt);
			if(preset==null) _ttsCtl.clear();
			if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Đã gửi TTS: $txt'),duration:const Duration(seconds:2)));
		}catch(e){
			if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Lỗi gửi TTS: $e')));
		}
	}
	void _openFull(){
		showDialog<void>(context:context,builder:(ctx)=>Dialog(
			backgroundColor:Colors.black,
			insetPadding:const EdgeInsets.all(16),
			child:ListenableBuilder(listenable:widget.ctrl,builder:(_,_){
				final frm=widget.ctrl.liveFrame;
				return Stack(children:[
					Center(child:frm!=null?Image.memory(frm,gaplessPlayback:true,fit:BoxFit.contain):const Padding(padding:EdgeInsets.all(32),child:Text('Chưa có khung hình camera',style:TextStyle(color:Colors.white70)))),
					Positioned(top:8,right:8,child:IconButton(onPressed:()=>Navigator.pop(ctx),icon:const Icon(Icons.close,color:Colors.white))),
				]);
			}),
		));
	}
	Future<void> _capture() async{
		try{
			await widget.ctrl.captureFrame();
			if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Đã chụp và lưu ảnh vào Lịch sử'),duration:Duration(seconds:2)));
		}catch(e){
			if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Lỗi chụp ảnh: $e')));
		}
	}
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		final c=widget.ctrl;
		return Focus(
			focusNode:_kbFocus,
			onKeyEvent:(_,ev){
				if(_ttsFocus.hasFocus) return KeyEventResult.ignored;
				final fc=FocusManager.instance.primaryFocus?.context;
				if(fc!=null&&(fc.widget is EditableText||fc.findAncestorWidgetOfExactType<EditableText>()!=null||fc.findAncestorWidgetOfExactType<TextField>()!=null)) return KeyEventResult.ignored;
				if(ev.logicalKey==LogicalKeyboardKey.space&&c.ptt.isReady){
					if(ev is KeyDownEvent&&!_spaceDown){
						_spaceDown=true;
						c.ptt.startTalk();
						return KeyEventResult.handled;
					}
					if(ev is KeyUpEvent&&_spaceDown){
						_spaceDown=false;
						c.ptt.stopTalk();
						return KeyEventResult.handled;
					}
				}
				return KeyEventResult.ignored;
			},
			child:ListenableBuilder(
				listenable:c,
				builder:(ctx,_){
					final t=c.tel;
					final usD=t.usDist;
					final usTxt=usD==null?'--':'${usD.toStringAsFixed(2)} m';
					final obsState=usD==null?(t.obstacles.isNotEmpty?'Phát hiện':'Chờ tín hiệu'):(usD<t.usThr?'Khẩn cấp':(usD<2.2?'Chú ý':'An toàn'));
					final obsCol=usD==null?p.wrn:(usD<t.usThr?p.dng:(usD<2.2?p.wrn:p.ok));
					final isOnline=t.connected||c.wsConnected&&t.mode!='edge_live';
					final livePos=t.gpsOk?LatLng(t.lat!,t.lng!):LatLng(t.homeLat,t.homeLng);
					final nowStr=TimeOfDay.now().format(ctx);
					return LayoutBuilder(builder:(ctx,con){
						final wide=con.maxWidth>=1000;
						final kpiCols=con.maxWidth>=740?4:2;
						final kpis=[
							KpiTile(label:'KẾT NỐI',value:isOnline?'Online':'Offline',sub:t.mode=='edge_live'?'Tín hiệu Raspberry Pi 4':'Chế độ mô phỏng',valueColor:isOnline?p.ok:p.wrn),
							KpiTile(label:'SIÊU ÂM',value:usTxt,sub:'Ngưỡng khẩn ${t.usThr.toStringAsFixed(1)}m'),
							KpiTile(label:'NHIỆT ĐỘ CPU',value:t.cpuTemp==null?'--':'${t.cpuTemp!.toStringAsFixed(1)}°C',sub:'Raspberry Pi 4'),
							KpiTile(label:'PHÁT HIỆN',value:obsState,sub:'${t.obstacles.length} vật cản đang quét',valueColor:obsCol),
						];
						final camCard=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
							CardHead(
								title:'Camera Trực tuyến',
								icon:Icons.videocam_outlined,
								iconColor:p.pri,
								actions:[
									TagPill(_camOn&&t.camOk?'Live':'Chờ camera',tone:_camOn&&t.camOk?'dng':'def',dot:true),
									if(_camOn&&c.liveFrame!=null) SoftBtn(label:'Chụp ảnh',icon:Icons.camera_alt_outlined,onTap:_capture),
									if(_camOn&&c.liveFrame!=null) SoftBtn(label:'Phóng to',icon:Icons.fullscreen,onTap:_openFull),
									SoftBtn(label:_camOn?'Ẩn cam':'Hiện cam',tone:_camOn?'def':'ok',onTap:()=>setState(()=>_camOn=!_camOn)),
								],
							),
							AspectRatio(
								aspectRatio:16/10,
								child:ClipRRect(
									borderRadius:BorderRadius.circular(14),
									child:Container(
										decoration:BoxDecoration(color:const Color(0xFF0B1220),border:Border.all(color:p.bd)),
										child:_camOn
											?Stack(fit:StackFit.expand,children:[
												if(c.liveFrame!=null) Image.memory(c.liveFrame!,gaplessPlayback:true,fit:BoxFit.cover)
												else Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
													Icon(Icons.videocam_off_outlined,size:38,color:Colors.white.withValues(alpha:0.45)),
													const SizedBox(height:8),
													Text(t.camErr.isNotEmpty?t.camErr:'Chưa nhận được hình ảnh từ Raspberry Pi 4',style:TextStyle(color:Colors.white.withValues(alpha:0.7),fontSize:12.5)),
												])),
												Positioned(top:12,left:12,child:Container(
													padding:const EdgeInsets.symmetric(horizontal:10,vertical:5),
													decoration:BoxDecoration(color:const Color(0xBF020617),borderRadius:BorderRadius.circular(10),border:Border.all(color:Colors.white24)),
													child:Text('${t.fps.toStringAsFixed(1)} FPS',style:monoStyle(size:10.8,color:const Color(0xFF34D399))),
												)),
												if(t.emergency) Positioned(bottom:14,left:0,right:0,child:Center(child:Container(
													padding:const EdgeInsets.symmetric(horizontal:16,vertical:7),
													decoration:BoxDecoration(color:const Color(0xE6DC2626),borderRadius:BorderRadius.circular(999)),
													child:Text('VẬT CẢN QUÁ GẦN ($usTxt)',style:const TextStyle(color:Colors.white,fontSize:12,fontWeight:FontWeight.w800)),
												))),
											])
											:Center(child:InkWell(
												onTap:()=>setState(()=>_camOn=true),
												child:Column(mainAxisSize:MainAxisSize.min,children:[
													const Icon(Icons.videocam_outlined,size:38,color:Colors.white54),
													const SizedBox(height:8),
													const Text('Nhấn để hiện luồng camera trực tuyến',style:TextStyle(color:Colors.white70,fontSize:13)),
												]),
											)),
									),
								),
							),
						]));
						final pttCard=ListenableBuilder(listenable:c.ptt,builder:(_,_){
							final ps=c.ptt;
							final locked=ps.state==PttState.locked;
							final stLbl=ps.state==PttState.recording?'Đang nói':(locked?'Đang khóa':(ps.state==PttState.checking?'Đang kiểm tra':'Sẵn sàng'));
							final stTone=ps.state==PttState.recording?'dng':(locked?'dng':(ps.state==PttState.checking?'wrn':'ok'));
							final vuBars=Row(children:List.generate(12,(i){
								final thr=(i+1)*(100/12);
								final on=ps.isRecording&&ps.vuLevel>=thr*0.7;
								final pk=i>9&&on;
								return Expanded(child:Container(
									margin:const EdgeInsets.symmetric(horizontal:1.5),
									height:on?(10+i*1.3):5,
									decoration:BoxDecoration(color:on?(pk?p.dng:p.pri):p.bdSubtle,borderRadius:BorderRadius.circular(3)),
								));
							}));
							final rightPtt=Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
								Container(height:28,padding:const EdgeInsets.symmetric(horizontal:6),alignment:Alignment.bottomCenter,decoration:BoxDecoration(color:p.srfIn,borderRadius:BorderRadius.circular(10),border:Border.all(color:p.inBd)),child:vuBars),
								const SizedBox(height:8),
								Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
									Text('Thời lượng: 00:${ps.durSec.toStringAsFixed(1).padLeft(4,'0')}',style:monoStyle(size:11.5,color:p.mt)),
									SoftBtn(label:'Kiểm tra lại',icon:Icons.refresh,onTap:()=>ps.checkReady(requestPerm:true)),
								]),
								if(locked&&ps.errMsg.isNotEmpty)...[
									const SizedBox(height:8),
									Container(
										padding:const EdgeInsets.all(10),
										decoration:BoxDecoration(color:p.dngDim,borderRadius:BorderRadius.circular(10),border:Border.all(color:p.dngBd)),
										child:Text(ps.errMsg,style:TextStyle(fontSize:11.8,color:p.dngTx,fontWeight:FontWeight.w600)),
									),
								],
								const SizedBox(height:10),
								Row(children:[
									Expanded(child:TextField(controller:_ttsCtl,focusNode:_ttsFocus,onSubmitted:(_)=>_sendTts(),decoration:const InputDecoration(hintText:'Nhập lời nhắc phát ra loa thiết bị'))),
									const SizedBox(width:8),
									GradBtn(label:'Phát TTS',compact:true,onTap:_sendTts),
								]),
								const SizedBox(height:8),
								Wrap(spacing:6,runSpacing:6,children:[
									for(final txt in const ['Dừng lại chờ một chút','Phía trước có bậc thang','Nép sang phải'])
										ActionChip(label:Text(txt,style:TextStyle(fontSize:11.2,color:p.tx)),backgroundColor:p.srfHover,side:BorderSide(color:p.bd),onPressed:()=>_sendTts(txt)),
								]),
								const SizedBox(height:10),
								Container(
									padding:const EdgeInsets.symmetric(horizontal:11,vertical:6),
									decoration:BoxDecoration(color:p.srfIn,borderRadius:BorderRadius.circular(12),border:Border.all(color:p.inBd)),
									child:Row(children:[
										Icon(c.speakerVolume==0?Icons.volume_off_rounded:(c.speakerVolume<50?Icons.volume_down_rounded:Icons.volume_up_rounded),size:19,color:p.pri),
										const SizedBox(width:6),
										Text('Âm lượng loa',style:TextStyle(fontSize:12,fontWeight:FontWeight.w600,color:p.mt)),
										Expanded(child:Slider(
											value:c.speakerVolume.toDouble(),
											min:0,max:100,divisions:20,
											activeColor:p.pri,
											onChanged:(v)=>c.setSpeakerVolume(v.round(),sync:false),
											onChangeEnd:(v) async{
												try{
													await c.setSpeakerVolume(v.round(),sync:true);
													if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Đã chỉnh âm lượng loa: ${v.round()}%'),duration:const Duration(seconds:1)));
												}catch(e){
													if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Lỗi chỉnh âm lượng: $e')));
												}
											},
										)),
										SizedBox(width:38,child:Text('${c.speakerVolume}%',textAlign:TextAlign.right,style:monoStyle(size:11.8,weight:FontWeight.w700,color:p.txStrong))),
									]),
								),
							]);
							return GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
								CardHead(title:'Đàm thoại & Loa thiết bị',icon:Icons.mic_none_rounded,iconColor:p.pri,actions:[TagPill(stLbl,tone:stTone,dot:true)]),
								con.maxWidth>=620
									?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[SizedBox(width:176,child:PttBtn(ptt:ps)),const SizedBox(width:14),Expanded(child:rightPtt)])
									:Column(children:[PttBtn(ptt:ps,compact:true),const SizedBox(height:12),rightPtt]),
							]));
						});
						final mapCard=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
							CardHead(
								title:'Vị trí theo dõi',
								icon:Icons.location_on_rounded,
								iconColor:const Color(0xFF1A73E8),
								actions:[TagPill(t.gpsOk?'Realtime GPS':'Mặc định',tone:t.gpsOk?'inf':'def',dot:true)],
							),
							TerrainMapWidget(
								center:livePos,
								livePos:t.gpsOk?livePos:LatLng(t.homeLat,t.homeLng),
								homePos:LatLng(t.homeLat,t.homeLng),
								geofenceRad:t.geofenceRad,
								geofenceBreach:t.geofenceBreach,
								trail:t.trail.map((x)=>LatLng(x[0],x[1])).toList(),
								height:con.maxWidth<640?340:420,
								followLive:t.gpsOk,
								bottomLeftOverlay:Container(
									padding:const EdgeInsets.symmetric(horizontal:13,vertical:10),
									constraints:const BoxConstraints(minWidth:195),
									decoration:BoxDecoration(color:const Color(0xC20A0A14),borderRadius:BorderRadius.circular(12),border:Border.all(color:Colors.white.withValues(alpha:0.14))),
									child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisSize:MainAxisSize.min,children:[
										Row(mainAxisSize:MainAxisSize.min,children:[
											Container(width:8,height:8,decoration:const BoxDecoration(color:Color(0xFF1A73E8),shape:BoxShape.circle)),
											const SizedBox(width:7),
											Text(t.gpsOk?'Đang theo dõi realtime':'Chờ tín hiệu GPS',style:const TextStyle(color:Colors.white,fontSize:11.8,fontWeight:FontWeight.w700)),
										]),
										const SizedBox(height:4),
										Text(t.gpsOk?'${t.lat!.toStringAsFixed(5)}, ${t.lng!.toStringAsFixed(5)}':'${t.homeLat.toStringAsFixed(5)}, ${t.homeLng.toStringAsFixed(5)}',style:monoStyle(size:10.8,color:const Color(0xFFCBD5E1))),
										const SizedBox(height:2),
										Text(nowStr,style:monoStyle(size:10.2,color:const Color(0xFF94A3B8))),
									]),
								),
							),
						]));
						final sideCol=Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
							GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
								CardHead(title:'Thông tin thiết bị',actions:[TagPill(isOnline?'Đang kết nối':'Chờ tín hiệu',tone:isOnline?'ok':'wrn')]),
								GridView.count(
									shrinkWrap:true,
									physics:const NeverScrollableScrollPhysics(),
									crossAxisCount:2,crossAxisSpacing:8,mainAxisSpacing:8,childAspectRatio:1.85,
									children:[
										_miniInfo(p,'Kết nối',isOnline?'Online':'Offline',valCol:isOnline?p.ok:p.wrn),
										_miniInfo(p,'Siêu âm',usTxt),
										_miniInfo(p,'Nhiệt độ CPU',t.cpuTemp==null?'--':'${t.cpuTemp!.toStringAsFixed(1)}°C'),
										_miniInfo(p,'Vệ tinh GPS',t.gpsOk?'${t.sats}':'--'),
									],
								),
							])),
							const SizedBox(height:14),
							GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
								const CardHead(title:'Hành động nhanh'),
								Row(children:[
									Expanded(child:SoftBtn(label:'Chụp ảnh nhanh',tone:'ok',compact:false,onTap:_capture)),
									const SizedBox(width:8),
									Expanded(child:SoftBtn(label:'Xem lịch sử',compact:false,onTap:()=>c.setTab('his'))),
								]),
							])),
							const SizedBox(height:14),
							GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
								CardHead(title:'Vật cản đang nhận diện',actions:[TagPill('${t.obstacles.length}')]),
								ObsList(items:t.obstacles),
							])),
							const SizedBox(height:14),
							GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
								const CardHead(title:'Hoạt động gần đây'),
								if(c.recentLogs.isEmpty) Text('Chưa có hoạt động nào.',style:TextStyle(fontSize:12.5,color:p.dim))
								else for(final l in c.recentLogs.take(6))
									Padding(
										padding:const EdgeInsets.symmetric(vertical:5),
										child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
											SizedBox(width:58,child:Text(l.ts.length>=5?l.ts.substring(0,5):l.ts,style:monoStyle(size:11.5,weight:FontWeight.w700,color:p.txStrong))),
											Expanded(child:Text(l.msg,style:TextStyle(fontSize:12.2,color:p.mt))),
										]),
									),
							])),
						]);
						final mainCol=Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
							camCard,
							const SizedBox(height:14),
							pttCard,
							const SizedBox(height:14),
							mapCard,
						]);
						final padH=wide?22.0:14.0;
						return SingleChildScrollView(
							padding:EdgeInsets.fromLTRB(padH,8,padH,34),
							child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
								kpiCols==4
									?Row(children:[Expanded(child:kpis[0]),const SizedBox(width:12),Expanded(child:kpis[1]),const SizedBox(width:12),Expanded(child:kpis[2]),const SizedBox(width:12),Expanded(child:kpis[3])])
									:Column(children:[
										Row(children:[Expanded(child:kpis[0]),const SizedBox(width:10),Expanded(child:kpis[1])]),
										const SizedBox(height:10),
										Row(children:[Expanded(child:kpis[2]),const SizedBox(width:10),Expanded(child:kpis[3])]),
									]),
								const SizedBox(height:14),
								wide
									?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(child:mainCol),const SizedBox(width:14),SizedBox(width:348,child:sideCol)])
									:Column(children:[mainCol,const SizedBox(height:14),sideCol]),
							]),
						);
					});
				},
			),
		);
	}
	Widget _miniInfo(BnvPal p,String k,String v,{Color? valCol})=>Container(
		padding:const EdgeInsets.symmetric(horizontal:12,vertical:10),
		decoration:BoxDecoration(color:p.srfIn,borderRadius:BorderRadius.circular(14),border:Border.all(color:p.bdSubtle)),
		child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.center,children:[
			Text(k,style:TextStyle(fontSize:11,color:p.mt,fontWeight:FontWeight.w600),overflow:TextOverflow.ellipsis),
			const SizedBox(height:3),
			Text(v,style:TextStyle(fontSize:14.5,fontWeight:FontWeight.w800,color:valCol??p.txStrong),overflow:TextOverflow.ellipsis),
		]),
	);
}
