import 'dart:async';
import 'package:flutter/material.dart';
import '../audio/mms_equalizer_bridge.dart';
import '../audio/mms_audio_output_bridge.dart';
import '../audio/mms_playback_bridge.dart';

const _eqInk = Color(0xFFF9F8FF);
const _eqMuted = Color(0xFFDCE0FF);
const _freq = ['31','62','125','250','500','1k','2k','4k','8k','16k'];

class MmsEqualizerScreen extends StatefulWidget {
  const MmsEqualizerScreen({super.key});
  @override
  State<MmsEqualizerScreen> createState() => _MmsEqualizerScreenState();
}
class _MmsEqualizerScreenState extends State<MmsEqualizerScreen> {
  final _bridge = MmsEqualizerBridge();
  final _player = MmsPlaybackBridge();
  final _outputBridge = MmsAudioOutputBridge();
  StreamSubscription<MmsAudioOutput>? _outputSubscription;
  MmsAudioOutput? _audioOutput;
  StreamSubscription<MmsPlaybackState>? _subscription;
  List<double> _gains = List<double>.filled(10, 0);
  bool _enabled = true, _autoAi = true, _loading = true, _supported = false;
  String _status = 'Waiting for Mms playback';
  String _genre = 'Pop';
  int _sessionId = 0, _minLevel = -1500, _maxLevel = 1500, _nativeBands = 0;
  DateTime _lastAdaptiveApply = DateTime.fromMillisecondsSinceEpoch(0);

  static const Map<String,List<double>> _profiles = {
    'Pop':[2,1,0,-1,0,1,2,2,1,0],
    'Rock':[3,2,-1,-2,0,2,3,2,1,2],
    'Hip-Hop':[4,3,2,0,-1,1,2,1,1,0],
    'Classical':[1,1,0,1,2,2,1,2,3,2],
    'Jazz':[2,1,0,1,-1,1,2,2,2,1],
    'EDM':[4,3,1,0,-1,1,3,3,2,1],
    'Acoustic':[1,2,1,2,1,2,1,2,2,1],
    'Podcast / Vocal':[-2,-1,0,2,3,3,2,1,0,-1],
    'Lo-fi / Chill':[2,1,0,1,2,1,0,1,1,0],
    'Workout':[3,2,1,0,0,2,3,2,1,1],
  };

  @override
  void initState() {
    super.initState();
    _outputBridge.getCurrentOutput().then((value) {
      if (mounted) setState(() => _audioOutput = value);
    }).catchError((_) {});
    _outputSubscription = _outputBridge.outputChanges.listen((value) {
      if (mounted) setState(() => _audioOutput = value);
    });
    _subscription = _player.playbackState.listen((state) {
      if (state.audioSessionId > 0 && state.audioSessionId != _sessionId) {
        _attach(state.audioSessionId);
      }
      final now = DateTime.now();
      if (_autoAi && _enabled && state.isPlaying && _supported &&
          now.difference(_lastAdaptiveApply).inMilliseconds >= 350) {
        _lastAdaptiveApply = now;
        _applyAdaptiveCurve(state);
      }
    });
  }

