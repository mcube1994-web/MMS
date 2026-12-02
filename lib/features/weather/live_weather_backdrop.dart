import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:http/http.dart' as http;
class LiveWeatherBackdrop extends StatefulWidget {
 const LiveWeatherBackdrop({super.key,required this.child}); final Widget child;
 @override State<LiveWeatherBackdrop> createState()=>_LiveWeatherBackdropState();
}
class _LiveWeatherBackdropState extends State<LiveWeatherBackdrop> with WidgetsBindingObserver {
 Timer? timer; String condition='Weather unavailable'; int? code; bool day=true,loading=true; double? temp;
 @override void initState(){super.initState();WidgetsBinding.instance.addObserver(this);refresh();timer=Timer.periodic(const Duration(hours:2),(_)=>refresh());}
 @override void didChangeAppLifecycleState(AppLifecycleState s){if(s==AppLifecycleState.resumed)refresh();}
 Future<void> refresh() async {try{
 var p=await Geolocator.checkPermission(); if(p==LocationPermission.denied)p=await Geolocator.requestPermission();
 if(p==LocationPermission.denied||p==LocationPermission.deniedForever||!await Geolocator.isLocationServiceEnabled()){if(mounted)setState(()=>loading=false);return;}
 final pos=await Geolocator.getCurrentPosition(locationSettings:const LocationSettings(accuracy:LocationAccuracy.low,timeLimit:Duration(seconds:12)));
 final uri=Uri.https('api.open-meteo.com','/v1/forecast',{'latitude':'${pos.latitude}','longitude':'${pos.longitude}','current':'temperature_2m,is_day,weather_code','timezone':'auto'});
 final r=await http.get(uri).timeout(const Duration(seconds:12)); if(r.statusCode!=200)throw Exception();
 final c=(jsonDecode(r.body) as Map<String,dynamic>)['current'] as Map<String,dynamic>; final n=(c['weather_code'] as num).toInt();
 if (mounted) setState(() { code=n; day=(c['is_day'] as num).toInt()==1; temp=(c['temperature_2m'] as num).toDouble(); condition=label(n); loading=false; });
 }catch(_){if (mounted) setState(() { condition='Weather offline · local scene'; loading=false; });}}
 String label(int c)=>c==0?'Clear':c<=3?'Cloudy':c<=48?'Fog':c<=67?'Rain':c<=77?'Snow':c<=82?'Showers':c<=86?'Snow showers':'Thunderstorm';
 List<Color> get colors {final c=code??-1;if(c>=95||(c>=80&&c<=82))return const[Color(0xFF17243A),Color(0xFF302D50),Color(0xFF090F20)];if(c>=45&&c<=67)return const[Color(0xFF1C3449),Color(0xFF253D55),Color(0xFF10182B)];if(c>=71&&c<=86)return const[Color(0xFF31475A),Color(0xFF293B54),Color(0xFF111A2B)];return day?const[Color(0xFF12324A),Color(0xFF244C65),Color(0xFF171D37)]:const[Color(0xFF080F20),Color(0xFF151B38),Color(0xFF090D19)];}
 @override void dispose(){WidgetsBinding.instance.removeObserver(this);timer?.cancel();super.dispose();}
 @override Widget build(BuildContext context)=>AnimatedContainer(duration:const Duration(milliseconds:900),decoration:BoxDecoration(gradient:LinearGradient(begin:Alignment.topLeft,end:Alignment.bottomRight,colors:colors)),child:Stack(children:[widget.child,Positioned(right:18,top:4,child:IgnorePointer(child:Opacity(opacity:.78,child:Row(mainAxisSize:MainAxisSize.min,children:[const Icon(Icons.cloud_outlined,size:13,color:Color(0xFFE7CB93)),const SizedBox(width:4),Text(loading?'WEATHER…':(temp==null?'': '${temp!.round()}° · ')+condition,style:const TextStyle(fontSize:9,color:Colors.white70))]))))]));
}
