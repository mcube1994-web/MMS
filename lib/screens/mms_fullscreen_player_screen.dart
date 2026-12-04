import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../audio/cube_playback_bridge.dart';
import 'equalizer_screen.dart';
import '../visualizer/mms_visualizer_catalog.dart';

/// Full-screen MMS player surface. The visualizer remains edge-to-edge;
/// a double tap hides/reveals every overlay control.
class MmsFullscreenPlayerScreen extends StatefulWidget {
  const MmsFullscreenPlayerScreen({super.key});

  @override
  State<MmsFullscreenPlayerScreen> createState() =>
      _MmsFullscreenPlayerScreenState();
}

class _MmsFullscreenPlayerScreenState extends State<MmsFullscreenPlayerScreen>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _player = CubePlaybackBridge();
  late final AnimationController _clock;
  StreamSubscription<CubePlaybackState>? _subscription;
  CubePlaybackState? _playback;
  ui.FragmentProgram? _shader;
  int _world = 0;
  int _preset = 0;
  double _intensity = 1.0;
  double _speed = 1.0;
  double _glow = 0.75;
  bool _kaleidoscope = false;
  bool _controlsVisible = true;
  bool _loadingShader = true;
  String? _shaderError;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _clock = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 24),
    )..repeat();
    _subscription = _player.playbackState.listen((state) {
      if (mounted) setState(() => _playback = state);
    });
    ui.FragmentProgram.fromAsset('shaders/mms_vizz_engine.frag').then((value) {
      if (mounted) setState(() {
        _shader = value;
        _loadingShader = false;
      });
    }).catchError((Object error) {
      if (mounted) setState(() {
        _shaderError = error.toString();
        _loadingShader = false;
      });
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _clock.repeat();
    } else {
      _clock.stop();
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _subscription?.cancel();
    _clock.dispose();
    super.dispose();
  }

  Future<void> _togglePlayback() async {
    final state = _playback;
    if (state == null || state.title.isEmpty) return;
    if (state.isPlaying) {
      await _player.pause();
    } else {
      await _player.resume();
    }
  }

  Future<void> _seek(double value) async {
    final duration = _playback?.duration ?? Duration.zero;
    if (duration <= Duration.zero) return;
    await _player.seekTo(Duration(
      milliseconds: (duration.inMilliseconds * value).round(),
    ));
  }

  void _showQueueSummary() {
    final state = _playback;
    if (state == null || state.queueSize == 0) return;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF11152B),
      builder: (context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('UP NEXT',
                  style: TextStyle(color: Colors.white,
                      fontWeight: FontWeight.w800, letterSpacing: 2)),
              const SizedBox(height: 14),
              Text('Track ${state.currentIndex + 1} of ${state.queueSize}',
                  style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 6),
              const Text('Queue order is available; track titles are not yet '
                  'exposed by the playback bridge.',
                  style: TextStyle(color: Colors.white54, fontSize: 12)),
            ],
          ),
        ),
      ),
    );
  }

  String _time(Duration value) =>
      '${value.inMinutes}:${value.inSeconds.remainder(60).toString().padLeft(2, '0')}';


  void _showVisualizerFx() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF10152D),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (sheetContext) => StatefulBuilder(
        builder: (sheetContext, setSheetState) => SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 18, 22, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(
                  width: 38, height: 4,
                  decoration: BoxDecoration(color: Colors.white30,
                    borderRadius: BorderRadius.circular(8)),
                )),
                const SizedBox(height: 18),
                const Text('VISUAL ENGINE CONTROLS',
                  style: TextStyle(color: Colors.white, fontSize: 14,
                    fontWeight: FontWeight.w900, letterSpacing: 1.4)),
                const SizedBox(height: 4),
                const Text('Tune motion and light while the scene is running.',
                  style: TextStyle(color: Colors.white60, fontSize: 12)),
                const SizedBox(height: 18),
                _EffectSlider(
                  title: 'Animation speed', value: _speed,
                  min: 0.25, max: 2.5,
                  valueLabel: '${_speed.toStringAsFixed(2)}×',
                  onChanged: (value) {
                    setState(() => _speed = value);
                    setSheetState(() {});
                  },
                ),
                const SizedBox(height: 12),
                _EffectSlider(
                  title: 'Bloom-style glow', value: _glow,
                  min: 0, max: 1.5,
                  valueLabel: '${(_glow * 100).round()}%',
                  onChanged: (value) {
                    setState(() => _glow = value);
                    setSheetState(() {});
                  },
                ),
                const SizedBox(height: 8),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeColor: const Color(0xFFE879F9),
                  title: const Text('Kaleidoscope symmetry',
                    style: TextStyle(color: Colors.white,
                      fontSize: 13, fontWeight: FontWeight.w700)),
                  subtitle: const Text('Fold the scene into six mirrored sectors',
                    style: TextStyle(color: Colors.white54, fontSize: 11)),
                  value: _kaleidoscope,
                  onChanged: (value) {
                    setState(() => _kaleidoscope = value);
                    setSheetState(() {});
                  },
                ),
                const SizedBox(height: 8),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: () {
                      setState(() {
                        _speed = 1.0;
                        _glow = 0.75;
                        _kaleidoscope = false;
                      });
                      setSheetState(() {});
                    },
                    child: const Text('RESET FX',
                      style: TextStyle(color: Color(0xFF8FEAFF),
                        fontWeight: FontWeight.w800, letterSpacing: 1)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final state = _playback;
    final hasTrack = state != null && state.title.isNotEmpty;
    final duration = state?.duration ?? Duration.zero;
    final position = state?.position ?? Duration.zero;
    final progress = duration.inMilliseconds > 0
        ? (position.inMilliseconds / duration.inMilliseconds)
            .clamp(0.0, 1.0).toDouble()
        : 0.0;

    return Scaffold(
      backgroundColor: const Color(0xFF050713),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () {
          if (!_controlsVisible) setState(() => _controlsVisible = true);
        },
        onDoubleTap: () => setState(() => _controlsVisible = !_controlsVisible),
        onHorizontalDragEnd: (details) {
          final velocity = details.primaryVelocity ?? 0;
          if (velocity.abs() < 180) return;
          setState(() => _world = ( _world + (velocity < 0 ? 1 : -1) +
              mmsVisualizerScenes.length) % mmsVisualizerScenes.length);
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            if (_shader != null)
              AnimatedBuilder(
                animation: _clock,
                builder: (_, __) => CustomPaint(
                  painter: _MmsPlayerShaderPainter(
                    program: _shader!,
                    time: _clock.value * 24,
                    bass: (state?.bass ?? 0) * _intensity,
                    lowMid: (state?.lowMid ?? 0) * _intensity,
                    mid: (state?.mid ?? 0) * _intensity,
                    highMid: (state?.highMid ?? 0) * _intensity,
                    treble: (state?.treble ?? 0) * _intensity,
                    energy: (state?.energy ?? 0) * _intensity,
                    beat: (state?.beat ?? 0) * _intensity,
                    world: _world,
                    preset: _preset,
                    speed: _speed,
                    glow: _glow,
                    kaleidoscope: _kaleidoscope,
                    spectrum: state?.spectrum ?? const <double>[],
                  ),
                ),
              )
            else
              const DecoratedBox(
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: Alignment(0, -.25),
                    radius: 1.2,
                    colors: [Color(0xFF29205D), Color(0xFF050713)],
                  ),
                ),
              ),
            if (_loadingShader)
              const Center(child: CircularProgressIndicator(
                color: Color(0xFF9C83FF))),
            if (_shaderError != null)
              const Center(child: Text('Visualizer shader unavailable',
                  style: TextStyle(color: Colors.white70))),
            if (_controlsVisible)
              SafeArea(
                child: Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
                      child: Row(
                        children: [
                          _GlassButton(
                            icon: Icons.arrow_back_rounded,
                            onTap: () => Navigator.maybePop(context),
                          ),
                          const Spacer(),
                          const Column(
                            children: [
                              Text('MMS', style: TextStyle(color: Colors.white,
                                  fontSize: 20, fontWeight: FontWeight.w900,
                                  letterSpacing: 3)),
                              Text('MUSIC  •  VISUALIZER',
                                  style: TextStyle(color: Colors.white70,
                                      fontSize: 9, letterSpacing: 1.5)),
                            ],
                          ),
                          const Spacer(),
                          _GlassButton(
                            icon: Icons.auto_awesome_rounded,
                            onTap: _showVisualizerFx,
                          ),
                          const SizedBox(width: 8),
                          _GlassButton(
                            icon: Icons.tune_rounded,
                            onTap: () => Navigator.push(context,
                              MaterialPageRoute<void>(builder: (_) =>
                                const CubeEqualizerScreen())),
                          ),
                          const SizedBox(width: 8),
                          _GlassButton(
                            icon: Icons.queue_music_rounded,
                            onTap: _showQueueSummary,
                            enabled: hasTrack && (state?.queueSize ?? 0) > 0,
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 28, vertical: 5),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _RoundNav(icon: Icons.chevron_left_rounded,
                            onTap: () => setState(() => _world =
                              (_world - 1 + mmsVisualizerScenes.length) % mmsVisualizerScenes.length)),
                          const SizedBox(width: 12),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 20, vertical: 9),
                            decoration: BoxDecoration(
                              color: const Color(0xAA10152D),
                              borderRadius: BorderRadius.circular(24),
                              border: Border.all(color: Colors.white24),
                            ),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(mmsVisualizerScenes[_world].toUpperCase(),
                                  style: const TextStyle(color: Colors.white,
                                    fontSize: 10, fontWeight: FontWeight.w900,
                                    letterSpacing: 1)),
                                const SizedBox(height: 3),
                                Text('SCENE ${_world + 1}  /  ${mmsVisualizerScenes.length}',
                                  style: const TextStyle(color: Colors.white60,
                                    fontSize: 8, fontWeight: FontWeight.w700,
                                    letterSpacing: 1)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          _RoundNav(icon: Icons.chevron_right_rounded,
                            onTap: () => setState(() => _world =
                              (_world + 1) % mmsVisualizerScenes.length)),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    SizedBox(
                      height: 38,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        itemCount: mmsVisualizerPresets.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (context, index) => ChoiceChip(
                          label: Text(mmsVisualizerPresets[index]),
                          selected: _preset == index,
                          onSelected: (_) => setState(() => _preset = index),
                          selectedColor: const Color(0xFF7653B8),
                          backgroundColor: const Color(0x9910152D),
                          labelStyle: TextStyle(
                            color: _preset == index ? Colors.white : Colors.white70,
                            fontSize: 11,
                          ),
                          side: BorderSide(
                            color: _preset == index ? const Color(0xFFE879F9) : Colors.white24,
                          ),
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(24, 3, 24, 0),
                      child: Row(
                        children: [
                          const Icon(Icons.graphic_eq_rounded,
                              color: Color(0xFFB9A6FF), size: 17),
                          const SizedBox(width: 8),
                          const Text('AUDIO REACTIVITY',
                              style: TextStyle(color: Colors.white70,
                                  fontSize: 9, letterSpacing: 1.1,
                                  fontWeight: FontWeight.w700)),
                          Expanded(
                            child: SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                trackHeight: 2,
                                thumbShape: const RoundSliderThumbShape(
                                    enabledThumbRadius: 5),
                                overlayShape: SliderComponentShape.noOverlay,
                              ),
                              child: Slider(
                                value: _intensity,
                                min: 0,
                                max: 2,
                                onChanged: (value) =>
                                    setState(() => _intensity = value),
                                activeColor: const Color(0xFFE879F9),
                                inactiveColor: Colors.white24,
                              ),
                            ),
                          ),
                          SizedBox(
                            width: 32,
                            child: Text('${(_intensity * 100).round()}%',
                                textAlign: TextAlign.end,
                                style: const TextStyle(color: Colors.white70,
                                    fontSize: 9)),
                          ),
                        ],
                      ),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.transparent, Color(0xDD050713),
                            Color(0xFF050713)],
                        ),
                      ),
                      child: Column(
                        children: [
                          Row(
                            children: [
                              const Icon(Icons.graphic_eq_rounded,
                                  color: Color(0xFFEF72E8), size: 25),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(hasTrack ? state!.title : 'No song playing',
                                      maxLines: 1, overflow: TextOverflow.ellipsis,
                                      style: const TextStyle(color: Colors.white,
                                        fontSize: 19, fontWeight: FontWeight.w800)),
                                    Text(hasTrack ? 'MMS · Local / active source'
                                      : 'Choose a song from your library',
                                      style: const TextStyle(color: Colors.white70,
                                        fontSize: 11)),
                                  ],
                                ),
                              ),
                              const Icon(Icons.favorite_border_rounded,
                                  color: Colors.white, size: 25),
                            ],
                          ),
                          const SizedBox(height: 12),
                          SliderTheme(
                            data: SliderTheme.of(context).copyWith(
                              trackHeight: 3,
                              activeTrackColor: const Color(0xFFE879F9),
                              inactiveTrackColor: Colors.white30,
                              thumbColor: Colors.white,
                              overlayColor: const Color(0x33E879F9),
                            ),
                            child: Slider(
                              value: progress,
                              onChanged: hasTrack && duration > Duration.zero
                                  ? _seek : null,
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 3),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text(_time(position), style: const TextStyle(
                                    color: Colors.white70, fontSize: 10)),
                                Text(_time(duration), style: const TextStyle(
                                    color: Colors.white70, fontSize: 10)),
                              ],
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                            children: [
                              _GlassButton(icon: Icons.skip_previous_rounded,
                                onTap: hasTrack ? _player.previous : null),
                              GestureDetector(
                                onTap: _togglePlayback,
                                child: Container(
                                  width: 82, height: 82,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: const Color(0xFFE879F9), width: 3),
                                    boxShadow: const [BoxShadow(
                                      color: Color(0x88E879F9), blurRadius: 24)],
                                    image: const DecorationImage(
                                      image: AssetImage('assets/cube_player_art.webp'),
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                  child: DecoratedBox(
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      color: Colors.black.withOpacity(.28),
                                    ),
                                    child: Icon(
                                      state?.isPlaying == true
                                          ? Icons.pause_rounded
                                          : Icons.play_arrow_rounded,
                                      color: Colors.white, size: 43),
                                  ),
                                ),
                              ),
                              _GlassButton(icon: Icons.skip_next_rounded,
                                onTap: hasTrack ? _player.next : null),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              _GlassButton(icon: Icons.home_rounded,
                                onTap: () => Navigator.popUntil(
                                  context, (route) => route.isFirst)),
                              Text(mmsVisualizerScenes[_world], style: const TextStyle(
                                color: Colors.white70, fontSize: 10)),
                              _GlassButton(icon: Icons.queue_music_rounded,
                                onTap: _showQueueSummary,
                                enabled: hasTrack && (state?.queueSize ?? 0) > 0),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}


