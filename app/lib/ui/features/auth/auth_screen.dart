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
	int _fgStep=0;
	bool _busy=false;
	bool _hidePwd=true;
	bool _hidePwd2=true;
	String _msg='';
	bool _isErr=false;
	final _lgUsr=TextEditingController(text:'owner@blindnav.vn');
	final _lgPwd=TextEditingController(text:'123456');
	final _rgName=TextEditingController();
	final _rgMail=TextEditingController();
	final _rgPhone=TextEditingController();
	final _rgPwd=TextEditingController();
	final _rgPwd2=TextEditingController();
	final _fgMail=TextEditingController(text:'owner@blindnav.vn');
	final _fgOtp=TextEditingController();
	final _fgNew=TextEditingController();
	final _srvCtl=TextEditingController();
	@override
	void initState(){
		super.initState();
		_srvCtl.text=widget.ctrl.api.baseUrl;
		if(widget.ctrl.authNotice.isNotEmpty){
			_msg=widget.ctrl.authNotice;
			_isErr=true;
		}
	}
	@override
	void dispose(){
		for(final c in [_lgUsr,_lgPwd,_rgName,_rgMail,_rgPhone,_rgPwd,_rgPwd2,_fgMail,_fgOtp,_fgNew,_srvCtl]) c.dispose();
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
			final r=await widget.ctrl.api.postJson('/api/auth/login',{'email':_lgUsr.text.trim(),'password':_lgPwd.text});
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
			final r=await widget.ctrl.api.postJson('/api/auth/demo',{});
			await widget.ctrl.setSession('${r['token']}',UserMod.fromJson(Map<String,dynamic>.from(r['user'] as Map)));
		}catch(e){
			_setMsg('$e'.replaceFirst('Exception: ',''),true);
		}finally{
			if(mounted) setState(()=>_busy=false);
		}
	}
	Future<void> _doReg() async{
		if(_rgPwd.text!=_rgPwd2.text){
			_setMsg('Mật khẩu xác nhận không khớp',true);
			return;
		}
		setState(()=>_busy=true);
		try{
			await widget.ctrl.api.setUrl(_srvCtl.text);
			final r=await widget.ctrl.api.postJson('/api/auth/register',{
				'name':_rgName.text.trim(),
				'email':_rgMail.text.trim(),
				'password':_rgPwd.text,
			});
			_setMsg('Đã tạo tài khoản thành công.');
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
				setState((){_fgStep=0;_tab='login';});
				_setMsg('Đổi mật khẩu thành công. Vui lòng đăng nhập.');
			}
		}catch(e){
			_setMsg('$e'.replaceFirst('Exception: ',''),true);
		}finally{
			if(mounted) setState(()=>_busy=false);
		}
	}
	Widget _hero(BnvPal p,bool compact){
		return Padding(
			padding:EdgeInsets.symmetric(horizontal:compact?24:48,vertical:compact?28:40),
			child:Column(
				mainAxisAlignment:MainAxisAlignment.center,
				crossAxisAlignment:CrossAxisAlignment.start,
				children:[
					Row(children:[
						Container(width:34,height:34,decoration:BoxDecoration(gradient:p.logoGrad,borderRadius:BorderRadius.circular(10)),child:const Icon(Icons.visibility_rounded,color:Colors.white,size:19)),
						const SizedBox(width:10),
						Text('BlindNav',style:TextStyle(fontSize:16,fontWeight:FontWeight.w800,color:p.txStrong)),
					]),
					SizedBox(height:compact?18:28),
					RichText(text:TextSpan(
						style:TextStyle(fontSize:compact?32:46,fontWeight:FontWeight.w800,height:1.15,color:p.txStrong),
						children:[
							const TextSpan(text:'Theo dõi và bảo vệ\n'),
							TextSpan(text:'người thân yêu',style:TextStyle(color:p.pri)),
						],
					)),
					const SizedBox(height:16),
					Text(
						'Hệ thống hỗ trợ người khiếm thị di chuyển an toàn hơn, đồng thời cho phép người thân theo dõi camera, vị trí GPS và đàm thoại từ xa.',
						style:TextStyle(fontSize:compact?13.5:15,color:p.mt,height:1.55),
					),
					const SizedBox(height:28),
					Wrap(spacing:28,runSpacing:14,children:[
						_metric(p,'24/7','Giám sát liên tục'),
						_metric(p,'SOS','Cảnh báo vật cản'),
						_metric(p,'AI','Nhận diện trực tiếp'),
					]),
					if(!compact)...[
						const SizedBox(height:44),
						Text('Powered by IoT & AI Technology',style:TextStyle(fontSize:12,color:p.dim)),
					],
				],
			),
		);
	}
	Widget _metric(BnvPal p,String val,String lbl)=>Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
		Text(val,style:TextStyle(fontSize:28,fontWeight:FontWeight.w800,color:p.pri,height:1.1)),
		const SizedBox(height:3),
		Text(lbl,style:TextStyle(fontSize:12.5,color:p.mt)),
	]);
	Widget _formCard(BnvPal p){
		return Center(
			child:SingleChildScrollView(
				padding:const EdgeInsets.symmetric(horizontal:24,vertical:28),
				child:ConstrainedBox(
					constraints:const BoxConstraints(maxWidth:460),
					child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
						Row(mainAxisAlignment:MainAxisAlignment.end,children:[
							IconSqBtn(icon:p.isDark?Icons.light_mode_outlined:Icons.dark_mode_outlined,tooltip:'Đổi giao diện',onTap:widget.ctrl.toggleTheme),
						]),
						const SizedBox(height:14),
						Container(
							padding:const EdgeInsets.all(4),
							decoration:BoxDecoration(color:p.tabBg,borderRadius:BorderRadius.circular(12),border:Border.all(color:p.inBd)),
							child:Row(children:[
								for(final item in const [('login','Đăng nhập'),('reg','Đăng ký')])
									Expanded(child:InkWell(
										borderRadius:BorderRadius.circular(9),
										onTap:()=>setState((){_tab=item.$1;_msg='';}),
										child:Container(
											padding:const EdgeInsets.symmetric(vertical:10),
											decoration:BoxDecoration(color:(_tab==item.$1||(_tab=='forgot'&&item.$1=='login'))?p.tabAct:Colors.transparent,borderRadius:BorderRadius.circular(9)),
											child:Text(item.$2,textAlign:TextAlign.center,style:TextStyle(fontSize:13,fontWeight:FontWeight.w700,color:(_tab==item.$1||(_tab=='forgot'&&item.$1=='login'))?p.txStrong:p.mt)),
										),
									)),
							]),
						),
						const SizedBox(height:22),
						if(_tab=='login')...[
							Text('Chào mừng trở lại',style:TextStyle(fontSize:28,fontWeight:FontWeight.w800,color:p.txStrong)),
							const SizedBox(height:4),
							Text('Đăng nhập để theo dõi thiết bị BlindNav.',style:TextStyle(fontSize:13.5,color:p.mt)),
						]else if(_tab=='reg')...[
							Text('Tạo tài khoản mới',style:TextStyle(fontSize:28,fontWeight:FontWeight.w800,color:p.txStrong)),
							const SizedBox(height:4),
							Text('Mỗi tài khoản tự động kết nối với thiết bị Pi 4 mặc định.',style:TextStyle(fontSize:13.5,color:p.mt)),
						]else...[
							Text('Khôi phục mật khẩu',style:TextStyle(fontSize:26,fontWeight:FontWeight.w800,color:p.txStrong)),
							const SizedBox(height:4),
							Text('Nhập email đã đăng ký để nhận mã xác nhận OTP.',style:TextStyle(fontSize:13.5,color:p.mt)),
						],
						if(_msg.isNotEmpty)...[
							const SizedBox(height:14),
							Container(
								padding:const EdgeInsets.symmetric(horizontal:12,vertical:10),
								decoration:BoxDecoration(color:_isErr?p.dngDim:p.priDim,borderRadius:BorderRadius.circular(10),border:Border.all(color:_isErr?p.dngBd:p.priBd)),
								child:Text(_msg,style:TextStyle(fontSize:12.5,color:_isErr?p.dngTx:p.priTx,fontWeight:FontWeight.w600)),
							),
						],
						const SizedBox(height:18),
						if(_tab=='login')...[
							TextField(controller:_lgUsr,decoration:const InputDecoration(labelText:'Email',hintText:'email@example.com')),
							const SizedBox(height:12),
							TextField(
								controller:_lgPwd,
								obscureText:_hidePwd,
								decoration:InputDecoration(
									labelText:'Mật khẩu',
									suffixIcon:IconButton(onPressed:()=>setState(()=>_hidePwd=!_hidePwd),icon:Icon(_hidePwd?Icons.visibility_off_outlined:Icons.visibility_outlined,size:19,color:p.mt)),
								),
							),
							Align(
								alignment:Alignment.centerRight,
								child:TextButton(onPressed:()=>setState((){_tab='forgot';_msg='';}),child:Text('Quên mật khẩu?',style:TextStyle(color:p.pri,fontWeight:FontWeight.w600,fontSize:12.5))),
							),
							const SizedBox(height:4),
							GradBtn(label:_busy?'Đang đăng nhập...':'Đăng nhập',onTap:_busy?null:_doLogin),
							const SizedBox(height:16),
							Container(
								padding:const EdgeInsets.all(14),
								decoration:BoxDecoration(color:p.priDim,borderRadius:BorderRadius.circular(12),border:Border.all(color:p.priBd)),
								child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
									Text('Truy cập nhanh',style:TextStyle(fontSize:12,fontWeight:FontWeight.w700,color:p.priTx)),
									const SizedBox(height:9),
									SoftBtn(label:'Vào xem nhanh (Demo)',compact:false,icon:Icons.flash_on_rounded,onTap:_busy?null:_doDemo),
								]),
							),
							const SizedBox(height:16),
							Row(mainAxisAlignment:MainAxisAlignment.center,children:[
								Text('Chưa có tài khoản? ',style:TextStyle(fontSize:13,color:p.mt)),
								GestureDetector(onTap:()=>setState((){_tab='reg';_msg='';}),child:Text('Đăng ký ngay',style:TextStyle(fontSize:13,color:p.pri,fontWeight:FontWeight.w700))),
							]),
						]else if(_tab=='reg')...[
							TextField(controller:_rgName,decoration:const InputDecoration(labelText:'Họ và tên',hintText:'Nguyễn Văn A')),
							const SizedBox(height:10),
							TextField(controller:_rgMail,decoration:const InputDecoration(labelText:'Email',hintText:'email@example.com')),
							const SizedBox(height:10),
							TextField(controller:_rgPhone,decoration:const InputDecoration(labelText:'Số điện thoại',hintText:'0912345678')),
							const SizedBox(height:10),
							TextField(
								controller:_rgPwd,
								obscureText:_hidePwd,
								decoration:InputDecoration(labelText:'Mật khẩu',hintText:'Tối thiểu 6 ký tự',suffixIcon:IconButton(onPressed:()=>setState(()=>_hidePwd=!_hidePwd),icon:Icon(_hidePwd?Icons.visibility_off_outlined:Icons.visibility_outlined,size:19,color:p.mt))),
							),
							const SizedBox(height:10),
							TextField(
								controller:_rgPwd2,
								obscureText:_hidePwd2,
								decoration:InputDecoration(labelText:'Xác nhận mật khẩu',hintText:'Nhập lại mật khẩu',suffixIcon:IconButton(onPressed:()=>setState(()=>_hidePwd2=!_hidePwd2),icon:Icon(_hidePwd2?Icons.visibility_off_outlined:Icons.visibility_outlined,size:19,color:p.mt))),
							),
							const SizedBox(height:16),
							GradBtn(label:_busy?'Đang tạo...':'Đăng ký',onTap:_busy?null:_doReg),
							const SizedBox(height:14),
							Row(mainAxisAlignment:MainAxisAlignment.center,children:[
								Text('Đã có tài khoản? ',style:TextStyle(fontSize:13,color:p.mt)),
								GestureDetector(onTap:()=>setState((){_tab='login';_msg='';}),child:Text('Đăng nhập',style:TextStyle(fontSize:13,color:p.pri,fontWeight:FontWeight.w700))),
							]),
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
							TextButton(onPressed:()=>setState((){_tab='login';_msg='';}),child:Text('Quay lại đăng nhập',style:TextStyle(color:p.mt))),
						],
						const SizedBox(height:10),
						ExpansionTile(
							tilePadding:EdgeInsets.zero,
							title:Text('Địa chỉ Backend API',style:TextStyle(fontSize:11.5,fontWeight:FontWeight.w600,color:p.dim)),
							children:[
								TextField(controller:_srvCtl,decoration:const InputDecoration(labelText:'Server URL')),
							],
						),
					]),
				),
			),
		);
	}
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		return Scaffold(
			body:Container(
				width:double.infinity,
				height:double.infinity,
				decoration:BoxDecoration(gradient:RadialGradient(center:const Alignment(-0.6,-0.4),radius:1.25,colors:[p.authBgA,p.authBgB])),
				child:SafeArea(child:LayoutBuilder(builder:(ctx,con){
					if(con.maxWidth>=920){
						return Row(children:[
							Expanded(flex:12,child:_hero(p,false)),
							Container(width:1,color:p.bdSubtle),
							Expanded(flex:10,child:Container(color:p.isDark?const Color(0x88020617):const Color(0x99FFFFFF),child:_formCard(p))),
						]);
					}
					return SingleChildScrollView(child:Column(crossAxisAlignment:CrossAxisAlignment.stretch,children:[
						_hero(p,true),
						Container(color:p.isDark?const Color(0x88020617):const Color(0xB3FFFFFF),child:_formCard(p)),
					]));
				})),
			),
		);
	}
}
