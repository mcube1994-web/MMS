import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Full-screen animated rain-on-glass background for The Cube.
/// The painter is driven by a single repeating animation so the glass details
/// move without rebuilding the foreground UI on every frame.
class RainGlassBackground extends StatefulWidget {
  const RainGlassBackground({super.key});

  @override
  State<RainGlassBackground> createState() => _RainGlassBackgroundState();
}

class _RainGlassBackgroundState extends State<RainGlassBackground>
    with SingleTickerProviderStateMixin {
  late final AnimationController _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 24),
  )..repeat();

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          painter: _RainGlassPainter(_motion),
          child: const SizedBox.expand(),
        ),
      );
}

class _RainGlassPainter extends CustomPainter {
  _RainGlassPainter(Animation<double> motion)
      : _motion = motion,
        super(repaint: motion);

  final Animation<double> _motion;

  static const _streaks = <_RainStreak>[
    _RainStreak(.035, .04, .22, .7, .7), _RainStreak(.092, .34, .17, .9, .4),
    _RainStreak(.148, .12, .27, .6, .9), _RainStreak(.207, .58, .19, .8, .5),
    _RainStreak(.263, .02, .24, .65, .8), _RainStreak(.318, .46, .16, 1.0, .3),
    _RainStreak(.374, .22, .29, .55, .9), _RainStreak(.429, .71, .18, .8, .4),
    _RainStreak(.486, .09, .21, .7, .7), _RainStreak(.542, .52, .25, .6, .8),
    _RainStreak(.598, .26, .17, .95, .4), _RainStreak(.653, .66, .28, .6, .8),
    _RainStreak(.709, .04, .19, .85, .5), _RainStreak(.765, .41, .24, .7, .8),
    _RainStreak(.821, .18, .18, 1.0, .4), _RainStreak(.878, .62, .26, .65, .8),
    _RainStreak(.934, .31, .20, .9, .5), _RainStreak(.978, .08, .15, .7, .6),
    _RainStreak(.061, .73, .16, 1.0, .3), _RainStreak(.231, .83, .22, .75, .6),
    _RainStreak(.391, .88, .17, .85, .4), _RainStreak(.571, .91, .23, .65, .7),
    _RainStreak(.742, .84, .16, 1.0, .4), _RainStreak(.903, .91, .21, .7, .7),
  ];