class _EffectSlider extends StatelessWidget {
  const _EffectSlider({
    required this.title,
    required this.value,
    required this.min,
    required this.max,
    required this.valueLabel,
    required this.onChanged,
  });

  final String title;
  final double value, min, max;
  final String valueLabel;
  final ValueChanged<double> onChanged;

  @override
  Widget build(BuildContext context) => Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Row(children: [
        Expanded(child: Text(title,
          style: const TextStyle(color: Colors.white70,
            fontSize: 12, fontWeight: FontWeight.w700))),
        Text(valueLabel,
          style: const TextStyle(color: Color(0xFF8FEAFF),
            fontSize: 11, fontWeight: FontWeight.w800)),
      ]),
      SliderTheme(
        data: SliderTheme.of(context).copyWith(
          trackHeight: 3,
          thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
          overlayShape: SliderComponentShape.noOverlay,
        ),
        child: Slider(
          value: value.clamp(min, max).toDouble(),
          min: min,
          max: max,
          onChanged: onChanged,
          activeColor: const Color(0xFF8FEAFF),
          inactiveColor: Colors.white24,
        ),
      ),
    ],
  );
}

class _GlassButton extends StatelessWidget {
  const _GlassButton({required this.icon, required this.onTap,
    this.enabled = true});
  final IconData icon;
  final VoidCallback? onTap;
  final bool enabled;
  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0x66151A35),
    shape: const CircleBorder(),
    child: InkWell(
      onTap: enabled ? onTap : null,
      customBorder: const CircleBorder(),
      child: SizedBox(width: 44, height: 44,
        child: Icon(icon, color: enabled ? Colors.white : Colors.white24,
          size: 22)),
    ),
  );
}

