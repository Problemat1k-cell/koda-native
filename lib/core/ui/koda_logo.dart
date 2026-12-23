import 'package:flutter/material.dart';
import '../theme/koda_theme.dart';

/// Official KODA Emblem rendered directly from the user's authentic K-wave mark
/// with exact normalized lime dot geometry (0.5146, 0.5593, r=0.0509).
/// Automatically adapts letter color for Dark/Light themes and supports live pulse glow!
class KodaLogoMark extends StatelessWidget {
  final double size;
  final Color? letterColor;
  final Color? dotColor;
  final double dotGlow; // 0.0 .. 1.0

  const KodaLogoMark({
    super.key,
    this.size = 28,
    this.letterColor,
    this.dotColor,
    this.dotGlow = 0.0,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final kCol = letterColor ?? p.text;
    final dCol = dotColor ?? kKodaLime;
    final dotD = size * 0.1019;
    final dotLeft = size * 0.5146 - dotD * 0.5;
    final dotTop = size * 0.5593 - dotD * 0.5;

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: Image.asset(
              'assets/logo_k_mask.png',
              color: kCol,
              colorBlendMode: BlendMode.srcIn,
              filterQuality: FilterQuality.high,
              fit: BoxFit.contain,
            ),
          ),
          Positioned(
            left: dotLeft,
            top: dotTop,
            child: Container(
              width: dotD,
              height: dotD,
              decoration: BoxDecoration(
                color: dCol,
                shape: BoxShape.circle,
                boxShadow: dotGlow > 0.02
                    ? [
                        BoxShadow(
                          color: dCol.withValues(alpha: (0.65 * dotGlow).clamp(0.0, 1.0)),
                          blurRadius: size * 0.18 * dotGlow,
                          spreadRadius: size * 0.02 * dotGlow,
                        ),
                      ]
                    : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
