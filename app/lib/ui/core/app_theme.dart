import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
class BnvPal{
	final bool isDark;
	final Color bg;
	final Color shell;
	final Color sbBg;
	final Color srf;
	final Color srfHover;
	final Color srfIn;
	final Color pillBg;
	final Color bdSubtle;
	final Color bd;
	final Color inBd;
	final Color txStrong;
	final Color tx;
	final Color mt;
	final Color dim;
	final Color pri;
	final Color priDim;
	final Color priBd;
	final Color priTx;
	final Color priBtnFg;
	final Color ok;
	final Color wrn;
	final Color dng;
	final Color dngDim;
	final Color dngBd;
	final Color dngTx;
	final Color info;
	final Color infoDim;
	final Color tabBg;
	final Color tabAct;
	final Color authBgA;
	final Color authBgB;
	const BnvPal({
		required this.isDark,
		required this.bg,
		required this.shell,
		required this.sbBg,
		required this.srf,
		required this.srfHover,
		required this.srfIn,
		required this.pillBg,
		required this.bdSubtle,
		required this.bd,
		required this.inBd,
		required this.txStrong,
		required this.tx,
		required this.mt,
		required this.dim,
		required this.pri,
		required this.priDim,
		required this.priBd,
		required this.priTx,
		required this.priBtnFg,
		required this.ok,
		required this.wrn,
		required this.dng,
		required this.dngDim,
		required this.dngBd,
		required this.dngTx,
		required this.info,
		required this.infoDim,
		required this.tabBg,
		required this.tabAct,
		required this.authBgA,
		required this.authBgB,
	});
	static const light=BnvPal(
		isDark:false,
		bg:Color(0xFFF0F4F8),
		shell:Color(0xFFE8EEF5),
		sbBg:Color(0xEBFFFFFF),
		srf:Color(0xEBFFFFFF),
		srfHover:Color(0xFFF8FAFC),
		srfIn:Color(0xFFFFFFFF),
		pillBg:Color(0xCCF0F4F8),
		bdSubtle:Color(0xCCC8D7E6),
		bd:Color(0xE6C8D7E6),
		inBd:Color(0xFFCBD5E1),
		txStrong:Color(0xFF0F172A),
		tx:Color(0xFF1E293B),
		mt:Color(0xFF475569),
		dim:Color(0xFF64748B),
		pri:Color(0xFF059669),
		priDim:Color(0x1F059669),
		priBd:Color(0x4D059669),
		priTx:Color(0xFF065F46),
		priBtnFg:Color(0xFFFFFFFF),
		ok:Color(0xFF059669),
		wrn:Color(0xFFD97706),
		dng:Color(0xFFDC2626),
		dngDim:Color(0x14DC2626),
		dngBd:Color(0x40DC2626),
		dngTx:Color(0xFF991B1B),
		info:Color(0xFF2563EB),
		infoDim:Color(0x1F3B82F6),
		tabBg:Color(0xFFE2E8F0),
		tabAct:Color(0xFFFFFFFF),
		authBgA:Color(0xFFD1FAE5),
		authBgB:Color(0xFFF0F4F8),
	);
	static const dark=BnvPal(
		isDark:true,
		bg:Color(0xFF020617),
		shell:Color(0xFF030712),
		sbBg:Color(0xCC020617),
		srf:Color(0x8C111827),
		srfHover:Color(0xB3111827),
		srfIn:Color(0xFF050A14),
		pillBg:Color(0x80020617),
		bdSubtle:Color(0xB31F2937),
		bd:Color(0xD91F2937),
		inBd:Color(0xFF1F2937),
		txStrong:Color(0xFFF1F5F9),
		tx:Color(0xFFE5E7EB),
		mt:Color(0xFF94A3B8),
		dim:Color(0xFF64748B),
		pri:Color(0xFF10B981),
		priDim:Color(0x2E10B981),
		priBd:Color(0x4010B981),
		priTx:Color(0xFFD1FAE5),
		priBtnFg:Color(0xFF052E2B),
		ok:Color(0xFF34D399),
		wrn:Color(0xFFFBBF24),
		dng:Color(0xFFF85149),
		dngDim:Color(0x24EF4444),
		dngBd:Color(0x40EF4444),
		dngTx:Color(0xFFFECACA),
		info:Color(0xFF93C5FD),
		infoDim:Color(0x1F3B82F6),
		tabBg:Color(0xFF111827),
		tabAct:Color(0xFF0F172A),
		authBgA:Color(0xFF083344),
		authBgB:Color(0xFF020617),
	);
	static BnvPal of(BuildContext ctx)=>Theme.of(ctx).brightness==Brightness.dark?dark:light;
	LinearGradient get logoGrad=>const LinearGradient(colors:[Color(0xFF34D399),Color(0xFF047857)],begin:Alignment.topLeft,end:Alignment.bottomRight);
	List<BoxShadow> get cardShadow=>isDark?const []:const [BoxShadow(color:Color(0x0F0F172A),blurRadius:8,offset:Offset(0,2))];
}
TextStyle monoStyle({double size=12,FontWeight weight=FontWeight.w600,Color? color})=>GoogleFonts.jetBrainsMono(fontSize:size,fontWeight:weight,color:color);
ThemeData buildTheme(bool dark){
	final p=dark?BnvPal.dark:BnvPal.light;
	final base=dark?ThemeData.dark(useMaterial3:true):ThemeData.light(useMaterial3:true);
	final fam=GoogleFonts.inter().fontFamily;
	final txt=base.textTheme.apply(fontFamily:fam,bodyColor:p.tx,displayColor:p.txStrong);
	return base.copyWith(
		scaffoldBackgroundColor:p.shell,
		colorScheme:ColorScheme.fromSeed(seedColor:p.pri,brightness:dark?Brightness.dark:Brightness.light,surface:p.srf,primary:p.pri,secondary:p.info,error:p.dng),
		textTheme:txt,
		dividerColor:p.bdSubtle,
		switchTheme:SwitchThemeData(
			thumbColor:WidgetStateProperty.all(Colors.white),
			trackColor:WidgetStateProperty.resolveWith((s)=>s.contains(WidgetState.selected)?p.pri:(dark?const Color(0xE61F2937):const Color(0xFFCBD5E1))),
			trackOutlineColor:WidgetStateProperty.all(Colors.transparent),
		),
		inputDecorationTheme:InputDecorationTheme(
			filled:true,
			fillColor:p.srfIn,
			contentPadding:const EdgeInsets.symmetric(horizontal:13,vertical:11),
			labelStyle:TextStyle(color:p.mt,fontSize:12.5,fontWeight:FontWeight.w600,fontFamily:fam),
			hintStyle:TextStyle(color:p.dim,fontSize:12.5,fontFamily:fam),
			enabledBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(10),borderSide:BorderSide(color:p.inBd)),
			focusedBorder:OutlineInputBorder(borderRadius:BorderRadius.circular(10),borderSide:BorderSide(color:p.pri,width:1.4)),
			border:OutlineInputBorder(borderRadius:BorderRadius.circular(10),borderSide:BorderSide(color:p.inBd)),
		),
	);
}