class _RoundNav extends StatelessWidget {
  const _RoundNav({required this.icon, required this.onTap});
  final IconData icon;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: const Color(0x9910152D),
    shape: const CircleBorder(),
    child: InkWell(onTap: onTap, customBorder: const CircleBorder(),
      child: SizedBox(width: 40, height: 40,
        child: Icon(icon, color: Colors.white, size: 27))),
  );
}

class _MmsPlayerShaderPainter extends CustomPainter {
  const _MmsPlayerShaderPainter({required this.program, required this.time,
    required this.bass, required this.lowMid, required this.mid,
    required this.highMid, required this.treble, required this.energy,
    required this.beat, required this.world, required this.preset,
    required this.speed, required this.glow, required this.kaleidoscope,
    required this.spectrum});
  final ui.FragmentProgram program;
  final double time, bass, lowMid, mid, highMid, treble, energy, beat;
  final int world;
  final int preset;
  final double speed, glow;
  final bool kaleidoscope;
  final List<double> spectrum;

  @override
  void paint(Canvas canvas, Size size) {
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
      ..setFloat(8, preset.toDouble())
      ..setFloat(9, lowMid)
      ..setFloat(10, highMid)
      ..setFloat(11, beat)
      ..setFloat(12, speed)
      ..setFloat(13, glow)
      ..setFloat(14, kaleidoscope ? 1.0 : 0.0);
    for (var index = 0; index < 48; index++) {
      shader.setFloat(15 + index,
          index < spectrum.length ? spectrum[index] : 0.0);
    }
    canvas.drawRect(Offset.zero & size, Paint()..shader = shader);
    shader.dispose();
  }

  @override
  bool shouldRepaint(covariant _MmsPlayerShaderPainter old) =>
      old.time != time || old.bass != bass || old.mid != mid ||
      old.lowMid != lowMid || old.highMid != highMid ||
      old.treble != treble || old.energy != energy || old.beat != beat || old.world != world || old.preset != preset || old.speed != speed || old.glow != glow || old.kaleidoscope != kaleidoscope || !identical(old.spectrum, spectrum);
}
