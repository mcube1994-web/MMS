import 'dart:async';
import 'dart:math' as math;
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class VisualizerPage extends StatefulWidget {
  const VisualizerPage({super.key,this.audioSessionId});
  final int? audioSessionId;
  @override State<VisualizerPage> createState()=>_VisualizerPageState();
}
class _VisualizerPageState extends State<VisualizerPage> with SingleTickerProviderStateMixin {
  static const _events=EventChannel('mms/audio_visualizer/events');
  static const _control=MethodChannel('mms/audio_visualizer/control');
  static const _names=['Aurora Mesh Horizon','Prismatic Equalizer Rings','Nebula Particle Cathedral','Quantum Audio Tunnel','Liquid Mercury Sphere','Fractal Supernova Bloom'];
  static const _short=['Aurora Mesh','Prism Rings','Nebula','Audio Tunnel','Mercury','Supernova'];
  static const _icons=[Icons.waves_rounded,Icons.blur_circular_rounded,Icons.auto_awesome_rounded,Icons.change_circle_rounded,Icons.circle_outlined,Icons.flare_rounded];
  late final AnimationController _motion;
  StreamSubscription<dynamic>? _sub;
  List<double> _fft=List<double>.filled(64,0);
  int _scene=0; bool _connected=false;
  String _status='Start MMS music to connect live audio.';
  @override void initState(){super.initState();_motion=AnimationController(vsync:this,duration:const Duration(seconds:12))..repeat();_connect();}
  Future<void> _connect() async {
    final id=widget.audioSessionId;if(id==null||id<=0)return;
    try{
      _sub=_events.receiveBroadcastStream().listen(_receive,onError:(_){if(mounted)setState(()=>_status='Live audio analysis unavailable on this device.');});
      final ok=await _control.invokeMethod<bool>('attach',{'audioSessionId':id});
      if(mounted)setState((){_connected=ok==true;_status=_connected?'LIVE AUDIO · MMS PLAYBACK SESSION':'This audio session cannot be visualized right now.';});
    }catch(_){if(mounted)setState(()=>_status='Live audio analysis unavailable on this device.');}
  }
  void _receive(dynamic data){
    if(!mounted||data is! Uint8List||data.length<4)return;
    final next=List<double>.filled(64,0);final count=math.min(64,(data.length-2)~/2);
    for(var i=0;i<count;i++){var re=data[2*i+2].toInt(),im=data[2*i+3].toInt();if(re>127)re-=256;if(im>127)im-=256;
      final mag=math.sqrt((re*re+im*im).toDouble());next[i]=(_fft[i]*.62+(mag/180).clamp(0.0,1.0)*.38).clamp(0.0,1.0).toDouble();}
    setState(()=>_fft=next);
  }
  @override void dispose(){_sub?.cancel();_control.invokeMethod<void>('detach').catchError((_ ){});_motion.dispose();super.dispose();}
  @override Widget build(BuildContext context)=>Scaffold(
    backgroundColor:const Color(0xFF050A16),
    appBar:AppBar(backgroundColor:Colors.transparent,title:const Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('MMS VISUAL WORLDS',style:TextStyle(fontSize:15,letterSpacing:1.5,fontWeight:FontWeight.w800)),
      Text('REAL-TIME AUDIO REACTIVE',style:TextStyle(fontSize:9,letterSpacing:1.8,color:Color(0xFFE7CB93))),
    ])),
    body:SafeArea(child:Column(children:[
      Expanded(child:Padding(padding:const EdgeInsets.fromLTRB(12,4,12,12),child:ClipRRect(borderRadius:BorderRadius.circular(24),child:Stack(fit:StackFit.expand,children:[
        AnimatedBuilder(animation:_motion,builder:(_,__)=>CustomPaint(painter:_WorldPainter(scene:_scene,fft:_fft,phase:_motion.value*math.pi*2))),
        Positioned(top:16,left:16,right:16,child:Row(children:[
          Container(padding:const EdgeInsets.symmetric(horizontal:11,vertical:7),decoration:BoxDecoration(color:const Color(0x99071322),borderRadius:BorderRadius.circular(30),border:Border.all(color:const Color(0x55A9DFFF))),
            child:Row(children:[Icon(Icons.graphic_eq_rounded,size:14,color:_connected?const Color(0xFF7CF5D1):Colors.white54),const SizedBox(width:6),Text(_connected?'LIVE':'SCENE MOTION',style:const TextStyle(fontSize:9,letterSpacing:1.4,fontWeight:FontWeight.w800))])),
          const Spacer(),Text('${_scene+1} / 6',style:const TextStyle(color:Colors.white70,fontSize:11,letterSpacing:1.2)),
        ])),
        Positioned(left:18,right:18,bottom:18,child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
          Text(_names[_scene].toUpperCase(),style:const TextStyle(fontSize:12,letterSpacing:2,fontWeight:FontWeight.w800)),
          const SizedBox(height:5),Text(_status,style:const TextStyle(fontSize:10,color:Colors.white70)),
        ])),
      ])))),
      SizedBox(height:116,child:ListView.separated(padding:const EdgeInsets.fromLTRB(12,4,12,16),scrollDirection:Axis.horizontal,itemCount:6,
        separatorBuilder:(_,__)=>const SizedBox(width:9),itemBuilder:(context,i){final active=_scene==i;
          return InkWell(onTap:()=>setState(()=>_scene=i),borderRadius:BorderRadius.circular(17),child:AnimatedContainer(duration:const Duration(milliseconds:180),width:116,padding:const EdgeInsets.all(12),
            decoration:BoxDecoration(borderRadius:BorderRadius.circular(17),color:active?const Color(0xAA283D5B):const Color(0x77152235),border:Border.all(color:active?const Color(0xFFE7CB93):const Color(0x335E7C9C))),
            child:Column(crossAxisAlignment:CrossAxisAlignment.start,mainAxisAlignment:MainAxisAlignment.center,children:[Icon(_icons[i],color:active?const Color(0xFFE7CB93):Colors.white70,size:24),const Spacer(),Text(_short[i],maxLines:2,style:TextStyle(fontSize:11,fontWeight:FontWeight.w700,color:active?Colors.white:Colors.white70))])));
        })),
    ])),
  );
}

