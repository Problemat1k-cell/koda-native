import 'package:flutter/material.dart';
import '../theme/koda_theme.dart';
import 'koda_icons.dart';

/// Pure OLED #000000 launch overlay with crisp K emblem, hairline ring & wordmark.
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
      duration: const Duration(milliseconds: 1050),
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
        final overlayOpacity = t < 0.76 ? 1.0 : (1.0 - ((t - 0.76) / 0.24)).clamp(0.0, 1.0);
        final logoScale = 0.86 + 0.14 * Curves.easeOutCubic.transform((t / 0.42).clamp(0.0, 1.0));
        final textOpacity = ((t - 0.18) / 0.28).clamp(0.0, 1.0);
        final ring = Curves.easeOutCubic.transform((t / 0.78).clamp(0.0, 1.0));

        return IgnorePointer(
          ignoring: overlayOpacity < 0.12,
          child: Opacity(
            opacity: overlayOpacity,
            child: Container(
              color: const Color(0xFF000000),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  if (ring > 0)
                    Container(
                      width: 82 + ring * 184,
                      height: 82 + ring * 184,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: Colors.white.withValues(alpha: (1.0 - ring) * 0.16),
                          width: 1.0,
                        ),
                      ),
                    ),
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Transform.scale(
                        scale: logoScale,
                        child: Container(
                          width: 78,
                          height: 78,
                          decoration: BoxDecoration(
                            color: const Color(0xFF101012),
                            borderRadius: BorderRadius.circular(22),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 1.0),
                          ),
                          child: const Center(
                            child: KodaLogoMark(
                              size: 40,
                              color: Colors.white,
                              dotColor: Color(0xFFC8FF2E),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 18),
                      Opacity(
                        opacity: textOpacity,
                        child: const Text(
                          'KODA',
                          style: TextStyle(
                            fontFamily: KodaType.display,
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 5.0,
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
