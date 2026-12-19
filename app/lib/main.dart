import 'package:flutter/material.dart';
import 'ui/core/app_theme.dart';
import 'ui/core/hub_ctrl.dart';
import 'ui/features/auth/auth_screen.dart';
import 'ui/features/shell/hub_shell.dart';
void main(){
	WidgetsFlutterBinding.ensureInitialized();
	runApp(const BlindNavApp());
}
class BlindNavApp extends StatefulWidget{
	const BlindNavApp({super.key});
	@override
	State<BlindNavApp> createState()=>_BlindNavAppState();
}
class _BlindNavAppState extends State<BlindNavApp>{
	final HubCtrl _ctrl=HubCtrl();
	@override
	void initState(){
		super.initState();
		_ctrl.init();
	}
	@override
	void dispose(){
		_ctrl.dispose();
		super.dispose();
	}
	@override
	Widget build(BuildContext context){
		return ListenableBuilder(
			listenable:_ctrl,
			builder:(ctx,_)=>MaterialApp(
				title:'BlindNav Care',
				debugShowCheckedModeBanner:false,
				theme:buildTheme(false),
				darkTheme:buildTheme(true),
				themeMode:_ctrl.isDark?ThemeMode.dark:ThemeMode.light,
				home:!_ctrl.ready
					?const Scaffold(body:Center(child:CircularProgressIndicator()))
					:(_ctrl.user==null?AuthScreen(ctrl:_ctrl):HubShell(ctrl:_ctrl)),
			),
		);
	}
}
