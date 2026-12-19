import 'dart:math';
import 'package:flutter/material.dart';
import '../../data/models/app_models.dart';
import '../../data/services/ptt_svc.dart';
import 'app_theme.dart';
class GlassCard extends StatelessWidget{
	final Widget child;
	final EdgeInsetsGeometry padding;
	const GlassCard({super.key,required this.child,this.padding=const EdgeInsets.all(16)});
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		return Container(
			padding:padding,
			decoration:BoxDecoration(
				color:p.srf,
				borderRadius:BorderRadius.circular(15),
				border:Border.all(color:p.bd),
				boxShadow:[BoxShadow(color:Colors.black.withValues(alpha:p.isDark?0.36:0.06),blurRadius:24,offset:const Offset(0,10))],
			),
			child:child,
		);
	}
}
class TagPill extends StatelessWidget{
	final String label;
	final String tone;
	final bool dot;
	const TagPill(this.label,{super.key,this.tone='def',this.dot=false});
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		Color fg=p.tx2;
		Color bg=p.srf2;
		Color bd=p.bd;
		if(tone=='ok'){
			fg=p.ok;
			bg=p.ok.withValues(alpha:0.14);
			bd=p.ok.withValues(alpha:0.35);
		}else if(tone=='wrn'){
			fg=p.wrn;
			bg=p.wrn.withValues(alpha:0.15);
			bd=p.wrn.withValues(alpha:0.35);
		}else if(tone=='dng'){
			fg=p.dng;
			bg=p.dng.withValues(alpha:0.16);
			bd=p.dng.withValues(alpha:0.42);
		}else if(tone=='inf'){
			fg=p.pri;
			bg=p.pri.withValues(alpha:0.14);
			bd=p.pri.withValues(alpha:0.35);
		}
		return Container(
			padding:const EdgeInsets.symmetric(horizontal:9,vertical:4),
			decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(999),border:Border.all(color:bd)),
			child:Row(
				mainAxisSize:MainAxisSize.min,
				children:[
					if(dot)...[Container(width:7,height:7,decoration:BoxDecoration(color:fg,shape:BoxShape.circle)),const SizedBox(width:6)],
					Text(label,style:monoStyle(size:10.8,weight:FontWeight.w700,color:fg)),
				],
			),
		);
	}
}
class CardHead extends StatelessWidget{
	final String title;
	final List<Widget> actions;
	const CardHead({super.key,required this.title,this.actions=const []});
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		return Padding(
			padding:const EdgeInsets.only(bottom:12),
			child:Wrap(
				alignment:WrapAlignment.spaceBetween,
				crossAxisAlignment:WrapCrossAlignment.center,
				spacing:8,
				runSpacing:6,
				children:[
					Text(title,style:TextStyle(fontSize:14,fontWeight:FontWeight.w700,color:p.tx)),
					if(actions.isNotEmpty) Wrap(spacing:6,runSpacing:6,crossAxisAlignment:WrapCrossAlignment.center,children:actions),
				],
			),
		);
	}
}
class GradBtn extends StatelessWidget{
	final String label;
	final VoidCallback? onTap;
	final IconData? icon;
	final bool compact;
	const GradBtn({super.key,required this.label,this.onTap,this.icon,this.compact=false});
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		return Opacity(
			opacity:onTap==null?0.45:1,
			child:Material(
				color:Colors.transparent,
				child:InkWell(
					borderRadius:BorderRadius.circular(9),
					onTap:onTap,
					child:Ink(
						padding:EdgeInsets.symmetric(horizontal:compact?11:14,vertical:compact?7:10),
						decoration:BoxDecoration(gradient:p.priGrad,borderRadius:BorderRadius.circular(9),border:Border.all(color:Colors.lightBlueAccent.withValues(alpha:0.42))),
						child:Row(
							mainAxisSize:MainAxisSize.min,
							mainAxisAlignment:MainAxisAlignment.center,
							children:[
								if(icon!=null)...[Icon(icon,size:compact?14:16,color:Colors.white),const SizedBox(width:6)],
								Text(label,style:TextStyle(color:Colors.white,fontSize:compact?11.8:12.8,fontWeight:FontWeight.w700)),
							],
						),
					),
				),
			),
		);
	}
}
class SoftBtn extends StatelessWidget{
	final String label;
	final VoidCallback? onTap;
	final String tone;
	final IconData? icon;
	final bool compact;
	const SoftBtn({super.key,required this.label,this.onTap,this.tone='def',this.icon,this.compact=true});
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		Color fg=p.tx;
		Color bg=p.srf2;
		Color bd=p.bd;
		if(tone=='ok'){
			fg=p.ok;
			bg=p.ok.withValues(alpha:0.15);
			bd=p.ok.withValues(alpha:0.35);
		}else if(tone=='wrn'){
			fg=p.wrn;
			bg=p.wrn.withValues(alpha:0.14);
			bd=p.wrn.withValues(alpha:0.35);
		}else if(tone=='dng'){
			fg=p.dng;
			bg=p.dng.withValues(alpha:0.14);
			bd=p.dng.withValues(alpha:0.35);
		}
		return Opacity(
			opacity:onTap==null?0.45:1,
			child:Material(
				color:Colors.transparent,
				child:InkWell(
					borderRadius:BorderRadius.circular(8),
					onTap:onTap,
					child:Container(
						padding:EdgeInsets.symmetric(horizontal:compact?10:13,vertical:compact?6:9),
						decoration:BoxDecoration(color:bg,borderRadius:BorderRadius.circular(8),border:Border.all(color:bd)),
						child:Row(
							mainAxisSize:MainAxisSize.min,
							mainAxisAlignment:MainAxisAlignment.center,
							children:[
								if(icon!=null)...[Icon(icon,size:compact?13:15,color:fg),const SizedBox(width:5)],
								Text(label,style:TextStyle(color:fg,fontSize:compact?11.5:12.5,fontWeight:FontWeight.w600)),
							],
						),
					),
				),
			),
		);
	}
}
class KpiTile extends StatelessWidget{
	final String label;
	final String value;
	final IconData icon;
	final Color accent;
	const KpiTile({super.key,required this.label,required this.value,required this.icon,required this.accent});
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		return GlassCard(
			padding:const EdgeInsets.symmetric(horizontal:14,vertical:13),
			child:Row(
				children:[
					Expanded(child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
						Text(label,style:TextStyle(fontSize:11.5,color:p.mt,fontWeight:FontWeight.w600)),
						const SizedBox(height:3),
						Text(value,style:monoStyle(size:18.5,weight:FontWeight.w800,color:p.tx),overflow:TextOverflow.ellipsis),
					])),
					const SizedBox(width:8),
					Container(
						width:38,height:38,
						decoration:BoxDecoration(color:accent.withValues(alpha:0.14),borderRadius:BorderRadius.circular(11),border:Border.all(color:accent.withValues(alpha:0.28))),
						child:Icon(icon,color:accent,size:19),
					),
				],
			),
		);
	}
}
class RadarView extends StatelessWidget{
	final List<ObsMod> obstacles;
	final double height;
	const RadarView({super.key,required this.obstacles,this.height=165});
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		return Container(
			height:height,
			width:double.infinity,
			decoration:BoxDecoration(color:const Color(0xFF040711),borderRadius:BorderRadius.circular(12),border:Border.all(color:p.bd)),
			child:CustomPaint(painter:_RadarPainter(obstacles)),
		);
	}
}
class _RadarPainter extends CustomPainter{
	final List<ObsMod> obs;
	_RadarPainter(this.obs);
	@override
	void paint(Canvas canvas,Size size){
		final cx=size.width/2;
		final cy=size.height*0.84;
		final mr=min(size.width*0.44,size.height*0.74);
		final ringP=Paint()..color=const Color(0x3322D3EE)..style=PaintingStyle.stroke..strokeWidth=1;
		for(var i=1;i<=4;++i) canvas.drawCircle(Offset(cx,cy),mr*i/4,ringP);
		final cone=Path()
			..moveTo(cx,cy)
			..lineTo(cx-mr*sin(15*pi/180),cy-mr*cos(15*pi/180))
			..lineTo(cx+mr*sin(15*pi/180),cy-mr*cos(15*pi/180))
			..close();
		canvas.drawPath(cone,Paint()..color=const Color(0x1822D3EE));
		for(final o in obs){
			final r=(o.distanceM.clamp(0.1,4.0))*(mr/4.0);
			final xOff=o.lane=='left'?-r*0.36:(o.lane=='right'?r*0.36:0.0);
			final px=cx+xOff;
			final py=cy-r;
			canvas.drawCircle(Offset(px,py),5.5,Paint()..color=o.isEmergency?const Color(0xFFEF4444):const Color(0xFFF59E0B));
		}
		canvas.drawCircle(Offset(cx,cy),6,Paint()..color=const Color(0xFF22D3EE));
	}
	@override
	bool shouldRepaint(covariant _RadarPainter old)=>true;
}
class PttBtn extends StatelessWidget{
	final PttSvc ptt;
	final bool compact;
	const PttBtn({super.key,required this.ptt,this.compact=false});
	@override
	Widget build(BuildContext context){
		return ListenableBuilder(
			listenable:ptt,
			builder:(ctx,_){
				final locked=ptt.state==PttState.locked;
				final rec=ptt.state==PttState.recording;
				final chk=ptt.state==PttState.checking;
				final grad=locked
					?const LinearGradient(colors:[Color(0xFF334155),Color(0xFF1E293B)])
					:(rec?const LinearGradient(colors:[Color(0xFFEF4444),Color(0xFFB91C1C)]):const LinearGradient(colors:[Color(0xFF0891B2),Color(0xFF2563EB),Color(0xFF4F46E5)]));
				return Listener(
					onPointerDown:locked||chk?null:(_)=>ptt.startTalk(),
					onPointerUp:rec?(_)=>ptt.stopTalk():null,
					onPointerCancel:rec?(_)=>ptt.stopTalk():null,
					child:Container(
						height:compact?58:132,
						width:double.infinity,
						padding:const EdgeInsets.all(12),
						decoration:BoxDecoration(
							gradient:grad,
							borderRadius:BorderRadius.circular(13),
							border:Border.all(color:locked?Colors.white24:Colors.lightBlueAccent.withValues(alpha:0.45)),
						),
						child:compact
							?Row(mainAxisAlignment:MainAxisAlignment.center,children:[
								Icon(locked?Icons.mic_off:Icons.mic,color:locked?Colors.white54:Colors.white,size:20),
								const SizedBox(width:8),
								Flexible(child:Text(locked?'PTT ĐANG KHÓA':(chk?'ĐANG KIỂM TRA...':(rec?'ĐANG NÓI...':'NHẤN & GIỮ ĐỂ NÓI')),style:TextStyle(color:locked?Colors.white60:Colors.white,fontWeight:FontWeight.w800,fontSize:12))),
							])
							:Column(mainAxisAlignment:MainAxisAlignment.center,children:[
								Container(
									width:42,height:42,
									decoration:BoxDecoration(color:Colors.white.withValues(alpha:locked?0.08:0.2),shape:BoxShape.circle),
									child:Icon(locked?Icons.mic_off:Icons.mic,color:locked?Colors.white54:Colors.white,size:22),
								),
								const SizedBox(height:8),
								Text(locked?'PTT BỊ KHÓA':(chk?'ĐANG KIỂM TRA...':(rec?'ĐANG NÓI...':'NHẤN & GIỮ ĐỂ NÓI')),textAlign:TextAlign.center,style:TextStyle(color:locked?Colors.white60:Colors.white,fontWeight:FontWeight.w800,fontSize:12.5)),
								const SizedBox(height:3),
								Text(locked?'Không giả lập âm thanh':'PCM16 16kHz / Giữ phím Space',textAlign:TextAlign.center,style:const TextStyle(color:Colors.white70,fontSize:10.5)),
							]),
					),
				);
			},
		);
	}
}
class ObsList extends StatelessWidget{
	final List<ObsMod> items;
	final double maxHeight;
	const ObsList({super.key,required this.items,this.maxHeight=195});
	@override
	Widget build(BuildContext context){
		final p=BnvPal.of(context);
		if(items.isEmpty) return Text('Chưa phát hiện vật cản.',style:TextStyle(color:p.mt,fontSize:12));
		return ConstrainedBox(
			constraints:BoxConstraints(maxHeight:maxHeight),
			child:ListView.separated(
				shrinkWrap:true,
				itemCount:items.length,
				separatorBuilder:(_,_)=>const SizedBox(height:7),
				itemBuilder:(ctx,i){
					final o=items[i];
					return Container(
						padding:const EdgeInsets.symmetric(horizontal:11,vertical:8),
						decoration:BoxDecoration(
							color:o.isEmergency?p.dng.withValues(alpha:0.13):p.srfIn,
							borderRadius:BorderRadius.circular(9),
							border:Border.all(color:o.isEmergency?p.dng.withValues(alpha:0.4):p.bd),
						),
						child:Row(
							mainAxisAlignment:MainAxisAlignment.spaceBetween,
							children:[
								Expanded(child:Text('#${o.trackId} ${o.viName} · ${o.viLane}',style:TextStyle(fontSize:12,fontWeight:FontWeight.w600,color:o.isEmergency?p.dng:p.tx),overflow:TextOverflow.ellipsis)),
								Text('${o.distanceM.toStringAsFixed(2)} m',style:monoStyle(size:12,weight:FontWeight.w700,color:o.isEmergency?p.dng:p.tx)),
							],
						),
					);
				},
			),
		);
	}
}
