import 'package:flutter/material.dart';
import '../../../data/models/app_models.dart';
import '../../core/app_theme.dart';
import '../../core/hub_ctrl.dart';
import '../../core/shared_widgets.dart';
class AuthScreen extends StatefulWidget{
	final HubCtrl ctrl;
	const AuthScreen({super.key,required this.ctrl});
	@override
	State<AuthScreen> createState()=>_AuthScreenState();
}
class _AuthScreenState extends State<AuthScreen>{
	String _tab='login';
	String _role='owner';
	String _regRole='owner';
	int _fgStep=0;
	bool _busy=false;
	String _msg='';
	bool _isErr=false;
	final _lgUsr=TextEditingController(text:'owner@blindnav.vn');
	final _lgPwd=TextEditingController(text:'123456');
	final _rgName=TextEditingController();
	final _rgMail=TextEditingController();
	final _rgPwd=TextEditingController();
	final _rgCode=TextEditingController();
	final _fgMail=TextEditingController(text:'owner@blindnav.vn');
	final _fgOtp=TextEditingController();
	final _fgNew=TextEditingController();
	final _srvCtl=TextEditingController();
	@override
	void initState(){
		super.initState();
		_srvCtl.text=widget.ctrl.api.baseUrl;
	}
	@override
	void dispose(){
		_lgUsr.dispose();
		_lgPwd.dispose();
		_rgName.dispose();
		_rgMail.dispose();
		_rgPwd.dispose();
		_rgCode.dispose();
		_fgMail.dispose();
		_fgOtp.dispose();
		_fgNew.dispose();
		_srvCtl.dispose();
		super.dispose();
	}
	void _setMsg(String txt,[bool err=false]){
		setState((){
			_msg=txt;
			_isErr=err;
		});
	}
	Future<void> _doLogin() async{
		setState(()=>_busy=true);
		try{
			await widget.ctrl.api.setUrl(_srvCtl.text);
			final r=await widget.ctrl.api.postJson('/api/auth/login',{'email':_lgUsr.text.trim(),'password':_lgPwd.text,'role':_role});
			await widget.ctrl.setSession('${r['token']}',UserMod.fromJson(Map<String,dynamic>.from(r['user'] as Map)));
		}catch(e){
			_setMsg('$e'.replaceFirst('Exception: ',''),true);
		}finally{
			if(mounted) setState(()=>_busy=false);
		}
	}
	Future<void> _doDemo() async{
		setState(()=>_busy=true);
		try{
			await widget.ctrl.api.setUrl(_srvCtl.text);
			final r=await widget.ctrl.api.postJson('/api/auth/demo',{'role':_role});
			await widget.ctrl.setSession('${r['token']}',UserMod.fromJson(Map<String,dynamic>.from(r['user'] as Map)));
		}catch(e){
			_setMsg('$e'.replaceFirst('Exception: ',''),true);
		}finally{
			if(mounted) setState(()=>_busy=false);
		}
	}
	Future<void> _doReg() async{
		setState(()=>_busy=true);
		try{
			await widget.ctrl.api.setUrl(_srvCtl.text);
			final r=await widget.ctrl.api.postJson('/api/auth/register',{
				'name':_rgName.text.trim(),
				'email':_rgMail.text.trim(),
				'password':_rgPwd.text,
				'role':_regRole,
				'invite_code':_rgCode.text.trim(),
			});
			_setMsg('Đã tạo tài khoản thành công. Đang vào hệ thống...');
			await widget.ctrl.setSession('${r['token']}',UserMod.fromJson(Map<String,dynamic>.from(r['user'] as Map)));
		}catch(e){
			_setMsg('$e'.replaceFirst('Exception: ',''),true);
		}finally{
			if(mounted) setState(()=>_busy=false);
		}
	}
	Future<void> _doForgot() async{
		setState(()=>_busy=true);
		try{
			await widget.ctrl.api.setUrl(_srvCtl.text);
			if(_fgStep==0){
				final r=await widget.ctrl.api.postJson('/api/auth/forgot',{'email':_fgMail.text.trim()});
				setState(()=>_fgStep=1);
				_setMsg('${r['message']} (OTP demo: ${r['demo_otp']})');
			}else{
				await widget.ctrl.api.postJson('/api/auth/reset',{'email':_fgMail.text.trim(),'otp':_fgOtp.text.trim(),'new_password':_fgNew.text});
				setState(()=>_fgStep=0);
				_setMsg('Đổi mật khẩu thành công. Vui lòng đăng nhập.');
			}
		}catch(e){
			_setMsg('$e'.replaceFirst('Exception: ',''),true);
		}finally{
			if(mounted) setState(()=>_busy=false);
		}
	}
	Widget _rolePick(String val,ValueChanged<String> onChg,String aTitle,String aSub,String bTitle,String bSub){
		final p=BnvPal.of(context);
		Widget opt(String k,String t,String s){
			final act=val==k;
			return Expanded(child:InkWell(
				borderRadius:BorderRadius.circular(11),
				onTap:()=>onChg(k),
				child:Container(
					padding:const EdgeInsets.all(10),
					decoration:BoxDecoration(color:act?p.pri.withValues(alpha:0.12):p.srfIn,borderRadius:BorderRadius.circular(11),border:Border.all(color:act?p.pri:p.bd)),
					child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
						Text(t,style:TextStyle(fontSize:12,fontWeight:FontWeight.w700,color:p.tx)),
						const SizedBox(height:2),
						Text(s,style:TextStyle(fontSize:10.5,color:p.mt)),
					]),
				),
			));
		}
		return Row(children:[opt('owner',aTitle,aSub),const SizedBox(width:8),opt('caregiver',bTitle,bSub)]);
	}
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		return Scaffold(
			body:Container(
				width:double.infinity,
				height:double.infinity,
				decoration:BoxDecoration(
					gradient:RadialGradient(center:const Alignment(-0.7,-0.8),radius:1.2,colors:[p.pri.withValues(alpha:0.12),p.bg]),
				),
				child:Center(
					child:SingleChildScrollView(
						padding:const EdgeInsets.all(18),
						child:ConstrainedBox(
							constraints:const BoxConstraints(maxWidth:450),
							child:GlassCard(
								padding:const EdgeInsets.all(24),
								child:Column(
									crossAxisAlignment:CrossAxisAlignment.stretch,
									children:[
										Row(children:[
											Container(
												width:40,height:40,
												decoration:BoxDecoration(gradient:p.priGrad,borderRadius:BorderRadius.circular(11)),
												child:const Icon(Icons.visibility_rounded,color:Colors.white,size:22),
											),
											const SizedBox(width:10),
											Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
												Row(children:[
													Text('BlindNav Care',style:TextStyle(fontSize:16,fontWeight:FontWeight.w800,color:p.tx)),
													const SizedBox(width:6),
													const TagPill('v5.0',tone:'inf'),
												]),
												Text('Hệ thống hỗ trợ & giám sát Pi 4',style:TextStyle(fontSize:11,color:p.mt)),
											])),
											IconButton(onPressed:widget.ctrl.toggleTheme,icon:Icon(p.isDark?Icons.light_mode_outlined:Icons.dark_mode_outlined,color:p.tx2)),
										]),
										const SizedBox(height:14),
										Container(
											padding:const EdgeInsets.all(4),
											decoration:BoxDecoration(color:p.srfIn,borderRadius:BorderRadius.circular(11),border:Border.all(color:p.bd)),
											child:Row(children:[
												for(final item in const [('login','Đăng nhập'),('reg','Đăng ký'),('forgot','Quên MK')])
													Expanded(child:InkWell(
														borderRadius:BorderRadius.circular(8),
														onTap:()=>setState((){_tab=item.$1;_msg='';}),
														child:Container(
															padding:const EdgeInsets.symmetric(vertical:8),
															decoration:BoxDecoration(gradient:_tab==item.$1?p.priGrad:null,borderRadius:BorderRadius.circular(8)),
															child:Text(item.$2,textAlign:TextAlign.center,style:TextStyle(fontSize:12,fontWeight:FontWeight.w700,color:_tab==item.$1?Colors.white:p.mt)),
														),
													)),
											]),
										),
										if(_msg.isNotEmpty)...[
											const SizedBox(height:12),
											Container(
												padding:const EdgeInsets.symmetric(horizontal:11,vertical:9),
												decoration:BoxDecoration(color:(_isErr?p.dng:p.ok).withValues(alpha:0.14),borderRadius:BorderRadius.circular(9),border:Border.all(color:(_isErr?p.dng:p.ok).withValues(alpha:0.35))),
												child:Text(_msg,style:TextStyle(fontSize:12,color:_isErr?p.dng:p.ok,fontWeight:FontWeight.w600)),
											),
										],
										const SizedBox(height:14),
										if(_tab=='login')...[
											TextField(controller:_lgUsr,decoration:const InputDecoration(labelText:'Email hoặc Số điện thoại')),
											const SizedBox(height:10),
											TextField(controller:_lgPwd,obscureText:true,decoration:const InputDecoration(labelText:'Mật khẩu')),
											const SizedBox(height:10),
											_rolePick(_role,(v)=>setState(()=>_role=v),'Người dùng thiết bị','Chủ sở hữu Pi 4','Người thân / Giám hộ','Theo dõi & SOS'),
											const SizedBox(height:14),
											GradBtn(label:_busy?'Đang đăng nhập...':'Đăng nhập vào Hub',onTap:_busy?null:_doLogin),
											const SizedBox(height:10),
											Row(children:[Expanded(child:Divider(color:p.bd)),Padding(padding:const EdgeInsets.symmetric(horizontal:8),child:Text('hoặc',style:TextStyle(fontSize:11,color:p.mt))),Expanded(child:Divider(color:p.bd))]),
											const SizedBox(height:10),
											SoftBtn(label:'Vào xem nhanh (Chế độ Demo)',compact:false,onTap:_busy?null:_doDemo),
										]else if(_tab=='reg')...[
											_rolePick(_regRole,(v)=>setState(()=>_regRole=v),'Tài khoản Người dùng','Ghép nối hộp đeo Pi 4','Tài khoản Người thân','Nhập mã mời theo dõi'),
											const SizedBox(height:10),
											TextField(controller:_rgName,decoration:const InputDecoration(labelText:'Họ và tên')),
											const SizedBox(height:10),
											TextField(controller:_rgMail,decoration:const InputDecoration(labelText:'Email / SĐT')),
											const SizedBox(height:10),
											TextField(controller:_rgPwd,obscureText:true,decoration:const InputDecoration(labelText:'Mật khẩu (tối thiểu 6 ký tự)')),
											if(_regRole=='caregiver')...[const SizedBox(height:10),TextField(controller:_rgCode,decoration:const InputDecoration(labelText:'Mã mời liên kết (VD: BNV-8492-XK)'))],
											const SizedBox(height:14),
											GradBtn(label:_busy?'Đang tạo...':'Tạo tài khoản',onTap:_busy?null:_doReg),
										]else...[
											TextField(controller:_fgMail,decoration:const InputDecoration(labelText:'Email đã đăng ký')),
											if(_fgStep==1)...[
												const SizedBox(height:10),
												TextField(controller:_fgOtp,decoration:const InputDecoration(labelText:'Mã OTP (6 số)')),
												const SizedBox(height:10),
												TextField(controller:_fgNew,obscureText:true,decoration:const InputDecoration(labelText:'Mật khẩu mới')),
											],
											const SizedBox(height:14),
											GradBtn(label:_fgStep==0?'Gửi mã OTP khôi phục':'Đặt lại mật khẩu',onTap:_busy?null:_doForgot),
										],
										const SizedBox(height:14),
										ExpansionTile(
											tilePadding:EdgeInsets.zero,
											title:Text('Địa chỉ Backend API',style:TextStyle(fontSize:11.5,fontWeight:FontWeight.w600,color:p.mt)),
											children:[
												TextField(controller:_srvCtl,decoration:const InputDecoration(labelText:'Server URL (VD: http://192.168.1.10:8088)')),
											],
										),
									],
								),
							),
						),
					),
				),
			),
		);
	}
}
