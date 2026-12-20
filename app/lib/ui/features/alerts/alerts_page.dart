import 'package:flutter/material.dart';
import '../../../data/models/app_models.dart';
import '../../core/app_theme.dart';
import '../../core/hub_ctrl.dart';
import '../../core/shared_widgets.dart';
class AlertsPage extends StatefulWidget{
	final HubCtrl ctrl;
	const AlertsPage({super.key,required this.ctrl});
	@override
	State<AlertsPage> createState()=>_AlertsPageState();
}
class _AlertsPageState extends State<AlertsPage>{
	List<AlrMod> _items=[];
	int _unread=0;
	bool _loading=true;
	@override
	void initState(){
		super.initState();
		_load();
	}
	Future<void> _load() async{
		setState(()=>_loading=true);
		try{
			final r=await widget.ctrl.api.getJson('/api/alerts');
			final raw=(r['alerts'] as List?)??[];
			_items=raw.whereType<Map>().map((e)=>AlrMod.fromJson(Map<String,dynamic>.from(e))).toList();
			_unread=((r['unread']??0) as num).toInt();
			widget.ctrl.setUnread(_unread);
		}catch(_){}finally{
			if(mounted) setState(()=>_loading=false);
		}
	}
	Future<void> _ackAll() async{
		await widget.ctrl.api.postJson('/api/alerts/ack-all');
		await _load();
	}
	Future<void> _ackOne(int id) async{
		await widget.ctrl.api.postJson('/api/alerts/$id/ack');
		await _load();
	}
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		final padH=MediaQuery.sizeOf(context).width>=860?22.0:14.0;
		return SingleChildScrollView(
			padding:EdgeInsets.fromLTRB(padH,8,padH,34),
			child:GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
				CardHead(title:'Cảnh báo vật cản kèm ảnh AI',icon:Icons.warning_amber_rounded,iconColor:p.wrn,actions:[
					TagPill('$_unread chưa xử lý',tone:_unread>0?'dng':'ok'),
					SoftBtn(label:'Làm mới',icon:Icons.refresh,onTap:_load),
					SoftBtn(label:'Đánh dấu đã xem',tone:'ok',onTap:_unread>0?_ackAll:null),
				]),
				if(_loading) const Padding(padding:EdgeInsets.all(24),child:Center(child:CircularProgressIndicator()))
				else if(_items.isEmpty) Padding(padding:const EdgeInsets.all(28),child:Center(child:Text('Chưa có cảnh báo nào từ Raspberry Pi 4.',style:TextStyle(color:p.dim))))
				else LayoutBuilder(builder:(ctx,con){
					final cols=con.maxWidth>=920?3:(con.maxWidth>=600?2:1);
					return GridView.builder(
						shrinkWrap:true,
						physics:const NeverScrollableScrollPhysics(),
						gridDelegate:SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount:cols,crossAxisSpacing:13,mainAxisSpacing:13,childAspectRatio:1.05),
						itemCount:_items.length,
						itemBuilder:(_,i)=>AlertCardTile(item:_items[i],baseUrl:widget.ctrl.api.baseUrl,onAck:_items[i].acked?null:()=>_ackOne(_items[i].id)),
					);
				}),
			])),
		);
	}
}
class AlertCardTile extends StatelessWidget{
	final AlrMod item;
	final String baseUrl;
	final VoidCallback? onAck;
	const AlertCardTile({super.key,required this.item,required this.baseUrl,this.onAck});
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		final isDng=item.severity=='dng';
		return Container(
			decoration:BoxDecoration(color:p.srfIn,borderRadius:BorderRadius.circular(16),border:Border.all(color:item.acked?p.bd:isDng?p.dngBd:p.priBd)),
			clipBehavior:Clip.antiAlias,
			child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
				Expanded(child:Stack(fit:StackFit.expand,children:[
					Container(color:const Color(0xFF0B1220)),
					if(item.snapUrl.isNotEmpty) Image.network('$baseUrl${item.snapUrl}',fit:BoxFit.cover,errorBuilder:(_,_,_)=>Center(child:Text(item.ts,style:monoStyle(size:11,color:Colors.white54)))),
					Positioned(top:8,right:8,child:TagPill('${item.conf}${item.dist!=null?' · ${item.dist!.toStringAsFixed(2)}m':''}',tone:isDng?'dng':'wrn')),
				])),
				Padding(
					padding:const EdgeInsets.all(12),
					child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
						Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
							Expanded(child:Text(item.clsName,style:TextStyle(fontSize:13.5,fontWeight:FontWeight.w700,color:p.txStrong),overflow:TextOverflow.ellipsis)),
							TagPill(isDng?'Khẩn cấp':'Chú ý',tone:isDng?'dng':'wrn'),
						]),
						const SizedBox(height:4),
						Text(item.message,style:TextStyle(fontSize:11.8,color:p.mt),maxLines:2,overflow:TextOverflow.ellipsis),
						const SizedBox(height:8),
						Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[
							Text(item.ts,style:monoStyle(size:11,color:p.dim)),
							if(onAck!=null) SoftBtn(label:'Đã xem',tone:'ok',onTap:onAck)
							else Text('Đã xử lý',style:TextStyle(fontSize:11.5,color:p.pri,fontWeight:FontWeight.w700)),
						]),
					]),
				),
			]),
		);
	}
}
