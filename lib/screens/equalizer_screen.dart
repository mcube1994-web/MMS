import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../audio/mms_equalizer_bridge.dart';
import '../audio/mms_audio_output_bridge.dart';
import '../audio/mms_playback_bridge.dart';
import '../audio/mms_sound_environment_bridge.dart';

const _eqInk = Color(0xFFF9F8FF);
const _eqMuted = Color(0xFFDCE0FF);
const _freq = ['31','62','125','250','500','1k','2k','4k','8k','16k'];

class MmsEqualizerScreen extends StatefulWidget {
  const MmsEqualizerScreen({super.key});
  @override
  State<MmsEqualizerScreen> createState() => _MmsEqualizerScreenState();
}
class _MmsEqualizerScreenState extends State<MmsEqualizerScreen> with SingleTickerProviderStateMixin {
  final _bridge = MmsEqualizerBridge();
  final _player = MmsPlaybackBridge();
  final _outputBridge = MmsAudioOutputBridge();
  final _environmentBridge = MmsSoundEnvironmentBridge();
  final _environmentPager = PageController(initialPage: 4);
  StreamSubscription<MmsAudioOutput>? _outputSubscription;
  MmsAudioOutput? _audioOutput;
  StreamSubscription<MmsPlaybackState>? _subscription;
  List<double> _gains = List<double>.filled(10, 0);
  bool _enabled = true, _autoAi = true, _loading = true, _supported = false;
  String _status = 'Waiting for Mms playback';
  String _genre = 'Pop';
  int _sessionId = 0, _minLevel = -1500, _maxLevel = 1500, _nativeBands = 0;
  int _attachGeneration = 0;
  DateTime _lastAdaptiveApply = DateTime.fromMillisecondsSinceEpoch(0);
  late final AnimationController _meterClock;
  double _liveBass = 0, _liveMid = 0, _liveTreble = 0, _liveEnergy = 0;
  double _volume = 1.0;
  bool _playing = false;
  int _environmentIntensity = 50;
  bool _environmentLoading = true;
  String _environmentStatus = 'Waiting for MMS playback';
  String _environmentSelected = 'MMS Spatial Surround';
  Map<Object?, Object?> _environmentCapabilities = const {};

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


  static const Map<String, ({String subtitle, int bass, int space, int gain})> _environmentProfiles = {
    'INOX Theatre': (subtitle: 'Balanced premium theatre profile', bass: 220, space: 360, gain: 120),
    'IMAX Cinema': (subtitle: 'Wide cinematic impact profile', bass: 300, space: 520, gain: 180),
    'MMS Spatial Surround': (subtitle: 'Headphone virtual surround with controlled bass', bass: 80, space: 700, gain: 0),
    'Premium Theatre': (subtitle: 'Full-range theatre listening', bass: 240, space: 300, gain: 140),
    'Cinema Hall': (subtitle: 'Cinematic default environment', bass: 200, space: 280, gain: 100),
    'Concert Hall': (subtitle: 'Live performance spaciousness', bass: 120, space: 620, gain: 80),
    'Large Hall': (subtitle: 'Broad hall ambience profile', bass: 160, space: 540, gain: 80),
    'Small Hall': (subtitle: 'Compact room presentation', bass: 100, space: 180, gain: 60),
    'Studio Room': (subtitle: 'Tighter, restrained monitoring profile', bass: 60, space: 0, gain: 0),
    'Night Cinema': (subtitle: 'Gentler low-volume listening profile', bass: 80, space: 140, gain: 40),
  };

  Future<void> _applyEnvironment() async {
    final profile = _environmentProfiles[_environmentSelected]!;
    try {
      final result = await _environmentBridge.applyProfile(
        bass: profile.bass, space: profile.space, gainMb: profile.gain,
        intensity: _environmentIntensity,
      );
      if (!mounted) return;
      final count = result.values.where((value) => value == true).length;
      setState(() {
        _environmentCapabilities = result;
        _environmentStatus = count == 0
          ? 'Profile selected · no supported device effects are active'
          : '$_environmentSelected · $count supported effects applied';
      });
    } catch (error) {
      if (mounted) setState(() => _environmentStatus = 'Could not apply profile: $error');
    }
  }

  Future<void> _attachEnvironment(int id) async {
    try {
      final result = await _environmentBridge.initialize(id);
      if (!mounted || id != _sessionId) return;
      setState(() {
        _environmentCapabilities = result;
        _environmentLoading = false;
      });
      await _applyEnvironment();
    } catch (error) {
      if (mounted && id == _sessionId) {
        setState(() {
          _environmentLoading = false;
          _environmentStatus = 'Environment unavailable: $error';
        });
      }
    }
  }

  void _selectEnvironment(String name) {
    setState(() => _environmentSelected = name);
    _applyEnvironment();
  }

