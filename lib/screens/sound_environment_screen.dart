import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../audio/cube_playback_bridge.dart';
import '../audio/cube_sound_environment_bridge.dart';

const _envInk = Color(0xFFF9F8FF);
const _envMuted = Color(0xFFDCE0FF);

class CubeSoundEnvironmentScreen extends StatefulWidget {
  const CubeSoundEnvironmentScreen({super.key});
  @override
  State<CubeSoundEnvironmentScreen> createState() => _CubeSoundEnvironmentScreenState();
}

class _CubeSoundEnvironmentScreenState extends State<CubeSoundEnvironmentScreen> {
  final _bridge = CubeSoundEnvironmentBridge();
  final _player = CubePlaybackBridge();
  StreamSubscription<CubePlaybackState>? _subscription;
  int _sessionId = 0;
  int _intensity = 75;
  bool _loading = true;
  String _status = 'Start Cube playback to connect sound processing';
  String _selected = 'Cinema Hall';
  Map<Object?, Object?> _capabilities = const {};

  static const _profiles = <String, ({String subtitle, int bass, int space, int gain})>{
    'INOX Theatre': (subtitle: 'Balanced premium theatre profile', bass: 220, space: 360, gain: 120),
    'IMAX Cinema': (subtitle: 'Wide cinematic impact profile', bass: 300, space: 520, gain: 180),
    'Dolby Cinema': (subtitle: 'Controlled bass and spacious presentation', bass: 180, space: 420, gain: 100),
    'Premium Theatre': (subtitle: 'Full-range theatre listening', bass: 240, space: 300, gain: 140),
    'Cinema Hall': (subtitle: 'Cinematic default environment', bass: 200, space: 280, gain: 100),
    'Concert Hall': (subtitle: 'Live performance spaciousness', bass: 120, space: 620, gain: 80),
    'Large Hall': (subtitle: 'Broad hall ambience profile', bass: 160, space: 540, gain: 80),
    'Small Hall': (subtitle: 'Compact room presentation', bass: 100, space: 180, gain: 60),
    'Studio Room': (subtitle: 'Tighter, restrained monitoring profile', bass: 60, space: 0, gain: 0),
    'Night Cinema': (subtitle: 'Gentler low-volume listening profile', bass: 80, space: 140, gain: 40),
  };

  @override
  void initState() {
    super.initState();
    _subscription = _player.playbackState.listen((state) {
      if (state.audioSessionId > 0 && state.audioSessionId != _sessionId) {
        _attach(state.audioSessionId);
      }
    });
  }

  Future<void> _attach(int id) async {
    if (!mounted) return;
    setState(() { _sessionId = id; _loading = true; });
    try {
      final capabilities = await _bridge.initialize(id);
      if (!mounted) return;
      setState(() {
        _capabilities = capabilities;
        _loading = false;
        final count = capabilities.values.where((v) => v == true).length;
        _status = count == 0
            ? 'This device exposes no supported Cube environment effects'
            : '$count audio processing components connected';
      });
      await _apply();
    } on PlatformException catch (error) {
      if (mounted) setState(() { _loading = false; _status = error.message ?? 'Environment unavailable'; });
    } catch (error) {
      if (mounted) setState(() { _loading = false; _status = 'Environment unavailable: $error'; });
    }
  }

  Future<void> _apply() async {
    final profile = _profiles[_selected]!;
    try {
      final supported = await _bridge.applyProfile(
        bass: profile.bass,
        space: profile.space,
        gainMb: profile.gain,
        intensity: _intensity,
      );
      if (!mounted) return;
      setState(() {
        _capabilities = supported;
        final count = supported.values.where((v) => v == true).length;
        _status = count == 0
            ? 'Selected profile saved; no supported processing effect is active'
            : '$_selected · $count supported effects applied';
      });
    } on PlatformException catch (error) {
      if (mounted) setState(() => _status = error.message ?? 'Could not apply environment');
    }
  }

  void _select(String name) {
    setState(() => _selected = name);
    _apply();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF151A38),
    appBar: AppBar(
      backgroundColor: Colors.transparent,
      foregroundColor: _envInk,
      elevation: 0,
      title: const Text('SOUND ENVIRONMENT', style: TextStyle(fontSize: 13, letterSpacing: 1.2, fontWeight: FontWeight.w800)),
    ),
    body: SafeArea(child: ListView(padding: const EdgeInsets.all(18), children: [
      Container(
        padding: const EdgeInsets.all(17),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(22),
          gradient: const LinearGradient(colors: [Color(0xFF524E9B), Color(0xFF252D60)]),
          border: Border.all(color: Colors.white24),
        ),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('IMMERSIVE ENVIRONMENT STUDIO', style: TextStyle(color: _envInk, fontWeight: FontWeight.w800, letterSpacing: .7)),
          const SizedBox(height: 7),
          const Text('Choose a listening-space profile. Cube applies only audio effects supported by your device.', style: TextStyle(color: _envMuted, fontSize: 12, height: 1.45)),
          const SizedBox(height: 16),
          Row(children: [
            const Expanded(child: Text('Environment intensity', style: TextStyle(color: _envInk, fontWeight: FontWeight.w700))),
            Text('$_intensity%', style: const TextStyle(color: _envMuted, fontWeight: FontWeight.w700)),
          ]),
          Slider(
            value: _intensity.toDouble(),
            min: 0,
            max: 100,
            divisions: 20,
            activeColor: const Color(0xFF168BFF),
            onChanged: (v) => setState(() => _intensity = v.round()),
            onChangeEnd: (_) => _apply(),
          ),
        ]),
      ),
      const SizedBox(height: 16),
      ..._profiles.entries.map((entry) {
        final active = _selected == entry.key;
        return Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Material(
            color: active ? const Color(0xFF303B78) : Colors.white.withOpacity(.06),
            borderRadius: BorderRadius.circular(17),
            child: InkWell(
              borderRadius: BorderRadius.circular(17),
              onTap: () => _select(entry.key),
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(color: active ? const Color(0xFF168BFF) : Colors.white12, width: active ? 1.4 : 1),
                ),
                child: Row(children: [
                  Icon(active ? Icons.radio_button_checked_rounded : Icons.radio_button_off_rounded, color: active ? const Color(0xFF39A5FF) : _envMuted),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(entry.key, style: const TextStyle(color: _envInk, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 3),
                    Text(entry.value.subtitle, style: const TextStyle(color: _envMuted, fontSize: 11)),
                  ])),
                  if (active) const Icon(Icons.graphic_eq_rounded, color: Color(0xFF39A5FF)),
                ]),
              ),
            ),
          ),
        );
      }),
      const SizedBox(height: 8),
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(color: Colors.white.withOpacity(.05), borderRadius: BorderRadius.circular(16)),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(_loading ? 'CONNECTING…' : _status, style: const TextStyle(color: _envInk, fontSize: 11, fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text('Bass Boost: ' + (_capabilities['bassBoost'] == true ? 'supported' : 'unavailable') + ' · Virtualizer: ' + (_capabilities['virtualizer'] == true ? 'supported' : 'unavailable') + ' · Loudness: ' + (_capabilities['loudnessEnhancer'] == true ? 'supported' : 'unavailable'), style: const TextStyle(color: _envMuted, fontSize: 10)),
        ]),
      ),
      const SizedBox(height: 10),
      const Text('INOX, IMAX and Dolby names describe Cube-inspired listening profiles only; they do not indicate brand certification or official processing.', style: TextStyle(color: _envMuted, fontSize: 10, height: 1.5)),
    ])),
  );
}
