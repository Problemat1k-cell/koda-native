import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'koda_artwork.dart';

/// Dotify-inspired LED Dot-Matrix Halftone Cover Art:
/// Renders any album cover through a precision circular LED-aperture grid mask at 60fps
/// with subtle color saturation boost and radial vignette.
class KodaDotMatrixCover extends StatelessWidget {
  final String imageUrl;
  final Color fallbackTint;
  final double dotStep;
  final double dotRadiusRatio;
  final double borderRadius;

  const KodaDotMatrixCover({
    super.key,
    required this.imageUrl,
    required this.fallbackTint,
    this.dotStep = 7.4,
    this.dotRadiusRatio = 0.39,
    this.borderRadius = 20,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 1. Vibrant underlying artwork (slightly boosted so LED dots pop cleanly on OLED!)
          ColorFiltered(
            colorFilter: const ColorFilter.matrix(<double>[
              1.18, 0, 0, 0, 8,
              0, 1.18, 0, 0, 8,
              0, 0, 1.18, 0, 8,
              0, 0, 0, 1, 0,
            ]),
            child: imageUrl.startsWith('http')
                ? CachedNetworkImage(
                    imageUrl: kodaResolveImageUrl(imageUrl),
                    httpHeaders: kKodaImageHeaders,
                    fit: BoxFit.cover,
                    memCacheWidth: 260,
                    errorWidget: (_, __, ___) => _fallbackGrad(),
                  )
                : _fallbackGrad(),
          ),

          // 2. Subtle tint blend to unify color mood
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  fallbackTint.withValues(alpha: 0.16),
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.28),
                ],
              ),
            ),
          ),

          // 3. Precision LED Dot-Matrix Perforation Mask (pure OLED black grid with circular dots!)
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(
                painter: _DotMatrixMaskPainter(
                  step: dotStep,
                  radiusRatio: dotRadiusRatio,
                  maskColor: const Color(0xFF060709),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _fallbackGrad() {
    return Container(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(-0.2, -0.2),
          radius: 1.05,
          colors: [
            fallbackTint.withValues(alpha: 0.85),
            fallbackTint.withValues(alpha: 0.35),
            const Color(0xFF0C0E14),
          ],
        ),
      ),
    );
  }
}

class _DotMatrixMaskPainter extends CustomPainter {
  final double step;
  final double radiusRatio;
  final Color maskColor;

  const _DotMatrixMaskPainter({
    required this.step,
    required this.radiusRatio,
    required this.maskColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);

    final r = step * radiusRatio;
    final cols = (size.width / step).ceil();
    final rows = (size.height / step).ceil();
    final ox = (size.width - cols * step) * 0.5 + step * 0.5;
    final oy = (size.height - rows * step) * 0.5 + step * 0.5;

    final cx = size.width * 0.5;
    final cy = size.height * 0.5;
    final maxDist = math.sqrt(cx * cx + cy * cy);

    for (int row = 0; row < rows; row++) {
      final y = oy + row * step;
      for (int col = 0; col < cols; col++) {
        final x = ox + col * step;
        // Organic edge falloff (just like Dotify's halftone fade at the corners!)
        final dx = (x - cx);
        final dy = (y - cy);
        final normDist = math.sqrt(dx * dx + dy * dy) / maxDist;
        final double edgeScale = (1.0 - math.max<double>(0.0, normDist - 0.62) * 0.95).clamp(0.45, 1.0).toDouble();
        final dotR = r * edgeScale;
        if (dotR >= 0.8) {
          path.addOval(Rect.fromCircle(center: Offset(x, y), radius: dotR));
        }
      }
    }

    canvas.drawPath(path, Paint()..color = maskColor.withValues(alpha: 0.94));
  }

  @override
  bool shouldRepaint(covariant _DotMatrixMaskPainter old) =>
      old.step != step || old.radiusRatio != radiusRatio || old.maskColor != maskColor;
}

/// Decorative halftone LED dot-aura header / background accent (for KODA Recap & Editorial banners).
class KodaDotMatrixAura extends StatelessWidget {
  final Color color;
  final double height;
  final double step;

  const KodaDotMatrixAura({
    super.key,
    required this.color,
    this.height = 140,
    this.step = 9.0,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: height,
      child: CustomPaint(
        painter: _DotAuraPainter(color: color, step: step),
      ),
    );
  }
}

class _DotAuraPainter extends CustomPainter {
  final Color color;
  final double step;
  const _DotAuraPainter({required this.color, required this.step});

  @override
  void paint(Canvas canvas, Size size) {
    final cols = (size.width / step).ceil();
    final rows = (size.height / step).ceil();
    final cx = size.width * 0.5;
    final paint = Paint()..style = PaintingStyle.fill;

    for (int r = 0; r < rows; r++) {
      final y = r * step + step * 0.5;
      final double vFactor = (1.0 - (y / size.height)).clamp(0.0, 1.0).toDouble();
      for (int c = 0; c < cols; c++) {
        final x = c * step + step * 0.5;
        final double hDist = ((x - cx).abs() / (size.width * 0.56)).clamp(0.0, 1.0).toDouble();
        final double weight = (vFactor * (1.0 - hDist * hDist)).clamp(0.0, 1.0).toDouble();
        if (weight < 0.08) continue;
        final double rad = ((step * 0.36) * math.pow(weight, 0.72)).toDouble();
        paint.color = color.withValues(alpha: (weight * 0.55).clamp(0.04, 0.55).toDouble());
        canvas.drawCircle(Offset(x, y), rad, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DotAuraPainter old) => old.color != color || old.step != step;
}
