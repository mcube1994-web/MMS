import 'dart:async';
import '../audio/mms_playback_bridge.dart';
import '../audio/mms_visualizer_catalog.dart';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

final _worlds = mmsVisualizerScenes.map((scene) => scene.name).toList(growable: false);

class VisualizerPrototypeScreen extends StatefulWidget {
  const VisualizerPrototypeScreen({super.key, this.initialSceneIndex = 0});
  final int initialSceneIndex;
  @override
  State<VisualizerPrototypeScreen> createState() => _VisualizerPrototypeScreenState();
}

class _VisualizerPrototypeScreenState extends State<VisualizerPrototypeScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final AnimationController _clock;
  ui.FragmentProgram? _program;
  String? _shaderError;
  int _world = 0;
  double _intensity = .72;
  bool _reducedMotion = false;
  StreamSubscription<MmsPlaybackState>? _audioSubscription;
  double _bass = 0, _mid = 0, _treble = 0, _energy = 0;
  bool _isPlaying = false;
  bool _appVisible = true;
  Offset _touch = const Offset(.5, .5);
  double _touchStartedAt = 0;
  double _zoom = 1;
  double _rotation = 0;
  double _galaxyBlend = .35;
  double _gestureStartZoom = 1;
  double _gestureStartRotation = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _world = widget.initialSceneIndex.clamp(0, mmsVisualizerScenes.length - 1);
    _restoreSelectedScene();
    _audioSubscription = MmsPlaybackBridge().playbackState.listen((state) {
      if (!mounted) return;
      setState(() { _bass = state.bass; _mid = state.mid; _treble = state.treble; _energy = state.energy; _isPlaying = state.isPlaying; });
    });
    _clock = AnimationController(vsync: this, duration: const Duration(seconds: 24))..repeat();
    ui.FragmentProgram.fromAsset('shaders/mms_visualizer.frag').then((program) {
      if (mounted) setState(() => _program = program);
    }).catchError((Object error) {
      if (mounted) setState(() => _shaderError = error.toString());
    });
  }


  static const _scenePreferenceKey = 'mms.visualizer.selected_scene.v1';

  Future<void> _restoreSelectedScene() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getInt(_scenePreferenceKey);
      if (!mounted || saved == null || saved < 0 || saved >= mmsVisualizerScenes.length) return;
      setState(() => _world = saved);
      mmsSelectedVisualizerWorld.value = saved;
    } catch (_) {
      // The default scene remains available if preferences cannot be read.
    }
  }

  Future<void> _selectScene(int index) async {
    if (index < 0 || index >= mmsVisualizerScenes.length) return;
    setState(() => _world = index);
    mmsSelectedVisualizerWorld.value = index;
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_scenePreferenceKey, index);
    } catch (_) {
      // Scene selection remains active for this session even if saving fails.
    }
  }

  Future<void> _showScenePicker() async {
    final selected = await showModalBottomSheet<int>(
      context: context,
      isScrollControlled: true,
      backgroundColor: const Color(0xFF10152E),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (sheetContext) => SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * .72,
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 12, 12),
              child: Row(children: [
                const Expanded(child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('CHANGE VISUALIZATION',
                      style: TextStyle(color: Colors.white, fontSize: 13,
                        fontWeight: FontWeight.w900, letterSpacing: 1)),
                    SizedBox(height: 4),
                    Text('Choose a different visual world',
                      style: TextStyle(color: Colors.white60, fontSize: 11)),
                  ],
                )),
                IconButton(
                  onPressed: () => Navigator.pop(sheetContext),
                  icon: const Icon(Icons.close_rounded, color: Colors.white70),
                ),
              ]),
            ),
            Expanded(child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 18),
              itemCount: mmsVisualizerScenes.length,
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                mainAxisSpacing: 9,
                crossAxisSpacing: 9,
                childAspectRatio: 2.55,
              ),
              itemBuilder: (context, index) {
                final scene = mmsVisualizerScenes[index];
                final isSelected = index == _world;
                return Material(
                  color: isSelected ? const Color(0xFF51428E) : const Color(0xFF20243E),
                  borderRadius: BorderRadius.circular(13),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(13),
                    onTap: () => Navigator.pop(sheetContext, index),
                    child: Container(
                      padding: const EdgeInsets.all(11),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF8FEAFF) : Colors.white12,
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(scene.name, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Colors.white,
                              fontWeight: FontWeight.w800, fontSize: 11)),
                          const SizedBox(height: 4),
                          Text(scene.engine, maxLines: 1, overflow: TextOverflow.ellipsis,
                            style: const TextStyle(color: Color(0xFFBDA8FF), fontSize: 9)),
                        ],
                      ),
                    ),
                  ),
                );
              },
            )),
          ]),
        ),
      ),
    );
    if (selected != null) await _selectScene(selected);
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

  void _setTouch(Offset local, Size size) {
    if (size.width <= 0 || size.height <= 0) return;
    setState(() {
      _touch = Offset(
        (local.dx / size.width).clamp(0.0, 1.0),
        (local.dy / size.height).clamp(0.0, 1.0),
      );
      _touchStartedAt = _clock.value * 24;
    });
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
          TextButton.icon(
            onPressed: _showScenePicker,
            icon: const Icon(Icons.swap_horiz_rounded, color: Color(0xFF8FEAFF), size: 19),
            label: const Text('CHANGE',
              style: TextStyle(color: Color(0xFF8FEAFF), fontSize: 10,
                fontWeight: FontWeight.w900, letterSpacing: .7)),
            style: TextButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
              backgroundColor: const Color(0xFF20243E),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          ),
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
          onSelected: (_) => _selectScene(i),
          selectedColor: const Color(0xFF7358D9),
          backgroundColor: const Color(0xFF1A1C32),
          labelStyle: TextStyle(color: _world == i ? Colors.white : Colors.white70, fontSize: 11),
          side: BorderSide(color: _world == i ? const Color(0xFFBDA8FF) : Colors.white12),
        ),
      )),
      Padding(padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4), child: Row(children: [
        const Text('VIEW', style: TextStyle(color: Color(0xFF8FEAFF), fontSize: 9, letterSpacing: 1.4)),
        const Spacer(),
        IconButton(tooltip: 'Zoom out', onPressed: () => setState(() => _zoom = (_zoom / 1.35).clamp(.72, 32.0)), icon: const Icon(Icons.remove_circle_outline, color: Colors.white70, size: 20)),
        IconButton(tooltip: 'Reset view', onPressed: () => setState(() { _zoom = 1; _rotation = 0; _galaxyBlend = .35; }), icon: const Icon(Icons.center_focus_strong, color: Color(0xFFBDA8FF), size: 20)),
        IconButton(tooltip: 'Zoom in', onPressed: () => setState(() => _zoom = (_zoom * 1.35).clamp(.72, 32.0)), icon: const Icon(Icons.add_circle_outline, color: Colors.white70, size: 20)),
      ])),
      Expanded(child: LayoutBuilder(builder: (context, constraints) {
        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onScaleStart: (details) {
            _gestureStartZoom = _zoom;
            _gestureStartRotation = _rotation;
            _setTouch(details.localFocalPoint, constraints.biggest);
          },
          onScaleUpdate: (details) {
            _zoom = (_gestureStartZoom * details.scale).clamp(.72, 32.0);
            _rotation = _gestureStartRotation + details.rotation;
            if (mmsVisualizerScenes[_world].rendererIndex == 0) _galaxyBlend = (_galaxyBlend - details.focalPointDelta.dy * .0025).clamp(0.0, 1.0);
            _setTouch(details.localFocalPoint, constraints.biggest);
          },
          onTapDown: (details) => _setTouch(details.localPosition, constraints.biggest),
          child: AnimatedBuilder(
            animation: _clock,
            builder: (context, _) {
              final phase = _reducedMotion ? 0.0 : _clock.value;
              final time = phase * 24;
              final ripple = (_touchStartedAt == 0 ? 0.0 : (1 - (time - _touchStartedAt) / 2.4)).clamp(0.0, 1.0);
              return _program == null
                ? Center(child: _shaderError == null
                    ? const CircularProgressIndicator(color: Color(0xFFBDA8FF))
                    : Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(mainAxisSize: MainAxisSize.min, children: [
                          const Icon(Icons.broken_image_outlined, color: Colors.white54, size: 36),
                          const SizedBox(height: 12),
                          const Text('Visualizer shader could not be loaded',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700)),
                          const SizedBox(height: 8),
                          Text(_shaderError!, textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white54, fontSize: 10)),
                        ]),
                      ))
                : CustomPaint(
                    painter: _ShaderPainter(
                      program: _program!, time: time,
                      bass: _bass * _intensity, mid: _mid * _intensity,
                      treble: _treble * _intensity, energy: _energy * _intensity,
                      world: mmsVisualizerScenes[_world].rendererIndex, touch: _touch, touchStrength: ripple,
                      zoom: _zoom, rotation: _rotation, galaxyBlend: _galaxyBlend,
                    ),
                    child: const SizedBox.expand(),
                  );
            },
          ),
        );
      })),
      if (mmsVisualizerScenes[_world].rendererIndex == 0)
        Padding(padding: const EdgeInsets.fromLTRB(18, 2, 18, 2), child: Row(children: [
          const Text('GALAXY LAYERS', style: TextStyle(color: Color(0xFF8FEAFF), fontSize: 9, letterSpacing: 1.1)),
          Expanded(child: Slider(value: _galaxyBlend, onChanged: (v) => setState(() => _galaxyBlend = v), activeColor: const Color(0xFF8D75FF), inactiveColor: Colors.white12)),
          Text('${(_galaxyBlend * 100).round()}%', style: const TextStyle(color: Colors.white70, fontSize: 10)),
        ])),
      Padding(padding: const EdgeInsets.fromLTRB(22, 8, 22, 18), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_worlds[_world], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 16)),
        Text('${mmsVisualizerScenes[_world].engine}  ·  ${mmsVisualizerScenes[_world].preset}', style: const TextStyle(color: Color(0xFFBDA8FF), fontSize: 11, letterSpacing: .4)),
        Text(mmsVisualizerScenes[_world].audioMapping, style: const TextStyle(color: Colors.white60, fontSize: 10)),
        const SizedBox(height: 5),
        Row(children: [
          Icon(_isPlaying ? Icons.graphic_eq_rounded : Icons.pause_circle_outline_rounded, color: _isPlaying ? const Color(0xFF8FEAFF) : Colors.white38, size: 15),
          const SizedBox(width: 6),
          Expanded(child: Text(_isPlaying ? 'LIVE SIGNAL  ·  B ${(_bass * 100).round()}  M ${(_mid * 100).round()}  T ${(_treble * 100).round()}' : 'Waiting for MMS playback signal', style: const TextStyle(color: Colors.white60, fontSize: 10, letterSpacing: .5))),
        ]),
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
        const Text('15 DISTINCT ENGINES  ·  5 INSPIRED + 10 MMS ORIGINAL  ·  DRAG / PINCH',
          style: TextStyle(color: Color(0xFF8FEAFF), fontSize: 9, letterSpacing: 1.0)),
      ])),
    ])),
  );
}