  static const _beads = <_GlassBead>[
    _GlassBead(.07, .22, 3.2, .3), _GlassBead(.18, .47, 4.8, .8),
    _GlassBead(.29, .16, 2.8, .5), _GlassBead(.42, .39, 5.5, .1),
    _GlassBead(.54, .12, 3.6, .7), _GlassBead(.66, .31, 4.2, .4),
    _GlassBead(.78, .18, 3.0, .9), _GlassBead(.91, .42, 5.0, .2),
    _GlassBead(.12, .72, 4.2, .6), _GlassBead(.36, .81, 3.1, .2),
    _GlassBead(.59, .68, 5.2, .8), _GlassBead(.83, .77, 3.8, .4),
    _GlassBead(.24, .93, 2.7, .1), _GlassBead(.72, .94, 3.4, .5),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final t = _motion.value;
    final rect = Offset.zero & size;

    // Dreamy blue-violet night ambience behind the glass.
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color(0xFF25366F),
            Color(0xFF536EB7),
            Color(0xFF343E87),
            Color(0xFF8060A9),
          ],
          stops: [0, .36, .72, 1],
        ).createShader(rect),
    );

    _drawAmbientGlow(canvas, size);
    _drawDistantRain(canvas, size, t);
    _drawGlassStreaks(canvas, size, t);
    _drawGlassBeads(canvas, size, t);
    _drawEdgeSheen(canvas, size);
  }

  void _drawAmbientGlow(Canvas canvas, Size size) {
    final lights = <(Offset, double, Color)>[
      (Offset(size.width * .12, size.height * .18), size.width * .55,
          const Color(0xFFB6C6FF)),
      (Offset(size.width * .92, size.height * .78), size.width * .62,
          const Color(0xFFD79BEF)),
      (Offset(size.width * .53, size.height * .48), size.width * .45,
          const Color(0xFF78A6E7)),
    ];
    for (final light in lights) {
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [light.$3.withOpacity(.27), light.$3.withOpacity(0)],
        ).createShader(Rect.fromCircle(center: light.$1, radius: light.$2));
      canvas.drawCircle(light.$1, light.$2, paint);
    }
  }

  void _drawDistantRain(Canvas canvas, Size size, double t) {
    final paint = Paint()
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 1
      ..color = const Color(0xFFDDEAFF).withOpacity(.12);
    for (var i = 0; i < 58; i++) {
      final x = ((i * 73.17) % 997) / 997 * size.width;
      final base = ((i * 137.31) % 991) / 991;
      final speed = .16 + (i % 5) * .035;
      final y = ((base + t * speed) % 1.12) * size.height - size.height * .06;
      final length = 8.0 + (i % 7) * 2.2;
      canvas.drawLine(Offset(x, y), Offset(x - 1.8, y + length), paint);
    }
  }

  void _drawGlassStreaks(Canvas canvas, Size size, double t) {
    for (var i = 0; i < _streaks.length; i++) {
      final s = _streaks[i];
      final travel = (t * s.speed + s.phase) % 1.18;
      final y = (travel - .09) * size.height;
      final x = s.x * size.width + math.sin((t * 6 + i) * .7) * 2.5;
      final length = s.length * math.min(size.height, 900.0).toDouble() * .26;
      final width = s.weight * 1.7;
      final start = Offset(x, y);
      final end = Offset(x - 1.5, y + length);

      canvas.drawLine(
        start,
        end,
        Paint()
          ..strokeWidth = width + 2.4
          ..strokeCap = StrokeCap.round
          ..color = const Color(0xFF14234D).withOpacity(.10),
      );
      canvas.drawLine(
        start,
        end,
        Paint()
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            colors: [
              Colors.white.withOpacity(.04),
              const Color(0xFFD7E8FF).withOpacity(.30),
              Colors.white.withOpacity(.07),
            ],
          ).createShader(Rect.fromPoints(start, end)),
      );
      canvas.drawCircle(
        end,
        width * 1.15,
        Paint()..color = const Color(0xFFEAF4FF).withOpacity(.20),
      );
    }
  }

  void _drawGlassBeads(Canvas canvas, Size size, double t) {
    for (var i = 0; i < _beads.length; i++) {
      final b = _beads[i];
      final drift = math.sin(t * math.pi * 2 + b.phase * 7) * 3.2;
      final yDrift = math.sin(t * math.pi * 2 + b.phase * 5) * 2.0;
      final center = Offset(
        b.x * size.width + drift,
        b.y * size.height + yDrift,
      );
      final radius = b.radius;

      canvas.drawCircle(
        center.translate(1.1, 1.8),
        radius + 1.4,
        Paint()..color = const Color(0xFF101D48).withOpacity(.20),
      );
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.34, -.42),
            radius: 1.0,
            colors: [
              Colors.white.withOpacity(.48),
              const Color(0xFFC9E0FF).withOpacity(.20),
              const Color(0xFF7E9FD8).withOpacity(.08),
            ],
            stops: const [0, .42, 1],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
      canvas.drawCircle(
        center.translate(-radius * .28, -radius * .30),
        math.max(1.0, radius * .22).toDouble(),
        Paint()..color = Colors.white.withOpacity(.55),
      );
    }
  }

  void _drawEdgeSheen(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0x20FFFFFF),
            Color(0x00FFFFFF),
            Color(0x00FFFFFF),
            Color(0x18FFFFFF),
          ],
          stops: [0, .06, .94, 1],
        ).createShader(rect),
    );
    canvas.drawRect(
      rect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0x18FFFFFF), Color(0x00FFFFFF), Color(0x16FFFFFF)],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _RainGlassPainter oldDelegate) => false;
}

class _RainStreak {
  const _RainStreak(this.x, this.phase, this.length, this.speed, this.weight);
  final double x, phase, length, speed, weight;
}

class _GlassBead {
  const _GlassBead(this.x, this.y, this.radius, this.phase);
  final double x, y, radius, phase;
}
