import 'package:flutter/material.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;
class HeyJoyButton extends StatefulWidget {const HeyJoyButton({super.key});@override State<HeyJoyButton> createState()=>_HeyJoyButtonState();}
class _HeyJoyButtonState extends State<HeyJoyButton>{
 final speech=stt.SpeechToText();bool listening=false;String status='Tap to talk to Joy';
 Future<void> listen()async{if(listening){await speech.stop();if(mounted)setState(()=>listening=false);return;}
 final ok=await speech.initialize(onStatus:(s){if(mounted)setState(()=>listening=s=='listening');},onError:(_){if(mounted)setState(()=>{listening=false,status='Voice recognition unavailable'});});
 if(!ok){if(mounted)setState(()=>status='Microphone or speech service unavailable');return;}
 if(mounted)setState(()=>{status='Listening…',listening=true});
 await speech.listen(localeId:'en_US',listenFor:const Duration(seconds:8),pauseFor:const Duration(seconds:2),onResult:(r){if(!r.finalResult||!mounted)return;final q=r.recognizedWords.toLowerCase();final reply=q.contains('hey joy')?'Yes bro.':q.contains('play')?'Open Online Music and choose a track.':q.contains('pause')?'Pause command heard; playback link is not connected yet.':q.contains('next')?'Next command heard; playback link is not connected yet.':q.contains('previous')?'Previous command heard; playback link is not connected yet.':q.contains('stop')?'Stop command heard; playback link is not connected yet.':'I heard: ${r.recognizedWords}';setState(()=>{status=reply,listening=false});});}
 @override void dispose(){speech.stop();super.dispose();}
 @override Widget build(BuildContext context)=>FloatingActionButton.extended(heroTag:'hey-joy',onPressed:listen,backgroundColor:const Color(0xFF1D3550),foregroundColor:Colors.white,icon:Icon(listening?Icons.mic:Icons.mic_none_rounded,color:const Color(0xFFE7CB93)),label:Text(listening?'Joy is listening':'Hey Joy'));
}
