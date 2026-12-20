import 'package:flutter/material.dart';
import '../../core/app_theme.dart';
import '../../core/hub_ctrl.dart';
import '../../core/shared_widgets.dart';
import '../alerts/alerts_page.dart';
import '../history/history_page.dart';
import '../live/live_page.dart';
import '../logs/logs_page.dart';
import '../settings/settings_page.dart';
class HubShell extends StatefulWidget{
	final HubCtrl ctrl;
	const HubShell({super.key,required this.ctrl});
	@override
	State<HubShell> createState()=>_HubShellState();
}
class _HubShellState extends State<HubShell>{
	final _scafKey=GlobalKey<ScaffoldState>();
	static const _meta={
		'live':('Bảng điều khiển','Giám sát thiết bị BlindNav theo thời gian thực'),
		'his':('Lịch sử','Hình ảnh phát hiện & lộ trình di chuyển'),
		'alr':('Cảnh báo','Cảnh báo vật cản khẩn cấp kèm ảnh chụp'),
		'log':('Nhật ký hệ thống','Theo dõi hoạt động thiết bị và xuất file log'),
		'cfg':('Cài đặt','Quản lý thiết bị, âm thanh và liên hệ khẩn cấp'),
	};
	Widget _navItem(BnvPal p,String key,String label,IconData icon,{String? badge,bool closeDrawer=false}){
		final act=widget.ctrl.tab==key;
		return Padding(
			padding:const EdgeInsets.only(bottom:4),
			child:Material(
				color:Colors.transparent,
				child:InkWell(
					borderRadius:BorderRadius.circular(12),
					onTap:(){
						widget.ctrl.setTab(key);
						if(closeDrawer) Navigator.pop(context);
					},
					child:Container(
						padding:const EdgeInsets.symmetric(horizontal:12,vertical:11),
						decoration:BoxDecoration(
							color:act?p.priDim:Colors.transparent,
							borderRadius:BorderRadius.circular(12),
							border:Border.all(color:act?p.priBd:Colors.transparent),
						),
						child:Row(children:[
							Icon(icon,size:19,color:act?p.pri:p.mt),
							const SizedBox(width:11),
							Expanded(child:Text(label,style:TextStyle(fontSize:13.4,fontWeight:act?FontWeight.w700:FontWeight.w600,color:act?p.priTx:p.tx),overflow:TextOverflow.ellipsis)),
							if(badge!=null) Container(
								padding:const EdgeInsets.symmetric(horizontal:7,vertical:2),
								decoration:BoxDecoration(color:p.dng,borderRadius:BorderRadius.circular(999)),
								child:Text(badge,style:const TextStyle(fontSize:10,fontWeight:FontWeight.w800,color:Colors.white)),
							),
						]),
					),
				),
			),
		);
	}
	Widget _sec(BnvPal p,String txt)=>Padding(
		padding:const EdgeInsets.fromLTRB(6,10,6,6),
		child:Text(txt,style:TextStyle(fontSize:11,fontWeight:FontWeight.w700,letterSpacing:0.8,color:p.mt)),
	);
	Widget _sidebar(BnvPal p,{bool closeDrawer=false}){
		final c=widget.ctrl;
		final u=c.user;
		return Container(
			width:268,
			color:p.sbBg,
			padding:const EdgeInsets.fromLTRB(14,16,14,16),
			child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
				Row(children:[
					Container(
						width:34,height:34,
						decoration:BoxDecoration(gradient:p.logoGrad,borderRadius:BorderRadius.circular(10)),
						child:const Icon(Icons.visibility_rounded,color:Colors.white,size:19),
					),
					const SizedBox(width:10),
					Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
						Text('BlindNav',style:TextStyle(fontSize:15.5,fontWeight:FontWeight.w800,color:p.txStrong)),
						Text('IoT Dashboard',style:TextStyle(fontSize:11.8,color:p.mt)),
					])),
					if(closeDrawer) IconButton(onPressed:()=>Navigator.pop(context),icon:Icon(Icons.close,color:p.mt,size:20)),
				]),
				const SizedBox(height:14),
				_sec(p,'TÀI KHOẢN'),
				Container(
					padding:const EdgeInsets.all(12),
					decoration:BoxDecoration(color:p.srfHover,borderRadius:BorderRadius.circular(14),border:Border.all(color:p.bd)),
					child:Row(children:[
						Container(
							width:40,height:40,
							decoration:BoxDecoration(color:p.priDim,borderRadius:BorderRadius.circular(12),border:Border.all(color:p.priBd)),
							child:Icon(Icons.person_rounded,color:p.pri,size:22),
						),
						const SizedBox(width:10),
						Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
							Text(u?.name.isNotEmpty==true?u!.name:'Người dùng',style:TextStyle(fontSize:13.2,fontWeight:FontWeight.w700,color:p.txStrong),overflow:TextOverflow.ellipsis),
							Text(u?.email??'',style:TextStyle(fontSize:11.2,color:p.dim),overflow:TextOverflow.ellipsis),
							if(u?.phone.isNotEmpty==true) Text(u!.phone,style:TextStyle(fontSize:11,color:p.dim),overflow:TextOverflow.ellipsis),
						])),
					]),
				),
				const SizedBox(height:10),
				_sec(p,'MENU CHÍNH'),
				Expanded(child:ListView(padding:EdgeInsets.zero,children:[
					_navItem(p,'live','Bảng điều khiển',Icons.grid_view_rounded,closeDrawer:closeDrawer),
					_navItem(p,'his','Lịch sử',Icons.history_rounded,closeDrawer:closeDrawer),
					_navItem(p,'alr','Cảnh báo',Icons.notifications_none_rounded,badge:c.unreadAlerts>0?'${c.unreadAlerts}':null,closeDrawer:closeDrawer),
					_navItem(p,'log','Nhật ký',Icons.terminal_rounded,closeDrawer:closeDrawer),
					_navItem(p,'cfg','Cài đặt',Icons.settings_outlined,closeDrawer:closeDrawer),
					const SizedBox(height:8),
					Material(
						color:Colors.transparent,
						child:InkWell(
							borderRadius:BorderRadius.circular(12),
							onTap:(){
								if(closeDrawer) Navigator.pop(context);
								c.logout();
							},
							child:Container(
								padding:const EdgeInsets.symmetric(horizontal:12,vertical:11),
								decoration:BoxDecoration(color:p.dngDim,borderRadius:BorderRadius.circular(12),border:Border.all(color:p.dngBd)),
								child:Row(children:[
									Icon(Icons.logout_rounded,size:19,color:p.dngTx),
									const SizedBox(width:11),
									Text('Đăng xuất',style:TextStyle(fontSize:13.4,fontWeight:FontWeight.w700,color:p.dngTx)),
								]),
							),
						),
					),
				])),
			]),
		);
	}
	Widget _body(){
		final c=widget.ctrl;
		switch(c.tab){
			case 'his': return HistoryPage(ctrl:c);
			case 'alr': return AlertsPage(ctrl:c);
			case 'log': return LogsPage(ctrl:c);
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
			final isWide=MediaQuery.sizeOf(ctx).width>=860;
			final m=_meta[c.tab]??_meta['live']!;
			final showBar=(t.emergency||t.geofenceBreach);
			final topBar=Container(
				padding:EdgeInsets.fromLTRB(isWide?22:14,14,isWide?22:14,10),
				child:Row(crossAxisAlignment:CrossAxisAlignment.center,children:[
					if(!isWide)...[
						IconSqBtn(icon:Icons.menu_rounded,tooltip:'Mở menu',onTap:()=>_scafKey.currentState?.openDrawer()),
						const SizedBox(width:12),
					],
					Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
						Text(m.$1,style:TextStyle(fontSize:isWide?22:19,fontWeight:FontWeight.w800,color:p.txStrong)),
						const SizedBox(height:2),
						Text(m.$2,style:TextStyle(fontSize:12.5,color:p.mt),overflow:TextOverflow.ellipsis),
					])),
					const SizedBox(width:8),
					IconSqBtn(
						icon:p.isDark?Icons.light_mode_rounded:Icons.dark_mode_rounded,
						tooltip:p.isDark?'Chế độ sáng':'Chế độ tối',
						color:p.isDark?const Color(0xFFFBBF24):p.tx,
						onTap:c.toggleTheme,
					),
					if(c.tab=='live')...[
						const SizedBox(width:8),
						IconSqBtn(icon:Icons.notifications_rounded,tooltip:'Cảnh báo',color:p.wrn,onTap:()=>c.setTab('alr')),
					],
				]),
			);
			final alrBar=showBar
				?Container(
					margin:EdgeInsets.symmetric(horizontal:isWide?22:14),
					padding:const EdgeInsets.symmetric(horizontal:14,vertical:10),
					decoration:BoxDecoration(color:t.emergency?p.dng:p.wrn,borderRadius:BorderRadius.circular(12)),
					child:Row(children:[
						const Icon(Icons.warning_amber_rounded,color:Colors.white,size:19),
						const SizedBox(width:8),
						Expanded(child:Text(
							t.emergency?'Vật cản quá gần (${t.usDist?.toStringAsFixed(2)??'--'} m)'
								:'Thiết bị rời khỏi vùng an toàn (${t.homeDist?.toStringAsFixed(0)??'--'} m)',
							style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w700,fontSize:12.5),
						)),
						TextButton(
							style:TextButton.styleFrom(backgroundColor:Colors.white,foregroundColor:const Color(0xFF991B1B),padding:const EdgeInsets.symmetric(horizontal:12,vertical:6)),
							onPressed:()=>c.setTab('live'),
							child:const Text('Xem ngay',style:TextStyle(fontWeight:FontWeight.w700,fontSize:12)),
						),
					]),
				)
				:const SizedBox.shrink();
			final wsBadge=Container(
				padding:const EdgeInsets.symmetric(horizontal:12,vertical:7),
				decoration:BoxDecoration(
					color:const Color(0xB80A0A14),
					borderRadius:BorderRadius.circular(999),
					border:Border.all(color:Colors.white.withValues(alpha:0.12)),
					boxShadow:const [BoxShadow(color:Color(0x55000000),blurRadius:12,offset:Offset(0,4))],
				),
				child:Row(mainAxisSize:MainAxisSize.min,children:[
					Container(width:8,height:8,decoration:BoxDecoration(color:c.wsConnected?const Color(0xFF3FB950):const Color(0xFFF85149),shape:BoxShape.circle)),
					const SizedBox(width:7),
					Text(c.wsConnected?'Connected':'Offline',style:const TextStyle(color:Colors.white,fontSize:11.5,fontWeight:FontWeight.w700)),
				]),
			);
			return Scaffold(
				key:_scafKey,
				backgroundColor:p.shell,
				drawer:isWide?null:Drawer(width:280,backgroundColor:p.sbBg,child:SafeArea(child:_sidebar(p,closeDrawer:true))),
				body:SafeArea(child:Stack(children:[
					Row(children:[
						if(isWide)...[_sidebar(p),Container(width:1,color:p.bdSubtle)],
						Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
							topBar,
							alrBar,
							Expanded(child:_body()),
						])),
					]),
					if(isWide) Positioned(right:18,bottom:16,child:wsBadge),
				])),
			);
		});
	}
}
