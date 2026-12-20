import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../data/models/app_models.dart';
import '../../data/services/ptt_svc.dart';
import 'app_theme.dart';
class GlassCard extends StatelessWidget{
	final Widget child;
	final EdgeInsetsGeometry padding;
	final double radius;
	const GlassCard({super.key,required this.child,this.padding=const EdgeInsets.all(16),this.radius=18});
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		return Container(
			padding:padding,
			decoration:BoxDecoration(
				color:p.srf,
				borderRadius:BorderRadius.circular(radius),
				border:Border.all(color:p.bd),
				boxShadow:p.cardShadow,
			),
			child:child,
		);
	}
}
class TagPill extends StatelessWidget{
	final String label;
	final String tone;
	final bool dot;
	const TagPill(this.label,{super.key,this.tone='def',this.dot=false});
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		Color fg=p.mt;
		Color bg=p.pillBg;
		Color bd=p.bd;
		if(tone=='ok'){
			fg=p.priTx;
			bg=p.priDim;
			bd=p.priBd;
		}else if(tone=='wrn'){
			fg=p.wrn;
			bg=p.wrn.withValues(alpha:0.12);
			bd=p.wrn.withValues(alpha:0.35);
		}else if(tone=='dng'){
			fg=p.dngTx;
			bg=p.dngDim;
			bd=p.dngBd;
		}else if(tone=='inf'){
			fg=p.info;
			bg=p.infoDim;
			bd=const Color(0x4D3B82F6);
		}
		final dotCol=tone=='ok'?p.ok:(tone=='wrn'?p.wrn:(tone=='dng'?p.dng:(tone=='inf'?const Color(0xFF2563EB):p.dim)));
		return Container(
			padding:const EdgeInsets.symmetric(horizontal:10,vertical:4.5),
			decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(999),border:Border.all(color:bd)),
			child:Row(
				mainAxisSize:MainAxisSize.min,
				children:[
					if(dot)...[Container(width:7,height:7,decoration:BoxDecoration(color:dotCol,shape:BoxShape.circle)),const SizedBox(width:6)],
					Text(label,style:TextStyle(fontSize:11.2,fontWeight:FontWeight.w700,color:fg)),
				],
			),
		);
	}
}
class CardHead extends StatelessWidget{
	final String title;
	final IconData? icon;
	final Color? iconColor;
	final List<Widget> actions;
	const CardHead({super.key,required this.title,this.icon,this.iconColor,this.actions=const []});
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		return Padding(
			padding:const EdgeInsets.only(bottom:12),
			child:Wrap(
				alignment:WrapAlignment.spaceBetween,
				crossAxisAlignment:WrapCrossAlignment.center,
				spacing:8,
				runSpacing:8,
				children:[
					Row(mainAxisSize:MainAxisSize.min,children:[
						if(icon!=null)...[Icon(icon,size:17,color:iconColor??p.pri),const SizedBox(width:7)],
						Flexible(child:Text(title,style:TextStyle(fontSize:15,fontWeight:FontWeight.w800,color:p.txStrong))),
					]),
					if(actions.isNotEmpty) Wrap(spacing:6,runSpacing:6,crossAxisAlignment:WrapCrossAlignment.center,children:actions),
				],
			),
		);
	}
}
class GradBtn extends StatelessWidget{
	final String label;
	final VoidCallback? onTap;
	final IconData? icon;
	final bool compact;
	const GradBtn({super.key,required this.label,this.onTap,this.icon,this.compact=false});
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		return Opacity(
			opacity:onTap==null?0.5:1,
			child:Material(
				color:Colors.transparent,
				child:InkWell(
					borderRadius:BorderRadius.circular(compact?10:12),
					onTap:onTap,
					child:Ink(
						padding:EdgeInsets.symmetric(horizontal:compact?13:16,vertical:compact?8:12),
						decoration:BoxDecoration(color:p.pri,borderRadius:BorderRadius.circular(compact?10:12)),
						child:Row(
							mainAxisSize:MainAxisSize.min,
							mainAxisAlignment:MainAxisAlignment.center,
							children:[
								if(icon!=null)...[Icon(icon,size:compact?15:17,color:p.priBtnFg),const SizedBox(width:6)],
								Text(label,style:TextStyle(color:p.priBtnFg,fontSize:compact?12.2:13.5,fontWeight:FontWeight.w700)),
							],
						),
					),
				),
			),
		);
	}
}
class SoftBtn extends StatelessWidget{
	final String label;
	final VoidCallback? onTap;
	final String tone;
	final IconData? icon;
	final bool compact;
	const SoftBtn({super.key,required this.label,this.onTap,this.tone='def',this.icon,this.compact=true});
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		Color fg=p.tx;
		Color bg=p.srfIn;
		Color bd=p.bd;
		if(tone=='ok'){
			fg=p.priTx;
			bg=p.priDim;
			bd=p.priBd;
		}else if(tone=='wrn'){
			fg=p.wrn;
			bg=p.wrn.withValues(alpha:0.12);
			bd=p.wrn.withValues(alpha:0.35);
		}else if(tone=='dng'){
			fg=p.dngTx;
			bg=p.dngDim;
			bd=p.dngBd;
		}else if(tone=='inf'){
			fg=p.info;
			bg=p.infoDim;
			bd=const Color(0x4D3B82F6);
		}
		return Opacity(
			opacity:onTap==null?0.5:1,
			child:Material(
				color:Colors.transparent,
				child:InkWell(
					borderRadius:BorderRadius.circular(compact?999:12),
					onTap:onTap,
					child:Container(
						padding:EdgeInsets.symmetric(horizontal:compact?12:14,vertical:compact?7:10),
						decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(compact?999:12),border:Border.all(color:bd)),
						child:Row(
							mainAxisSize:MainAxisSize.min,
							mainAxisAlignment:MainAxisAlignment.center,
							children:[
								if(icon!=null)...[Icon(icon,size:compact?14:16,color:fg),const SizedBox(width:5)],
								Text(label,style:TextStyle(color:fg,fontSize:compact?12:13,fontWeight:FontWeight.w700)),
							],
						),
					),
				),
			),
		);
	}
}
class IconSqBtn extends StatelessWidget{
	final IconData icon;
	final VoidCallback? onTap;
	final String tooltip;
	final Color? color;
	const IconSqBtn({super.key,required this.icon,this.onTap,this.tooltip='',this.color});
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		return Tooltip(
			message:tooltip,
			child:Material(
				color:p.srf,
				borderRadius:BorderRadius.circular(12),
				child:InkWell(
					borderRadius:BorderRadius.circular(12),
					onTap:onTap,
					child:Container(
						width:40,height:40,
						decoration:BoxDecoration(borderRadius:BorderRadius.circular(12),border:Border.all(color:p.bd),boxShadow:p.cardShadow),
						child:Icon(icon,size:19,color:color??p.tx),
					),
				),
			),
		);
	}
}
class KpiTile extends StatelessWidget{
	final String label;
	final String value;
	final String sub;
	final Color? valueColor;
	const KpiTile({super.key,required this.label,required this.value,this.sub='',this.valueColor});
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		return GlassCard(
			radius:16,
			padding:const EdgeInsets.symmetric(horizontal:15,vertical:14),
			child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
				Text(label.toUpperCase(),style:TextStyle(fontSize:11.5,color:p.mt,fontWeight:FontWeight.w600,letterSpacing:0.6)),
				const SizedBox(height:6),
				Text(value,style:TextStyle(fontSize:23,fontWeight:FontWeight.w900,color:valueColor??p.txStrong),maxLines:1,overflow:TextOverflow.ellipsis),
				if(sub.isNotEmpty)...[
					const SizedBox(height:4),
					Text(sub,style:TextStyle(fontSize:11.5,color:p.dim),maxLines:2,overflow:TextOverflow.ellipsis),
				],
			]),
		);
	}
}
class BlueDotMarker extends StatefulWidget{
	final double size;
	const BlueDotMarker({super.key,this.size=22});
	@override
	State<BlueDotMarker> createState()=>_BlueDotMarkerState();
}
class _BlueDotMarkerState extends State<BlueDotMarker> with SingleTickerProviderStateMixin{
	late final _ctl=AnimationController(vsync:this,duration:const Duration(milliseconds:1800))..repeat();
	@override
	void dispose(){
		_ctl.dispose();
		super.dispose();
	}
	@override
	Widget build(BuildContext context){
		return AnimatedBuilder(
			animation:_ctl,
			builder:(_,__){
				final t=_ctl.value;
				return Stack(alignment:Alignment.center,children:[
					Container(
						width:widget.size*(1.2+t*1.4),
						height:widget.size*(1.2+t*1.4),
						decoration:BoxDecoration(color:const Color(0xFF1A73E8).withValues(alpha:(1-t)*0.32),shape:BoxShape.circle),
					),
					Container(
						width:widget.size*1.1,
						height:widget.size*1.1,
						decoration:BoxDecoration(color:const Color(0xFF1A73E8).withValues(alpha:0.2),shape:BoxShape.circle),
					),
					Container(
						width:widget.size*0.72,
						height:widget.size*0.72,
						decoration:BoxDecoration(
							color:const Color(0xFF1A73E8),
							shape:BoxShape.circle,
							border:Border.all(color:Colors.white,width:3),
							boxShadow:const [BoxShadow(color:Color(0x661A73E8),blurRadius:8,spreadRadius:1)],
						),
					),
				]);
			},
		);
	}
}
class TerrainMapWidget extends StatefulWidget{
	final LatLng center;
	final LatLng? livePos;
	final LatLng? homePos;
	final double geofenceRad;
	final bool geofenceBreach;
	final List<LatLng> trail;
	final List<Marker> extraMarkers;
	final double height;
	final bool followLive;
	final Widget? bottomLeftOverlay;
	final MapController? controller;
	final Color trailColor;
	const TerrainMapWidget({
		super.key,
		required this.center,
		this.livePos,
		this.homePos,
		this.geofenceRad=0,
		this.geofenceBreach=false,
		this.trail=const [],
		this.extraMarkers=const [],
		this.height=420,
		this.followLive=true,
		this.bottomLeftOverlay,
		this.controller,
		this.trailColor=const Color(0xFF1A73E8),
	});
	@override
	State<TerrainMapWidget> createState()=>_TerrainMapWidgetState();
}
class _TerrainMapWidgetState extends State<TerrainMapWidget>{
	late final MapController _ctl=widget.controller??MapController();
	String _layer='p';
	LatLng? _lastPos;
	String get _tileUrl=>'https://mt1.google.com/vt/lyrs=$_layer&hl=vi&x={x}&y={y}&z={z}';
	void _zoom(double delta){
		try{
			final z=(_ctl.camera.zoom+delta).clamp(3.0,20.0);
			_ctl.move(_ctl.camera.center,z);
		}catch(_){}
	}
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		if(widget.followLive&&widget.livePos!=null&&(_lastPos==null||_lastPos!.latitude!=widget.livePos!.latitude||_lastPos!.longitude!=widget.livePos!.longitude)){
			_lastPos=widget.livePos;
			WidgetsBinding.instance.addPostFrameCallback((_){
				try{
					_ctl.move(widget.livePos!,_ctl.camera.zoom);
				}catch(_){}
			});
		}
		return SizedBox(
			height:widget.height,
			child:ClipRRect(
				borderRadius:BorderRadius.circular(16),
				child:Stack(children:[
					FlutterMap(
						mapController:_ctl,
						options:MapOptions(initialCenter:widget.livePos??widget.center,initialZoom:16.5),
						children:[
							TileLayer(urlTemplate:_tileUrl,userAgentPackageName:'vn.blindnav.care',maxZoom:20),
							if(widget.homePos!=null&&widget.geofenceRad>0)
								CircleLayer(circles:[
									CircleMarker(
										point:widget.homePos!,
										radius:widget.geofenceRad,
										useRadiusInMeter:true,
										color:(widget.geofenceBreach?p.dng:p.ok).withValues(alpha:0.10),
										borderColor:widget.geofenceBreach?p.dng:p.ok,
										borderStrokeWidth:2,
									),
								]),
							if(widget.trail.length>=2)
								PolylineLayer(polylines:[Polyline(points:widget.trail,color:widget.trailColor,strokeWidth:4)]),
							MarkerLayer(markers:[
								...widget.extraMarkers,
								if(widget.livePos!=null)
									Marker(point:widget.livePos!,width:56,height:56,child:const BlueDotMarker(size:22)),
							]),
						],
					),
					Positioned(
						top:10,right:10,
						child:Container(
							padding:const EdgeInsets.all(3),
							decoration:BoxDecoration(color:Colors.white.withValues(alpha:0.94),borderRadius:BorderRadius.circular(10),boxShadow:const [BoxShadow(color:Color(0x26000000),blurRadius:8,offset:Offset(0,2))]),
							child:Row(mainAxisSize:MainAxisSize.min,children:[
								for(final item in const [('p','Địa hình'),('m','Bản đồ'),('y','Vệ tinh')])
									InkWell(
										borderRadius:BorderRadius.circular(7),
										onTap:()=>setState(()=>_layer=item.$1),
										child:Container(
											padding:const EdgeInsets.symmetric(horizontal:9,vertical:5),
											decoration:BoxDecoration(color:_layer==item.$1?const Color(0xFF1A73E8):Colors.transparent,borderRadius:BorderRadius.circular(7)),
											child:Text(item.$2,style:TextStyle(fontSize:11,fontWeight:FontWeight.w700,color:_layer==item.$1?Colors.white:const Color(0xFF1E293B))),
										),
									),
							]),
						),
					),
					Positioned(
						right:12,bottom:14,
						child:Container(
							decoration:BoxDecoration(color:Colors.white.withValues(alpha:0.95),borderRadius:BorderRadius.circular(10),boxShadow:const [BoxShadow(color:Color(0x26000000),blurRadius:8,offset:Offset(0,2))]),
							child:Column(mainAxisSize:MainAxisSize.min,children:[
								InkWell(onTap:()=>_zoom(1),child:const SizedBox(width:36,height:36,child:Icon(Icons.add,size:20,color:Color(0xFF1E293B)))),
								Container(width:24,height:1,color:const Color(0xFFE2E8F0)),
								InkWell(onTap:()=>_zoom(-1),child:const SizedBox(width:36,height:36,child:Icon(Icons.remove,size:20,color:Color(0xFF1E293B)))),
							]),
						),
					),
					if(widget.bottomLeftOverlay!=null)
						Positioned(left:12,bottom:14,child:widget.bottomLeftOverlay!),
				]),
			),
		);
	}
}
class PttBtn extends StatelessWidget{
	final PttSvc ptt;
	final bool compact;
	const PttBtn({super.key,required this.ptt,this.compact=false});
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		return ListenableBuilder(
			listenable:ptt,
			builder:(ctx,_){
				final locked=ptt.state==PttState.locked;
				final rec=ptt.state==PttState.recording;
				final chk=ptt.state==PttState.checking;
				final bg=locked?p.srfHover:(rec?const Color(0xFFDC2626):p.pri);
				final fg=locked?p.mt:(rec?Colors.white:p.priBtnFg);
				return Listener(
					onPointerDown:locked||chk?null:(_)=>ptt.startTalk(),
					onPointerUp:rec?(_)=>ptt.stopTalk():null,
					onPointerCancel:rec?(_)=>ptt.stopTalk():null,
					child:Container(
						height:compact?58:132,
						width:double.infinity,
						padding:const EdgeInsets.all(12),
						decoration:BoxDecoration(
							color:bg,
							borderRadius:BorderRadius.circular(14),
							border:Border.all(color:locked?p.bd:(rec?const Color(0xFFEF4444):p.priBd)),
						),
						child:compact
							?Row(mainAxisAlignment:MainAxisAlignment.center,children:[
								Icon(locked?Icons.mic_off:Icons.mic,color:fg,size:20),
								const SizedBox(width:8),
								Flexible(child:Text(locked?'PTT ĐANG KHÓA':(chk?'ĐANG KIỂM TRA...':(rec?'ĐANG NÓI...':'NHẤN & GIỮ ĐỂ NÓI')),style:TextStyle(color:fg,fontWeight:FontWeight.w800,fontSize:12.2))),
							])
							:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
								Container(
									width:42,height:42,
									decoration:BoxDecoration(color:fg.withValues(alpha:0.16),shape:BoxShape.circle),
									child:Icon(locked?Icons.mic_off:Icons.mic,color:fg,size:22),
								),
								const SizedBox(height:8),
								Text(locked?'PTT BỊ KHÓA':(chk?'ĐANG KIỂM TRA...':(rec?'ĐANG NÓI...':'NHẤN & GIỮ ĐỂ NÓI')),textAlign:TextAlign.center,style:TextStyle(color:fg,fontWeight:FontWeight.w800,fontSize:12.5)),
								const SizedBox(height:3),
								Text(locked?'Không giả lập âm thanh':'Nhấn giữ / Phím Space',textAlign:TextAlign.center,style:TextStyle(color:fg.withValues(alpha:0.78),fontSize:10.5)),
							]),
					),
				);
			},
		);
	}
}
class ObsList extends StatelessWidget{
	final List<ObsMod> items;
	final double maxHeight;
	const ObsList({super.key,required this.items,this.maxHeight=195});
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		if(items.isEmpty) return Text('Chưa phát hiện vật cản.',style:TextStyle(color:p.dim,fontSize:12.5));
		return ConstrainedBox(
			constraints:BoxConstraints(maxHeight:maxHeight),
			child:ListView.separated(
				shrinkWrap:true,
				itemCount:items.length,
				separatorBuilder:(_,_)=>const SizedBox(height:7),
				itemBuilder:(ctx,i){
					final o=items[i];
					return Container(
						padding:const EdgeInsets.symmetric(horizontal:11,vertical:8),
						decoration:BoxDecoration(
							color:o.isEmergency?p.dngDim:p.srfIn,
							borderRadius:BorderRadius.circular(10),
							border:Border.all(color:o.isEmergency?p.dngBd:p.bdSubtle),
						),
						child:Row(
							mainAxisAlignment:MainAxisAlignment.spaceBetween,
							children:[
								Expanded(child:Text('${o.viName} · ${o.viLane}',style:TextStyle(fontSize:12.2,fontWeight:FontWeight.w600,color:o.isEmergency?p.dngTx:p.txStrong),overflow:TextOverflow.ellipsis)),
								Text('${o.distanceM.toStringAsFixed(2)} m',style:monoStyle(size:12,weight:FontWeight.w700,color:o.isEmergency?p.dngTx:p.pri)),
							],
						),
					);
				},
			),
		);
	}
}
