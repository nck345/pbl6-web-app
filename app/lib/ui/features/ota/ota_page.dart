import 'dart:async';
import 'package:flutter/material.dart';
import '../../../data/models/app_models.dart';
import '../../core/app_theme.dart';
import '../../core/hub_ctrl.dart';
import '../../core/shared_widgets.dart';
class OtaPage extends StatefulWidget{
	final HubCtrl ctrl;
	const OtaPage({super.key,required this.ctrl});
	@override
	State<OtaPage> createState()=>_OtaPageState();
}
class _OtaPageState extends State<OtaPage>{
	OtaMod _ota=const OtaMod(current:'v2.3.1',latest:'v2.4.0',size:'18.4 MB',sha256:'a94f3c1e72b8...c81e',status:'Sẵn sàng tải bản cập nhật.',pct:0,step:0);
	List<Map<String,dynamic>> _hist=[];
	bool _busy=false;
	int _animPct=0;
	int _animStep=0;
	String _animStat='';
	@override
	void initState(){
		super.initState();
		_load();
	}
	Future<void> _load() async{
		try{
			final r=await widget.ctrl.api.getJson('/api/ota/status');
			if(r['ota'] is Map) _ota=OtaMod.fromJson(Map<String,dynamic>.from(r['ota'] as Map));
			_hist=((r['history'] as List?)??[]).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList();
			_animPct=_ota.pct;
			_animStep=_ota.step;
			_animStat=_ota.status;
			widget.ctrl.setOta(_ota);
			if(mounted) setState((){});
		}catch(_){}
	}
	Future<void> _runOta() async{
		if(_busy) return;
		setState(()=>_busy=true);
		const steps=[(25,1,'Tải gói v2.4.0...'),(55,2,'Kiểm tra SHA-256...'),(80,3,'Cài đặt lên Pi 4...'),(100,4,'Khởi động lại dịch vụ...')];
		for(final s in steps){
			if(!mounted) return;
			setState((){_animPct=s.$1;_animStep=s.$2;_animStat=s.$3;});
			await Future<void>.delayed(const Duration(milliseconds:450));
		}
		try{
			final r=await widget.ctrl.api.postJson('/api/ota/run');
			if(r['ota'] is Map){
				_ota=OtaMod.fromJson(Map<String,dynamic>.from(r['ota'] as Map));
				widget.ctrl.setOta(_ota);
			}
			_hist=((r['history'] as List?)??[]).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList();
			_animStat=_ota.status;
		}finally{
			if(mounted) setState(()=>_busy=false);
		}
	}
	Future<void> _rollback() async{
		final r=await widget.ctrl.api.postJson('/api/ota/rollback');
		if(r['ota'] is Map){
			_ota=OtaMod.fromJson(Map<String,dynamic>.from(r['ota'] as Map));
			widget.ctrl.setOta(_ota);
		}
		_hist=((r['history'] as List?)??[]).whereType<Map>().map((e)=>Map<String,dynamic>.from(e)).toList();
		setState((){_animPct=0;_animStep=0;_animStat=_ota.status;});
	}
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		final isNew=_ota.current!=_ota.latest;
		final left=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
			CardHead(title:'Cập nhật phần mềm OTA → Raspberry Pi 4',actions:[TagPill(isNew?'Có bản mới ${_ota.latest}':'Mới nhất',tone:isNew?'wrn':'ok')]),
			GridView.count(
				shrinkWrap:true,physics:const NeverScrollableScrollPhysics(),
				crossAxisCount:2,crossAxisSpacing:8,mainAxisSpacing:8,childAspectRatio:2.05,
				children:[
					_kv(p,'Hiện tại (Pi 4)',_ota.current),
					_kv(p,'Trên Server',_ota.latest),
					_kv(p,'Dung lượng',_ota.size),
					_kv(p,'SHA-256',_ota.sha256),
				],
			),
			const SizedBox(height:14),
			ClipRRect(borderRadius:BorderRadius.circular(999),child:LinearProgressIndicator(value:_animPct/100.0,minHeight:12,backgroundColor:p.bd,valueColor:AlwaysStoppedAnimation<Color>(p.pri))),
			const SizedBox(height:8),
			Row(mainAxisAlignment:MainAxisAlignment.spaceBetween,children:[Text(_animStat,style:TextStyle(fontSize:12,color:p.mt)),Text('$_animPct%',style:monoStyle(size:11.5,color:p.tx))]),
			const SizedBox(height:12),
			Row(children:[
				for(final st in const [(1,'1. Tải gói'),(2,'2. SHA-256'),(3,'3. Cài đặt'),(4,'4. Restart Pi')])
					Expanded(child:Container(
						margin:const EdgeInsets.symmetric(horizontal:3),
						padding:const EdgeInsets.symmetric(vertical:9,horizontal:4),
						decoration:BoxDecoration(
							color:_animStep>st.$1?p.ok.withValues(alpha:0.12):(_animStep==st.$1?p.pri.withValues(alpha:0.14):p.srfIn),
							borderRadius:BorderRadius.circular(9),
							border:Border.all(color:_animStep>st.$1?p.ok:(_animStep==st.$1?p.pri:p.bd)),
						),
						child:Text(st.$2,textAlign:TextAlign.center,style:TextStyle(fontSize:11,fontWeight:FontWeight.w700,color:_animStep>st.$1?p.ok:(_animStep==st.$1?p.pri:p.mt))),
					)),
			]),
			const SizedBox(height:14),
			Wrap(spacing:8,runSpacing:8,children:[
				GradBtn(label:_busy?'Đang cập nhật...':'Cập nhật xuống Pi 4',compact:true,onTap:_busy?null:_runOta),
				SoftBtn(label:'Rollback v2.3.1',tone:'dng',onTap:_busy?null:_rollback),
			]),
		]));
		final right=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
			const CardHead(title:'Lịch sử cập nhật'),
			if(_hist.isEmpty) Padding(padding:const EdgeInsets.all(24),child:Center(child:Text('Chưa có lịch sử cập nhật OTA.',style:TextStyle(color:p.mt))))
			else SingleChildScrollView(scrollDirection:Axis.horizontal,child:DataTable(
				headingTextStyle:monoStyle(size:10.5,color:p.mt),
				columns:const [DataColumn(label:Text('BẢN')),DataColumn(label:Text('NGÀY')),DataColumn(label:Text('GHI CHÚ')),DataColumn(label:Text('TRẠNG THÁI'))],
				rows:_hist.map((h)=>DataRow(cells:[
					DataCell(Text('${h['version']}',style:monoStyle(size:11.5,color:p.tx))),
					DataCell(Text('${h['date_txt']}',style:monoStyle(size:11.5,color:p.mt))),
					DataCell(Text('${h['notes']}')),
					DataCell(TagPill('${h['status']}',tone:'${h['status']}'=='Đang chạy'?'ok':'def')),
				])).toList(),
			)),
		]));
		return LayoutBuilder(builder:(ctx,con)=>SingleChildScrollView(
			padding:const EdgeInsets.fromLTRB(18,16,18,32),
			child:con.maxWidth>=920
				?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(child:left),const SizedBox(width:16),Expanded(child:right)])
				:Column(children:[left,const SizedBox(height:16),right]),
		));
	}
	Widget _kv(BnvPal p,String k,String v)=>Container(
		padding:const EdgeInsets.symmetric(horizontal:11,vertical:8),
		decoration:BoxDecoration(color:p.srfIn,borderRadius:BorderRadius.circular(10),border:Border.all(color:p.bd)),
		child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.center,children:[
			Text(k,style:TextStyle(fontSize:10.5,color:p.mt)),
			Text(v,style:monoStyle(size:12,weight:FontWeight.w700,color:p.tx),overflow:TextOverflow.ellipsis),
		]),
	);
}