  Widget _environmentStudio() => Container(
    padding: const EdgeInsets.all(16),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(22),
      gradient: const LinearGradient(colors: [Color(0xFF524E9B), Color(0xFF252D60)]),
      border: Border.all(color: Colors.white24),
    ),
    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text('SOUND ENVIRONMENT STUDIO',
        style: TextStyle(color: _eqInk, fontWeight: FontWeight.w800, letterSpacing: .8)),
      const SizedBox(height: 6),
      const Text('Swipe left or right to choose your listening space.',
        style: TextStyle(color: _eqMuted, fontSize: 11)),
      const SizedBox(height: 14),
      SizedBox(
        height: 112,
        child: PageView.builder(
          controller: _environmentPager,
          itemCount: _environmentProfiles.length,
          onPageChanged: (index) => _selectEnvironment(_environmentProfiles.keys.elementAt(index)),
          itemBuilder: (context, index) {
            final name = _environmentProfiles.keys.elementAt(index);
            final profile = _environmentProfiles[name]!;
            final selected = name == _environmentSelected;
            return AnimatedContainer(
              duration: const Duration(milliseconds: 220),
              margin: const EdgeInsets.symmetric(horizontal: 5, vertical: 3),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: selected ? const Color(0xFF303B78) : Colors.white.withOpacity(.07),
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: selected ? const Color(0xFF39A5FF) : Colors.white24,
                  width: selected ? 1.5 : 1,
                ),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Row(children: [
                  Expanded(child: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis,
                    style: const TextStyle(color: _eqInk, fontWeight: FontWeight.w800, fontSize: 13))),
                  Icon(selected ? Icons.graphic_eq_rounded : Icons.surround_sound_rounded,
                    color: const Color(0xFF70D8FF), size: 20),
                ]),
                const Spacer(),
                Text(profile.subtitle, maxLines: 2,
                  style: const TextStyle(color: _eqMuted, fontSize: 10)),
                const SizedBox(height: 5),
                Text('${index + 1} / ${_environmentProfiles.length} · Swipe to browse',
                  style: const TextStyle(color: Color(0xFF8FEAFF), fontSize: 9, fontWeight: FontWeight.w700)),
              ]),
            );
          },
        ),
      ),
      const SizedBox(height: 12),
      Row(children: [
        const Expanded(child: Text('ENVIRONMENT INTENSITY',
          style: TextStyle(color: _eqInk, fontWeight: FontWeight.w700, fontSize: 11))),
        Text('$_environmentIntensity%', style: const TextStyle(color: _eqMuted, fontWeight: FontWeight.w800)),
      ]),
      Slider(
        value: _environmentIntensity.toDouble(), min: 0, max: 100, divisions: 20,
        activeColor: const Color(0xFF168BFF),
        onChanged: (value) => setState(() => _environmentIntensity = value.round()),
        onChangeEnd: (_) => _applyEnvironment(),
      ),
      Text(_environmentLoading ? 'CONNECTING…' : _environmentStatus,
        style: const TextStyle(color: _eqMuted, fontSize: 10)),
      const SizedBox(height: 4),
      Text(
        'Bass Boost: ${_environmentCapabilities['bassBoost'] == true ? 'supported' : 'unavailable'}  ·  Virtualizer: ${_environmentCapabilities['virtualizer'] == true ? 'supported' : 'unavailable'}  ·  Loudness: ${_environmentCapabilities['loudnessEnhancer'] == true ? 'supported' : 'unavailable'}',
        style: const TextStyle(color: _eqMuted, fontSize: 9),
      ),
      const SizedBox(height: 4),
      const Text('INOX, IMAX and Dolby are Mms-inspired profiles, not brand certifications.',
        style: TextStyle(color: _eqMuted, fontSize: 9, height: 1.4)),
    ]),
  );

  @override
  void initState() {
    super.initState();
    _meterClock = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))
      ..addListener(() { if (mounted) setState(() {}); })
      ..repeat();
    _outputBridge.getCurrentOutput().then((value) {
      if (mounted) setState(() => _audioOutput = value);
    }).catchError((_) {});
    _outputSubscription = _outputBridge.outputChanges.listen((value) {
      if (mounted) setState(() => _audioOutput = value);
    });
    _subscription = _player.playbackState.listen((state) {
      if (mounted) {
        setState(() {
          _playing = state.isPlaying;
          _liveBass = state.isPlaying ? state.bass.clamp(0.0, 1.0) : 0;
          _liveMid = state.isPlaying ? state.mid.clamp(0.0, 1.0) : 0;
          _liveTreble = state.isPlaying ? state.treble.clamp(0.0, 1.0) : 0;
          _liveEnergy = state.isPlaying ? state.energy.clamp(0.0, 1.0) : 0;
        });
      }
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
    final generation = ++_attachGeneration;
    setState(() { _sessionId=id; _loading=true; _supported=false; });
    try {
      final info=await _bridge.initialize(id);
      if(!mounted || generation != _attachGeneration)return;
      setState(() {
        _nativeBands=(info['bands'] as num?)?.toInt() ?? 0;
        _minLevel=(info['minLevel'] as num?)?.toInt() ?? -1500;
        _maxLevel=(info['maxLevel'] as num?)?.toInt() ?? 1500;
        _supported=_nativeBands>0; _loading=false;
        _status=_nativeBands>0
          ? '$_nativeBands-band hardware EQ connected; ten controls map to device frequencies'
          : 'This device exposes no hardware EQ bands';
      });
      await _bridge.setEnabled(_enabled);
      await _attachEnvironment(id);
      if (!mounted || generation != _attachGeneration) return;
      await _apply();
    } catch(e) {
      if(mounted && generation == _attachGeneration) {
        setState((){_loading=false;_supported=false;_status='Equalizer unavailable: $e';});
      }
    }
  }
  Future<void> _apply() async {
    try { await _bridge.setBands(_gains.map((v)=>(v*100).round().clamp(_minLevel,_maxLevel)).toList()); }
    catch(e){if(mounted)setState(()=>_status='Could not apply EQ: $e');}
  }
  void _choose(String g){setState((){_genre=g;_gains=List<double>.from(_profiles[g]!);});_apply();}
  double _meter(double level, double phase) {
    if (!_playing) return 0;
    final wave = .88 + .12 * (0.5 + 0.5 * math.sin((_meterClock.value * math.pi * 2) + phase));
    return (level * wave).clamp(0.0, 1.0);
  }
  Future<void> _changeVolume(double delta) async {
    final next = (_volume + delta).clamp(0.0, 1.0).toDouble();
    setState(() => _volume = next);
    try { await _player.setVolume(next); } catch (_) {}
  }
  @override
  void dispose(){_subscription?.cancel();_outputSubscription?.cancel();_environmentPager.dispose();_meterClock.dispose();super.dispose();}

  @override
  Widget build(BuildContext context)=>Scaffold(
    backgroundColor: Colors.transparent,
    appBar: AppBar(backgroundColor: Colors.transparent,foregroundColor:_eqInk,elevation:0,title:const Text('MMS PRO AUDIO EQ',style:TextStyle(fontSize:13,letterSpacing:1.3,fontWeight:FontWeight.w800))),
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
              '${_audioOutput!.channelMode} · ${_audioOutput!.channels} Android-reported channel${_audioOutput!.channels == 1 ? '' : 's'}',
              style: const TextStyle(color: _eqMuted, fontSize: 10),
            ),
          ])),
          Text(_audioOutput?.channelMode ?? '—',
            style: const TextStyle(color: Color(0xFF70D8FF), fontWeight: FontWeight.w900, letterSpacing: 1)),
        ]),
      ),
      const SizedBox(height:16),
      Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(.06),
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: Colors.white12),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const Expanded(child: Text('LIVE AUDIO ANALYSER',
              style: TextStyle(color: _eqInk, fontWeight: FontWeight.w800, letterSpacing: 1))),
            Text(_playing ? 'LIVE' : 'IDLE',
              style: TextStyle(color: _playing ? const Color(0xFF72F0C1) : _eqMuted,
                fontSize: 10, fontWeight: FontWeight.w900, letterSpacing: 1.2)),
          ]),
          const SizedBox(height: 15),
          Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
            _StereoMeter(label: 'L', level: _meter(_liveEnergy, 0)),
            const SizedBox(width: 8),
            _StereoMeter(label: 'R', level: _meter(_liveEnergy, math.pi / 5)),
            const SizedBox(width: 16),
            Expanded(child: Column(children: [
              _LiveBandBar(label: 'BASS', level: _meter(_liveBass, 0), color: const Color(0xFF55C8FF)),
              const SizedBox(height: 10),
              _LiveBandBar(label: 'MID', level: _meter(_liveMid, 1.7), color: const Color(0xFFB69AFF)),
              const SizedBox(height: 10),
              _LiveBandBar(label: 'TREBLE', level: _meter(_liveTreble, 3.2), color: const Color(0xFFFFA7D5)),
            ])),
          ]),
          const SizedBox(height: 9),
          const Text('L/R meters follow the live output envelope; separate channel metering depends on device audio-effect support.',
            style: TextStyle(color: _eqMuted, fontSize: 9, height: 1.4)),
        ]),
      ),
      const SizedBox(height:14),
      Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(color: Colors.white.withOpacity(.055),
          borderRadius: BorderRadius.circular(20), border: Border.all(color: Colors.white12)),
        child: Row(children: [
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('MASTER VOLUME', style: TextStyle(color: _eqInk, fontWeight: FontWeight.w800, letterSpacing: 1, fontSize: 11)),
            const SizedBox(height: 5),
            Text('${(_volume * 100).round()}% · drag dial up/down',
              style: const TextStyle(color: _eqMuted, fontSize: 10)),
          ])),
          GestureDetector(
            onVerticalDragUpdate: (details) => _changeVolume(-details.delta.dy / 180),
            onTapDown: (details) => _changeVolume(details.localPosition.dy < 44 ? .04 : -.04),
            child: CustomPaint(
              size: const Size(86, 86),
              painter: _VolumeDialPainter(_volume),
            ),
          ),
        ]),
      ),
      const SizedBox(height:18),
      _environmentStudio(),
      const SizedBox(height:18),
      Container(padding:const EdgeInsets.all(16),decoration:BoxDecoration(color:Colors.white.withOpacity(.06),borderRadius:BorderRadius.circular(22),border:Border.all(color:Colors.white12)),child:Column(children:[
        const Align(alignment:Alignment.centerLeft,child:Text('10-CONTROL EQUALIZER',style:TextStyle(color:_eqInk,fontWeight:FontWeight.w800,letterSpacing:1))),
        const SizedBox(height:5),
        const Align(alignment: Alignment.centerLeft, child: Text('Controls are mapped to the actual centre frequencies exposed by this phone; hardware band count varies by device.', style: TextStyle(color: _eqMuted, fontSize: 10))),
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

class _LiveBandBar extends StatelessWidget {
  const _LiveBandBar({required this.label, required this.level, required this.color});
  final String label;
  final double level;
  final Color color;
  @override
  Widget build(BuildContext context) => Row(children: [
    SizedBox(width: 48, child: Text(label, style: const TextStyle(
      color: _eqMuted, fontSize: 9, fontWeight: FontWeight.w800, letterSpacing: .7))),
    Expanded(child: ClipRRect(
      borderRadius: BorderRadius.circular(8),
      child: SizedBox(height: 12, child: Stack(children: [
        Positioned.fill(child: ColoredBox(color: Colors.white10)),
        FractionallySizedBox(widthFactor: level, child: DecoratedBox(
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(8),
            boxShadow: [BoxShadow(color: color.withOpacity(.4), blurRadius: 8)]))),
      ])),
    )),
  ]);
}

class _StereoMeter extends StatelessWidget {
  const _StereoMeter({required this.label, required this.level});
  final String label;
  final double level;
  @override
  Widget build(BuildContext context) => SizedBox(width: 20, height: 106, child: Column(children: [
    Expanded(child: Align(alignment: Alignment.bottomCenter, child: FractionallySizedBox(
      heightFactor: level, widthFactor: 1, child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(6),
          gradient: const LinearGradient(begin: Alignment.bottomCenter, end: Alignment.topCenter,
            colors: [Color(0xFF48D8C8), Color(0xFFB9F18B), Color(0xFFFFC66E)]),
        ),
      ),
    ))),
    const SizedBox(height: 5),
    Text(label, style: const TextStyle(color: _eqMuted, fontSize: 9, fontWeight: FontWeight.w900)),
  ]));
}

