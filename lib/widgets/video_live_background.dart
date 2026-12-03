import 'dart:async';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../background/scenic_scene_selector.dart';
import '../background/scenic_gif_catalog.dart';
import '../background/scenic_scene_store.dart';

/// Global animated weather/time wallpaper. Real GIFs render above an offline painter fallback.
class VideoLiveBackground extends StatefulWidget {
  const VideoLiveBackground({
    super.key,
    this.gifCatalog = const ScenicGifCatalog(),
    this.weatherLoader,
  });

  final ScenicGifCatalog gifCatalog;

  /// Optional caller-supplied weather source. The widget never requests
  /// location permission or obtains coordinates itself.
  final Future<ScenicWeatherSnapshot?> Function()? weatherLoader;

  @override
  State<VideoLiveBackground> createState() => _VideoLiveBackgroundState();
}

class _VideoLiveBackgroundState extends State<VideoLiveBackground>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  final _selector = const ScenicSceneSelector();
  Timer? _clock;
  Timer? _weatherClock;
  late final AnimationController _ambientAnimation;
  bool _systemReducedMotion = false;
  ScenicDayPeriod _period = ScenicDayPeriod.morning;
  ScenicWeather _weather = ScenicWeather.unknown;
  bool _weatherLoading = false;
  bool _weatherRefreshQueued = false;
  bool _dailyLoading = false;
  bool _dailyRefreshQueued = false;
  bool _foreground = true;
  int _dailyVariantIndex = 0;
  int _gifPrecacheGeneration = 0;
  String? _precachedGifPath;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ambientAnimation = AnimationController(vsync: this, duration: const Duration(seconds: 54))..repeat();
    _refreshPeriod();
    _refreshDailyVariant();
    WidgetsBinding.instance.addPostFrameCallback((_) => _precacheCurrentGif());
    _clock = Timer.periodic(const Duration(minutes: 5), (_) => _refreshPeriod());
    _refreshWeather();
    if (widget.weatherLoader != null) {
      _weatherClock = Timer.periodic(
        const Duration(hours: 2),
        (_) => _refreshWeather(),
      );
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reduced = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    if (_systemReducedMotion != reduced) {
      _systemReducedMotion = reduced;
      _syncAmbientAnimation();
    }
  }

  void _syncAmbientAnimation() {
    if (_foreground && !_systemReducedMotion) {
      if (!_ambientAnimation.isAnimating) _ambientAnimation.repeat();
    } else {
      _ambientAnimation.stop();
    }
  }

  @override
  void didUpdateWidget(covariant VideoLiveBackground oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.gifCatalog != widget.gifCatalog) {
      _precachedGifPath = null;
      _refreshDailyVariant();
      _precacheCurrentGif();
    }
    if (oldWidget.weatherLoader != widget.weatherLoader) {
      _weatherClock?.cancel();
      _weatherClock = null;
      if (_weatherLoading) {
        _weatherRefreshQueued = true;
      } else {
        _refreshWeather();
      }
      if (widget.weatherLoader != null && _foreground) {
        _weatherClock = Timer.periodic(
          const Duration(hours: 2),
          (_) => _refreshWeather(),
        );
      }
    }
  }

  Future<void> _refreshWeather() async {
    final loader = widget.weatherLoader;
    if (loader == null || !_foreground) return;
    if (_weatherLoading) {
      _weatherRefreshQueued = true;
      return;
    }
    _weatherLoading = true;
    try {
      final snapshot = await loader();
      // Ignore a response from a loader that was replaced while it was in flight.
      if (!mounted || !identical(loader, widget.weatherLoader) || snapshot == null) {
        return;
      }
      if (!_foreground) {
        // A response completing after backgrounding is stale by the time the
        // app is visible again; schedule one fresh read on resume instead.
        _weatherRefreshQueued = true;
        return;
      }
      final nextWeather = _selector.weatherKind(snapshot);
      if (nextWeather != _weather) {
        setState(() => _weather = nextWeather);
        await _refreshDailyVariant();
        _precacheCurrentGif();
      }
    } catch (_) {
      // Keep the last known weather and the painter fallback on failure.
    } finally {
      _weatherLoading = false;
      final refreshAgain = _weatherRefreshQueued;
      // Always consume the queued flag, even when backgrounded, disposed, or
      // when the replacement loader has been removed.
      _weatherRefreshQueued = false;
      if (mounted && _foreground && refreshAgain &&
          widget.weatherLoader != null) {
        unawaited(_refreshWeather());
      }
    }
  }

  void _refreshPeriod() {
    final now = DateTime.now();
    final nextPeriod = _selector.dayPeriod(now);
    if (mounted && nextPeriod != _period) {
      setState(() => _period = nextPeriod);
      _refreshDailyVariant();
      _precacheCurrentGif();
    }
  }


  Future<void> _refreshDailyVariant() async {
    if (!_foreground) return;
    // Coalesce overlapping weather/daypart changes instead of dropping the
    // latest scene while a SharedPreferences read is still in flight.
    if (_dailyLoading) {
      _dailyRefreshQueued = true;
      return;
    }
    final scene = ScenicScene(period: _period, weather: _weather);
    final catalog = widget.gifCatalog;
    final choices = catalog.assetsFor(scene);
    if (choices.isEmpty) {
      if (mounted && _dailyVariantIndex != 0) {
        setState(() => _dailyVariantIndex = 0);
      }
      return;
    }
    _dailyLoading = true;
    try {
      final preferences = await SharedPreferences.getInstance();
      final selection = await ScenicSceneStore(preferences).selectForToday(
        localDate: DateTime.now(),
        sceneCount: choices.length,
      );
      final currentScene = ScenicScene(period: _period, weather: _weather);
      // Do not publish a selection calculated for a scene that became stale
      // while preferences were loading. The queued refresh will handle it.
      if (mounted && currentScene == scene &&
          catalog == widget.gifCatalog &&
          selection.index != _dailyVariantIndex) {
        setState(() => _dailyVariantIndex = selection.index);
        _precacheCurrentGif();
      }
    } catch (_) {
      // Keep the first registered variant if persistence is unavailable.
    } finally {
      _dailyLoading = false;
      final refreshAgain = _dailyRefreshQueued;
      // Resume always performs its own refresh, so never retain a stale queue
      // while backgrounded or after disposal.
      _dailyRefreshQueued = false;
      if (mounted && _foreground && refreshAgain) {
        unawaited(_refreshDailyVariant());
      }
    }
  }


  /// Decode the selected GIF before it becomes visible. Generation tokens
  /// prevent a slow decode for an old scene from winning after a scene change.
  void _precacheCurrentGif() {
    if (!mounted || !_foreground) return;
    final path = widget.gifCatalog.assetFor(
      ScenicScene(period: _period, weather: _weather),
      variantIndex: _dailyVariantIndex,
    );
    if (path == null || path == _precachedGifPath) return;
    final generation = ++_gifPrecacheGeneration;
    unawaited(() async {
      try {
        final provider = _gifImageProvider(path);
        await precacheImage(provider, context);
        if (!mounted || !_foreground ||
            generation != _gifPrecacheGeneration) return;
        _precachedGifPath = path;
        setState(() {});
      } catch (_) {
        // Image.asset's errorBuilder remains the final fallback.
      }
    }());
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final active = state == AppLifecycleState.resumed;
    if (_foreground == active) return;
    _foreground = active;
    _syncAmbientAnimation();
    if (active) {
      _refreshPeriod();
      _refreshWeather();
      _refreshDailyVariant();
      _precacheCurrentGif();
      _clock ??= Timer.periodic(const Duration(minutes: 5), (_) => _refreshPeriod());
      if (widget.weatherLoader != null) {
        _weatherClock ??= Timer.periodic(
          const Duration(hours: 2),
          (_) => _refreshWeather(),
        );
      }
    } else {
      _gifPrecacheGeneration++;
      _clock?.cancel();
      _clock = null;
      _weatherClock?.cancel();
      _weatherClock = null;
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _gifPrecacheGeneration++;
    _ambientAnimation.dispose();
    _clock?.cancel();
    _weatherClock?.cancel();
    super.dispose();
  }

  ImageProvider<Object> _gifImageProvider(String source) {
    final uri = Uri.tryParse(source);
    if (uri != null && uri.hasScheme && (uri.scheme == 'https' || uri.scheme == 'http')) {
      return NetworkImage(source);
    }
    return AssetImage(source);
  }

  Widget _buildGifImage(String source, {Key? key}) {
    final uri = Uri.tryParse(source);
    if (uri != null && uri.hasScheme && (uri.scheme == 'https' || uri.scheme == 'http')) {
      return Image.network(
        source,
        key: key,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        errorBuilder: (_, __, ___) => const SizedBox.shrink(),
      );
    }
    return Image.asset(
      source,
      key: key,
      fit: BoxFit.cover,
      gaplessPlayback: true,
      errorBuilder: (_, __, ___) => const SizedBox.shrink(),
    );
  }

  @override
  Widget build(BuildContext context) {
    final gifPath = widget.gifCatalog.assetFor(
      ScenicScene(period: _period, weather: _weather),
      variantIndex: _dailyVariantIndex,
    );
    return RepaintBoundary(
      child: Stack(fit: StackFit.expand, children: [
        AnimatedBuilder(
          animation: _ambientAnimation,
          builder: (context, _) => CustomPaint(
            painter: _DaypartPainter(_period, _weather, _ambientAnimation.value),
          ),
        ),
        if (gifPath != null && gifPath == _precachedGifPath)
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 900),
            switchInCurve: Curves.easeOut,
            switchOutCurve: Curves.easeIn,
            child: _buildGifImage(
              gifPath,
              key: ValueKey(gifPath),
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, __, ___) => const SizedBox.shrink(),
            ),
          ),
      ]),
    );
  }
}

