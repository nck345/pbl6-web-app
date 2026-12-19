import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
class BnvPal{
	final bool isDark;
	final Color bg;
	final Color sbBg;
	final Color tbBg;
	final Color srf;
	final Color srf2;
	final Color srfIn;
	final Color bd;
	final Color bdHi;
	final Color tx;
	final Color tx2;
	final Color mt;
	final Color pri;
	final Color pri2;
	final Color ok;
	final Color wrn;
	final Color dng;
	final Color ind;
	const BnvPal({required this.isDark,required this.bg,required this.sbBg,required this.tbBg,required this.srf,required this.srf2,required this.srfIn,required this.bd,required this.bdHi,required this.tx,required this.tx2,required this.mt,required this.pri,required this.pri2,required this.ok,required this.wrn,required this.dng,required this.ind});
	static const dark=BnvPal(
		isDark:true,
		bg:Color(0xFF060A14),
		sbBg:Color(0xEB080D1A),
		tbBg:Color(0xE0070B16),
		srf:Color(0xD80D1426),
		srf2:Color(0xC0141F3A),
		srfIn:Color(0xE0050912),
		bd:Color(0x2B94A3B8),
		bdHi:Color(0x7A22D3EE),
		tx:Color(0xFFF8FAFC),
		tx2:Color(0xFFCBD5E1),
		mt:Color(0xFF8BA0BD),
		pri:Color(0xFF22D3EE),
		pri2:Color(0xFF2563EB),
		ok:Color(0xFF10B981),
		wrn:Color(0xFFF59E0B),
		dng:Color(0xFFEF4444),
		ind:Color(0xFF818CF8),
	);
	static const light=BnvPal(
		isDark:false,
		bg:Color(0xFFEEF4FF),
		sbBg:Color(0xF0FFFFFF),
		tbBg:Color(0xE8FFFFFF),
		srf:Color(0xECFFFFFF),
		srf2:Color(0xFFF1F5FF),
		srfIn:Color(0xFFF8FAFF),
		bd:Color(0x1E0F172A),
		bdHi:Color(0x6B0284C7),
		tx:Color(0xFF0F172A),
		tx2:Color(0xFF334155),
		mt:Color(0xFF64748B),
		pri:Color(0xFF0284C7),
		pri2:Color(0xFF2563EB),
		ok:Color(0xFF059669),
		wrn:Color(0xFFD97706),
		dng:Color(0xFFDC2626),
		ind:Color(0xFF4F46E5),
	);
	static BnvPal of(BuildContext ctx)=>Theme.of(ctx).brightness==Brightness.dark?dark:light;
	LinearGradient get priGrad=>const LinearGradient(colors:[Color(0xFF0891B2),Color(0xFF2563EB)],begin:Alignment.topLeft,end:Alignment.bottomRight);
}
TextStyle monoStyle({double size=12,FontWeight weight=FontWeight.w600,Color? color})=>GoogleFonts.jetBrainsMono(fontSize:size,fontWeight:weight,color:color);
ThemeData buildTheme(bool dark){
	final p=dark?BnvPal.dark:BnvPal.light;
	final base=dark?ThemeData.dark(useMaterial3:true):ThemeData.light(useMaterial3:true);
	final fam=GoogleFonts.inter().fontFamily;
	final txt=base.textTheme.apply(fontFamily:fam,bodyColor:p.tx,displayColor:p.tx);
	return base.copyWith(
		scaffoldBackgroundColor:p.bg,
		colorScheme:ColorScheme.fromSeed(seedColor:p.pri,brightness:dark?Brightness.dark:Brightness.light,surface:p.srf,primary:p.pri,secondary:p.pri2,error:p.dng),
		textTheme:txt,
		dividerColor:p.bd,
		inputDecorationTheme:InputDecorationTheme(
			filled:true,
			fillColor:p.srfIn,
			contentPadding:const EdgeInsets.symmetric(horizontal:12,vertical:10),
			labelStyle:TextStyle(color:p.mt,fontSize:12,fontWeight:FontWeight.w600),
			hintStyle:TextStyle(color:p.mt.withValues(alpha:0.7),fontSize:12.5),
			enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(9),borderSide:BorderSide(color:p.bd)),
			focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(9),borderSide:BorderSide(color:p.pri,width:1.4)),
			border:OutlineInputBorder(borderRadius:BorderRadius.circular(9),borderSide:BorderSide(color:p.bd)),
		),
	);
}
