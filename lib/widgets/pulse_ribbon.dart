import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';

class KodaPulseRibbon extends StatefulWidget {
  final bool playing;
  final String mood;
  final int bpm;
  final int discovery;

  const KodaPulseRibbon({
    super.key,
    required this.playing,
    required this.mood,
    this.bpm = 118,
    this.discovery = 40,
  });

  @override
  State<KodaPulseRibbon> createState() => _KodaPulseRibbonState();
}

class _KodaPulseRibbonState extends State<KodaPulseRibbon> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  double _touchEnergy = 0.0;
  double _touchX = 0.5;
  bool _showHud = false;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Color _moodAccent() {
    switch (widget.mood) {
      case 'phonk':
        return const Color(0xFFFF3B6B);
      case 'night':
        return const Color(0xFF6E8BFF);
      case 'drive':
        return const Color(0xFFFF6B81);
      case 'under':
        return const Color(0xFFB37CFF);
      case 'sad':
        return const Color(0xFF6CD4FF);
      case 'chill':
        return const Color(0xFF7CF5E0);
      case 'energy':
        return const Color(0xFFFFE45E);
      default:
        return const Color(0xFF70FFAF);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final accent = _moodAccent();
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onHorizontalDragStart: (d) {
        final box = context.findRenderObject() as RenderBox?;
        if (box != null && box.size.width > 0) {
          setState(() {
            _touchX = (d.localPosition.dx / box.size.width).clamp(0.05, 0.95);
            _touchEnergy = 1.0;
            _showHud = true;
          });
        }
      },
      onHorizontalDragUpdate: (d) {
        final box = context.findRenderObject() as RenderBox?;
        if (box != null && box.size.width > 0) {
          setState(() {
            _touchX = (d.localPosition.dx / box.size.width).clamp(0.05, 0.95);
            _touchEnergy = 1.0;
            _showHud = true;
          });
        }
      },
      onHorizontalDragEnd: (_) => setState(() {
        _touchEnergy = 0.0;
        _showHud = false;
      }),
      child: SizedBox(
        height: 76,
        width: double.infinity,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Positioned.fill(
              child: RepaintBoundary(
                child: AnimatedBuilder(
                  animation: _ctrl,
                  builder: (_, __) => CustomPaint(
                    painter: _SilkPulsePainter(
                      t: _ctrl.value * math.pi * 2,
                      accent: accent,
                      lime: p.lime,
                      isLight: p.isLight,
                      playing: widget.playing,
                      touchEnergy: _touchEnergy,
                      touchX: _touchX,
                    ),
                  ),
                ),
              ),
            ),
            IgnorePointer(
              child: AnimatedOpacity(
                opacity: _showHud ? 1.0 : 0.0,
                duration: const Duration(milliseconds: 180),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
                  decoration: BoxDecoration(
                    color: p.surface.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.borderHi),
                  ),
                  child: Text(
                    '${widget.bpm} BPM • ${widget.discovery}%',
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

class _SilkPulsePainter extends CustomPainter {
  final double t;
  final Color accent;
  final Color lime;
  final bool isLight;
  final bool playing;
  final double touchEnergy;
  final double touchX;

  _SilkPulsePainter({
    required this.t,
    required this.accent,
    required this.lime,
    required this.isLight,
    required this.playing,
    required this.touchEnergy,
    required this.touchX,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final midY = h * 0.5;
    final speed = playing ? 2.2 : 0.75;
    final phase = t * speed;
    final beat = playing ? (0.5 + 0.5 * math.sin(phase * 2.5)) : 0.15;
    final amp = (playing ? (15.0 + beat * 7.0) : 8.5) * (1.0 + touchEnergy * 0.45);
    final hiCol = isLight ? const Color(0xFF141820) : Colors.white;

    double calcY(double x, double freq, double shift, double scale, double harm) {
      final norm = x / w;
      final env = math.pow(math.sin(norm * math.pi), 1.55).toDouble();
      final touch = touchEnergy > 0.01
          ? math.exp(-math.pow((norm - touchX) * 5.2, 2)) * 13.0 * touchEnergy * math.sin(phase * 3.5)
          : 0.0;
      return midY +
          math.sin(x * freq + phase * 1.4 + shift) * amp * scale * env +
          math.cos(x * freq * 1.8 - phase * 0.9 + harm) * (amp * 0.28 * scale) * env +
          touch * env;
    }

    final fillPath = Path();
    for (double x = 0; x <= w; x += 4) {
      final y = calcY(x, 0.015, 0.0, 1.0, 0.4);
      if (x == 0) {
        fillPath.moveTo(x, y);
      } else {
        fillPath.lineTo(x, y);
      }
    }
    for (double x = w; x >= 0; x -= 4) {
      fillPath.lineTo(x, calcY(x, 0.013, 1.9, 0.78, 1.6));
    }
    fillPath.close();
    canvas.drawPath(
      fillPath,
      Paint()
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            lime.withValues(alpha: playing ? 0.14 : 0.07),
            accent.withValues(alpha: playing ? 0.14 : 0.07),
            Colors.transparent,
          ],
          stops: const [0.0, 0.30, 0.70, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    void drawStrand(double freq, double shift, double scale, double harm, double strokeW, List<Color> cols) {
      final p = Path();
      for (double x = 0; x <= w; x += 3) {
        final y = calcY(x, freq, shift, scale, harm);
        if (x == 0) {
          p.moveTo(x, y);
        } else {
          p.lineTo(x, y);
        }
      }
      canvas.drawPath(
        p,
        Paint()
          ..shader = LinearGradient(
            colors: cols,
            stops: const [0.0, 0.22, 0.50, 0.78, 1.0],
          ).createShader(Rect.fromLTWH(0, 0, w, h))
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeW
          ..strokeCap = StrokeCap.round,
      );
    }

    drawStrand(0.012, 2.3, 0.62, 1.7, 1.0, [
      Colors.transparent,
      hiCol.withValues(alpha: 0.14),
      hiCol.withValues(alpha: 0.22),
      hiCol.withValues(alpha: 0.14),
      Colors.transparent,
    ]);
    drawStrand(0.018, 1.2, 0.80, 0.9, 1.25, [
      Colors.transparent,
      accent.withValues(alpha: playing ? 0.55 : 0.32),
      hiCol.withValues(alpha: 0.36),
      accent.withValues(alpha: playing ? 0.50 : 0.28),
      Colors.transparent,
    ]);
    drawStrand(0.015, 0.0, 1.00, 0.4, 1.95, [
      Colors.transparent,
      lime.withValues(alpha: 0.92),
      hiCol.withValues(alpha: 0.95),
      lime.withValues(alpha: 0.92),
      Colors.transparent,
    ]);

    for (int i = 0; i < 8; i++) {
      final seed = i * 1.73;
      final nx = ((i / 8.0) + t * (i.isEven ? 0.13 : -0.10)) % 1.0;
      final px = (nx < 0 ? nx + 1.0 : nx) * w;
      final py = calcY(px, 0.015, 0.0, 0.88, 0.4) + math.sin(phase * 1.4 + seed) * 6.0;
      final edge = math.sin((px / w) * math.pi).clamp(0.0, 1.0);
      final a = edge * (playing ? 0.72 : 0.35);
      if (a < 0.05) continue;
      canvas.drawCircle(
        Offset(px, py),
        1.15,
        Paint()..color = (i.isEven ? lime : hiCol).withValues(alpha: a),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SilkPulsePainter old) =>
      old.t != t ||
      old.playing != playing ||
      old.accent != accent ||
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
