import 'dart:async';
import '../audio/cube_playback_bridge.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

const _worlds = <String>[
  'Galaxy Universe','Cosmic Collision','Space Journey','Ocean World',
  'Storm & Fire','Swargaloka','Nature World','Neon Dimension',
  'Liquid Dreams','NeuroFocus','Aurora Cathedral','Fractal Garden',
  'Solar Pulse','Crystal Cavern','Particle Orchestra','Aurora Particle Bloom',
];

class VisualizerPrototypeScreen extends StatefulWidget {
  const VisualizerPrototypeScreen({super.key});
  @override
  State<VisualizerPrototypeScreen> createState() => _VisualizerPrototypeScreenState();
}

class _VisualizerPrototypeScreenState extends State<VisualizerPrototypeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _clock;
  ui.FragmentProgram? _program;
  int _world = 0;
  int _preset = 0;
  static const _presetNames = <String>['Pulse', 'Flow', 'Prism', 'Surge', 'Dream'];
  double _intensity = .72;
  bool _reducedMotion = false;
  StreamSubscription<CubePlaybackState>? _audioSubscription;
  double _bass = 0, _lowMid = 0, _mid = 0, _highMid = 0, _treble = 0, _energy = 0, _beat = 0;
  bool _appVisible = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _audioSubscription = CubePlaybackBridge().playbackState.listen((state) {
      if (!mounted) return;
      setState(() { _bass = state.bass; _lowMid = state.lowMid; _mid = state.mid; _highMid = state.highMid; _treble = state.treble; _energy = state.energy; _beat = state.beat; });
    });
    _clock = AnimationController(vsync: this, duration: const Duration(seconds: 24))..repeat();
    ui.FragmentProgram.fromAsset('shaders/cube_visualizer.frag').then((p) {
      if (mounted) setState(() => _program = p);
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final visible = state == AppLifecycleState.resumed;
    if (_appVisible == visible) return;
    _appVisible = visible;
    if (visible) {
      if (!_reducedMotion) _clock.repeat();
    } else {
      _clock.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _audioSubscription?.cancel();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    backgroundColor: const Color(0xFF050713),
    body: SafeArea(child: Column(children: [
      Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 18, 8),
        child: Row(children: [
          IconButton(onPressed: () => Navigator.maybePop(context),
            icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white)),
          const Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('MMS  /  VISUALIZER', style: TextStyle(color: Color(0xFFBDA8FF), fontSize: 10, letterSpacing: 2, fontWeight: FontWeight.w700)),
            SizedBox(height: 3),
            Text('Immersive Visual Worlds', style: TextStyle(color: Colors.white, fontSize: 19, fontWeight: FontWeight.w700)),
          ])),
          const Icon(Icons.graphic_eq_rounded, color: Color(0xFF71E5F5), size: 24),
        ]),
      ),
      SizedBox(height: 52, child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: _worlds.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) => ChoiceChip(
          label: Text(_worlds[i]),
          selected: _world == i,
          onSelected: (_) => setState(() => _world = i),
          selectedColor: const Color(0xFF7358D9),
          backgroundColor: const Color(0xFF1A1C32),
          labelStyle: TextStyle(color: _world == i ? Colors.white : Colors.white70, fontSize: 11),
          side: BorderSide(color: _world == i ? const Color(0xFFBDA8FF) : Colors.white12),
        ),
      )),
      Expanded(child: AnimatedBuilder(
        animation: _clock,
        builder: (context, _) {
          final phase = _reducedMotion ? 0.0 : _clock.value;
          final bass = _bass * _intensity;
          final mid = _mid * _intensity;
          final treble = _treble * _intensity;
          return _program == null ? const Center(child: CircularProgressIndicator(color: Color(0xFFBDA8FF)))
            : CustomPaint(painter: _ShaderPainter(program: _program!, time: phase * 24,
              bass: bass, lowMid: _lowMid * _intensity, mid: mid, highMid: _highMid * _intensity, treble: treble, energy: _energy * _intensity, beat: _beat * _intensity, world: _world, preset: _preset), child: const SizedBox.expand());
        },
      )),
      SizedBox(height: 38, child: ListView.separated(
        padding: const EdgeInsets.symmetric(horizontal: 16),
        scrollDirection: Axis.horizontal,
        itemCount: _presetNames.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (context, i) => ChoiceChip(
          label: Text(_presetNames[i]),
          selected: _preset == i,
          onSelected: (_) => setState(() => _preset = i),
          selectedColor: const Color(0xFF7358D9),
          backgroundColor: const Color(0xFF1A1C32),
          labelStyle: TextStyle(color: _preset == i ? Colors.white : Colors.white70, fontSize: 11),
        ),
      )),
      Padding(padding: const EdgeInsets.fromLTRB(22, 12, 22, 18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_worlds[_world], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
        Row(children: [
          const Expanded(child: Text('Motion intensity', style: TextStyle(color: Colors.white70, fontSize: 13))),
          Text('${(_intensity * 100).round()}%', style: const TextStyle(color: Color(0xFF8FEAFF), fontWeight: FontWeight.w700)),
        ]),
        Slider(value: _intensity, onChanged: (v) => setState(() => _intensity = v),
          activeColor: const Color(0xFF8D75FF), inactiveColor: Colors.white12),
        SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Reduced motion', style: TextStyle(color: Colors.white70, fontSize: 13)),
          value: _reducedMotion, activeColor: const Color(0xFF8D75FF), onChanged: (v) => setState(() {
            _reducedMotion = v;
            if (!_appVisible) return;
            if (v) {
              _clock.stop();
            } else {
              _clock.repeat();
            }
          })),
        const Text('LIVE PLAYBACK FFT · PLAY AN MMS TRACK',
          style: TextStyle(color: Colors.orangeAccent, fontSize: 9, letterSpacing: 1.0)),
      ])),
    ])),
  );
}

class _ShaderPainter extends CustomPainter {
  const _ShaderPainter({required this.program, required this.time, required this.bass, required this.lowMid, required this.mid, required this.highMid, required this.treble, required this.energy, required this.beat, required this.world, required this.preset});
  final ui.FragmentProgram program;
  final double time, bass, lowMid, mid, highMid, treble, energy, beat;
  final int world, preset;
  @override
  void paint(Canvas canvas, Size size) {
    final shader = program.fragmentShader();
    shader
      ..setFloat(0, size.width)..setFloat(1, size.height)..setFloat(2, time)
      ..setFloat(3, bass)..setFloat(4, mid)..setFloat(5, treble)
      ..setFloat(6, energy)..setFloat(7, world.toDouble())..setFloat(8, preset.toDouble())
      ..setFloat(9, lowMid)..setFloat(10, highMid)..setFloat(11, beat);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    shader.dispose();
  }
  @override
  bool shouldRepaint(covariant _ShaderPainter old) =>
    old.time != time || old.bass != bass || old.lowMid != lowMid || old.mid != mid || old.highMid != highMid || old.treble != treble || old.energy != energy || old.beat != beat || old.world != world || old.preset != preset;
}
