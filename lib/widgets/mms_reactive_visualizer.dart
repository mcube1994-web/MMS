import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../audio/mms_playback_bridge.dart';
import '../audio/mms_visualizer_catalog.dart';

/// Exactly the same 15 catalogued scenes shown by the Visualizer screen.
const mmsVisualizerWorlds = <String>[
  for (final scene in mmsVisualizerScenes) scene.name,
];

/// Native-resolution fragment-shader visualizer shared by Now Playing.
class MmsReactiveVisualizer extends StatefulWidget {
  const MmsReactiveVisualizer({super.key, this.world = 0, this.intensity = .82});
  final int world;
  final double intensity;

  @override
  State<MmsReactiveVisualizer> createState() => _MmsReactiveVisualizerState();
}

class _MmsReactiveVisualizerState extends State<MmsReactiveVisualizer>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const _scenePreferenceKey = 'mms.visualizer.selected_scene.v1';

  late final AnimationController _clock;
  StreamSubscription<MmsPlaybackState>? _subscription;
  ui.FragmentProgram? _program;
  double _bass = 0, _mid = 0, _treble = 0, _energy = 0;
  bool _foreground = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _restoreSelectedScene();
    mmsSelectedVisualizerWorld.addListener(_onSelectedWorldChanged);
    _clock = AnimationController(
      vsync: this, duration: const Duration(seconds: 24),
    )..repeat();
    _subscription = MmsPlaybackBridge().playbackState.listen((state) {
      if (!mounted) return;
      setState(() {
        _bass = state.isPlaying ? state.bass.clamp(0.0, 1.0) : 0;
        _mid = state.isPlaying ? state.mid.clamp(0.0, 1.0) : 0;
        _treble = state.isPlaying ? state.treble.clamp(0.0, 1.0) : 0;
        _energy = state.isPlaying ? state.energy.clamp(0.0, 1.0) : 0;
      });
    });
    ui.FragmentProgram.fromAsset('shaders/mms_visualizer.frag').then((program) {
      if (mounted) setState(() => _program = program);
    }).catchError((_) {
      if (mounted) setState(() => _program = null);
    });
  }

  Future<void> _restoreSelectedScene() async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final saved = preferences.getInt(_scenePreferenceKey);
      if (!mounted || saved == null ||
          saved < 0 || saved >= mmsVisualizerScenes.length) return;
      mmsSelectedVisualizerWorld.value = saved;
    } catch (_) {
      // Keep the first distinct scene if preferences are unavailable.
    }
  }

  void _onSelectedWorldChanged() {
    if (mounted) setState(() {});
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _foreground = state == AppLifecycleState.resumed;
    if (_foreground) {
      _clock.repeat();
    } else {
      _clock.stop();
    }
  }

  @override
  void didUpdateWidget(covariant MmsReactiveVisualizer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.world != widget.world || oldWidget.intensity != widget.intensity) {
      setState(() {});
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    mmsSelectedVisualizerWorld.removeListener(_onSelectedWorldChanged);
    _subscription?.cancel();
    _clock.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _clock,
        builder: (context, _) {
          final program = _program;
          if (program == null) {
            return const DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  colors: [Color(0xFF25235D), Color(0xFF080B20), Color(0xFF030611)],
                ),
              ),
              child: Center(
                child: Icon(Icons.graphic_eq_rounded, color: Color(0x668FEAFF), size: 54),
              ),
            );
          }
          return CustomPaint(
            painter: _MmsVisualizerPainter(
              program: program,
              time: _clock.value * 24,
              bass: _bass * widget.intensity,
              mid: _mid * widget.intensity,
              treble: _treble * widget.intensity,
              energy: _energy * widget.intensity,
              world: mmsSelectedVisualizerWorld.value.clamp(0, mmsVisualizerScenes.length - 1),
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _MmsVisualizerPainter extends CustomPainter {
  const _MmsVisualizerPainter({
    required this.program, required this.time, required this.bass,
    required this.mid, required this.treble, required this.energy,
    required this.world,
  });

  final ui.FragmentProgram program;
  final double time, bass, mid, treble, energy;
  final int world;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    final shader = program.fragmentShader();
    shader
      ..setFloat(0, size.width)
      ..setFloat(1, size.height)
      ..setFloat(2, time)
      ..setFloat(3, bass)
      ..setFloat(4, mid)
      ..setFloat(5, treble)
      ..setFloat(6, energy)
      ..setFloat(7, world.toDouble())
      ..setFloat(8, .5)
      ..setFloat(9, .5)
      ..setFloat(10, 0)
      ..setFloat(11, 1)
      ..setFloat(12, 0)
      ..setFloat(13, .35);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    shader.dispose();
  }

  @override
  bool shouldRepaint(covariant _MmsVisualizerPainter old) =>
      old.time != time || old.bass != bass || old.mid != mid ||
      old.treble != treble || old.energy != energy || old.world != world;
}
