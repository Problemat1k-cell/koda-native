import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Bespoke geometric vector artwork rendered inside KODA Genre & Vibe cards.
class KodaGenreArtwork extends StatelessWidget {
  final int variant;
  final Color accent;
  const KodaGenreArtwork({super.key, required this.variant, required this.accent});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _GenreArtPainter(variant: variant, accent: accent),
    );
  }
}

class _GenreArtPainter extends CustomPainter {
  final int variant;
  final Color accent;
  _GenreArtPainter({required this.variant, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final stroke = Paint()
      ..color = accent.withValues(alpha: 0.24)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;
    final fillSoft = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0.75, -0.45),
        radius: 0.95,
        colors: [accent.withValues(alpha: 0.28), Colors.transparent],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), fillSoft);

    switch (variant % 6) {
      case 0: // Vinyl grooves (Хип-хоп)
        final c = Offset(w * 0.88, h * 0.30);
        for (int i = 1; i <= 5; i++) {
          canvas.drawCircle(c, 12.0 + i * 11.0, stroke);
        }
        canvas.drawCircle(c, 5, Paint()..color = accent.withValues(alpha: 0.55));
        break;
      case 1: // Nested diamond prisms (R&B)
        final c = Offset(w * 0.84, h * 0.36);
        for (int i = 1; i <= 4; i++) {
          final r = 10.0 + i * 11.0;
          final p = Path()
            ..moveTo(c.dx, c.dy - r)
            ..lineTo(c.dx + r, c.dy)
            ..lineTo(c.dx, c.dy + r)
            ..lineTo(c.dx - r, c.dy)
            ..close();
          canvas.drawPath(p, stroke);
        }
        break;
      case 2: // Kinetic diagonal streaks (Андерграунд)
        for (int i = 0; i < 6; i++) {
          final sx = w * 0.52 + i * 14.0;
          canvas.drawLine(Offset(sx, -8), Offset(sx - 28, h + 8), stroke..strokeWidth = i == 2 ? 2.6 : 1.3);
        }
        break;
      case 3: // Synth equalizer matrix (Электроника)
        for (int i = 0; i < 6; i++) {
          final bh = 16.0 + ((i * 19 + 11) % 34);
          final x = w * 0.56 + i * 11.0;
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(x, h * 0.52 - bh * 0.5, 5.5, bh), const Radius.circular(3)),
            Paint()..color = accent.withValues(alpha: 0.24),
          );
        }
        break;
      case 4: // Concentric wave arcs (Альтернатива)
        for (int i = 0; i < 4; i++) {
          final p = Path();
          for (double x = w * 0.35; x <= w; x += 4) {
            final y = h * (0.28 + i * 0.14) + math.sin((x / w) * 9.0 + i) * 7.0;
            if (x == w * 0.35) {
              p.moveTo(x, y);
            } else {
              p.lineTo(x, y);
            }
          }
          canvas.drawPath(p, stroke);
        }
        break;
      default: // Turbo chevron velocity (Фонк)
        for (int i = 0; i < 4; i++) {
          final x = w * 0.62 + i * 14.0;
          final p = Path()
            ..moveTo(x - 10, h * 0.15)
            ..lineTo(x + 6, h * 0.48)
            ..lineTo(x - 10, h * 0.82);
          canvas.drawPath(p, stroke..strokeWidth = 2.0);
        }
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _GenreArtPainter old) => old.variant != variant || old.accent != accent;
}
