import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import '../../../data/models/app_models.dart';
import '../../core/app_theme.dart';
import '../../core/hub_ctrl.dart';
import '../../core/shared_widgets.dart';
class HistoryPage extends StatefulWidget{
	final HubCtrl ctrl;
	const HistoryPage({super.key,required this.ctrl});
	@override
	State<HistoryPage> createState()=>_HistoryPageState();
}
class _HistoryPageState extends State<HistoryPage>{
	String _dateFilter='today';
	String _tab='img';
	int _selTrip=0;
	List<AlrMod> _alrs=[];
	List<Map<String,dynamic>> _trips=[];
	List<Map<String,dynamic>> _gal=[];
	final Set<String> _openHrs={};
	@override
	void initState(){
		super.initState();
		_load();
	}
	Future<void> _load() async{
		try{
			final r1=await widget.ctrl.api.getJson('/api/alerts');
			final r2=await widget.ctrl.api.getJson('/api/history/trips');
			final r3=await widget.ctrl.api.getJson('/api/history/gallery');
			_alrs=((r1['alerts'] as List?)??[]).whereType<Map>().map((e)=>AlrMod.fromJson(Map<String,dynamic>.from(e))).toList();
			_trips=((r2['trips'] as List?)??[]).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList();
			_gal=((r3['groups'] as List?)??[]).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList();
			if(_gal.isNotEmpty&&_openHrs.isEmpty) _openHrs.add('${_gal.first['hour']}');
			if(mounted) setState((){});
		}catch(_){}
	}
	void _openLightbox(String url,String title,String ts,String? badge){
		showDialog<void>(context:context,builder:(ctx)=>Dialog(
			backgroundColor:const Color(0xFF0F172A),
			shape:RoundedRectangleBorder(borderRadius:BorderRadius.circular(22)),
			insetPadding:const EdgeInsets.all(18),
			child:ConstrainedBox(
				constraints:const BoxConstraints(maxWidth:660),
				child:Column(mainAxisSize:MainAxisSize.min,crossAxisAlignment:CrossAxisAlignment.stretch,children:[
					Stack(children:[
						ClipRRect(
							borderRadius:const BorderRadius.vertical(top:Radius.circular(22)),
							child:AspectRatio(
								aspectRatio:16/10,
								child:url.isNotEmpty
									?Image.network('${widget.ctrl.api.baseUrl}$url',fit:BoxFit.cover,errorBuilder:(_,_,_)=>const Center(child:Icon(Icons.image_not_supported_outlined,color:Colors.white38,size:40)))
									:const Center(child:Icon(Icons.image_outlined,color:Colors.white38,size:40)),
							),
						),
						Positioned(top:10,right:10,child:IconButton(
							style:IconButton.styleFrom(backgroundColor:const Color(0xAA020617),foregroundColor:Colors.white),
							onPressed:()=>Navigator.pop(ctx),
							icon:const Icon(Icons.close_rounded),
						)),
					]),
					Padding(
						padding:const EdgeInsets.all(18),
						child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
							Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
								Text(title,style:const TextStyle(fontSize:16,fontWeight:FontWeight.w800,color:Colors.white)),
								const SizedBox(height:3),
								Text(ts,style:monoStyle(size:12,color:const Color(0xFF94A3B8))),
							])),
							if(badge!=null&&badge.isNotEmpty) TagPill(badge,tone:'ok'),
						]),
					),
				]),
			),
		));
	}
	String _dateLbl(){
		final now=DateTime.now();
		final dt=_dateFilter=='yest'?now.subtract(const Duration(days:1)):(_dateFilter=='prev'?now.subtract(const Duration(days:2)):now);
		final pre=_dateFilter=='today'?'Hôm nay':(_dateFilter=='yest'?'Hôm qua':'Hôm kia');
		return '$pre - ${dt.day.toString().padLeft(2,'0')}/${dt.month.toString().padLeft(2,'0')}/${dt.year}';
	}
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		final padH=MediaQuery.sizeOf(context).width>=860?22.0:14.0;
		var imgCnt=0;
		for(final g in _gal) imgCnt+=((g['items'] as List?)??[]).length;
		final totalKm=_trips.fold<double>(0,(s,r)=>s+((r['distance_km']??0) as num).toDouble());
		return SingleChildScrollView(
			padding:EdgeInsets.fromLTRB(padH,8,padH,34),
			child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
				GlassCard(padding:const EdgeInsets.symmetric(horizontal:14,vertical:11),child:Wrap(
					alignment:WrapAlignment.spaceBetween,
					crossAxisAlignment:WrapCrossAlignment.center,
					spacing:8,runSpacing:8,
					children:[
						Wrap(spacing:6,runSpacing:6,children:[
							for(final item in const [('today','Hôm nay'),('yest','Hôm qua'),('prev','Hôm kia')])
								SoftBtn(label:item.$2,tone:_dateFilter==item.$1?'ok':'def',onTap:()=>setState(()=>_dateFilter=item.$1)),
						]),
						Text(_dateLbl(),style:TextStyle(fontSize:12,fontStyle:FontStyle.italic,color:p.dim)),
					],
				)),
				const SizedBox(height:14),
				Wrap(spacing:8,runSpacing:8,children:[
					SoftBtn(label:'Hình ảnh phát hiện',icon:Icons.photo_library_outlined,tone:_tab=='img'?'ok':'def',compact:false,onTap:()=>setState(()=>_tab='img')),
					SoftBtn(label:'Lộ trình di chuyển',icon:Icons.map_outlined,tone:_tab=='map'?'ok':'def',compact:false,onTap:()=>setState(()=>_tab='map')),
				]),
				const SizedBox(height:12),
				if(_tab=='img')...[
					Wrap(spacing:8,runSpacing:8,children:[
						TagPill('$imgCnt hình ảnh',tone:'def'),
						TagPill('${_gal.length} khung giờ',tone:'def'),
						TagPill('${_alrs.length} cảnh báo',tone:'inf'),
					]),
					const SizedBox(height:14),
					if(_gal.isEmpty&&_alrs.isEmpty)
						GlassCard(child:Padding(padding:const EdgeInsets.all(28),child:Center(child:Text('Chưa có hình ảnh phát hiện nào từ Raspberry Pi 4.',style:TextStyle(color:p.dim)))))
					else for(final g in _gal)...[
						Builder(builder:(_){
							final hr='${g['hour']}';
							final open=_openHrs.contains(hr);
							final items=((g['items'] as List?)??[]).whereType<Map>().map((m)=>Map<String,dynamic>.from(m)).toList();
							return Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
								InkWell(
									borderRadius:BorderRadius.circular(10),
									onTap:()=>setState((){if(open){_openHrs.remove(hr);}else{_openHrs.add(hr);}}),
									child:Padding(
										padding:const EdgeInsets.symmetric(vertical:8,horizontal:4),
										child:Row(children:[
											Container(width:8,height:8,decoration:BoxDecoration(color:p.pri,shape:BoxShape.circle)),
											const SizedBox(width:8),
											Text(hr,style:monoStyle(size:13,weight:FontWeight.w700,color:p.txStrong)),
											const SizedBox(width:6),
											Icon(open?Icons.expand_more_rounded:Icons.chevron_right_rounded,size:19,color:p.mt),
											const Spacer(),
											TagPill('${items.length} ảnh',tone:'ok'),
										]),
									),
								),
								if(open) GridView.builder(
									shrinkWrap:true,
									physics:const NeverScrollableScrollPhysics(),
									gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:250,crossAxisSpacing:12,mainAxisSpacing:12,childAspectRatio:0.95),
									itemCount:items.length,
									itemBuilder:(_,i){
										final it=items[i];
										final url='${it['snapshot_url']??''}';
										final lbl='${it['label']??'Ảnh chụp'}';
										final ts='${it['ts_txt']??''}';
										final tag='${it['tag']??''}';
										return InkWell(
											borderRadius:BorderRadius.circular(16),
											onTap:()=>_openLightbox(url,lbl,ts,tag),
											child:GlassCard(
												radius:16,padding:EdgeInsets.zero,
												child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
													Expanded(child:ClipRRect(
														borderRadius:const BorderRadius.vertical(top:Radius.circular(16)),
														child:Stack(fit:StackFit.expand,children:[
															Container(color:const Color(0xFF0B1220)),
															if(url.isNotEmpty) Image.network('${widget.ctrl.api.baseUrl}$url',fit:BoxFit.cover,errorBuilder:(_,_,_)=>Center(child:Text(ts,style:monoStyle(size:11,color:Colors.white54)))),
															if(tag.isNotEmpty) Positioned(top:8,right:8,child:TagPill(tag,tone:tag=='KHẨN'?'dng':'ok')),
														]),
													)),
													Padding(
														padding:const EdgeInsets.fromLTRB(12,10,12,11),
														child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
															Text(lbl,style:TextStyle(fontSize:13.2,fontWeight:FontWeight.w700,color:p.txStrong),maxLines:1,overflow:TextOverflow.ellipsis),
															const SizedBox(height:2),
															Text(ts,style:monoStyle(size:11,color:p.dim)),
														]),
													),
												]),
											),
										);
									},
								),
								const SizedBox(height:10),
							]);
						}),
					],
				]else...[
					Wrap(spacing:8,runSpacing:8,children:[
						TagPill('${_trips.length} lộ trình',tone:'def'),
						TagPill('${totalKm.toStringAsFixed(2)} km tổng',tone:'def'),
					]),
					const SizedBox(height:14),
					LayoutBuilder(builder:(ctx,con){
						final t=widget.ctrl.tel;
						final livePos=t.gpsOk?LatLng(t.lat!,t.lng!):LatLng(t.homeLat,t.homeLng);
						final routePts=t.trail.map((x)=>LatLng(x[0],x[1])).toList();
						final listCard=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
							Text('DANH SÁCH LỘ TRÌNH',style:TextStyle(fontSize:11.5,fontWeight:FontWeight.w700,letterSpacing:0.7,color:p.mt)),
							const SizedBox(height:10),
							if(_trips.isEmpty) Text('Chưa có dữ liệu lộ trình GPS.',style:TextStyle(fontSize:12.5,color:p.dim))
							else for(var i=0;i<_trips.length;++i)...[
								Builder(builder:(_){
									final r=_trips[i];
									final act=_selTrip==i;
									final cols=[const Color(0xFF10B981),const Color(0xFF3B82F6),const Color(0xFFF59E0B)];
									final col=cols[i%cols.length];
									return Padding(
										padding:const EdgeInsets.only(bottom:8),
										child:InkWell(
											borderRadius:BorderRadius.circular(12),
											onTap:()=>setState(()=>_selTrip=i),
											child:Container(
												padding:const EdgeInsets.all(11),
												decoration:BoxDecoration(color:act?p.priDim:p.srfIn,borderRadius:BorderRadius.circular(12),border:Border.all(color:act?p.pri:p.bd)),
												child:Row(children:[
													Container(width:28,height:28,alignment:Alignment.center,decoration:BoxDecoration(color:col,shape:BoxShape.circle),child:Text('${i+1}',style:const TextStyle(color:Colors.white,fontWeight:FontWeight.w800,fontSize:12))),
													const SizedBox(width:10),
													Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
														Text('${r['time_range']}',style:TextStyle(fontSize:12.8,fontWeight:FontWeight.w700,color:p.txStrong)),
														Text('${r['distance_km']} km · ${r['route']}',style:TextStyle(fontSize:11.2,color:p.mt),overflow:TextOverflow.ellipsis),
													])),
												]),
											),
										),
									);
								}),
							],
						]));
						final mapCard=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
							CardHead(title:_trips.isNotEmpty?'Lộ trình #${_selTrip+1}':'Bản đồ GPS',icon:Icons.map_rounded,iconColor:const Color(0xFF1A73E8)),
							TerrainMapWidget(
								center:livePos,
								livePos:livePos,
								trail:routePts,
								height:380,
								followLive:false,
								extraMarkers:routePts.isNotEmpty
									?[Marker(point:routePts.first,width:24,height:24,child:Container(alignment:Alignment.center,decoration:BoxDecoration(color:const Color(0xFFDC2626),shape:BoxShape.circle,border:Border.all(color:Colors.white,width:2)),child:const Text('S',style:TextStyle(color:Colors.white,fontSize:11,fontWeight:FontWeight.w800))))]
									:const [],
							),
						]));
						return con.maxWidth>=880
							?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[SizedBox(width:290,child:listCard),const SizedBox(width:14),Expanded(child:mapCard)])
							:Column(children:[listCard,const SizedBox(height:14),mapCard]);
					}),
				],
			]),
		);
	}
}