class _WorldPainter extends CustomPainter {
  _WorldPainter({required this.scene,required this.fft,required this.phase});
  final int scene;final List<double> fft;final double phase;
  double band(int a,int b){var v=0.0;for(var i=a;i<=b&&i<fft.length;i++)v+=fft[i];return v/math.max(1,b-a+1);}
  double get bass=>band(0,7);double get mids=>band(8,27);double get treble=>band(28,63);
  @override void paint(Canvas c,Size s){
    final rect=Offset.zero&s;
    const bg=[[Color(0xFF06152A),Color(0xFF102D49),Color(0xFF201D46)],[Color(0xFF080E22),Color(0xFF172A50),Color(0xFF301D48)],[Color(0xFF07091B),Color(0xFF1C1742),Color(0xFF421D58)],[Color(0xFF020712),Color(0xFF102C48),Color(0xFF261B43)],[Color(0xFF080D1C),Color(0xFF17334C),Color(0xFF34234C)],[Color(0xFF10071F),Color(0xFF32164D),Color(0xFF0A2443)]];
    c.drawRect(rect,Paint()..shader=LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:bg[scene]).createShader(rect));
    switch(scene){case 0:aurora(c,s);break;case 1:rings(c,s);break;case 2:nebula(c,s);break;case 3:tunnel(c,s);break;case 4:mercury(c,s);break;case 5:supernova(c,s);break;}
    c.drawRect(rect,Paint()..shader=RadialGradient(colors:[Colors.transparent,const Color(0xAA02040D)],stops:const[.48,1]).createShader(rect));
  }
  void aurora(Canvas c,Size s){
    final h=s.height*.56;
    for(var l=0;l<6;l++){final p=Path();for(double x=0;x<=s.width;x+=7){final n=x/s.width,y=h+l*22+math.sin(n*8+phase+l)*(14+bass*40)+math.sin(n*19-phase*.6)*(5+mids*17);if(x==0){p.moveTo(x,y);}else{p.lineTo(x,y);}}
      c.drawPath(p,Paint()..style=PaintingStyle.stroke..strokeWidth=1.2+treble*1.4..color=[const Color(0xFF62F5D3),const Color(0xFF70B9FF),const Color(0xFFB98BFF)][l%3].withOpacity(.4));}
    for(var row=0;row<14;row++){final p=Path(),y0=h+row*12.0;for(double x=0;x<=s.width;x+=8){final y=y0+math.sin(x/s.width*7+phase+row*.22)*(7+bass*20);if(x==0){p.moveTo(x,y);}else{p.lineTo(x,y);}}
      c.drawPath(p,Paint()..style=PaintingStyle.stroke..strokeWidth=.7..color=const Color(0xFF73DCCF).withOpacity(.22));}
  }
  void rings(Canvas c,Size s){
    final o=Offset(s.width/2,s.height*.48),base=math.min(s.width,s.height).toDouble()*(.12+bass*.035);
    for(var r=9;r>=0;r--){final radius=base+r*math.min(s.width,s.height).toDouble()*.035,p=Path();for(var i=0;i<=180;i++){final a=i/180*math.pi*2+phase*(r.isEven ? .22 : -.16),m=1+mids*.08*math.sin(a*6+r)+treble*.035*math.cos(a*13-phase),q=o+Offset(math.cos(a)*radius*m,math.sin(a)*radius*m);if(i==0){p.moveTo(q.dx,q.dy);}else{p.lineTo(q.dx,q.dy);}}
      p.close();c.drawPath(p,Paint()..style=PaintingStyle.stroke..strokeWidth=(r == 0 ? 2.2 : 1.1)..color=Color.lerp(const Color(0xFF64D9FF),const Color(0xFFC28DFF),r/9)!.withOpacity(.35+treble*.4));}
    for(var i=0;i<56;i++){final a=i/56*math.pi*2+phase*.3,inner=base*1.2,outer=base*(2.2+bass*1.3)*(1+.1*math.sin(a*5+phase));c.drawLine(o+Offset(math.cos(a)*inner,math.sin(a)*inner),o+Offset(math.cos(a)*outer,math.sin(a)*outer),Paint()..strokeWidth=1+treble*2..color=const Color(0xFF9BEAFF).withOpacity(.2+treble*.5));}
    c.drawCircle(o,base*.55,Paint()..shader=const RadialGradient(colors:[Color(0xFFB8F5FF),Color(0x553A78D8),Colors.transparent]).createShader(Rect.fromCircle(center:o,radius:base*.8)));
  }
  void nebula(Canvas c,Size s){
    final o=Offset(s.width*.5,s.height*.47);
    for(var l=0;l<8;l++){final p=Path();for(var i=0;i<=240;i++){final t=i/240*math.pi*2,r=math.min(s.width,s.height).toDouble()*(.1+l*.05)*(1+.18*math.sin(t*(3+l%3)+phase+l)+bass*.22),q=o+Offset(math.cos(t+phase*.04*l)*r*1.08,math.sin(t)*r*.8);if(i==0){p.moveTo(q.dx,q.dy);}else{p.lineTo(q.dx,q.dy);}}
      p.close();c.drawPath(p,Paint()..style=PaintingStyle.stroke..strokeWidth=1.2+treble..color=[const Color(0xFFB88CFF),const Color(0xFF63DDF2),const Color(0xFFFF91D5)][l%3].withOpacity(.28));}
    for(var i=0;i<220;i++){final a=i*12.9898%(math.pi*2)+phase*(.08+(i%7)*.015),r=(i*37.17%100)/100*math.min(s.width,s.height).toDouble()*.48,q=o+Offset(math.cos(a)*r*1.2,math.sin(a)*r);c.drawCircle(q,.7+(i%4)*.3+treble*1.4,Paint()..color=[const Color(0xFFB6A0FF),const Color(0xFF76E9E4),Colors.white][i%3].withOpacity(.2));}
    c.drawCircle(o,35+bass*28,Paint()..color=const Color(0xFF8C59D9).withOpacity(.12)..maskFilter=const MaskFilter.blur(BlurStyle.normal,28));
  }
  void tunnel(Canvas c,Size s){
    final o=Offset(s.width/2,s.height*.47);
    for(var i=0;i<26;i++){final t=((i/26+phase/(math.pi*2))%1),scale=.08+t*1.12+bass*.07,r=Rect.fromCenter(center:o,width:s.width*.42*scale*2,height:s.height*.34*scale*2);c.save();c.translate(o.dx,o.dy);c.rotate(phase*.07+i*.045+mids*.3);c.translate(-o.dx,-o.dy);c.drawRRect(RRect.fromRectAndRadius(r,Radius.circular(16+t*38)),Paint()..style=PaintingStyle.stroke..strokeWidth=1.1+treble*1.6..color=Color.lerp(const Color(0xFF6EDFF7),const Color(0xFFB38AFF),t)!.withOpacity(.2+t*.45));c.restore();}
    for(var i=0;i<100;i++){final a=i*2.399+phase*.12,r=(i%15+1)/15*math.min(s.width,s.height).toDouble()*(.08+bass*.12),p=o+Offset(math.cos(a)*r*1.5,math.sin(a)*r);c.drawCircle(p,.8+treble*1.8,Paint()..color=const Color(0xFFB5EFFF).withOpacity(.2+treble*.5));}
  }
  void mercury(Canvas c,Size s){
    final o=Offset(s.width/2,s.height*.46),radius=math.min(s.width,s.height).toDouble()*(.22+bass*.025),p=Path();
    for(var i=0;i<=240;i++){final a=i/240*math.pi*2,r=radius*(1+.055*math.sin(a*5+phase)+.035*math.sin(a*11-phase*1.3)*mids),q=o+Offset(math.cos(a)*r,math.sin(a)*r);if(i==0){p.moveTo(q.dx,q.dy);}else{p.lineTo(q.dx,q.dy);}}
    p.close();c.drawPath(p,Paint()..shader=const RadialGradient(center:Alignment(-.35,-.4),colors:[Color(0xFFFFFFFF),Color(0xFFB8E5F1),Color(0xFF597A9B),Color(0xFF18243F),Color(0xFF9BB7CB)],stops:[0,.18,.42,.78,1]).createShader(Rect.fromCircle(center:o,radius:radius)));
    c.drawPath(p,Paint()..style=PaintingStyle.stroke..strokeWidth=2..color=const Color(0xFFE5FBFF).withOpacity(.7));
    for(var i=0;i<5;i++){final rr=radius*(.35+i*.12),q=o+Offset(math.sin(phase+i)*radius*.12,math.cos(phase*.7+i)*radius*.12);c.drawOval(Rect.fromCenter(center:q,width:rr*1.3,height:rr*.45),Paint()..style=PaintingStyle.stroke..strokeWidth=1.1..color=const Color(0xFFECFFFF).withOpacity(.2+treble*.2));}
    c.drawCircle(o.translate(-radius*.25,-radius*.3),radius*.11,Paint()..color=Colors.white.withOpacity(.65)..maskFilter=const MaskFilter.blur(BlurStyle.normal,10));
  }
  void supernova(Canvas c,Size s){
    final o=Offset(s.width/2,s.height*.47),maxR=math.min(s.width,s.height).toDouble()*(.39+bass*.08);
    for(var l=0;l<13;l++){final p=Path();for(var i=0;i<=360;i++){final a=i/360*math.pi*2,petals=5+l%7,r=maxR*(.18+l*.055)*(1+(.13+mids*.12)*math.sin(a*petals+phase*(l.isEven?1:-.7)+l)),q=o+Offset(math.cos(a)*r,math.sin(a)*r);if(i==0){p.moveTo(q.dx,q.dy);}else{p.lineTo(q.dx,q.dy);}}
      p.close();c.drawPath(p,Paint()..style=PaintingStyle.stroke..strokeWidth=1+treble*1.3..color=[const Color(0xFFFFB46D),const Color(0xFFDA86FF),const Color(0xFF78DFFF)][l%3].withOpacity(.25));}
    for(var i=0;i<64;i++){final a=i*math.pi*2/64+phase*.08,inner=maxR*.16,outer=maxR*(.65+bass*.4)*(1+.12*math.sin(a*7+phase));c.drawLine(o+Offset(math.cos(a)*inner,math.sin(a)*inner),o+Offset(math.cos(a)*outer,math.sin(a)*outer),Paint()..strokeWidth=.8+treble*1.5..color=const Color(0xFFFFD9B4).withOpacity(.2+treble*.4));}
    c.drawCircle(o,13+bass*13,Paint()..color=const Color(0xFFFFC4A1).withOpacity(.55)..maskFilter=const MaskFilter.blur(BlurStyle.normal,18));
  }
  @override bool shouldRepaint(covariant _WorldPainter old)=>old.scene!=scene||old.phase!=phase||old.fft!=fft;
}
