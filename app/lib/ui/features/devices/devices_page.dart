import 'package:flutter/material.dart';
import '../../../data/models/app_models.dart';
import '../../core/app_theme.dart';
import '../../core/hub_ctrl.dart';
import '../../core/shared_widgets.dart';
class DevicesPage extends StatefulWidget{
	final HubCtrl ctrl;
	const DevicesPage({super.key,required this.ctrl});
	@override
	State<DevicesPage> createState()=>_DevicesPageState();
}
class _DevicesPageState extends State<DevicesPage>{
	DevMod? _dev;
	bool _loading=true;
	String _tokOut='';
	@override
	void initState(){
		super.initState();
		_load();
	}
	Future<void> _load() async{
		setState(()=>_loading=true);
		try{
			final r=await widget.ctrl.api.getJson('/api/devices');
			if(r['device'] is Map){
				_dev=DevMod.fromJson(Map<String,dynamic>.from(r['device'] as Map));
			}else if(r['devices'] is List&&(r['devices'] as List).isNotEmpty){
				_dev=DevMod.fromJson(Map<String,dynamic>.from((r['devices'] as List).first as Map));
			}
		}catch(_){}finally{
			if(mounted) setState(()=>_loading=false);
		}
	}
	Future<void> _rotTok(DevMod d,{bool clear=false}) async{
		try{
			final r=await widget.ctrl.api.postJson('/api/devices/${d.deviceId}/token',{'clear':clear});
			setState(()=>_tokOut='${r['device_token']??''}');
			await _load();
		}catch(e){
			if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Lỗi: $e')));
		}
	}
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		final u=widget.ctrl.user;
		final defId=u?.boundDeviceId??'BlindNav-Pi4-01';
		final dev=_dev??DevMod(deviceId:defId,name:defId,firmware:widget.ctrl.ota.current,netLabel:'4G / Wi-Fi',rssi:-58,online:widget.ctrl.tel.connected,hasToken:false,lastSeenS:-1);
		final lastTxt=dev.lastSeenS<0?'Chưa có tín hiệu':'${dev.lastSeenS} giây trước';
		final left=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
			CardHead(title:'Thiết bị Raspberry Pi 4 của tài khoản',actions:[
				TagPill(dev.online?'ONLINE':'OFFLINE',tone:dev.online?'ok':'wrn'),
				SoftBtn(label:'Làm mới',icon:Icons.refresh,onTap:_load),
			]),
			if(_loading&&_dev==null) const Padding(padding:EdgeInsets.all(18),child:Center(child:CircularProgressIndicator()))
			else ...[
				GridView.count(
					shrinkWrap:true,
					physics:const NeverScrollableScrollPhysics(),
					crossAxisCount:2,crossAxisSpacing:8,mainAxisSpacing:8,childAspectRatio:2.05,
					children:[
						_infoTile(p,'Tên / Mã phần cứng',dev.name),
						_infoTile(p,'Trạng thái Cloud','${dev.online?'ONLINE':'Chờ kết nối'} · ${dev.netLabel}',col:dev.online?p.ok:p.wrn),
						_infoTile(p,'Lần cuối gửi tín hiệu',lastTxt),
						_infoTile(p,'Cường độ sóng','${dev.rssi} dBm · FW ${dev.firmware}'),
					],
				),
				const SizedBox(height:12),
				Container(
					padding:const EdgeInsets.symmetric(horizontal:12,vertical:10),
					decoration:BoxDecoration(color:p.pri.withValues(alpha:0.09),borderRadius:BorderRadius.circular(10),border:Border.all(color:p.pri.withValues(alpha:0.3))),
					child:Text('Mỗi tài khoản được kết nối mặc định với đúng 1 thiết bị Raspberry Pi 4 (${dev.deviceId}). Không cần nhập mã ghép nối.',style:TextStyle(fontSize:12,color:p.tx2)),
				),
				const SizedBox(height:12),
				Wrap(spacing:8,runSpacing:6,children:[
					SoftBtn(label:dev.hasToken?'Đổi Device Token':'Bật Device Token',icon:Icons.key,onTap:()=>_rotTok(dev)),
					if(dev.hasToken) SoftBtn(label:'Tắt xác thực token',tone:'dng',onTap:()=>_rotTok(dev,clear:true)),
				]),
				if(_tokOut.isNotEmpty)...[
					const SizedBox(height:10),
					SelectableText('Token cho config.yaml trên Pi 4: $_tokOut',style:monoStyle(size:11,color:p.pri)),
				],
			],
		]));
		final right=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
			const CardHead(title:'Bảo mật & Phiên đăng nhập',actions:[TagPill('1 THIẾT BỊ',tone:'inf')]),
			_infoTile(p,'Tài khoản hiện tại',u?.email??'--'),
			const SizedBox(height:8),
			_infoTile(p,'Vai trò',u?.role=='owner'?'OWNER (Chủ thiết bị)':'NGƯỜI THÂN'),
			const SizedBox(height:8),
			_infoTile(p,'Trạng thái phiên','Đang hoạt động duy nhất trên thiết bị này',col:p.ok),
			const SizedBox(height:12),
			Container(
				padding:const EdgeInsets.all(12),
				decoration:BoxDecoration(color:p.srfIn,borderRadius:BorderRadius.circular(10),border:Border.all(color:p.bd)),
				child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
					Text('Quy tắc truy cập:',style:TextStyle(fontSize:12,fontWeight:FontWeight.w700,color:p.tx)),
					const SizedBox(height:6),
					Text('- 1 tài khoản chỉ kết nối với đúng 1 thiết bị Pi 4.',style:TextStyle(fontSize:12,color:p.tx2)),
					const SizedBox(height:4),
					Text('- Các tài khoản cùng kết nối với một Pi được tách biệt và không nhìn thấy nhau.',style:TextStyle(fontSize:12,color:p.tx2)),
					const SizedBox(height:4),
					Text('- Trong cùng một thời điểm, mỗi tài khoản chỉ dùng được trên 1 thiết bị. Đăng nhập ở nơi khác sẽ tự động đăng xuất phiên cũ.',style:TextStyle(fontSize:12,color:p.tx2)),
				]),
			),
		]));
		return LayoutBuilder(builder:(ctx,con)=>SingleChildScrollView(
			padding:const EdgeInsets.fromLTRB(18,16,18,32),
			child:con.maxWidth>=900
				?Row(crossAxisAlignment:CrossAxisAlignment.start,children:[Expanded(flex:6,child:left),const SizedBox(width:16),Expanded(flex:4,child:right)])
				:Column(children:[left,const SizedBox(height:16),right]),
		));
	}
	Widget _infoTile(BnvPal p,String k,String v,{Color? col})=>Container(
		padding:const EdgeInsets.symmetric(horizontal:11,vertical:8),
		decoration:BoxDecoration(color:p.srfIn,borderRadius:BorderRadius.circular(10),border:Border.all(color:p.bd)),
		child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.center,children:[
			Text(k,style:TextStyle(fontSize:10.5,color:p.mt),overflow:TextOverflow.ellipsis),
			Text(v,style:monoStyle(size:12.2,weight:FontWeight.w700,color:col??p.tx),overflow:TextOverflow.ellipsis),
		]),
	);
}