class _VolumeDialPainter extends CustomPainter {
  _VolumeDialPainter(this.value);
  final double value;
  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width * .39;
    final track = Paint()..style = PaintingStyle.stroke..strokeWidth = 7
      ..strokeCap = StrokeCap.round..color = Colors.white24;
    canvas.drawCircle(center, radius, track);
    final active = Paint()..style = PaintingStyle.stroke..strokeWidth = 7
      ..strokeCap = StrokeCap.round..color = const Color(0xFF75D9FF);
    canvas.drawArc(Rect.fromCircle(center: center, radius: radius),
      math.pi * .75, math.pi * 1.5 * value, false, active);
    final angle = math.pi * .75 + math.pi * 1.5 * value;
    final pointer = Offset(center.dx + math.cos(angle) * radius,
      center.dy + math.sin(angle) * radius);
    canvas.drawLine(center, pointer, Paint()..color = Colors.white..strokeWidth = 3..strokeCap = StrokeCap.round);
    canvas.drawCircle(center, 5, Paint()..color = const Color(0xFF75D9FF));
    final tp = TextPainter(text: const TextSpan(text: 'VOL', style: TextStyle(
      color: Colors.white70, fontSize: 9, fontWeight: FontWeight.w800)),
      textDirection: TextDirection.ltr)..layout();
    tp.paint(canvas, Offset(center.dx - tp.width / 2, size.height - 14));
  }
  @override
  bool shouldRepaint(covariant _VolumeDialPainter oldDelegate) => oldDelegate.value != value;
}
