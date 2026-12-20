import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../data/models/app_models.dart';
import '../../core/app_theme.dart';
import '../../core/hub_ctrl.dart';
import '../../core/shared_widgets.dart';
class LogsPage extends StatefulWidget{
	final HubCtrl ctrl;
	const LogsPage({super.key,required this.ctrl});
	@override
	State<LogsPage> createState()=>_LogsPageState();
}
class _LogsPageState extends State<LogsPage>{
	String _src='all';
	bool _rec=true;
	List<LogMod> _logs=[];
	@override
	void initState(){
		super.initState();
		_load();
	}
	Future<void> _load() async{
		try{
			final r=await widget.ctrl.api.getJson('/api/logs?source=$_src');
			_logs=((r['logs'] as List?)??[]).whereType<Map>().map((e)=>LogMod.fromJson(Map<String,dynamic>.from(e))).toList();
			_rec=r['recording']!=false;
			if(mounted) setState((){});
		}catch(_){}
	}
	Future<void> _togRec() async{
		final nxt=!_rec;
		await widget.ctrl.api.postJson('/api/logs/recording',{'recording':nxt});
		setState(()=>_rec=nxt);
	}
	Future<void> _clear() async{
		await widget.ctrl.api.delJson('/api/logs');
		await _load();
	}
	Future<void> _export() async{
		final tok=Uri.encodeComponent(widget.ctrl.api.token);
		final u=Uri.parse('${widget.ctrl.api.baseUrl}/api/logs/export?token=$tok');
		await launchUrl(u,mode:LaunchMode.externalApplication);
	}
	Color _lvCol(String lv,BnvPal p){
		if(lv=='ERR') return p.dng;
		if(lv=='WARN') return p.wrn;
		if(lv=='SYS') return p.info;
		return p.ok;
	}
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		final padH=MediaQuery.sizeOf(context).width>=860?22.0:14.0;
		return SingleChildScrollView(
			padding:EdgeInsets.fromLTRB(padH,8,padH,34),
			child:GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
				CardHead(title:'Nhật ký hệ thống & Phần cứng',actions:[
					SoftBtn(label:_rec?'Đang ghi log: BẬT':'Đang ghi log: TẮT',tone:_rec?'ok':'wrn',onTap:_togRec),
					SizedBox(
						width:150,
						child:DropdownButtonFormField<String>(
							initialValue:_src,
							isDense:true,
							decoration:const InputDecoration(contentPadding:EdgeInsets.symmetric(horizontal:10,vertical:7)),
							items:const [
								DropdownMenuItem(value:'all',child:Text('Tất cả nguồn')),
								DropdownMenuItem(value:'AUTH',child:Text('AUTH')),
								DropdownMenuItem(value:'LINK',child:Text('LINK')),
								DropdownMenuItem(value:'AI_YOLO',child:Text('AI_YOLO')),
								DropdownMenuItem(value:'HC-SR04',child:Text('HC-SR04')),
								DropdownMenuItem(value:'IMU',child:Text('IMU')),
								DropdownMenuItem(value:'GPS',child:Text('GPS')),
								DropdownMenuItem(value:'AUDIO_PTT',child:Text('AUDIO_PTT')),
								DropdownMenuItem(value:'OTA_UPD',child:Text('OTA_UPD')),
							],
							onChanged:(v){
								setState(()=>_src=v??'all');
								_load();
							},
						),
					),
					SoftBtn(label:'Làm mới',icon:Icons.refresh,onTap:_load),
					GradBtn(label:'Xuất .log',compact:true,onTap:_export),
					SoftBtn(label:'Xóa log',tone:'dng',onTap:_clear),
				]),
				Container(
					height:430,
					padding:const EdgeInsets.all(14),
					decoration:BoxDecoration(color:const Color(0xFF030712),borderRadius:BorderRadius.circular(12),border:Border.all(color:p.bd)),
					child:_logs.isEmpty
						?Center(child:Text('Chưa có nhật ký nào.',style:monoStyle(color:p.mt)))
						:ListView.builder(
							itemCount:_logs.length,
							itemBuilder:(_,i){
								final l=_logs[i];
								return Padding(
									padding:const EdgeInsets.symmetric(vertical:3),
									child:Row(crossAxisAlignment:CrossAxisAlignment.start,children:[
										Text('[${l.ts}] ',style:monoStyle(size:11.5,color:const Color(0xFF64748B))),
										SizedBox(width:84,child:Text(l.src,style:monoStyle(size:11.5,weight:FontWeight.w700,color:const Color(0xFF22D3EE)))),
										SizedBox(width:48,child:Text(l.lv,style:monoStyle(size:11.5,weight:FontWeight.w700,color:_lvCol(l.lv,p)))),
										Expanded(child:Text(l.msg,style:monoStyle(size:11.5,weight:FontWeight.w500,color:const Color(0xFFCBD5E1)))),
									]),
								);
							},
						),
				),
			])),
		);
	}
}