  void _applyAdaptiveCurve(MmsPlaybackState state) {
    final bass = state.bass.clamp(0.0, 1.0);
    final mid = state.mid.clamp(0.0, 1.0);
    final treble = state.treble.clamp(0.0, 1.0);
    final energy = state.energy.clamp(0.0, 1.0);
    final base = _profiles[_genre]!;
    final target = <double>[
      base[0] + (bass - .35) * 3.0,
      base[1] + (bass - .35) * 2.6,
      base[2] + (bass - .35) * 1.8,
      base[3] + (mid - .35) * 1.0,
      base[4] + (mid - .35) * 1.4,
      base[5] + (mid - .35) * 1.8,
      base[6] + (mid - .35) * 1.4,
      base[7] + (treble - .35) * 1.5,
      base[8] + (treble - .35) * 1.8,
      base[9] + (treble - .35) * 1.4,
    ].map((v) => (v - (energy < .08 ? .4 : 0)).clamp(-12.0, 12.0).toDouble()).toList();
    setState(() {
      _gains = List<double>.generate(10, (i) =>
          (_gains[i] * .82 + target[i] * .18).clamp(-12.0, 12.0).toDouble());
    });
    _apply();
  }
  Future<void> _attach(int id) async {
    setState(() { _sessionId=id; _loading=true; });
    try {
      final info=await _bridge.initialize(id);
      if(!mounted)return;
      setState(() {
        _nativeBands=(info['bands'] as num?)?.toInt() ?? 0;
        _minLevel=(info['minLevel'] as num?)?.toInt() ?? -1500;
        _maxLevel=(info['maxLevel'] as num?)?.toInt() ?? 1500;
        _supported=_nativeBands>0; _loading=false;
        _status=_nativeBands>=10 ? '10-band hardware EQ connected' : 'Phone exposes $_nativeBands hardware bands; controls are mapped to available bands';
      });
      await _apply();
    } catch(e) { if(mounted)setState((){_loading=false;_status='Equalizer unavailable: $e';}); }
  }
  Future<void> _apply() async {
    try { await _bridge.setBands(_gains.map((v)=>(v*100).round().clamp(_minLevel,_maxLevel)).toList()); }
    catch(e){if(mounted)setState(()=>_status='Could not apply EQ: $e');}
  }
  void _choose(String g){setState((){_genre=g;_gains=List<double>.from(_profiles[g]!);});_apply();}
  @override
  void dispose(){_subscription?.cancel();_outputSubscription?.cancel();super.dispose();}