class _DaypartPainter extends CustomPainter {
  const _DaypartPainter(this.period, this.weather, this.phase);
  final ScenicDayPeriod period;
  final ScenicWeather weather;
  final double phase;

  int get _index => ScenicDayPeriod.values.indexOf(period);

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    const palettes = <List<Color>>[
      // Midnight
      [Color(0xFF07132F), Color(0xFF172B55), Color(0xFF061B35)],
      // Morning
      [Color(0xFFFFC28C), Color(0xFF9DC9E8), Color(0xFF245C83)],
      // Noon
      [Color(0xFF65B9E9), Color(0xFFB7E1ED), Color(0xFF17658A)],
      // Afternoon
      [Color(0xFF263F69), Color(0xFF477D9A), Color(0xFF092B49)],
      // Evening
      [Color(0xFFFF9B78), Color(0xFF8067A4), Color(0xFF193B66)],
      // Night
      [Color(0xFF101A3D), Color(0xFF1A315B), Color(0xFF06142D)],
    ];
    final colors = palettes[_index.clamp(0, palettes.length - 1)];
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xFF263F69), Color(0xFF092B49)],
    ).createShader(rect));
    canvas.drawRect(rect, Paint()..shader = LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: colors,
    ).createShader(rect));

    // Low-motion aurora ribbons keep the global fallback alive even when
    // no licensed GIF asset has been bundled for the selected scene.
    if (period == ScenicDayPeriod.night ||
        period == ScenicDayPeriod.midnight ||
        period == ScenicDayPeriod.morning ||
        period == ScenicDayPeriod.evening) {
      final ribbonPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = size.width * .003
        ..strokeCap = StrokeCap.round;
      const ribbonColors = [Color(0xFF78CFC9), Color(0xFF9B9AEF), Color(0xFFE7B1D5)];
      for (var band = 0; band < ribbonColors.length; band++) {
        ribbonPaint.color = ribbonColors[band].withOpacity(.10);
        final path = Path();
        for (var x = 0.0; x <= size.width; x += 9) {
          final progress = x / size.width;
          final envelope = math.sin(math.pi * progress).abs();
          final y = size.height * (.17 + band * .065) +
              math.sin(progress * math.pi * 2.2 + phase * math.pi * 2 + band) *
                  size.height * .026 * envelope;
          if (x == 0) { path.moveTo(x, y); } else { path.lineTo(x, y); }
        }
        canvas.drawPath(path, ribbonPaint);
      }
    }

    final sunColor = period == ScenicDayPeriod.night || period == ScenicDayPeriod.midnight
        ? const Color(0xFFE7EDFF) : const Color(0xFFFFE4B1);
    final sunCenter = Offset(size.width * .72, size.height * .25);
    canvas.drawCircle(sunCenter, size.width * .105,
      Paint()..color = sunColor.withOpacity(.10)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28));
    canvas.drawCircle(sunCenter, size.width * .047,
      Paint()..color = sunColor.withOpacity(.88));

    if (period == ScenicDayPeriod.night || period == ScenicDayPeriod.midnight) {
      final stars = Paint()..color = Colors.white.withOpacity(.75);
      for (var i = 0; i < 58; i++) {
        final x = (((i * 79 + 23) % 997) / 997 * size.width + phase * size.width * .025) % size.width;
        final y = ((i * 131 + 17) % 503) / 503 * size.height * .58;
        canvas.drawCircle(Offset(x, y), (i % 3 + 1) * .55, stars);
      }
    }

    final seaTop = size.height * .59;
    final seaRect = Rect.fromLTWH(0, seaTop, size.width, size.height - seaTop);
    canvas.drawRect(seaRect, Paint()..shader = const LinearGradient(
      begin: Alignment.topCenter, end: Alignment.bottomCenter,
      colors: [Color(0xFF1D6685), Color(0xFF061D39)],
    ).createShader(seaRect));
    final wavePaint = Paint()..style = PaintingStyle.stroke..strokeWidth = 1.2
      ..color = Colors.white.withOpacity(period == ScenicDayPeriod.night ? .12 : .24);
    for (var row = 0; row < 18; row++) {
      final y = seaTop + row * size.height * .023;
      final path = Path()..moveTo(0, y);
      for (var x = 0.0; x <= size.width; x += 12) {
        path.lineTo(x, y + math.sin(x / 38 + row * .7 + phase * math.pi * 2) * (2 + row * .12));
      }
      canvas.drawPath(path, wavePaint);
    }
    final glass = Paint()..strokeWidth = 1.4..strokeCap = StrokeCap.round
      ..color = Colors.white.withOpacity(.16);
    for (var i = 0; i < 19; i++) {
      final x = ((i * 83 + 11) % 997) / 997 * size.width;
      final y = ((i * 59 + 7) % 431) / 431 * size.height * .82;
      canvas.drawLine(Offset(x, y), Offset(x - 2, y + size.height * .045), glass);
    }
    switch (weather) {
      case ScenicWeather.cloudy:
        final cloudPaint = Paint()..color = const Color(0xFFB9C8D8).withOpacity(.12);
        for (var i = 0; i < 7; i++) {
          final x = ((i * 157 + phase * 34) % 997) / 997 * size.width;
          final y = size.height * (.12 + (i % 3) * .09);
          canvas.drawCircle(Offset(x, y), size.width * (.09 + (i % 2) * .025), cloudPaint);
        }
        break;
      case ScenicWeather.rain:
      case ScenicWeather.heavyRain:
        final heavy = weather == ScenicWeather.heavyRain;
        final rainPaint = Paint()
          ..color = const Color(0xFFB7D9F4).withOpacity(heavy ? .30 : .20)
          ..strokeWidth = heavy ? 1.7 : 1.0
          ..strokeCap = StrokeCap.round;
        for (var i = 0; i < (heavy ? 150 : 90); i++) {
          final x = ((i * 73 + phase * size.width * (heavy ? .85 : .55)) % 997) / 997 * size.width;
          final y = ((i * 131 + phase * size.height * 1.8) % 991) / 991 * size.height;
          canvas.drawLine(Offset(x, y), Offset(x - (heavy ? 7 : 4), y + (heavy ? 20 : 13)), rainPaint);
        }
        break;
      case ScenicWeather.thunderstorm:
        canvas.drawRect(rect, Paint()..color = const Color(0xFF050B1B).withOpacity(.26));
        final flash = math.pow(math.max(0.0, math.sin(phase * math.pi * 2 * 3)), 28).toDouble();
        if (flash > .45) {
          final lightning = Path()..moveTo(size.width * .72, size.height * .12);
          lightning.lineTo(size.width * .64, size.height * .29);
          lightning.lineTo(size.width * .70, size.height * .29);
          lightning.lineTo(size.width * .56, size.height * .52);
          canvas.drawPath(lightning, Paint()
            ..color = const Color(0xFFE4F3FF).withOpacity(flash)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.0
            ..strokeJoin = StrokeJoin.round
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
        }
        final stormRain = Paint()..color = const Color(0xFFB7D9F4).withOpacity(.24)
          ..strokeWidth = 1.5;
        for (var i = 0; i < 130; i++) {
          final x = ((i * 61 + phase * size.width) % 991) / 991 * size.width;
          final y = ((i * 127 + phase * size.height * 2) % 997) / 997 * size.height;
          canvas.drawLine(Offset(x, y), Offset(x - 6, y + 18), stormRain);
        }
        break;
      case ScenicWeather.snow:
      case ScenicWeather.cold:
        final snow = Paint()..color = const Color(0xFFE9F5FF).withOpacity(.72);
        for (var i = 0; i < 78; i++) {
          final x = ((i * 89 + math.sin(phase * math.pi * 2 + i) * 24) % 997) / 997 * size.width;
          final y = ((i * 127 + phase * size.height * .55) % 997) / 997 * size.height;
          canvas.drawCircle(Offset(x, y), 1.0 + (i % 3) * .65, snow);
        }
        break;
      case ScenicWeather.fog:
        canvas.drawRect(rect, Paint()..shader = LinearGradient(
          begin: Alignment.topCenter, end: Alignment.bottomCenter,
          colors: [Colors.white.withOpacity(.10), Colors.white.withOpacity(.30), Colors.white.withOpacity(.08)],
          stops: const [0, .55, 1],
        ).createShader(rect));
        break;
      case ScenicWeather.heatwave:
        final shimmer = Paint()..color = const Color(0xFFFFD08B).withOpacity(.10)
          ..strokeWidth = 2;
        for (var row = 0; row < 9; row++) {
          final y = size.height * (.32 + row * .065);
          final path = Path()..moveTo(0, y);
          for (var x = 0.0; x <= size.width; x += 16) {
            path.lineTo(x, y + math.sin(x / 28 + phase * math.pi * 2 + row) * 3.5);
          }
          canvas.drawPath(path, shimmer);
        }
        break;
      case ScenicWeather.clear:
      case ScenicWeather.unknown:
        break;
    }
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(
      begin: Alignment.centerLeft, end: Alignment.centerRight,
      colors: [Color(0x18FFFFFF), Color(0x00FFFFFF), Color(0x14FFFFFF)],
      stops: [0, .5, 1],
    ).createShader(rect));
  }

  @override
  bool shouldRepaint(covariant _DaypartPainter old) => old.period != period || old.weather != weather || old.phase != phase;
}
