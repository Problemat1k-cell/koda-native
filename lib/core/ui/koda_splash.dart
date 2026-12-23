import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/koda_theme.dart';
import 'koda_logo.dart';

/// Signature KODA Launch Screen:
/// Pure OLED #000000 canvas, authentic KODA K-wave emblem (no boxy frame!),
/// an acoustic pulse line sweeping directly across the wave cut, igniting the #C5FB06 dot.
class KodaSplashOverlay extends StatefulWidget {
  final VoidCallback onFinished;
  const KodaSplashOverlay({super.key, required this.onFinished});

  @override
  State<KodaSplashOverlay> createState() => _KodaSplashOverlayState();
}

class _KodaSplashOverlayState extends State<KodaSplashOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1250),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed) {
          widget.onFinished();
        }
      });
    _ctrl.forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final t = _ctrl.value;
        final fadeOut = t < 0.78 ? 1.0 : (1.0 - ((t - 0.78) / 0.22)).clamp(0.0, 1.0);
        final logoIn = Curves.easeOutCubic.transform((t / 0.38).clamp(0.0, 1.0));
        final sweep = Curves.easeInOutCubic.transform(((t - 0.14) / 0.56).clamp(0.0, 1.0));
        final dotGlow = math.sin(((t - 0.24) / 0.50).clamp(0.0, 1.0) * math.pi);
        final wordOpacity = ((t - 0.26) / 0.28).clamp(0.0, 1.0);

        return IgnorePointer(
          ignoring: fadeOut < 0.12,
          child: Opacity(
            opacity: fadeOut,
            child: Container(
              color: const Color(0xFF000000),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Subtle horizontal acoustic pulse wave sweeping across the center
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _SplashWavePainter(progress: sweep),
                    ),
                  ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.scale(
                        scale: 0.86 + 0.14 * logoIn,
                        child: Opacity(
                          opacity: logoIn,
                          child: KodaLogoMark(
                            size: 112,
                            letterColor: Colors.white,
                            dotColor: kKodaLime,
                            dotGlow: dotGlow,
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Opacity(
                        opacity: wordOpacity,
                        child: const Text(
                          'KODA',
                          style: TextStyle(
                            fontFamily: KodaType.display,
                            fontSize: 20,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 7.0,
                            color: Colors.white,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SplashWavePainter extends CustomPainter {
  final double progress;
  const _SplashWavePainter({required this.progress});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.01 || progress >= 0.99) return;
    final cy = size.height * 0.5 - 16;
    final w = size.width;
    final alpha = math.sin(progress * math.pi).clamp(0.0, 1.0);

    final path = Path();
    const steps = 64;
    for (int i = 0; i <= steps; i++) {
      final nx = i / steps;
      final dist = (nx - progress).abs();
      final env = math.exp(-dist * dist * 24.0);
      final y = cy + math.sin(nx * 14.0 - progress * 8.0) * 18.0 * env;
      if (i == 0) {
        path.moveTo(nx * w, y);
      } else {
        path.lineTo(nx * w, y);
      }
    }

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6
        ..shader = LinearGradient(
          colors: [
            Colors.transparent,
            kKodaLime.withValues(alpha: 0.55 * alpha),
            Colors.transparent,
          ],
          stops: [
            (progress - 0.25).clamp(0.0, 1.0),
            progress.clamp(0.0, 1.0),
            (progress + 0.25).clamp(0.0, 1.0),
          ],
        ).createShader(Rect.fromLTWH(0, cy - 30, w, 60)),
    );
  }

  @override
  bool shouldRepaint(covariant _SplashWavePainter old) => old.progress != progress;
}
