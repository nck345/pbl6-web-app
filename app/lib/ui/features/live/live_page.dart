import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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
			if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Đã chụp và lưu ảnh vào kho lịch sử'),duration:Duration(seconds:2)));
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
					final usPct=usD==null?0.0:(usD/4.0).clamp(0.0,1.0);
					final usCol=usD==null?p.mt:(usD<t.usThr?p.dng:(usD<2.2?p.wrn:p.ok));
					final usTag=usD==null?'Mất tín hiệu':(usD<t.usThr?'Khẩn cấp':(usD<2.2?'Chú ý':'An toàn'));
					final usTone=usD==null?'def':(usD<t.usThr?'dng':(usD<2.2?'wrn':'ok'));
					return LayoutBuilder(builder:(ctx,con){
						final wide=con.maxWidth>=940;
						final kpiCols=con.maxWidth>=680?3:1;
						final camCard=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
							CardHead(title:'Camera Trực tuyến',actions:[
								TagPill('${t.modelName.toUpperCase()} ${t.imgSz}'),
								TagPill('${t.fps.toStringAsFixed(1)} FPS',tone:'ok'),
								SoftBtn(label:'Chụp ảnh',icon:Icons.camera_alt_outlined,onTap:_capture),
								SoftBtn(label:'Toàn màn hình',icon:Icons.fullscreen,onTap:_openFull),
							]),
							AspectRatio(
								aspectRatio:16/10,
								child:ClipRRect(
									borderRadius:BorderRadius.circular(12),
									child:Container(
										decoration:BoxDecoration(color:const Color(0xFF040711),border:Border.all(color:p.bd)),
										child:Stack(fit:StackFit.expand,children:[
											if(c.liveFrame!=null) Image.memory(c.liveFrame!,gaplessPlayback:true,fit:BoxFit.cover)
											else Center(child:Column(mainAxisSize:MainAxisSize.min,children:[
												Icon(Icons.videocam_outlined,size:40,color:p.pri),
												const SizedBox(height:8),
												Text(t.camErr.isNotEmpty?t.camErr:'Đang tải luồng camera...',style:TextStyle(color:p.mt,fontSize:12.5)),
											])),
											Positioned(top:12,left:12,child:Container(
												padding:const EdgeInsets.symmetric(horizontal:10,vertical:4),
												decoration:BoxDecoration(color:const Color(0xCC040711),borderRadius:BorderRadius.circular(999),border:Border.all(color:Colors.white24)),
												child:Row(mainAxisSize:MainAxisSize.min,children:[
													Container(width:7,height:7,decoration:BoxDecoration(color:t.camOk?p.ok:p.dng,shape:BoxShape.circle)),
													const SizedBox(width:6),
													Text(t.mode=='edge_live'?'TRỰC TIẾP PI 4':'MÔ PHỎNG',style:const TextStyle(color:Colors.white,fontSize:10.5,fontWeight:FontWeight.w700)),
												]),
											)),
											if(t.emergency||t.fall) Positioned(bottom:14,left:0,right:0,child:Center(child:Container(
												padding:const EdgeInsets.symmetric(horizontal:16,vertical:7),
												decoration:BoxDecoration(color:p.dng.withValues(alpha:0.93),borderRadius:BorderRadius.circular(999)),
												child:Text(t.fall?'CẢNH BÁO TÉ NGÃ (IMU)':'VẬT CẢN QUÁ GẦN',style:const TextStyle(color:Colors.white,fontSize:12,fontWeight:FontWeight.w800)),
											))),
										]),
									),
								),
							),
						]));
						final pttCard=ListenableBuilder(listenable:c.ptt,builder:(_,_){
							final ps=c.ptt;
							final locked=ps.state==PttState.locked;
							final stLbl=ps.state==PttState.recording?'Đang truyền PCM16':(locked?'Đang khóa':(ps.state==PttState.checking?'Đang kiểm tra':'Sẵn sàng'));
							final stTone=ps.state==PttState.recording?'dng':(locked?'dng':(ps.state==PttState.checking?'wrn':'ok'));
							final vuBars=Row(children:List.generate(12,(i){
								final thr=(i+1)*(100/12);
								final on=ps.isRecording&&ps.vuLevel>=thr*0.7;
								final pk=i>9&&on;
								return Expanded(child:Container(
									margin:const EdgeInsets.symmetric(horizontal:1.5),
									height:on?(10+i*1.3):5,
									decoration:BoxDecoration(color:on?(pk?p.dng:p.pri):p.bd,borderRadius:BorderRadius.circular(3)),
								));
							}));
							final rightPtt=Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
								Container(height:28,padding:const EdgeInsets.symmetric(horizontal:6),alignment:Alignment.bottomCenter,decoration:BoxDecoration(color:p.srfIn,borderRadius:BorderRadius.circular(9),border:Border.all(color:p.bd)),child:vuBars),
								const SizedBox(height:8),
								Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
									Text('Thời lượng: 00:${ps.durSec.toStringAsFixed(1).padLeft(4,'0')}',style:monoStyle(size:11.5,color:p.mt)),
									SoftBtn(label:'Kiểm tra lại',icon:Icons.refresh,onTap:()=>ps.checkReady(requestPerm:true)),
								]),
								if(locked&&ps.errMsg.isNotEmpty)...[
									const SizedBox(height:8),
									Container(
										padding:const EdgeInsets.all(9),
										decoration:BoxDecoration(color:p.dng.withValues(alpha:0.13),borderRadius:BorderRadius.circular(9),border:Border.all(color:p.dng.withValues(alpha:0.38))),
										child:Text(ps.errMsg,style:TextStyle(fontSize:11.5,color:p.dng,fontWeight:FontWeight.w600)),
									),
								],
								const SizedBox(height:9),
								Row(children:[
									Expanded(child:TextField(controller:_ttsCtl,focusNode:_ttsFocus,onSubmitted:(_)=>_sendTts(),decoration:const InputDecoration(hintText:'Nhập lời nhắc phát ra loa (VD: Dừng lại có xe máy)'))),
									const SizedBox(width:8),
									GradBtn(label:'Phát TTS',onTap:_sendTts),
								]),
								const SizedBox(height:8),
								Wrap(spacing:6,runSpacing:6,children:[
									for(final txt in const ['Dừng lại chờ một chút','Phía trước có bậc thang','Nép sang phải'])
										ActionChip(label:Text(txt,style:TextStyle(fontSize:11,color:p.tx2)),backgroundColor:p.srf2,side:BorderSide(color:p.bd),onPressed:()=>_sendTts(txt)),
								]),
								const SizedBox(height:10),
								Container(
									padding:const EdgeInsets.symmetric(horizontal:10,vertical:6),
									decoration:BoxDecoration(color:p.srfIn,borderRadius:BorderRadius.circular(10),border:Border.all(color:p.bd)),
									child:Row(children:[
										Icon(c.speakerVolume==0?Icons.volume_off:(c.speakerVolume<50?Icons.volume_down:Icons.volume_up),size:19,color:p.pri),
										const SizedBox(width:6),
										Text('Âm lượng loa',style:TextStyle(fontSize:11.5,fontWeight:FontWeight.w600,color:p.tx2)),
										Expanded(child:Slider(
											value:c.speakerVolume.toDouble(),
											min:0,max:100,divisions:20,
											activeColor:p.pri,
											onChanged:(v)=>c.setSpeakerVolume(v.round(),sync:false),
											onChangeEnd:(v) async{
												try{
													await c.setSpeakerVolume(v.round(),sync:true);
													if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Đã chỉnh âm lượng loa Pi 4: ${v.round()}%'),duration:const Duration(seconds:1)));
												}catch(e){
													if(context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Lỗi chỉnh âm lượng: $e')));
												}
											},
										)),
										SizedBox(width:38,child:Text('${c.speakerVolume}%',textAlign:TextAlign.right,style:monoStyle(size:11.5,weight:FontWeight.w700,color:p.tx))),
									]),
								),
							]);
							return GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
								CardHead(title:'Đàm thoại & Loa thiết bị',actions:[TagPill(stLbl,tone:stTone)]),
								con.maxWidth>=620
									?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[SizedBox(width:185,child:PttBtn(ptt:ps)),const SizedBox(width:14),Expanded(child:rightPtt)])
									:Column(children:[PttBtn(ptt:ps,compact:true),const SizedBox(height:12),rightPtt]),
							]));
						});
						final usCard=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
							CardHead(title:'Cảm biến Siêu âm',actions:[TagPill(usTag,tone:usTone)]),
							Text(usD==null?'--':'${usD.toStringAsFixed(2)} m',style:monoStyle(size:28,weight:FontWeight.w800,color:p.tx)),
							Text('Chùm sóng 30° · Ngưỡng khẩn ${t.usThr.toStringAsFixed(1)}m',style:TextStyle(fontSize:12,color:p.mt)),
							const SizedBox(height:10),
							ClipRRect(borderRadius:BorderRadius.circular(999),child:LinearProgressIndicator(value:usPct,minHeight:11,backgroundColor:p.bd,valueColor:AlwaysStoppedAnimation<Color>(usCol))),
							const SizedBox(height:5),
							Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[for(final m in const ['0m','1m','2m','3m','4m']) Text(m,style:monoStyle(size:10.5,color:p.mt))]),
						]));
						final imuCard=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
							CardHead(title:'Tư thế & Cân bằng (IMU)',actions:[TagPill(t.fall?'PHÁT HIỆN NGÃ':(t.imuOk?'Ổn định':'Chưa gắn'),tone:t.fall?'dng':(t.imuOk?'ok':'def'))]),
							Row(children:[
								for(final e in [('Pitch (Gật)',t.pitch==null?'--':'${t.pitch!>=0?'+':''}${t.pitch!.toStringAsFixed(1)}°'),('Roll (Nghiêng)',t.roll==null?'--':'${t.roll!>=0?'+':''}${t.roll!.toStringAsFixed(1)}°'),('Yaw (Hướng)',t.yaw==null?'--':'${t.yaw!.toStringAsFixed(0)}°')])
									Expanded(child:Container(
										margin:const EdgeInsets.symmetric(horizontal:3),
										padding:const EdgeInsets.symmetric(vertical:10,horizontal:6),
										decoration:BoxDecoration(color:p.srfIn,borderRadius:BorderRadius.circular(10),border:Border.all(color:p.bd)),
										child:Column(children:[
											Text(e.$1,style:TextStyle(fontSize:10.2,color:p.mt),overflow:TextOverflow.ellipsis),
											const SizedBox(height:3),
											Text(e.$2,style:monoStyle(size:14.5,weight:FontWeight.w700,color:p.tx)),
										]),
									)),
							]),
						]));
						final obsCard=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
							CardHead(title:'Vật cản đang nhận diện',actions:[TagPill('${t.obstacles.length}')]),
							ObsList(items:t.obstacles),
						]));
						final radCard=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
							CardHead(title:'Radar cục bộ',actions:[SoftBtn(label:'Bản đồ lớn',onTap:()=>c.setTab('map'))]),
							RadarView(obstacles:t.obstacles),
							const SizedBox(height:8),
							Text(t.gpsOk?'GPS ${t.lat!.toStringAsFixed(6)}, ${t.lng!.toStringAsFixed(6)}':'GPS: --, --',style:monoStyle(size:11,color:p.mt)),
						]));
						final mainCol=Column(children:[camCard,const SizedBox(height:16),pttCard]);
						final sideCol=Column(children:[usCard,const SizedBox(height:16),imuCard,const SizedBox(height:16),obsCard,const SizedBox(height:16),radCard]);
						final kpis=[
							KpiTile(label:'Khoảng cách siêu âm',value:usD==null?'--':'${usD.toStringAsFixed(2)} m',icon:Icons.radar,accent:p.pri),
							KpiTile(label:'Nhiệt độ Pi 4 CPU',value:t.cpuTemp==null?'--':'${t.cpuTemp!.toStringAsFixed(1)}°C',icon:Icons.thermostat,accent:p.wrn),
							KpiTile(label:'Tốc độ / Vệ tinh',value:t.gpsOk?'${(t.speedMps??0).toStringAsFixed(2)} m/s · ${t.sats}':'-- · ${t.sats}',icon:Icons.location_on_outlined,accent:p.ind),
						];
						return SingleChildScrollView(
							padding:const EdgeInsets.fromLTRB(18,16,18,32),
							child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
								kpiCols==3
									?Row(children:[Expanded(child:kpis[0]),const SizedBox(width:12),Expanded(child:kpis[1]),const SizedBox(width:12),Expanded(child:kpis[2])])
									:Column(children:[kpis[0],const SizedBox(height:10),kpis[1],const SizedBox(height:10),kpis[2]]),
								const SizedBox(height:16),
								wide
									?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(flex:6,child:mainCol),const SizedBox(width:16),Expanded(flex:4,child:sideCol)])
									:Column(children:[mainCol,const SizedBox(height:16),sideCol]),
							]),
						);
					});
				},
			),
		);
	}
}
