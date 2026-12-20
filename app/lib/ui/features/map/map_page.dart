import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../data/services/ptt_svc.dart';
import '../../core/app_theme.dart';
import '../../core/hub_ctrl.dart';
import '../../core/shared_widgets.dart';
class MapPage extends StatefulWidget{
	final HubCtrl ctrl;
	const MapPage({super.key,required this.ctrl});
	@override
	State<MapPage> createState()=>_MapPageState();
}
class _MapPageState extends State<MapPage>{
	final _mapCtl=MapController();
	bool _lockCenter=true;
	bool _darkTile=true;
	LatLng? _lastPos;
	Future<void> _setHome() async{
		final t=widget.ctrl.tel;
		if(!t.gpsOk) return;
		try{
			await widget.ctrl.api.putJson('/api/config',{'gps':{'home_lat':t.lat,'home_lng':t.lng}});
			if(mounted) ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content:Text('Đã đặt vị trí hiện tại làm Tâm An toàn')));
		}catch(e){
			if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Lỗi: $e')));
		}
	}
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		final c=widget.ctrl;
		return ListenableBuilder(listenable:c,builder:(ctx,_){
			final t=c.tel;
			final pos=LatLng(t.lat??t.homeLat,t.lng??t.homeLng);
			final home=LatLng(t.homeLat,t.homeLng);
			if(_lockCenter&&t.gpsOk&&(_lastPos==null||_lastPos!.latitude!=pos.latitude||_lastPos!.longitude!=pos.longitude)){
				_lastPos=pos;
				WidgetsBinding.instance.addPostFrameCallback((_){
					try{
						_mapCtl.move(pos,_mapCtl.camera.zoom);
					}catch(_){}
				});
			}
			final trailPts=t.trail.map((x)=>LatLng(x[0],x[1])).toList();
			final tileUrl=_darkTile
				?'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png'
				:'https://{s}.basemaps.cartocdn.com/light_all/{z}/{x}/{y}{r}.png';
			final mapCard=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
				CardHead(title:'Bản đồ thời gian thực',actions:[
					_lockCenter?GradBtn(label:'Khóa tâm: BẬT',compact:true,onTap:()=>setState(()=>_lockCenter=false)):SoftBtn(label:'Khóa tâm: TẮT',onTap:()=>setState(()=>_lockCenter=true)),
					SoftBtn(label:_darkTile?'Nền bản đồ: Tối':'Nền bản đồ: Sáng',onTap:()=>setState(()=>_darkTile=!_darkTile)),
					SoftBtn(label:'Đặt làm Tâm An toàn',onTap:t.gpsOk?_setHome:null),
				]),
				SizedBox(
					height:MediaQuery.sizeOf(context).width<600?380:490,
					child:ClipRRect(
						borderRadius:BorderRadius.circular(12),
						child:Stack(children:[
							FlutterMap(
								mapController:_mapCtl,
								options:MapOptions(initialCenter:pos,initialZoom:17.2),
								children:[
									TileLayer(urlTemplate:tileUrl,subdomains:const ['a','b','c','d'],userAgentPackageName:'vn.blindnav.care'),
									CircleLayer(circles:[
										CircleMarker(
											point:home,
											radius:t.geofenceRad,
											useRadiusInMeter:true,
											color:(t.geofenceBreach?p.dng:p.ok).withValues(alpha:0.12),
											borderColor:t.geofenceBreach?p.dng:p.ok,
											borderStrokeWidth:2,
										),
									]),
									if(trailPts.length>=2) PolylineLayer(polylines:[Polyline(points:trailPts,color:p.pri,strokeWidth:3.2)]),
									MarkerLayer(markers:[
										Marker(point:home,width:18,height:18,child:Container(decoration:BoxDecoration(color:p.ok,shape:BoxShape.circle,border:Border.all(color:Colors.white,width:2)))),
										if(t.gpsOk) Marker(point:pos,width:22,height:22,child:Container(decoration:BoxDecoration(color:const Color(0xFF0891B2),shape:BoxShape.circle,border:Border.all(color:Colors.white,width:3)))),
										for(final o in t.obstacles)
											if(o.lat!=null&&o.lng!=null)
												Marker(point:LatLng(o.lat!,o.lng!),width:14,height:14,child:Container(decoration:BoxDecoration(color:o.isEmergency?p.dng:p.wrn,shape:BoxShape.circle,border:Border.all(color:Colors.white,width:1.5)))),
									]),
								],
							),
							Positioned(left:14,bottom:14,child:Container(
								padding:const EdgeInsets.symmetric(horizontal:13,vertical:7),
								decoration:BoxDecoration(color:const Color(0xD8040711),borderRadius:BorderRadius.circular(999),border:Border.all(color:Colors.white24)),
								child:Text(t.geofenceBreach?'NGOÀI VÙNG AN TOÀN':'Trong vùng an toàn',style:TextStyle(color:t.geofenceBreach?const Color(0xFFFCA5A5):Colors.white,fontSize:12,fontWeight:FontWeight.w700)),
							)),
						]),
					),
				),
			]));
			final kpiRows=[
				('Vĩ độ',t.gpsOk?t.lat!.toStringAsFixed(6):'--'),
				('Kinh độ',t.gpsOk?t.lng!.toStringAsFixed(6):'--'),
				('Hướng nhìn',t.heading==null?'--':'${t.heading!.toStringAsFixed(0)}°'),
				('Tốc độ',t.speedMps==null?'--':'${(t.speedMps!*3.6).toStringAsFixed(1)} km/h'),
				('Cách tâm',t.homeDist==null?'--':'${t.homeDist!.toStringAsFixed(0)} m'),
				('Vệ tinh / HDOP',t.gpsOk?'${t.sats} / ${t.hdop?.toStringAsFixed(1)??'--'}':'--'),
			];
			final sideCol=Column(children:[
				GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
					CardHead(title:'Tọa độ GPS',actions:[TagPill(t.gpsOk?'GPS OK':'Mất GPS',tone:t.gpsOk?'ok':'wrn')]),
					GridView.builder(
						shrinkWrap:true,
						physics:const NeverScrollableScrollPhysics(),
						gridDelegate:const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:2,crossAxisSpacing:8,mainAxisSpacing:8,childAspectRatio:2.2),
						itemCount:kpiRows.length,
						itemBuilder:(_,i)=>Container(
							padding:const EdgeInsets.symmetric(horizontal:11,vertical:8),
							decoration:BoxDecoration(color:p.srfIn,borderRadius:BorderRadius.circular(10),border:Border.all(color:p.bd)),
							child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.center,children:[
								Text(kpiRows[i].$1,style:TextStyle(fontSize:10.5,color:p.mt)),
								Text(kpiRows[i].$2,style:monoStyle(size:12.5,weight:FontWeight.w700,color:p.tx),overflow:TextOverflow.ellipsis),
							]),
						),
					),
				])),
				const SizedBox(height:16),
				ListenableBuilder(listenable:c.ptt,builder:(_,_)=>GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
					CardHead(title:'Đàm thoại nhanh',actions:[TagPill(c.ptt.isReady?'Sẵn sàng':'Đang khóa',tone:c.ptt.isReady?'ok':'dng')]),
					PttBtn(ptt:c.ptt,compact:true),
					if(c.ptt.state==PttState.locked&&c.ptt.errMsg.isNotEmpty)...[
						const SizedBox(height:8),
						Text(c.ptt.errMsg,style:TextStyle(fontSize:11,color:p.dng)),
						const SizedBox(height:6),
						SoftBtn(label:'Kiểm tra lại quyền / kết nối',onTap:()=>c.ptt.checkReady(requestPerm:true)),
					],
				]))),
				const SizedBox(height:16),
				GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
					CardHead(title:'Vật cản quanh người dùng',actions:[TagPill('${t.obstacles.length}')]),
					ObsList(items:t.obstacles),
				])),
			]);
			return LayoutBuilder(builder:(ctx,con)=>SingleChildScrollView(
				padding:const EdgeInsets.fromLTRB(18,16,18,32),
				child:con.maxWidth>=920
					?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(flex:6,child:mapCard),const SizedBox(width:16),Expanded(flex:4,child:sideCol)])
					:Column(children:[mapCard,const SizedBox(height:16),sideCol]),
			));
		});
	}
}
