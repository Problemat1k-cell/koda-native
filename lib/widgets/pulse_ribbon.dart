import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';

class PulseRibbonWidget extends StatefulWidget {
  final bool playing;
  final String mood;
  const PulseRibbonWidget({super.key, required this.playing, required this.mood});

  @override
  State<PulseRibbonWidget> createState() => _PulseRibbonWidgetState();
}

class _PulseRibbonWidgetState extends State<PulseRibbonWidget> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  double _touchEnergy = 0.0;
  double _touchX = 0.5;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 10),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  (Color, Color) _moodPalette() {
    switch (widget.mood) {
      case 'phonk':
        return (const Color(0xFFFF2E63), const Color(0xFF9B1BFF));
      case 'night':
        return (const Color(0xFF4C7BFF), const Color(0xFF8E54FF));
      case 'drive':
        return (const Color(0xFFFF5E3A), const Color(0xFFFF2E7A));
      case 'under':
        return (const Color(0xFFA855F7), const Color(0xFF38BDF8));
      case 'sad':
        return (const Color(0xFF38BDF8), const Color(0xFF6366F1));
      case 'chill':
        return (const Color(0xFF2DD4BF), const Color(0xFF60A5FA));
      case 'energy':
        return (const Color(0xFFFACC15), const Color(0xFFFF6B35));
      default:
        return (KodaColors.lime, const Color(0xFF22E3A0));
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = _moodPalette();
    return GestureDetector(
      onPanStart: (d) {
        final box = context.findRenderObject() as RenderBox?;
        if (box != null && box.size.width > 0) {
          setState(() {
            _touchX = (d.localPosition.dx / box.size.width).clamp(0.05, 0.95);
            _touchEnergy = 1.0;
          });
        }
      },
      onPanUpdate: (d) {
        final box = context.findRenderObject() as RenderBox?;
        if (box != null && box.size.width > 0) {
          setState(() {
            _touchX = (d.localPosition.dx / box.size.width).clamp(0.05, 0.95);
            _touchEnergy = 1.0;
          });
        }
      },
      onPanEnd: (_) => setState(() => _touchEnergy = 0.0),
      child: SizedBox(
        height: 112,
        width: double.infinity,
        child: RepaintBoundary(
          child: AnimatedBuilder(
            animation: _ctrl,
            builder: (_, __) => CustomPaint(
              painter: _AuroraPlasmaPainter(
                t: _ctrl.value * math.pi * 2,
                primary: palette.$1,
                secondary: palette.$2,
                playing: widget.playing,
                touchEnergy: _touchEnergy,
                touchX: _touchX,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AuroraPlasmaPainter extends CustomPainter {
  final double t;
  final Color primary;
  final Color secondary;
  final bool playing;
  final double touchEnergy;
  final double touchX;

  _AuroraPlasmaPainter({
    required this.t,
    required this.primary,
    required this.secondary,
    required this.playing,
    required this.touchEnergy,
    required this.touchX,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cy = h * 0.52;
    final speed = playing ? 2.0 : 0.7;
    final phase = t * speed;
    final beat = playing ? (0.5 + 0.5 * math.sin(phase * 3.0)) : 0.15;
    final boost = 1.0 + touchEnergy * 0.45;

    // 1. Soft breathing plasma aura blobs (Yandex Wave feel)
    final orb1Center = Offset(
      w * (0.34 + 0.14 * math.sin(phase * 0.8)),
      cy + 10 * math.cos(phase * 1.1),
    );
    final orb2Center = Offset(
      w * (0.68 + 0.12 * math.cos(phase * 0.9)),
      cy - 8 * math.sin(phase * 1.2),
    );
    final orbRadius = (h * (0.68 + beat * 0.18)) * boost;

    canvas.drawCircle(
      orb1Center,
      orbRadius,
      Paint()
        ..shader = RadialGradient(
          colors: [
            primary.withValues(alpha: playing ? 0.34 : 0.18),
            primary.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: orb1Center, radius: orbRadius)),
    );
    canvas.drawCircle(
      orb2Center,
      orbRadius * 0.95,
      Paint()
        ..shader = RadialGradient(
          colors: [
            secondary.withValues(alpha: playing ? 0.32 : 0.15),
            secondary.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: orb2Center, radius: orbRadius * 0.95)),
    );

    double waveY(double x, double freq, double shift, double ampScale, double harm) {
      final norm = x / w;
      final env = math.pow(math.sin(norm * math.pi), 1.45).toDouble();
      final touchPull = touchEnergy > 0.01
          ? math.exp(-math.pow((norm - touchX) * 6.0, 2)) * 14.0 * touchEnergy * math.sin(phase * 4.0)
          : 0.0;
      final amp = (playing ? (17.0 + beat * 8.0) : 9.5) * ampScale * boost;
      return cy +
          math.sin(x * freq + phase * 1.3 + shift) * amp * env +
          math.cos(x * freq * 1.75 - phase * 0.9 + harm) * (amp * 0.34) * env +
          touchPull * env;
    }

    // 2. Filled luminous liquid ribbon body between twin wave curves
    final bodyPath = Path();
    for (double x = 0; x <= w; x += 4) {
      final y = waveY(x, 0.013, 0.0, 1.0, 0.6);
      if (x == 0) {
        bodyPath.moveTo(x, y);
      } else {
        bodyPath.lineTo(x, y);
      }
    }
    for (double x = w; x >= 0; x -= 4) {
      bodyPath.lineTo(x, waveY(x, 0.011, 2.1, 0.85, 1.9));
    }
    bodyPath.close();

    canvas.drawPath(
      bodyPath,
      Paint()
        ..shader = LinearGradient(
          colors: [
            primary.withValues(alpha: 0.0),
            primary.withValues(alpha: playing ? 0.28 : 0.14),
            secondary.withValues(alpha: playing ? 0.24 : 0.12),
            secondary.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.32, 0.68, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // 3. Layered glassmorphic silk strands
    void drawStrand(double freq, double shift, double scale, double harm, double stroke, List<Color> gradColors, {bool glow = false}) {
      final p = Path();
      for (double x = 0; x <= w; x += 3) {
        final y = waveY(x, freq, shift, scale, harm);
        if (x == 0) {
          p.moveTo(x, y);
        } else {
          p.lineTo(x, y);
        }
      }
      final shader = LinearGradient(
        colors: gradColors,
        stops: const [0.0, 0.25, 0.5, 0.75, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

      if (glow) {
        canvas.drawPath(
          p,
          Paint()
            ..shader = shader
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke + 6
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
        );
      }
      canvas.drawPath(
        p,
        Paint()
          ..shader = shader
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
    }

    drawStrand(
      0.011,
      2.6,
      0.72,
      1.8,
      1.2,
      [
        Colors.transparent,
        secondary.withValues(alpha: 0.45),
        Colors.white.withValues(alpha: 0.25),
        primary.withValues(alpha: 0.40),
        Colors.transparent,
      ],
    );
    drawStrand(
      0.016,
      1.2,
      0.86,
      0.4,
      1.5,
      [
        Colors.transparent,
        primary.withValues(alpha: 0.60),
        secondary.withValues(alpha: 0.70),
        primary.withValues(alpha: 0.55),
        Colors.transparent,
      ],
    );
    drawStrand(
      0.013,
      0.0,
      1.00,
      0.6,
      2.4,
      [
        Colors.transparent,
        primary.withValues(alpha: 0.9),
        Colors.white,
        KodaColors.lime,
        Colors.transparent,
      ],
      glow: true,
    );

    // 4. Floating luminous sparks riding along the energy field
    for (int i = 0; i < 14; i++) {
      final seed = i * 1.37;
      final nx = ((i / 14.0) + (t * (i.isEven ? 0.16 : -0.12))) % 1.0;
      final px = (nx < 0 ? nx + 1.0 : nx) * w;
      final py = waveY(px, 0.013, 0.0, 0.9, 0.6) + math.sin(phase * 1.5 + seed) * 14.0;
      final edgeAlpha = math.sin((px / w) * math.pi).clamp(0.0, 1.0);
      final twinkle = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(phase * 2.4 + seed));
      final a = edgeAlpha * twinkle * (playing ? 0.85 : 0.42);
      if (a < 0.05) continue;
      final col = i % 3 == 0 ? KodaColors.lime : (i % 3 == 1 ? Colors.white : secondary);
      canvas.drawCircle(
        Offset(px, py),
        1.1 + (i % 3) * 0.55,
        Paint()..color = col.withValues(alpha: a),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _AuroraPlasmaPainter old) =>
      old.t != t ||
      old.primary != primary ||
      old.secondary != secondary ||
      old.playing != playing ||
      old.touchEnergy != touchEnergy ||
      old.touchX != touchX;
}
