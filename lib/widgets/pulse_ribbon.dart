import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../core/theme.dart';

/// Truly infinite, mathematically seamless Ticker-driven KODA Sonic Field.
/// Never loops, never jumps: combines a 36-bar organic fluid harmonic spectrum,
/// twin luminous silk phase curves, ambient bloom, and tactile touch ripples.
class KodaSonicField extends StatefulWidget {
  final bool playing;
  final String mood;
  final int bpm;
  final int discovery;

  const KodaSonicField({
    super.key,
    required this.playing,
    required this.mood,
    this.bpm = 118,
    this.discovery = 40,
  });

  @override
  State<KodaSonicField> createState() => _KodaSonicFieldState();
}

class _KodaSonicFieldState extends State<KodaSonicField> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;
  double _timeSec = 0.0;
  double _energySmooth = 0.25;
  double _touchEnergy = 0.0;
  double _touchTarget = 0.0;
  double _touchX = 0.5;
  bool _showHud = false;
  late Color _curPrimary;
  late Color _curSecondary;

  @override
  void initState() {
    super.initState();
    final initPal = _paletteFor(widget.mood);
    _curPrimary = initPal.$1;
    _curSecondary = initPal.$2;
    _ticker = createTicker(_onTick)..start();
  }

  (Color, Color) _paletteFor(String m) {
    switch (m) {
      case 'phonk':
        return (const Color(0xFFFF2E63), const Color(0xFF9333EA));
      case 'night':
        return (const Color(0xFF4F7CFF), const Color(0xFF8B5CF6));
      case 'drive':
        return (const Color(0xFFFF5E3A), const Color(0xFFFF2A6D));
      case 'under':
        return (const Color(0xFFA855F7), const Color(0xFF38BDF8));
      case 'sad':
        return (const Color(0xFF38BDF8), const Color(0xFF6366F1));
      case 'chill':
        return (const Color(0xFF2DD4BF), const Color(0xFF3B82F6));
      case 'energy':
        return (const Color(0xFFFACC15), const Color(0xFFFF6B35));
      default:
        return (KodaColors.lime, const Color(0xFF10B981));
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? 0.016
        : ((elapsed - _lastTick).inMicroseconds / 1000000.0).clamp(0.001, 0.05);
    _lastTick = elapsed;

    // Monotonic continuous clock -> ZERO loop seam ever!
    final speedMul = widget.playing ? (widget.bpm / 105.0).clamp(0.85, 1.85) : 0.42;
    _timeSec += dt * speedMul;

    final targetEnergy = widget.playing ? 1.0 : 0.28;
    _energySmooth += (targetEnergy - _energySmooth) * (dt * 4.5).clamp(0.0, 1.0);
    _touchEnergy += (_touchTarget - _touchEnergy) * (dt * 7.0).clamp(0.0, 1.0);

    final targetPal = _paletteFor(widget.mood);
    _curPrimary = Color.lerp(_curPrimary, targetPal.$1, (dt * 3.5).clamp(0.0, 1.0))!;
    _curSecondary = Color.lerp(_curSecondary, targetPal.$2, (dt * 3.5).clamp(0.0, 1.0))!;

    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (d) {
        final box = context.findRenderObject() as RenderBox?;
        if (box != null && box.size.width > 0) {
          _touchX = (d.localPosition.dx / box.size.width).clamp(0.05, 0.95);
          _touchTarget = 1.0;
          if (!_showHud) setState(() => _showHud = true);
        }
      },
      onHorizontalDragUpdate: (d) {
        final box = context.findRenderObject() as RenderBox?;
        if (box != null && box.size.width > 0) {
          _touchX = (d.localPosition.dx / box.size.width).clamp(0.05, 0.95);
          _touchTarget = 1.0;
        }
      },
      onHorizontalDragEnd: (_) {
        _touchTarget = 0.0;
        if (_showHud) setState(() => _showHud = false);
      },
      child: SizedBox(
        height: 112,
        width: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _KodaSonicFieldPainter(
                    time: _timeSec,
                    energy: _energySmooth,
                    touchEnergy: _touchEnergy,
                    touchX: _touchX,
                    primary: _curPrimary,
                    secondary: _curSecondary,
                    isLight: p.isLight,
                  ),
                ),
              ),
            ),
            IgnorePointer(
              child: AnimatedOpacity(
                opacity: _showHud ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 160),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                  decoration: BoxDecoration(
                    color: p.surface.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.borderHi),
                  ),
                  child: Text(
                    '${widget.bpm} BPM • Открытия ${widget.discovery}%',
                    style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.text),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KodaSonicFieldPainter extends CustomPainter {
  final double time;
  final double energy;
  final double touchEnergy;
  final double touchX;
  final Color primary;
  final Color secondary;
  final bool isLight;

  _KodaSonicFieldPainter({
    required this.time,
    required this.energy,
    required this.touchEnergy,
    required this.touchX,
    required this.primary,
    required this.secondary,
    required this.isLight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cy = h * 0.5;
    final hi = isLight ? const Color(0xFF0E1015) : Colors.white;

    // 1. Soft breathing twin ambient light pools (smooth continuous drift)
    final p1 = Offset(w * (0.33 + 0.16 * math.sin(time * 0.55)), cy + 8 * math.cos(time * 0.7));
    final p2 = Offset(w * (0.68 + 0.14 * math.cos(time * 0.48)), cy - 7 * math.sin(time * 0.62));
    final aMul = isLight ? 0.55 : 1.0;

    canvas.drawCircle(
      p1,
      h * (0.72 + energy * 0.22),
      Paint()
        ..shader = RadialGradient(
          colors: [
            primary.withValues(alpha: (0.14 + energy * 0.16) * aMul),
            primary.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: p1, radius: h * 0.95)),
    );
    canvas.drawCircle(
      p2,
      h * (0.68 + energy * 0.18),
      Paint()
        ..shader = RadialGradient(
          colors: [
            secondary.withValues(alpha: (0.12 + energy * 0.15) * aMul),
            secondary.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: p2, radius: h * 0.90)),
    );

    // 2. 36-Bar Fluid Harmonic Acoustic Spectrum (organic multi-octave wave synthesis)
    const barCount = 36;
    final padX = w * 0.05;
    final usableW = w - padX * 2;
    final step = usableW / (barCount - 1);
    final barW = (step * 0.42).clamp(2.2, 4.0);

    for (int i = 0; i < barCount; i++) {
      final norm = i / (barCount - 1);
      final env = math.pow(math.sin(norm * math.pi), 1.25).toDouble();
      final x = padX + i * step;

      // Multi-frequency irrational harmonics so the motion is organically non-repeating!
      final h1 = math.sin(norm * 8.5 - time * 2.7);
      final h2 = math.sin(norm * 14.3 + time * 1.93 + 1.2);
      final h3 = math.cos(norm * 21.1 - time * 3.47 + 0.6);
      final touchBoost = touchEnergy > 0.01
          ? math.exp(-math.pow((norm - touchX) * 6.5, 2)) * 22.0 * touchEnergy
          : 0.0;

      final mag = (0.34 + 0.66 * (0.5 + 0.28 * h1 + 0.14 * h2 + 0.08 * h3)).clamp(0.12, 1.0);
      final barH = ((6.0 + mag * (16.0 + energy * 38.0)) * env + touchBoost * env).clamp(3.0, h * 0.80);

      final barCol = Color.lerp(primary, secondary, (norm + 0.15 * math.sin(time * 0.8)).clamp(0.0, 1.0))!;
      final barRect = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(x, cy), width: barW, height: barH),
        Radius.circular(barW * 0.5),
      );
      canvas.drawRRect(
        barRect,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              barCol.withValues(alpha: (0.20 + energy * 0.24) * env),
              Color.lerp(barCol, hi, 0.40)!.withValues(alpha: (0.42 + energy * 0.46) * env),
              barCol.withValues(alpha: (0.20 + energy * 0.24) * env),
            ],
          ).createShader(barRect.outerRect),
      );
      // Studio hardware peak-hold micro-dots hovering gently above & below active bars
      if (env > 0.25 && barH > 14.0) {
        final dotAlpha = (0.35 + energy * 0.55) * env;
        canvas.drawCircle(
          Offset(x, cy - barH * 0.5 - 3.5),
          1.25,
          Paint()..color = Color.lerp(barCol, hi, 0.55)!.withValues(alpha: dotAlpha),
        );
        canvas.drawCircle(
          Offset(x, cy + barH * 0.5 + 3.5),
          1.1,
          Paint()..color = barCol.withValues(alpha: dotAlpha * 0.7),
        );
      }
    }

    // Subtle floating stardust motes drifting effortlessly across the sonic field
    for (int m = 0; m < 10; m++) {
      final seed = m * 2.13;
      final nx = ((m / 10.0) + time * (m.isEven ? 0.032 : -0.025)) % 1.0;
      final px = (nx < 0 ? nx + 1.0 : nx) * w;
      final py = cy + math.sin(time * 1.1 + seed) * (h * 0.34);
      final edge = math.sin((px / w) * math.pi).clamp(0.0, 1.0);
      final twinkle = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(time * 2.4 + seed));
      final a = edge * twinkle * (0.28 + energy * 0.42);
      if (a < 0.05) continue;
      canvas.drawCircle(
        Offset(px, py),
        1.1 + (m % 2) * 0.5,
        Paint()..color = (m % 3 == 0 ? primary : (m % 3 == 1 ? hi : secondary)).withValues(alpha: a),
      );
    }

    // 3. Twin Luminous Silk Phase Ribbons weaving fluidly across the spectrum
    double ribbonY(double x, double freq, double speed, double shift, double ampScale) {
      final norm = x / w;
      final env = math.pow(math.sin(norm * math.pi), 1.5).toDouble();
      final touch = touchEnergy > 0.01
          ? math.exp(-math.pow((norm - touchX) * 5.2, 2)) * 16.0 * touchEnergy * math.sin(time * 4.5)
          : 0.0;
      final amp = (7.0 + energy * 15.0) * ampScale;
      return cy +
          math.sin(x * freq - time * speed + shift) * amp * env +
          math.cos(x * freq * 1.618 + time * (speed * 0.68) + shift * 0.7) * (amp * 0.36) * env +
          touch * env;
    }

    void drawRibbon(double freq, double speed, double shift, double scale, double width, List<Color> cols, {bool bloom = false}) {
      final path = Path();
      for (double x = 0; x <= w; x += 3) {
        final y = ribbonY(x, freq, speed, shift, scale);
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      final sh = LinearGradient(
        colors: cols,
        stops: const [0.0, 0.20, 0.50, 0.80, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

      if (bloom) {
        canvas.drawPath(
          path,
          Paint()
            ..shader = sh
            ..style = PaintingStyle.stroke
            ..strokeWidth = width + 4.5
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..shader = sh
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    drawRibbon(0.017, 1.7, 1.9, 0.82, 1.25, [
      Colors.transparent,
      secondary.withValues(alpha: 0.45),
      hi.withValues(alpha: 0.32),
      primary.withValues(alpha: 0.45),
      Colors.transparent,
    ]);
    drawRibbon(0.014, 2.3, 0.0, 1.00, 1.9, [
      Colors.transparent,
      primary.withValues(alpha: 0.88),
      hi.withValues(alpha: 0.94),
      secondary.withValues(alpha: 0.88),
      Colors.transparent,
    ], bloom: true);
  }

  @override
  bool shouldRepaint(covariant _KodaSonicFieldPainter old) => true;
}

class MiniAcousticBars extends StatefulWidget {
  final bool playing;
  final Color color;
  final double height;

  const MiniAcousticBars({
    super.key,
    required this.playing,
    this.color = KodaColors.lime,
    this.height = 16,
  });

  @override
  State<MiniAcousticBars> createState() => _MiniAcousticBarsState();
}

class _MiniAcousticBarsState extends State<MiniAcousticBars> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _t = 0.0;
  Duration _last = Duration.zero;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final dt = _last == Duration.zero ? 0.016 : ((elapsed - _last).inMicroseconds / 1000000.0).clamp(0.001, 0.05);
      _last = elapsed;
      if (widget.playing) {
        _t += dt * 7.0;
        if (mounted) setState(() {});
      }
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 18,
      height: widget.height,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(4, (i) {
          final factor = widget.playing
              ? (0.28 + 0.72 * (0.5 + 0.5 * math.sin(_t + i * 1.45)))
              : (0.25 + (i % 2) * 0.15);
          return Container(
            width: 3,
            height: (widget.height * factor).clamp(3.0, widget.height),
            decoration: BoxDecoration(
              color: widget.color,
              borderRadius: BorderRadius.circular(2),
            ),
          );
        }),
      ),
    );
  }
}
