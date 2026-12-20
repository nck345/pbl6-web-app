import 'package:flutter/material.dart';
import '../../../data/models/app_models.dart';
import '../../core/app_theme.dart';
import '../../core/hub_ctrl.dart';
import '../../core/shared_widgets.dart';
import '../alerts/alerts_page.dart';
class HistoryPage extends StatefulWidget{
	final HubCtrl ctrl;
	const HistoryPage({super.key,required this.ctrl});
	@override
	State<HistoryPage> createState()=>_HistoryPageState();
}
class _HistoryPageState extends State<HistoryPage>{
	String _sub='ai';
	List<AlrMod> _alrs=[];
	List<Map<String,dynamic>> _trips=[];
	List<Map<String,dynamic>> _gal=[];
	List<Map<String,dynamic>> _hw=[];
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
			final r4=await widget.ctrl.api.getJson('/api/history/hardware');
			_alrs=((r1['alerts'] as List?)??[]).whereType<Map>().map((e)=>AlrMod.fromJson(Map<String,dynamic>.from(e))).toList();
			_trips=((r2['trips'] as List?)??[]).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList();
			_gal=((r3['groups'] as List?)??[]).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList();
			_hw=((r4['logs'] as List?)??[]).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList();
			if(mounted) setState((){});
		}catch(_){}
	}
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		return SingleChildScrollView(
			padding:const EdgeInsets.fromLTRB(18,16,18,32),
			child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
				Wrap(spacing:6,runSpacing:6,children:[
					for(final item in const [('ai','Cảnh báo & Ảnh AI'),('gps','Hành trình GPS'),('gal','Kho ảnh theo giờ'),('hw','Nhật ký phần cứng')])
						InkWell(
							borderRadius:BorderRadius.circular(9),
							onTap:()=>setState(()=>_sub=item.$1),
							child:Container(
								padding:const EdgeInsets.symmetric(horizontal:13,vertical:8),
								decoration:BoxDecoration(gradient:_sub==item.$1?p.priGrad:null,color:_sub==item.$1?null:p.srfIn,borderRadius:BorderRadius.circular(9),border:Border.all(color:_sub==item.$1?Colors.transparent:p.bd)),
								child:Text(item.$2,style:TextStyle(fontSize:12.2,fontWeight:FontWeight.w700,color:_sub==item.$1?Colors.white:p.mt)),
							),
						),
				]),
				const SizedBox(height:14),
				if(_sub=='ai') GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
					const CardHead(title:'Lịch sử cảnh báo có hình ảnh AI',actions:[TagPill('YOLO Bounding Box',tone:'inf')]),
					if(_alrs.isEmpty) Padding(padding:const EdgeInsets.all(24),child:Center(child:Text('Chưa có cảnh báo nào từ Raspberry Pi 4.',style:TextStyle(color:p.mt))))
					else LayoutBuilder(builder:(ctx,con){
						final cols=con.maxWidth>=920?3:(con.maxWidth>=600?2:1);
						return GridView.builder(
							shrinkWrap:true,
							physics:const NeverScrollableScrollPhysics(),
							gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:cols,crossAxisSpacing:13,mainAxisSpacing:13,childAspectRatio:1.08),
							itemCount:_alrs.length,
							itemBuilder:(_,i)=>AlertCardTile(item:_alrs[i],baseUrl:widget.ctrl.api.baseUrl),
						);
					}),
				]))
				else if(_sub=='gps') GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
					const CardHead(title:'Lịch sử hành trình',actions:[TagPill('GPS Logs',tone:'ok')]),
					if(_trips.isEmpty) Padding(padding:const EdgeInsets.all(24),child:Center(child:Text('Chưa có dữ liệu hành trình GPS.',style:TextStyle(color:p.mt))))
					else SingleChildScrollView(scrollDirection:Axis.horizontal,child:DataTable(
						headingTextStyle:monoStyle(size:10.5,color:p.mt),
						columns:const [DataColumn(label:Text('KHUNG GIỜ')),DataColumn(label:Text('LỘ TRÌNH')),DataColumn(label:Text('QUÃNG ĐƯỜNG')),DataColumn(label:Text('CẢNH BÁO')),DataColumn(label:Text('TRẠNG THÁI'))],
						rows:_trips.map((r)=>DataRow(cells:[
							DataCell(Text('${r['time_range']}',style:monoStyle(size:11.5,color:p.tx))),
							DataCell(Text('${r['route']}')),
							DataCell(Text('${r['distance_km']} km',style:monoStyle(size:11.5,color:p.tx))),
							DataCell(TagPill('${r['alert_label']}',tone:'${r['alert_level']}')),
							DataCell(TagPill('${r['status']}',tone:'ok')),
						])).toList(),
					)),
				]))
				else if(_sub=='gal') GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
					CardHead(title:'Kho ảnh chụp theo giờ',actions:[SoftBtn(label:'Làm mới',icon:Icons.refresh,onTap:_load)]),
					if(_gal.isEmpty) Padding(padding:const EdgeInsets.all(24),child:Center(child:Text('Chưa có ảnh chụp nào.',style:TextStyle(color:p.mt)))),
					for(final g in _gal)...[
						Padding(padding:const EdgeInsets.only(bottom:8),child:Text('${g['hour']}',style:monoStyle(size:13,weight:FontWeight.w700,color:p.pri))),
						GridView.builder(
							shrinkWrap:true,
							physics:const NeverScrollableScrollPhysics(),
							gridDelegate:const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent:220,crossAxisSpacing:11,mainAxisSpacing:11,childAspectRatio:1.3),
							itemCount:((g['items'] as List?)??[]).length,
							itemBuilder:(_,i){
								final it=Map<String,dynamic>.from((g['items'] as List)[i] as Map);
								return Container(
									decoration:BoxDecoration(color:p.srfIn,borderRadius:BorderRadius.circular(11),border:Border.all(color:p.bd)),
									clipBehavior:Clip.antiAlias,
									child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
										Expanded(child:Image.network('${widget.ctrl.api.baseUrl}${it['snapshot_url']}',fit:BoxFit.cover,errorBuilder:(_,_,_)=>Center(child:Text('${it['ts_txt']}',style:monoStyle(size:11,color:p.mt))))),
										Padding(
											padding:const EdgeInsets.symmetric(horizontal:8,vertical:6),
											child:Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
												Expanded(child:Text('${it['label']}',style:TextStyle(fontSize:11,color:p.tx2),overflow:TextOverflow.ellipsis)),
												TagPill('${it['tag']}',tone:'${it['tag']}'=='KHẨN'?'dng':'inf'),
											]),
										),
									]),
								);
							},
						),
						const SizedBox(height:14),
					],
				]))
				else GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
					const CardHead(title:'Nhật ký phần cứng',actions:[TagPill('Ổn định',tone:'ok')]),
					if(_hw.isEmpty) Padding(padding:const EdgeInsets.all(24),child:Center(child:Text('Chưa có nhật ký phần cứng nào.',style:TextStyle(color:p.mt))))
					else SingleChildScrollView(scrollDirection:Axis.horizontal,child:DataTable(
						headingTextStyle:monoStyle(size:10.5,color:p.mt),
						columns:const [DataColumn(label:Text('THỜI GIAN')),DataColumn(label:Text('LINH KIỆN')),DataColumn(label:Text('CHỈ SỐ')),DataColumn(label:Text('SỰ KIỆN'))],
						rows:_hw.map((r)=>DataRow(cells:[
							DataCell(Text('${r['ts_txt']}',style:monoStyle(size:11.5,color:p.tx))),
							DataCell(Text('${r['part']}',style:const TextStyle(fontWeight:FontWeight.w700))),
							DataCell(Text('${r['metric']}',style:monoStyle(size:11.5,color:p.tx2))),
							DataCell(Text('${r['event']}')),
						])).toList(),
					)),
				])),
			]),
		);
	}
}
