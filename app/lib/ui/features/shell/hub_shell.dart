import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../core/hub_ctrl.dart';
import '../../core/shared_widgets.dart';
import '../alerts/alerts_page.dart';
import '../devices/devices_page.dart';
import '../history/history_page.dart';
import '../live/live_page.dart';
import '../logs/logs_page.dart';
import '../map/map_page.dart';
import '../ota/ota_page.dart';
import '../settings/settings_page.dart';
class HubShell extends StatefulWidget{
	final HubCtrl ctrl;
	const HubShell({super.key,required this.ctrl});
	@override
	State<HubShell> createState()=>_HubShellState();
}
class _HubShellState extends State<HubShell>{
	final _scafKey=GlobalKey<ScaffoldState>();
	static const _titles={
		'live':'Tổng quan & Camera',
		'map':'Bản đồ GPS Thời gian thực',
		'alr':'Cảnh báo khẩn cấp',
		'dev':'Thiết bị Raspberry Pi 4',
		'his':'Lịch sử hoạt động',
		'log':'Nhật ký hệ thống (Log)',
		'ota':'Cập nhật phần mềm (OTA → Pi 4)',
		'cfg':'Cài đặt hệ thống',
	};
	Widget _navBtn(BnvPal p,String key,String lbl,IconData ico,{String? badge,String bdgTone='dng',bool closeDrawer=false}){
		final act=widget.ctrl.tab==key;
		return Padding(
			padding:const EdgeInsets.only(bottom:3),
			child:Material(
				color:Colors.transparent,
				child:InkWell(
					borderRadius:BorderRadius.circular(10),
					onTap:(){
						widget.ctrl.setTab(key);
						if(closeDrawer) Navigator.pop(context);
					},
					child:Ink(
						padding:const EdgeInsets.symmetric(horizontal:11,vertical:9),
						decoration:BoxDecoration(gradient:act?p.priGrad:null,borderRadius:BorderRadius.circular(10),border:Border.all(color:act?Colors.lightBlueAccent.withValues(alpha:0.35):Colors.transparent)),
						child:Row(children:[
							Icon(ico,size:17,color:act?Colors.white:p.tx2),
							const SizedBox(width:10),
							Expanded(child:Text(lbl,style:TextStyle(fontSize:12.6,fontWeight:FontWeight.w600,color:act?Colors.white:p.tx2),overflow:TextOverflow.ellipsis)),
							if(badge!=null) Container(
								padding:const EdgeInsets.symmetric(horizontal:7,vertical:1.5),
								decoration:BoxDecoration(color:act?Colors.white24:(bdgTone=='dng'?p.dng:p.wrn),borderRadius:BorderRadius.circular(99)),
								child:Text(badge,style:monoStyle(size:9.8,weight:FontWeight.w700,color:act||bdgTone=='dng'?Colors.white:Colors.black)),
							),
						]),
					),
				),
			),
		);
	}
	Widget _sidebar(BnvPal p,{bool closeDrawer=false}){
		final c=widget.ctrl;
		final u=c.user;
		final isNew=c.ota.current!=c.ota.latest;
		return Container(
			width:262,
			color:p.sbBg,
			padding:const EdgeInsets.fromLTRB(12,15,12,14),
			child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
				Row(children:[
					Container(width:38,height:38,decoration:BoxDecoration(gradient:p.priGrad,borderRadius:BorderRadius.circular(11)),child:const Icon(Icons.visibility_rounded,color:Colors.white,size:20)),
					const SizedBox(width:10),
					Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
						Row(children:[Text('BlindNav',style:TextStyle(fontSize:15,fontWeight:FontWeight.w800,color:p.tx)),const SizedBox(width:6),const TagPill('v5.0',tone:'inf')]),
						Text('Pi 4 Commercial Hub',style:TextStyle(fontSize:11,color:p.mt)),
					])),
				]),
				const SizedBox(height:14),
				Expanded(child:ListView(children:[
					_secLbl(p,'GIÁM SÁT TRỰC TIẾP'),
					_navBtn(p,'live','Tổng quan & Camera',Icons.grid_view_rounded,closeDrawer:closeDrawer),
					_navBtn(p,'map','Bản đồ GPS',Icons.location_on_outlined,closeDrawer:closeDrawer),
					_navBtn(p,'alr','Cảnh báo khẩn cấp',Icons.warning_amber_rounded,badge:c.unreadAlerts>0?'${c.unreadAlerts}':null,closeDrawer:closeDrawer),
					_secLbl(p,'KẾT NỐI & TÀI KHOẢN'),
					_navBtn(p,'dev','Thiết bị Pi 4',Icons.memory_rounded,closeDrawer:closeDrawer),
					_secLbl(p,'DỮ LIỆU & LỊCH SỬ'),
					_navBtn(p,'his','Lịch sử hoạt động',Icons.history_rounded,closeDrawer:closeDrawer),
					_navBtn(p,'log','Nhật ký hệ thống (Log)',Icons.terminal_rounded,closeDrawer:closeDrawer),
					_secLbl(p,'QUẢN TRỊ THIẾT BỊ'),
					_navBtn(p,'ota','Cập nhật OTA',Icons.system_update_alt_rounded,badge:isNew?'MỚI':null,bdgTone:'wrn',closeDrawer:closeDrawer),
					_navBtn(p,'cfg','Cài đặt',Icons.settings_outlined,closeDrawer:closeDrawer),
				])),
				Container(
					padding:const EdgeInsets.all(11),
					decoration:BoxDecoration(color:p.srf2,borderRadius:BorderRadius.circular(12),border:Border.all(color:p.bd)),
					child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
						Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
							Expanded(child:Text(u?.email??'owner@blindnav.vn',style:TextStyle(fontSize:11.5,fontWeight:FontWeight.w700,color:p.tx),overflow:TextOverflow.ellipsis)),
							TagPill(u?.role=='owner'?'OWNER':'NGƯỜI THÂN',tone:'inf'),
						]),
						const SizedBox(height:5),
						Text('Thiết bị: ${u?.boundDeviceId??c.tel.deviceName}',style:monoStyle(size:10.8,color:p.mt)),
						Text('Firmware: ${c.ota.current}',style:monoStyle(size:10.8,color:p.mt)),
						const SizedBox(height:8),
						SoftBtn(label:'Đăng xuất',tone:'dng',onTap:c.logout),
					]),
				),
			]),
		);
	}
	Widget _secLbl(BnvPal p,String txt)=>Padding(padding:const EdgeInsets.fromLTRB(10,10,10,4),child:Text(txt,style:TextStyle(fontSize:9.8,fontWeight:FontWeight.w700,letterSpacing:0.9,color:p.mt)));
	Widget _pageBody(){
		final c=widget.ctrl;
		switch(c.tab){
			case 'map': return MapPage(ctrl:c);
			case 'alr': return AlertsPage(ctrl:c);
			case 'dev': return DevicesPage(ctrl:c);
			case 'his': return HistoryPage(ctrl:c);
			case 'log': return LogsPage(ctrl:c);
			case 'ota': return OtaPage(ctrl:c);
			case 'cfg': return SettingsPage(ctrl:c);
			default: return LivePage(ctrl:c);
		}
	}
	@override
	Widget build(BuildContext context){
		return ListenableBuilder(listenable:widget.ctrl,builder:(ctx,_){
			final p=BnvPal.of(ctx);
			final c=widget.ctrl;
			final t=c.tel;
			final isWide=MediaQuery.sizeOf(ctx).width>=900;
			final stText=t.fall?'TÉ NGÃ':(t.emergency?'KHẨN CẤP':(t.geofenceBreach?'NGOÀI VÙNG':(t.mode=='edge_live'?(t.connected?'Đang kết nối Pi 4':'Mất kết nối Pi 4'):'Đang mô phỏng')));
			final stTone=t.fall||t.emergency?'dng':(t.geofenceBreach||(t.mode=='edge_live'&&!t.connected)?'wrn':'ok');
			final hdr=Container(
				padding:const EdgeInsets.symmetric(horizontal:16,vertical:10),
				decoration:BoxDecoration(color:p.tbBg,border:Border(bottom:BorderSide(color:p.bd))),
				child:Wrap(alignment:WrapAlignment.spaceBetween,crossAxisAlignment:WrapCrossAlignment.center,spacing:10,runSpacing:8,children:[
					Row(mainAxisSize:MainAxisSize.min,children:[
						if(!isWide) IconButton(onPressed:()=>_scafKey.currentState?.openDrawer(),icon:Icon(Icons.menu,color:p.tx)),
						Text(_titles[c.tab]??'BlindNav Care',style:TextStyle(fontSize:16,fontWeight:FontWeight.w800,color:p.tx)),
					]),
					Wrap(spacing:7,runSpacing:6,crossAxisAlignment:WrapCrossAlignment.center,children:[
						TagPill(stText,tone:stTone,dot:true),
						_metChip(p,'US',t.usDist==null?'--':'${t.usDist!.toStringAsFixed(2)}m'),
						_metChip(p,'CPU',t.cpuTemp==null?'--':'${t.cpuTemp!.toStringAsFixed(1)}°C'),
						SoftBtn(label:p.isDark?'Chế độ Sáng':'Chế độ Tối',icon:p.isDark?Icons.light_mode_outlined:Icons.dark_mode_outlined,onTap:c.toggleTheme),
					]),
				]),
			);
			final alrBar=(t.emergency||t.fall||t.geofenceBreach)
				?Container(
					padding:const EdgeInsets.symmetric(horizontal:18,vertical:9),
					color:t.geofenceBreach&&!t.emergency&&!t.fall?p.wrn:p.dng,
					child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
						Expanded(child:Text(
							t.fall?'CẢNH BÁO SOS: Phát hiện người dùng có dấu hiệu té ngã (IMU)!'
								:(t.emergency?'CẢNH BÁO KHẨN CẤP: Vật cản ở ${t.usDist?.toStringAsFixed(2)??'--'} m'
								:'CẢNH BÁO GPS: Ra khỏi vùng an toàn (${t.homeDist?.toStringAsFixed(0)??'--'} m)'),
							style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800,fontSize:12.5),
						)),
						TextButton(
							style:TextButton.styleFrom(backgroundColor:Colors.white,foregroundColor:const Color(0xFFB91C1C),padding:const EdgeInsets.symmetric(horizontal:12,vertical:6)),
							onPressed:()=>c.setTab('live'),
							child:const Text('Mở đàm thoại',style:TextStyle(fontWeight:FontWeight.w700,fontSize:12)),
						),
					]),
				)
				:const SizedBox.shrink();
			return Scaffold(
				key:_scafKey,
				drawer:isWide?null:Drawer(width:262,backgroundColor:p.sbBg,child:SafeArea(child:_sidebar(p,closeDrawer:true))),
				body:SafeArea(child:Row(children:[
					if(isWide) ...[_sidebar(p),VerticalDivider(width:1,color:p.bd)],
					Expanded(child:Container(
						decoration:BoxDecoration(gradient:RadialGradient(center:const Alignment(0.75,-0.9),radius:1.4,colors:[p.ind.withValues(alpha:p.isDark?0.08:0.05),p.bg])),
						child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[hdr,alrBar,Expanded(child:_pageBody())]),
					)),
				])),
			);
		});
	}
	Widget _metChip(BnvPal p,String k,String v)=>Container(
		padding:const EdgeInsets.symmetric(horizontal:9,vertical:4.5),
		decoration:BoxDecoration(color:p.srf,borderRadius:BorderRadius.circular(8),border:Border.all(color:p.bd)),
		child:RichText(text:TextSpan(children:[
			TextSpan(text:'$k ',style:monoStyle(size:11,weight:FontWeight.w500,color:p.mt)),
			TextSpan(text:v,style:monoStyle(size:11,weight:FontWeight.w700,color:p.tx)),
		])),
	);
}
