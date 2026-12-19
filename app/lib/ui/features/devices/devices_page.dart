import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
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
	List<DevMod> _devs=[];
	List<RelMod> _rels=[];
	String _invCode='BNV-8492-XK';
	String _invPerm='Xem GPS + Nhận SOS';
	final _pairCtl=TextEditingController();
	String _tokOut='';
	@override
	void initState(){
		super.initState();
		_load();
	}
	@override
	void dispose(){
		_pairCtl.dispose();
		super.dispose();
	}
	Future<void> _load() async{
		try{
			final r=await widget.ctrl.api.getJson('/api/devices');
			_devs=((r['devices'] as List?)??[]).whereType<Map>().map((e)=>DevMod.fromJson(Map<String,dynamic>.from(e))).toList();
			_rels=((r['relatives'] as List?)??[]).whereType<Map>().map((e)=>RelMod.fromJson(Map<String,dynamic>.from(e))).toList();
			if(r['invite'] is Map){
				_invCode='${r['invite']['code']??_invCode}';
				_invPerm='${r['invite']['permission']??_invPerm}';
			}
			if(mounted) setState((){});
		}catch(_){}
	}
	Future<void> _pair() async{
		final code=_pairCtl.text.trim();
		if(code.isEmpty) return;
		try{
			final r=await widget.ctrl.api.postJson('/api/devices/pair',{'pairing_code':code});
			_pairCtl.clear();
			_tokOut='${r['device_token']??r['token']??''}';
			await _load();
			if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Đã ghép nối thiết bị $code')));
		}catch(e){
			if(mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Lỗi: $e')));
		}
	}
	Future<void> _rotTok(DevMod d,{bool clear=false}) async{
		try{
			final r=await widget.ctrl.api.postJson('/api/devices/${d.deviceId}/token',{'clear':clear});
			setState(()=>_tokOut='${r['device_token']??''}');
			await _load();
		}catch(_){}
	}
	Future<void> _newInvite() async{
		try{
			final r=await widget.ctrl.api.postJson('/api/invites',{'permission':_invPerm});
			setState(()=>_invCode='${r['code']}');
		}catch(_){}
	}
	Future<void> _delRel(int id) async{
		await widget.ctrl.api.delJson('/api/relatives/$id');
		await _load();
	}
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		final dev=_devs.isNotEmpty?_devs.first:const DevMod(deviceId:'BlindNav-Pi4-01',name:'BlindNav-Pi4-01',pairingCode:'PI4-7392-AB',firmware:'v2.3.1',netLabel:'Wi-Fi / 4G',rssi:-58,online:true,hasToken:false,lastSeenS:2);
		final left=Column(children:[
			GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
				CardHead(title:'Thiết bị đã ghép nối (Pi 4)',actions:[TagPill(dev.online?'ONLINE':'OFFLINE',tone:dev.online?'ok':'wrn')]),
				GridView.count(
					shrinkWrap:true,
					physics:const NeverScrollableScrollPhysics(),
					crossAxisCount:2,crossAxisSpacing:8,mainAxisSpacing:8,childAspectRatio:2.7,
					children:[
						_infoTile(p,'Tên / Mã phần cứng',dev.name),
						_infoTile(p,'Trạng thái Cloud','${dev.online?'ONLINE':'Chờ kết nối'} · ${dev.netLabel}',col:dev.online?p.ok:p.wrn),
						_infoTile(p,'Lần cuối gửi tín hiệu','${dev.lastSeenS} giây trước'),
						_infoTile(p,'Cường độ sóng', '${dev.rssi} dBm · FW ${dev.firmware}'),
					],
				),
				const SizedBox(height:12),
				Row(children:[
					Expanded(child:TextField(controller:_pairCtl,decoration:const InputDecoration(labelText:'Nhập mã ghép nối (VD: PI4-7392-AB)'))),
					const SizedBox(width:8),
					SoftBtn(label:'Xác nhận ghép nối',tone:'ok',compact:false,onTap:_pair),
				]),
				const SizedBox(height:10),
				Wrap(spacing:8,runSpacing:6,children:[
					SoftBtn(label:dev.hasToken?'Đổi Device Token':'Bật Device Token',icon:Icons.key,onTap:()=>_rotTok(dev)),
					if(dev.hasToken) SoftBtn(label:'Tắt xác thực token',tone:'dng',onTap:()=>_rotTok(dev,clear:true)),
				]),
				if(_tokOut.isNotEmpty)...[
					const SizedBox(height:8),
					SelectableText('Token cho config.yaml trên Pi 4: $_tokOut',style:monoStyle(size:11,color:p.pri)),
				],
			])),
			const SizedBox(height:16),
			GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
				CardHead(title:'Danh sách người thân đang liên kết',actions:[TagPill('${_rels.length} người',tone:'inf')]),
				for(final r in _rels)
					Container(
						padding:const EdgeInsets.symmetric(vertical:10),
						decoration:BoxDecoration(border:Border(bottom:BorderSide(color:p.bd))),
						child:Row(children:[
							Expanded(flex:3,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
								Text(r.name,style:TextStyle(fontWeight:FontWeight.w700,fontSize:13,color:p.tx)),
								Text(r.email,style:monoStyle(size:11,color:p.mt)),
							])),
							Expanded(flex:3,child:Text(r.perm,style:TextStyle(fontSize:12,color:p.tx2))),
							TagPill(r.status,tone:'ok'),
							const SizedBox(width:8),
							SoftBtn(label:'Hủy',tone:'dng',onTap:()=>_delRel(r.id)),
						]),
					),
			])),
		]);
		final right=GlassCard(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
			CardHead(title:'Mời người thân (Mã & QR)',actions:[SoftBtn(label:'Tạo mã mới',onTap:_newInvite)]),
			Text('Gửi mã này cho người thân khi đăng ký tài khoản để theo dõi vị trí, nhận cảnh báo SOS và đàm thoại.',style:TextStyle(fontSize:12,color:p.mt)),
			const SizedBox(height:14),
			Center(child:Container(
				padding:const EdgeInsets.all(10),
				decoration:BoxDecoration(color:Colors.white,borderRadius:BorderRadius.circular(14)),
				child:QrImageView(data:_invCode,size:132,backgroundColor:Colors.white),
			)),
			const SizedBox(height:12),
			Container(
				padding:const EdgeInsets.symmetric(vertical:10,horizontal:14),
				decoration:BoxDecoration(color:p.srfIn,borderRadius:BorderRadius.circular(11),border:Border.all(color:p.pri)),
				child:Text(_invCode,textAlign:TextAlign.center,style:monoStyle(size:19,weight:FontWeight.w800,color:p.pri)),
			),
			const SizedBox(height:12),
			DropdownButtonFormField<String>(
				initialValue:_invPerm,
				decoration:const InputDecoration(labelText:'Quyền mặc định khi tham gia'),
				items:const [
					DropdownMenuItem(value:'Xem GPS + Nhận SOS',child:Text('Xem GPS + Nhận SOS')),
					DropdownMenuItem(value:'Toàn quyền (GPS + PTT + SOS)',child:Text('Toàn quyền (GPS + PTT + SOS)')),
					DropdownMenuItem(value:'Quản trị (Đổi cài đặt)',child:Text('Quản trị (Đổi cài đặt)')),
				],
				onChanged:(v)=>setState(()=>_invPerm=v??_invPerm),
			),
			const SizedBox(height:10),
			GradBtn(label:'Sao chép mã mời',icon:Icons.copy,onTap:(){
				Clipboard.setData(ClipboardData(text:_invCode));
				ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text('Đã sao chép $_invCode')));
			}),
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
