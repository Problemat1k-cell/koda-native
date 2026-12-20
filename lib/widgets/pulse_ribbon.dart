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

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 6),
    );
    if (widget.playing) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(covariant PulseRibbonWidget oldWidget) {
    super.didUpdateWidget(oldWidget);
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
    return SizedBox(
      height: 68,
      width: double.infinity,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) => CustomPaint(
          painter: _RibbonPainter(
            phase: _ctrl.value * math.pi * 2,
            accent: _moodAccent(),
            playing: widget.playing,
          ),
        ),
      ),
    );
  }
}

class _RibbonPainter extends CustomPainter {
  final double phase;
  final Color accent;
  final bool playing;

  _RibbonPainter({required this.phase, required this.accent, required this.playing});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final midY = size.height * 0.5;
    final amp = playing ? 16.0 : 8.0;

    void drawStrand(double freq, double shift, double scale, double width, Color color, {bool glow = false}) {
      final path = Path();
      for (double x = 0; x <= w; x += 4) {
        final norm = x / w;
        final env = math.pow(math.sin(norm * math.pi), 1.35).toDouble();
        final y = midY +
            math.sin(x * freq + phase * 1.4 + shift) * amp * scale * env +
            math.sin(x * freq * 1.8 - phase + shift * 0.7) * (amp * 0.28 * scale) * env;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      if (glow) {
        canvas.drawPath(
          path,
          Paint()
            ..color = color.withValues(alpha: 0.35)
            ..style = PaintingStyle.stroke
            ..strokeWidth = width + 4
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
        );
      }
      canvas.drawPath(
        path,
        Paint()
          ..color = color
          ..style = PaintingStyle.stroke
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    drawStrand(0.014, 2.2, 0.65, 1.0, Colors.white.withValues(alpha: 0.16));
    drawStrand(0.017, 1.3, 0.80, 1.2, accent.withValues(alpha: playing ? 0.55 : 0.30));
    drawStrand(0.015, 0.6, 0.90, 1.2, Colors.white.withValues(alpha: 0.28));
    drawStrand(0.015, 0.0, 1.00, 2.2, KodaColors.lime, glow: true);
  }

  @override
  bool shouldRepaint(covariant _RibbonPainter old) =>
      old.phase != phase || old.accent != accent || old.playing != playing;
}
