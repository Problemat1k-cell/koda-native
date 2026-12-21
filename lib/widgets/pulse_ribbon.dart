import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../core/theme.dart';

/// Truly infinite, mathematically seamless Ticker-driven Iridescent Liquid Aurora Core.
/// Zero DNA bars, zero loop seams: layered additive fluid plasma nebulae,
/// frosted rotating glass orbital arcs, and interactive touch ripples.
class KodaLiquidAurora extends StatefulWidget {
  final bool playing;
  final String mood;
  final int bpm;
  final int discovery;

  const KodaLiquidAurora({
    super.key,
    required this.playing,
    required this.mood,
    this.bpm = 118,
    this.discovery = 40,
  });

  @override
  State<KodaLiquidAurora> createState() => _KodaLiquidAuroraState();
}

class _KodaLiquidAuroraState extends State<KodaLiquidAurora> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;
  double _timeSec = 0.0;
  double _energy = 0.28;
  double _touchEnergy = 0.0;
  double _touchTarget = 0.0;
  double _touchX = 0.5;
  bool _showHud = false;
  late Color _c1;
  late Color _c2;
  late Color _c3;

  @override
  void initState() {
    super.initState();
    final pal = _paletteFor(widget.mood);
    _c1 = pal.$1;
    _c2 = pal.$2;
    _c3 = pal.$3;
    _ticker = createTicker(_onTick)..start();
  }

  (Color, Color, Color) _paletteFor(String m) {
    switch (m) {
      case 'phonk':
        return (const Color(0xFFFF245B), const Color(0xFF8B1FFF), const Color(0xFFFF7EB6));
      case 'night':
        return (const Color(0xFF3E6FFF), const Color(0xFF8B4DFF), const Color(0xFF5AE4FF));
      case 'drive':
        return (const Color(0xFFFF522E), const Color(0xFFFF1E74), const Color(0xFFFFC145));
      case 'under':
        return (const Color(0xFFA24BFF), const Color(0xFF0EA5E9), const Color(0xFFC4EF72));
      case 'sad':
        return (const Color(0xFF2B7BFF), const Color(0xFF0CC4D4), const Color(0xFF8DA2FF));
      case 'chill':
        return (const Color(0xFF15C8A8), const Color(0xFF3B82F6), const Color(0xFF86FFDE));
      case 'energy':
        return (const Color(0xFFFFD029), const Color(0xFFFF5E3A), const Color(0xFFC4EF72));
      default:
        return (KodaColors.lime, const Color(0xFF12C48B), const Color(0xFF4CE4FF));
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _lastTick == Duration.zero
        ? 0.016
        : ((elapsed - _lastTick).inMicroseconds / 1000000.0).clamp(0.001, 0.05);
    _lastTick = elapsed;

    final speedMul = widget.playing ? (widget.bpm / 108.0).clamp(0.85, 1.75) : 0.38;
    _timeSec += dt * speedMul;

    final targetE = widget.playing ? 1.0 : 0.26;
    _energy += (targetE - _energy) * (dt * 4.0).clamp(0.0, 1.0);
    _touchEnergy += (_touchTarget - _touchEnergy) * (dt * 6.5).clamp(0.0, 1.0);

    final pal = _paletteFor(widget.mood);
    final k = (dt * 3.0).clamp(0.0, 1.0);
    _c1 = Color.lerp(_c1, pal.$1, k)!;
    _c2 = Color.lerp(_c2, pal.$2, k)!;
    _c3 = Color.lerp(_c3, pal.$3, k)!;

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
          _touchX = (d.localPosition.dx / box.size.width).clamp(0.08, 0.92);
          _touchTarget = 1.0;
          if (!_showHud) setState(() => _showHud = true);
        }
      },
      onHorizontalDragUpdate: (d) {
        final box = context.findRenderObject() as RenderBox?;
        if (box != null && box.size.width > 0) {
          _touchX = (d.localPosition.dx / box.size.width).clamp(0.08, 0.92);
          _touchTarget = 1.0;
        }
      },
      onHorizontalDragEnd: (_) {
        _touchTarget = 0.0;
        if (_showHud) setState(() => _showHud = false);
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          height: 122,
          width: double.infinity,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                child: RepaintBoundary(
                  child: CustomPaint(
                    painter: _LiquidAuroraPainter(
                      t: _timeSec,
                      energy: _energy,
                      touchEnergy: _touchEnergy,
                      touchX: _touchX,
                      c1: _c1,
                      c2: _c2,
                      c3: _c3,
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
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                    ),
                    child: Text(
                      '${widget.bpm} BPM • Открытия ${widget.discovery}%',
                      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LiquidAuroraPainter extends CustomPainter {
  final double t;
  final double energy;
  final double touchEnergy;
  final double touchX;
  final Color c1;
  final Color c2;
  final Color c3;
  final bool isLight;

  _LiquidAuroraPainter({
    required this.t,
    required this.energy,
    required this.touchEnergy,
    required this.touchX,
    required this.c1,
    required this.c2,
    required this.c3,
    required this.isLight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cx = w * (0.5 + (touchX - 0.5) * 0.28 * touchEnergy);
    final cy = h * 0.5;
    final breath = 0.5 + 0.5 * math.sin(t * 1.9);

    // Rich dark obsidian stage even in light theme so luminous plasma pops like jewelry!
    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: isLight
              ? const [Color(0xFF141720), Color(0xFF0C0E14)]
              : const [Color(0xFF0D0F14), Color(0xFF07080B)],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    // 1. Overlapping Additive Fluid Plasma Clouds (Lissajous organic drift — ZERO seam!)
    void drawPlasmaCloud(Offset pos, double rx, double ry, Color col, double alpha) {
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.scale(1.0, ry / rx);
      canvas.drawCircle(
        Offset.zero,
        rx,
        Paint()
          ..blendMode = BlendMode.plus
          ..shader = RadialGradient(
            colors: [
              col.withValues(alpha: alpha),
              col.withValues(alpha: alpha * 0.38),
              col.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.50, 1.0],
          ).createShader(Rect.fromCircle(center: Offset.zero, radius: rx)),
      );
      canvas.restore();
    }

    final eBoost = 0.55 + 0.45 * energy + 0.25 * touchEnergy;
    drawPlasmaCloud(
      Offset(cx + w * 0.19 * math.sin(t * 0.63), cy + h * 0.16 * math.cos(t * 0.81)),
      w * (0.36 + 0.06 * breath),
      h * 0.72,
      c1,
      0.46 * eBoost,
    );
    drawPlasmaCloud(
      Offset(cx + w * 0.22 * math.cos(t * 0.51 + 1.4), cy + h * 0.18 * math.sin(t * 0.69)),
      w * (0.34 + 0.05 * (1 - breath)),
      h * 0.68,
      c2,
      0.44 * eBoost,
    );
    drawPlasmaCloud(
      Offset(cx + w * 0.14 * math.sin(t * 0.87 + 2.6), cy - h * 0.14 * math.cos(t * 0.57)),
      w * 0.28,
      h * 0.62,
      c3,
      0.34 * eBoost,
    );

    // 2. Sculpted Morphing Liquid Glass Core (organic polar harmonics — NOT bars, NOT DNA!)
    Path buildMorphBlob(double baseR, double wobble, double speedMul, double phaseShift) {
      const steps = 64;
      final path = Path();
      for (int i = 0; i <= steps; i++) {
        final a = (i / steps) * math.pi * 2;
        final dr = math.sin(a * 3.0 + t * speedMul + phaseShift) * wobble +
            math.cos(a * 5.0 - t * (speedMul * 0.72) + phaseShift * 1.3) * (wobble * 0.52) +
            math.sin(a * 2.0 + t * (speedMul * 1.25)) * (wobble * 0.35);
        final r = baseR + dr;
        // Slightly wider horizontal aspect for sleek cinematic widescreen proportion
        final x = cx + math.cos(a) * r * 1.48;
        final y = cy + math.sin(a) * r * 0.86;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();
      return path;
    }

    final coreR = h * (0.30 + energy * 0.07 + breath * 0.025 + touchEnergy * 0.05);
    final outerShell = buildMorphBlob(coreR * 1.22, 5.5 + energy * 4.5, 1.3, 0.0);
    final innerCore = buildMorphBlob(coreR * 0.86, 4.0 + energy * 3.8, 1.8, 1.9);

    canvas.drawPath(
      outerShell,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c1.withValues(alpha: 0.32 * eBoost), c2.withValues(alpha: 0.28 * eBoost), c3.withValues(alpha: 0.24 * eBoost)],
        ).createShader(Rect.fromCenter(center: Offset(cx, cy), width: coreR * 3.4, height: coreR * 2.2)),
    );

    canvas.drawPath(
      outerShell,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..shader = SweepGradient(
          transform: GradientRotation(t * 0.6),
          colors: [
            Colors.white.withValues(alpha: 0.08),
            c1.withValues(alpha: 0.72),
            Colors.white.withValues(alpha: 0.65),
            c2.withValues(alpha: 0.68),
            Colors.white.withValues(alpha: 0.08),
          ],
        ).createShader(Rect.fromCenter(center: Offset(cx, cy), width: coreR * 3.4, height: coreR * 2.2)),
    );

    canvas.drawPath(
      innerCore,
      Paint()
        ..blendMode = BlendMode.plus
        ..shader = RadialGradient(
          center: const Alignment(-0.25, -0.30),
          radius: 0.95,
          colors: [
            Colors.white.withValues(alpha: 0.52 * eBoost),
            c1.withValues(alpha: 0.40 * eBoost),
            c3.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: coreR * 1.4)),
    );

    // 3. Delicate Rotating Celestial Light Arcs (precision Apple/WatchOS instrument feel)
    final orbitRect = Rect.fromCenter(center: Offset(cx, cy), width: h * 1.95, height: h * 0.82);
    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(math.sin(t * 0.35) * 0.14);
    canvas.translate(-cx, -cy);
    canvas.drawArc(
      orbitRect,
      t * 0.8,
      math.pi * 0.75,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.15
        ..strokeCap = StrokeCap.round
        ..shader = SweepGradient(
          startAngle: t * 0.8,
          endAngle: t * 0.8 + math.pi * 0.75,
          colors: [Colors.transparent, Colors.white.withValues(alpha: 0.55), c1.withValues(alpha: 0.75)],
        ).createShader(orbitRect),
    );
    canvas.restore();

    // 4. Fine ambient stardust particles
    for (int i = 0; i < 12; i++) {
      final seed = i * 1.91;
      final px = (((i / 12.0) + t * (i.isEven ? 0.022 : -0.018)) % 1.0 + 1.0) % 1.0 * w;
      final py = cy + math.sin(t * 0.9 + seed) * (h * 0.36);
      final edge = math.sin((px / w) * math.pi).clamp(0.0, 1.0);
      final twinkle = 0.35 + 0.65 * (0.5 + 0.5 * math.sin(t * 2.1 + seed));
      final a = edge * twinkle * (0.28 + 0.45 * energy);
      if (a < 0.05) continue;
      canvas.drawCircle(
        Offset(px, py),
        1.0 + (i % 2) * 0.5,
        Paint()..color = (i % 3 == 0 ? c1 : (i % 3 == 1 ? Colors.white : c3)).withValues(alpha: a),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LiquidAuroraPainter old) => true;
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