  @override
  Widget build(BuildContext context)=>Scaffold(
    backgroundColor: const Color(0xFF151A38),
    appBar: AppBar(backgroundColor: Colors.transparent,foregroundColor:_eqInk,elevation:0,title:const Text('CUBE AI EQ ASSIST',style:TextStyle(fontSize:13,letterSpacing:1.3,fontWeight:FontWeight.w800))),
    body: SafeArea(child:ListView(padding:const EdgeInsets.all(18),children:[
      Container(padding:const EdgeInsets.all(17),decoration:BoxDecoration(borderRadius:BorderRadius.circular(22),gradient:const LinearGradient(colors:[Color(0xFF524E9B),Color(0xFF252D60)]),border:Border.all(color:Colors.white24)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Row(children:[
          const Expanded(child:Text('AI GENRE ASSIST',style:TextStyle(color:_eqInk,fontWeight:FontWeight.w800,letterSpacing:1))),
          Switch(value:_enabled,onChanged:(v)async{setState(()=>_enabled=v);await _bridge.setEnabled(v);})
        ]),
        Row(children:[
          const Expanded(child:Text('Auto AI · adapt to live music',style:TextStyle(color:_eqMuted,fontSize:12))),
          Switch(value:_autoAi,onChanged:(v){setState(()=>_autoAi=v);})
        ]),
        const Text('Select the music style. Mms suggests a starting curve; adjust every band to taste.',style:TextStyle(color:_eqMuted,fontSize:12,height:1.45)),
        const SizedBox(height:12),
        DropdownButtonFormField<String>(value:_genre,dropdownColor:const Color(0xFF252D60),decoration:const InputDecoration(labelText:'Genre / content',labelStyle:TextStyle(color:_eqMuted)),style:const TextStyle(color:_eqInk),items:_profiles.keys.map((g)=>DropdownMenuItem(value:g,child:Text(g))).toList(),onChanged:(v){if(v!=null)_choose(v);}),
        Align(alignment:Alignment.centerRight,child:TextButton.icon(onPressed:()=>_choose(_genre),icon:const Icon(Icons.auto_awesome_rounded),label:const Text('Apply smart suggestion'))),
      ])),
      const SizedBox(height:12),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 13),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.055),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: Colors.white12),
        ),
        child: Row(children: [
          Icon(
            _audioOutput?.isStereo == true ? Icons.surround_sound_rounded : Icons.speaker_rounded,
            color: const Color(0xFF70D8FF),
          ),
          const SizedBox(width: 10),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(_audioOutput?.label ?? 'Detecting audio output',
              style: const TextStyle(color: _eqInk, fontWeight: FontWeight.w700, fontSize: 12)),
            Text(
              _audioOutput == null ? 'Checking connected speakers and headphones' :
              '${_audioOutput!.channelMode} · ${_audioOutput!.channels} channel${_audioOutput!.channels == 1 ? '' : 's'}',
              style: const TextStyle(color: _eqMuted, fontSize: 10),
            ),
          ])),
          Text(_audioOutput?.channelMode ?? '—',
            style: const TextStyle(color: Color(0xFF70D8FF), fontWeight: FontWeight.w900, letterSpacing: 1)),
        ]),
      ),
      const SizedBox(height:18),
      Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:Colors.white.withOpacity(.06),borderRadius:BorderRadius.circular(22),border:Border.all(color:Colors.white12)),child:Column(children:[
        const Align(alignment:Alignment.centerLeft,child:Text('10-BAND EQUALIZER',style:TextStyle(color:_eqInk,fontWeight:FontWeight.w800,letterSpacing:1))),
        const SizedBox(height:12),
        SizedBox(
          height: 245,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(10, (i) => Expanded(
              child: Column(children: [
                Text(_gains[i].toStringAsFixed(0),
                    style: const TextStyle(color: _eqMuted, fontSize: 9)),
                Expanded(
                  child: RotatedBox(
                    quarterTurns: 3,
                    child: SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: const Color(0xFF168BFF),
                        thumbColor: const Color(0xFF49B4FF),
                        overlayColor: const Color(0x33168BFF),
                        inactiveTrackColor: Colors.white24,
                      ),
                      child: Slider(
                        value: _gains[i].clamp(-12, 12),
                        min: -12,
                        max: 12,
                        onChanged: !_enabled || !_supported ? null : (v) {
                          setState(() {
                            _autoAi = false;
                            _gains[i] = v;
                          });
                          _apply();
                        },
                      ),
                    ),
                  ),
                ),
                Text(_freq[i], style: const TextStyle(
                    color: _eqInk, fontSize: 9, fontWeight: FontWeight.w700)),
              ]),
            )),
          ),
        ),
        const SizedBox(height:12),
        Wrap(spacing:8,children:[
          OutlinedButton(onPressed:(){setState(()=>_gains=List<double>.filled(10,0));_apply();},child:const Text('Flat')),
          OutlinedButton(onPressed:()=>_choose(_genre),child:const Text('Genre preset')),
        ]),
      ])),
      const SizedBox(height:14),
      Container(padding:const EdgeInsets.all(14),decoration:BoxDecoration(color:Colors.white.withOpacity(.05),borderRadius:BorderRadius.circular(16)),child:Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
        Text(_loading?'CONNECTING…':_status,style:const TextStyle(color:_eqInk,fontSize:11,fontWeight:FontWeight.w700)),
        const SizedBox(height:6),
        Text(_sessionId==0?'Start a song in MMS to connect its audio session.':'Hardware bands: $_nativeBands · Gain range: '+(_minLevel/100).toStringAsFixed(1)+' to '+(_maxLevel/100).toStringAsFixed(1)+' dB',style:const TextStyle(color:_eqMuted,fontSize:10)),
      ])),
      const SizedBox(height:10),
      const Text('Dolby Atmos is a licensed device/platform technology. Mms EQ does not claim Dolby certification or create Atmos channels on unsupported phones.',style:TextStyle(color:_eqMuted,fontSize:10,height:1.5)),
    ])),
  );
}
