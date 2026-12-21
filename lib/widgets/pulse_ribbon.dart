import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Signature KODA PULSE full-bleed atmospheric stage:
/// Soft drifting mesh aura bleeding cleanly into OLED black +
/// razor-sharp multi-strand silk pulse oscilloscope that responds to playback and touch.
class KodaPulseStage extends StatefulWidget {
  final bool playing;
  final String mood;
  final Widget child;

  const KodaPulseStage({
    super.key,
    required this.playing,
    required this.mood,
    required this.child,
  });

  @override
  State<KodaPulseStage> createState() => _KodaPulseStageState();
}

class _KodaPulseStageState extends State<KodaPulseStage> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  double _touchEnergy = 0.0;
  double _touchX = 0.5;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 12),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  List<Color> _palette(bool isLight) {
    switch (widget.mood) {
      case 'phonk':
        return const [Color(0xFFFF2A5F), Color(0xFF9333EA), Color(0xFFFF6B9D)];
      case 'night':
        return const [Color(0xFF4F7CFF), Color(0xFF8B5CF6), Color(0xFF38BDF8)];
      case 'drive':
        return const [Color(0xFFFF5E3A), Color(0xFFFF2A6D), Color(0xFFFFB020)];
      case 'under':
        return const [Color(0xFFA855F7), Color(0xFF38BDF8), Color(0xFFC084FC)];
      case 'sad':
        return const [Color(0xFF3B82F6), Color(0xFF06B6D4), Color(0xFF818CF8)];
      case 'chill':
        return const [Color(0xFF14B8A6), Color(0xFF38BDF8), Color(0xFF6EE7B7)];
      case 'energy':
        return const [Color(0xFFFACC15), Color(0xFFFF6B35), Color(0xFFFDE047)];
      default:
        return isLight
            ? const [Color(0xFF56A800), Color(0xFF0D9488), Color(0xFF84CC16)]
            : const [KodaColors.lime, Color(0xFF10B981), Color(0xFF86FF6B)];
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final colors = _palette(p.isLight);

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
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
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (_, __) => CustomPaint(
                  painter: _KodaPulseStagePainter(
                    t: _ctrl.value * math.pi * 2,
                    colors: colors,
                    bgColor: p.bg,
                    isLight: p.isLight,
                    playing: widget.playing,
                    touchEnergy: _touchEnergy,
                    touchX: _touchX,
                  ),
                ),
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _KodaPulseStagePainter extends CustomPainter {
  final double t;
  final List<Color> colors;
  final Color bgColor;
  final bool isLight;
  final bool playing;
  final double touchEnergy;
  final double touchX;

  _KodaPulseStagePainter({
    required this.t,
    required this.colors,
    required this.bgColor,
    required this.isLight,
    required this.playing,
    required this.touchEnergy,
    required this.touchX,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final speed = playing ? 2.1 : 0.75;
    final phase = t * speed;
    final beat = playing ? (0.5 + 0.5 * math.sin(phase * 2.4)) : 0.2;
    final boost = 1.0 + touchEnergy * 0.4;

    // 1. Expansive full-bleed atmospheric aura (seamlessly fades into bgColor at bottom!)
    void paintAura(Offset c, double r, Color col, double alpha) {
      canvas.drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [
              col.withValues(alpha: alpha),
              col.withValues(alpha: alpha * 0.35),
              col.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.52, 1.0],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      );
    }

    final aMul = isLight ? 0.55 : 1.0;
    paintAura(
      Offset(w * (0.28 + 0.18 * math.sin(phase * 0.65)), h * (0.28 + 0.08 * math.cos(phase * 0.8))),
      w * (0.64 + beat * 0.08),
      colors[0],
      (playing ? 0.30 : 0.18) * aMul,
    );
    paintAura(
      Offset(w * (0.76 + 0.14 * math.cos(phase * 0.7)), h * (0.34 + 0.10 * math.sin(phase * 0.6))),
      w * (0.58 + beat * 0.06),
      colors[1],
      (playing ? 0.26 : 0.15) * aMul,
    );

    // 2. Signature KODA PULSE Silk Oscilloscope centered smoothly in the upper-middle visual band
    final cy = h * 0.36;
    final baseAmp = (playing ? (17.0 + beat * 8.5) : 9.0) * boost;

    double waveY(double x, double freq, double shift, double scale, double harm) {
      final norm = x / w;
      final env = math.pow(math.sin(norm * math.pi), 1.55).toDouble();
      final touch = touchEnergy > 0.01
          ? math.exp(-math.pow((norm - touchX) * 5.5, 2)) * 16.0 * touchEnergy * math.sin(phase * 3.5)
          : 0.0;
      return cy +
          math.sin(x * freq + phase * 1.45 + shift) * baseAmp * scale * env +
          math.cos(x * freq * 1.85 - phase * 0.95 + harm) * (baseAmp * 0.30 * scale) * env +
          touch * env;
    }

    // Soft translucent silk volume between crest and counter-crest
    final silkFill = Path();
    for (double x = 0; x <= w; x += 4) {
      final y = waveY(x, 0.014, 0.0, 1.0, 0.5);
      if (x == 0) {
        silkFill.moveTo(x, y);
      } else {
        silkFill.lineTo(x, y);
      }
    }
    for (double x = w; x >= 0; x -= 4) {
      silkFill.lineTo(x, waveY(x, 0.012, 2.0, 0.82, 1.8));
    }
    silkFill.close();

    canvas.drawPath(
      silkFill,
      Paint()
        ..shader = LinearGradient(
          colors: [
            colors[0].withValues(alpha: 0.0),
            colors[0].withValues(alpha: (playing ? 0.22 : 0.11) * aMul),
            colors[1].withValues(alpha: (playing ? 0.18 : 0.09) * aMul),
            colors[1].withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.30, 0.70, 1.0],
        ).createShader(Rect.fromLTWH(0, cy - 45, w, 90)),
    );

    // 4 Ultra-fine precision harmonic strands (no thick ugly laser blob!)
    void drawSilkStrand(double freq, double shift, double scale, double harm, double stroke, List<Color> gradCols, {bool softHalo = false}) {
      final path = Path();
      for (double x = 0; x <= w; x += 3) {
        final y = waveY(x, freq, shift, scale, harm);
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      final shader = LinearGradient(
        colors: gradCols,
        stops: const [0.0, 0.22, 0.5, 0.78, 1.0],
      ).createShader(Rect.fromLTWH(0, cy - 45, w, 90));

      if (softHalo) {
        canvas.drawPath(
          path,
          Paint()
            ..shader = shader
            ..style = PaintingStyle.stroke
            ..strokeWidth = stroke + 4.5
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..shader = shader
          ..style = PaintingStyle.stroke
          ..strokeWidth = stroke
          ..strokeCap = StrokeCap.round,
      );
    }

    final hiCol = isLight ? const Color(0xFF1A202C) : Colors.white;
    drawSilkStrand(0.011, 2.5, 0.65, 1.7, 0.95, [
      Colors.transparent,
      hiCol.withValues(alpha: 0.16),
      colors[1].withValues(alpha: 0.35),
      hiCol.withValues(alpha: 0.14),
      Colors.transparent,
    ]);
    drawSilkStrand(0.017, 1.3, 0.80, 0.8, 1.15, [
      Colors.transparent,
      colors[1].withValues(alpha: 0.55),
      hiCol.withValues(alpha: 0.38),
      colors[0].withValues(alpha: 0.50),
      Colors.transparent,
    ]);
    drawSilkStrand(0.014, 0.0, 1.00, 0.5, 1.9, [
      Colors.transparent,
      colors[0].withValues(alpha: 0.90),
      hiCol.withValues(alpha: 0.95),
      colors[2].withValues(alpha: 0.90),
      Colors.transparent,
    ], softHalo: true);

    // Subtle micro-sparks gliding smoothly along the wave crest
    for (int i = 0; i < 10; i++) {
      final seed = i * 1.61;
      final nx = ((i / 10.0) + (t * (i.isEven ? 0.14 : -0.10))) % 1.0;
      final px = (nx < 0 ? nx + 1.0 : nx) * w;
      final py = waveY(px, 0.014, 0.0, 0.9, 0.5) + math.sin(phase * 1.4 + seed) * 11.0;
      final edge = math.sin((px / w) * math.pi).clamp(0.0, 1.0);
      final a = edge * (playing ? 0.72 : 0.32) * (0.4 + 0.6 * (0.5 + 0.5 * math.sin(phase * 2.2 + seed)));
      if (a < 0.05) continue;
      canvas.drawCircle(
        Offset(px, py),
        1.0 + (i % 2) * 0.55,
        Paint()..color = (i % 2 == 0 ? colors[0] : hiCol).withValues(alpha: a),
      );
    }

    // Bottom seamless dissolve into pure bgColor so there is ZERO hard edge
    canvas.drawRect(
      Rect.fromLTWH(0, h * 0.62, w, h * 0.38),
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [bgColor.withValues(alpha: 0.0), bgColor],
        ).createShader(Rect.fromLTWH(0, h * 0.62, w, h * 0.38)),
    );
  }

  @override
  bool shouldRepaint(covariant _KodaPulseStagePainter old) =>
      old.t != t ||
      old.playing != playing ||
      old.colors[0] != colors[0] ||
      old.isLight != isLight ||
      old.touchEnergy != touchEnergy ||
      old.touchX != touchX;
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
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    if (widget.playing) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(covariant MiniAcousticBars old) {
    super.didUpdateWidget(old);
    if (widget.playing && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.playing && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 18,
      height: widget.height,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) {
          final t = _ctrl.value * math.pi * 2;
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(4, (i) {
              final factor = widget.playing
                  ? (0.28 + 0.72 * (0.5 + 0.5 * math.sin(t + i * 1.45)))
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
          );
        },
      ),
    );
  }
}
