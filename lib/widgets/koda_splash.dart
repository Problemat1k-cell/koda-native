import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Bespoke animated OLED launch screen with KODA emblem & expanding lime pulse rings.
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
        // Fade entire overlay smoothly out during last 22%
        final overlayOpacity = t < 0.78 ? 1.0 : (1.0 - ((t - 0.78) / 0.22)).clamp(0.0, 1.0);
        // Logo spring entrance
        final logoScale = t < 0.35
            ? (0.72 + 0.34 * Curves.easeOutBack.transform((t / 0.35).clamp(0.0, 1.0)))
            : (1.06 - 0.06 * ((t - 0.35) / 0.30).clamp(0.0, 1.0));
        final textOpacity = ((t - 0.22) / 0.28).clamp(0.0, 1.0);
        final ring1 = (t / 0.75).clamp(0.0, 1.0);
        final ring2 = ((t - 0.16) / 0.72).clamp(0.0, 1.0);

        return IgnorePointer(
          ignoring: overlayOpacity < 0.15,
          child: Opacity(
            opacity: overlayOpacity,
            child: Container(
              color: const Color(0xFF000000),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // Subtle lime ambient bloom
                  Container(
                    width: 260,
                    height: 260,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: RadialGradient(
                        colors: [
                          KodaColors.lime.withValues(alpha: 0.22 * math.sin(t * math.pi).clamp(0.0, 1.0)),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                  // Expanding kinetic acoustic ring 1
                  if (ring1 > 0)
                    Container(
                      width: 90 + ring1 * 210,
                      height: 90 + ring1 * 210,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: KodaColors.lime.withValues(alpha: (1.0 - ring1) * 0.48),
                          width: 2.0 * (1.0 - ring1 * 0.5),
                        ),
                      ),
                    ),
                  // Expanding kinetic acoustic ring 2
                  if (ring2 > 0)
                    Container(
                      width: 80 + ring2 * 190,
                      height: 80 + ring2 * 190,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: (1.0 - ring2) * 0.22),
                          width: 1.4,
                        ),
                      ),
                    ),
                  // Center Emblem + Brand Wordmark
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.scale(
                        scale: logoScale,
                        child: Container(
                          width: 84,
                          height: 84,
                          decoration: BoxDecoration(
                            color: const Color(0xFF101114),
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(color: KodaColors.lime.withValues(alpha: 0.35), width: 1.3),
                            boxShadow: [
                              BoxShadow(
                                color: KodaColors.lime.withValues(alpha: 0.16),
                                blurRadius: 34,
                              ),
                            ],
                          ),
                          child: const Center(
                            child: KodaLogoMark(size: 46, letterColor: Colors.white),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Opacity(
                        opacity: textOpacity,
                        child: const Column(
                          children: [
                            Text(
                              'K O D A',
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w900,
                                letterSpacing: 5.5,
                                color: Colors.white,
                                decoration: TextDecoration.none,
                              ),
                            ),
                            SizedBox(height: 5),
                            Text(
                              'NATIVE SOUND ENGINE',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 2.6,
                                color: KodaColors.lime,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ],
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
