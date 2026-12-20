import 'dart:convert';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/app_models.dart';
class ApiSvc{
	String baseUrl=def_url();
	String token='';
	void Function(String msg)? onAuthExpired;
	Future<void> init() async{
		final sp=await SharedPreferences.getInstance();
		final sv=sp.getString('bnv_url');
		if(sv!=null&&sv.trim().isNotEmpty) baseUrl=sv.trim().replaceAll(RegExp(r'/+$'),'');
		token=sp.getString('bnv_tok')??'';
	}
	Future<void> setUrl(String raw) async{
		var u=raw.trim().replaceAll(RegExp(r'/+$'),'');
		if(u.isNotEmpty&&!u.startsWith('http://')&&!u.startsWith('https://')) u='http://$u';
		if(u.isEmpty) u=def_url();
		baseUrl=u;
		final sp=await SharedPreferences.getInstance();
		await sp.setString('bnv_url',u);
	}
	Future<void> setTok(String tok) async{
		token=tok;
		final sp=await SharedPreferences.getInstance();
		await sp.setString('bnv_tok',tok);
	}
	String get wsBase{
		if(baseUrl.startsWith('https://')) return 'wss://${baseUrl.substring(8)}';
		if(baseUrl.startsWith('http://')) return 'ws://${baseUrl.substring(7)}';
		return 'ws://$baseUrl';
	}
	String absUrl(String path){
		if(path.startsWith('http://')||path.startsWith('https://')) return path;
		return '$baseUrl$path';
	}
	Map<String,String> _hdr([bool json=true]){
		final h=<String,String>{};
		if(json) h['Content-Type']='application/json';
		if(token.isNotEmpty) h['Authorization']='Bearer $token';
		return h;
	}
	bool _isAuthRoute(String path)=>path.startsWith('/api/auth/login')||path.startsWith('/api/auth/register')||path.startsWith('/api/auth/demo')||path.startsWith('/api/auth/forgot')||path.startsWith('/api/auth/reset')||path.startsWith('/api/auth/logout');
	void _chkUnauth(String path,int code,Map<String,dynamic> dat){
		if(code==401&&token.isNotEmpty&&!_isAuthRoute(path)){
			onAuthExpired?.call('${dat['detail']??'Phiên đăng nhập đã kết thúc.'}');
		}
	}
	Future<Map<String,dynamic>> getJson(String path) async{
		final res=await http.get(Uri.parse('$baseUrl$path'),headers:_hdr(false)).timeout(const Duration(seconds:8));
		final dat=_dec(res.body);
		_chkUnauth(path,res.statusCode,dat);
		if(res.statusCode>=400) throw Exception('${dat['detail']??'HTTP ${res.statusCode}'}');
		return dat;
	}
	Future<Map<String,dynamic>> postJson(String path,[Map<String,dynamic>? body]) async{
		final res=await http.post(Uri.parse('$baseUrl$path'),headers:_hdr(),body:jsonEncode(body??{})).timeout(const Duration(seconds:10));
		final dat=_dec(res.body);
		_chkUnauth(path,res.statusCode,dat);
		if(res.statusCode>=400) throw Exception('${dat['detail']??'HTTP ${res.statusCode}'}');
		return dat;
	}
	Future<Map<String,dynamic>> putJson(String path,Map<String,dynamic> body) async{
		final res=await http.put(Uri.parse('$baseUrl$path'),headers:_hdr(),body:jsonEncode(body)).timeout(const Duration(seconds:10));
		final dat=_dec(res.body);
		_chkUnauth(path,res.statusCode,dat);
		if(res.statusCode>=400) throw Exception('${dat['detail']??'HTTP ${res.statusCode}'}');
		return dat;
	}
	Future<Map<String,dynamic>> delJson(String path) async{
		final res=await http.delete(Uri.parse('$baseUrl$path'),headers:_hdr(false)).timeout(const Duration(seconds:8));
		final dat=_dec(res.body);
		_chkUnauth(path,res.statusCode,dat);
		if(res.statusCode>=400) throw Exception('${dat['detail']??'HTTP ${res.statusCode}'}');
		return dat;
	}
	Future<Uint8List?> getSnap() async{
		try{
			final ts=DateTime.now().millisecondsSinceEpoch;
			final res=await http.get(Uri.parse('$baseUrl/api/snapshot.jpg?t=$ts'),headers:_hdr(false)).timeout(const Duration(seconds:3));
			if(res.statusCode==401&&token.isNotEmpty){
				final dat=_dec(res.body);
				onAuthExpired?.call('${dat['detail']??'Tài khoản đang được sử dụng trên một thiết bị khác.'}');
				return null;
			}
			if(res.statusCode==200&&res.bodyBytes.length>100) return res.bodyBytes;
		}catch(_){}
		return null;
	}
	WebSocketChannel openTel()=>WebSocketChannel.connect(Uri.parse('$wsBase/ws/tel?token=${Uri.encodeComponent(token)}'));
	WebSocketChannel openPtt()=>WebSocketChannel.connect(Uri.parse('$wsBase/ws/ptt?token=${Uri.encodeComponent(token)}'));
	Map<String,dynamic> _dec(String raw){
		try{
			final x=jsonDecode(raw);
			return x is Map?Map<String,dynamic>.from(x):<String,dynamic>{'data':x};
		}catch(_){
			return <String,dynamic>{'detail':raw};
		}
	}
}