class _ShaderPainter extends CustomPainter {
  const _ShaderPainter({
    required this.program, required this.time, required this.bass,
    required this.mid, required this.treble, required this.energy,
    required this.world, required this.touch, required this.touchStrength,
    required this.zoom, required this.rotation, required this.galaxyBlend,
  });
  final ui.FragmentProgram program;
  final double time, bass, mid, treble, energy, touchStrength, zoom, rotation, galaxyBlend;
  final Offset touch;
  final int world;
  @override
  void paint(Canvas canvas, Size size) {
    final shader = program.fragmentShader();
    shader
      ..setFloat(0, size.width)..setFloat(1, size.height)..setFloat(2, time)
      ..setFloat(3, bass)..setFloat(4, mid)..setFloat(5, treble)
      ..setFloat(6, energy)..setFloat(7, world.toDouble())
      ..setFloat(8, touch.dx)..setFloat(9, touch.dy)
      ..setFloat(10, touchStrength)..setFloat(11, zoom)
      ..setFloat(12, rotation)..setFloat(13, galaxyBlend);
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    shader.dispose();
  }
  @override
  bool shouldRepaint(covariant _ShaderPainter old) =>
    old.time != time || old.bass != bass || old.mid != mid ||
    old.treble != treble || old.energy != energy || old.world != world ||
    old.touch != touch || old.touchStrength != touchStrength ||
    old.zoom != zoom || old.rotation != rotation || old.galaxyBlend != galaxyBlend;
}
