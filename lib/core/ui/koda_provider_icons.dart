import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/koda_theme.dart';

/// Full-color crisp vector brand icons for music platforms:
/// YouTube, SoundCloud, VK, Yandex Music, Deezer, Apple Music, and Hybrid/All.
class KodaProviderIcon extends StatelessWidget {
  final String providerId;
  final double size;

  const KodaProviderIcon(
    this.providerId, {
    super.key,
    this.size = 22,
  });

  @override
  Widget build(BuildContext context) {
    final id = providerId.trim().toLowerCase();
    return CustomPaint(
      size: Size.square(size),
      painter: _KodaProviderLogoPainter(id),
    );
  }
}

class _KodaProviderLogoPainter extends CustomPainter {
  final String id;
  const _KodaProviderLogoPainter(this.id);

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;

    switch (id) {
      case 'youtube':
      case 'yt':
        // Red YouTube rounded rectangle + crisp white play triangle
        final bgRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(1.5 * s, 4.4 * s, 21.0 * s, 15.2 * s),
          Radius.circular(4.4 * s),
        );
        canvas.drawRRect(bgRect, Paint()..color = const Color(0xFFFF0033));
        final play = Path()
          ..moveTo(9.8 * s, 8.6 * s)
          ..lineTo(16.2 * s, 12.0 * s)
          ..lineTo(9.8 * s, 15.4 * s)
          ..close();
        canvas.drawPath(play, Paint()..color = Colors.white);
        break;

      case 'soundcloud':
      case 'sc':
        // Iconic orange SoundCloud waveform bars (left) + smooth cloud (right)
        final orange = Paint()
          ..color = const Color(0xFFFF5500)
          ..style = PaintingStyle.fill;
        final barStroke = Paint()
          ..color = const Color(0xFFFF5500)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.45 * s
          ..strokeCap = StrokeCap.round;

        // 4 graduated vertical bars on the left
        canvas.drawLine(Offset(2.4 * s, 13.5 * s), Offset(2.4 * s, 16.4 * s), barStroke);
        canvas.drawLine(Offset(4.7 * s, 11.4 * s), Offset(4.7 * s, 16.6 * s), barStroke);
        canvas.drawLine(Offset(7.0 * s, 10.2 * s), Offset(7.0 * s, 16.6 * s), barStroke);
        canvas.drawLine(Offset(9.3 * s, 9.0 * s), Offset(9.3 * s, 16.6 * s), barStroke);

        // Right cloud lobe merged cleanly
        final cloud = Path()
          ..moveTo(11.3 * s, 17.2 * s)
          ..lineTo(11.3 * s, 8.3 * s)
          ..cubicTo(11.9 * s, 7.6 * s, 13.0 * s, 7.2 * s, 14.2 * s, 7.2 * s)
          ..cubicTo(16.6 * s, 7.2 * s, 18.4 * s, 9.0 * s, 18.5 * s, 11.2 * s)
          ..cubicTo(18.8 * s, 11.1 * s, 19.2 * s, 11.0 * s, 19.6 * s, 11.0 * s)
          ..cubicTo(21.4 * s, 11.0 * s, 22.8 * s, 12.4 * s, 22.8 * s, 14.1 * s)
          ..cubicTo(22.8 * s, 15.8 * s, 21.4 * s, 17.2 * s, 19.6 * s, 17.2 * s)
          ..close();
        canvas.drawPath(cloud, orange);
        break;

      case 'vk':
        // Official VK #0077FF rounded square + clean geometric white VK mark
        final vkRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(2.0 * s, 2.0 * s, 20.0 * s, 20.0 * s),
          Radius.circular(5.5 * s),
        );
        canvas.drawRRect(vkRect, Paint()..color = const Color(0xFF0077FF));
        final vkStroke = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.05 * s
          ..strokeCap = StrokeCap.round
          ..strokeJoin = StrokeJoin.round;
        // Left V-curve into stem
        final vPath = Path()
          ..moveTo(5.8 * s, 9.0 * s)
          ..quadraticBezierTo(6.6 * s, 14.8 * s, 11.2 * s, 15.4 * s)
          ..lineTo(11.2 * s, 8.8 * s);
        canvas.drawPath(vPath, vkStroke);
        // Right K arms
        final kTop = Path()
          ..moveTo(11.4 * s, 12.2 * s)
          ..quadraticBezierTo(14.8 * s, 12.0 * s, 16.4 * s, 8.9 * s);
        canvas.drawPath(kTop, vkStroke);
        final kBot = Path()
          ..moveTo(11.4 * s, 12.2 * s)
          ..quadraticBezierTo(15.2 * s, 12.5 * s, 17.2 * s, 15.4 * s);
        canvas.drawPath(kBot, vkStroke);
        break;

      case 'yandex':
      case 'ym':
        // Iconic Yandex Music dynamic amber/yellow multi-ray starburst
        final cx = 12.0 * s;
        final cy = 12.0 * s;
        final paint = Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFE14D), Color(0xFFFFB000)],
          ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
          ..style = PaintingStyle.fill;

        final star = Path();
        const rays = 8;
        final radii = [10.0, 8.6, 10.2, 8.2, 9.8, 8.4, 10.0, 8.8];
        for (int i = 0; i < rays; i++) {
          final aOuter = (i * 2 * math.pi / rays) - math.pi / 2 + 0.14;
          final aInner = aOuter + (math.pi / rays);
          final rOut = radii[i] * s;
          final rIn = 3.1 * s;
          final ox = cx + rOut * math.cos(aOuter);
          final oy = cy + rOut * math.sin(aOuter);
          final ix = cx + rIn * math.cos(aInner);
          final iy = cy + rIn * math.sin(aInner);
          if (i == 0) {
            star.moveTo(ox, oy);
          } else {
            star.lineTo(ox, oy);
          }
          star.lineTo(ix, iy);
        }
        star.close();
        canvas.drawPath(star, paint);
        break;

      case 'deezer':
      case 'dz':
        // Purple Deezer badge with crisp white stepped audio bars
        canvas.drawCircle(
          Offset(12.0 * s, 12.0 * s),
          10.0 * s,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFFB54BFF), Color(0xFF831BFF)],
            ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
        );
        final barPaint = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.fill;
        final barSpecs = [
          (6.8, 10.6, 10.4, 1.8),
          (6.8, 13.4, 7.6, 1.8),
          (6.8, 7.8, 6.2, 1.8),
          (6.8, 16.2, 9.2, 1.8),
        ];
        for (final (x, y, w, h) in barSpecs) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(x * s, y * s, w * s, h * s), Radius.circular(0.9 * s)),
            barPaint,
          );
        }
        break;

      case 'itunes':
      case 'apple':
      case 'am':
        // Apple Music crimson-rose rounded square + crisp white double music note
        final amRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(2.0 * s, 2.0 * s, 20.0 * s, 20.0 * s),
          Radius.circular(5.5 * s),
        );
        canvas.drawRRect(
          amRect,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFFFA4A66), Color(0xFFE5193B)],
            ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
        );
        final noteFill = Paint()..color = Colors.white;
        final noteStroke = Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.65 * s
          ..strokeCap = StrokeCap.round;
        canvas.drawOval(Rect.fromCenter(center: Offset(8.6 * s, 16.2 * s), width: 3.6 * s, height: 2.7 * s), noteFill);
        canvas.drawOval(Rect.fromCenter(center: Offset(15.2 * s, 15.0 * s), width: 3.6 * s, height: 2.7 * s), noteFill);
        canvas.drawLine(Offset(10.1 * s, 16.0 * s), Offset(10.1 * s, 7.8 * s), noteStroke);
        canvas.drawLine(Offset(16.7 * s, 14.8 * s), Offset(16.7 * s, 6.6 * s), noteStroke);
        final beam = Path()
          ..moveTo(9.8 * s, 7.8 * s)
          ..lineTo(17.1 * s, 6.4 * s)
          ..lineTo(17.1 * s, 8.4 * s)
          ..lineTo(9.8 * s, 9.8 * s)
          ..close();
        canvas.drawPath(beam, noteFill);
        break;

      case 'google':
        // Official 4-color Google G mark inside a crisp white/translucent badge
        final gRect = Rect.fromCircle(center: Offset(12.0 * s, 12.0 * s), radius: 7.4 * s);
        final gStroke = 3.1 * s;
        // Blue (right + bottom-right)
        canvas.drawArc(
          gRect,
          -0.12,
          1.08,
          false,
          Paint()
            ..color = const Color(0xFF4285F4)
            ..style = PaintingStyle.stroke
            ..strokeWidth = gStroke
            ..strokeCap = StrokeCap.butt,
        );
        // Green (bottom)
        canvas.drawArc(
          gRect,
          0.92,
          1.35,
          false,
          Paint()
            ..color = const Color(0xFF34A853)
            ..style = PaintingStyle.stroke
            ..strokeWidth = gStroke
            ..strokeCap = StrokeCap.butt,
        );
        // Yellow (left)
        canvas.drawArc(
          gRect,
          2.24,
          1.32,
          false,
          Paint()
            ..color = const Color(0xFFFBBC05)
            ..style = PaintingStyle.stroke
            ..strokeWidth = gStroke
            ..strokeCap = StrokeCap.butt,
        );
        // Red (top)
        canvas.drawArc(
          gRect,
          3.52,
          1.98,
          false,
          Paint()
            ..color = const Color(0xFFEA4335)
            ..style = PaintingStyle.stroke
            ..strokeWidth = gStroke
            ..strokeCap = StrokeCap.butt,
        );
        // Blue horizontal crossbar of G
        canvas.drawLine(
          Offset(12.2 * s, 12.0 * s),
          Offset(19.6 * s, 12.0 * s),
          Paint()
            ..color = const Color(0xFF4285F4)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.9 * s
            ..strokeCap = StrokeCap.round,
        );
        break;

      case 'telegram':
      case 'tg':
        // Official Telegram #26A5E4 circular badge + sculpted white paper plane
        canvas.drawCircle(
          Offset(12.0 * s, 12.0 * s),
          10.6 * s,
          Paint()
            ..shader = const LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF37AEE2), Color(0xFF1E96C8)],
            ).createShader(Rect.fromLTWH(0, 0, size.width, size.height)),
        );
        final plane = Path()
          ..moveTo(5.6 * s, 11.9 * s)
          ..lineTo(16.9 * s, 7.5 * s)
          ..quadraticBezierTo(17.8 * s, 7.1 * s, 17.6 * s, 8.2 * s)
          ..lineTo(15.7 * s, 16.9 * s)
          ..quadraticBezierTo(15.5 * s, 17.7 * s, 14.7 * s, 17.3 * s)
          ..lineTo(11.3 * s, 14.8 * s)
          ..lineTo(9.7 * s, 16.3 * s)
          ..quadraticBezierTo(9.4 * s, 16.6 * s, 9.3 * s, 16.1 * s)
          ..lineTo(9.5 * s, 13.4 * s)
          ..lineTo(15.0 * s, 9.2 * s)
          ..lineTo(8.3 * s, 12.9 * s)
          ..lineTo(5.7 * s, 12.3 * s)
          ..quadraticBezierTo(5.2 * s, 12.1 * s, 5.6 * s, 11.9 * s)
          ..close();
        canvas.drawPath(plane, Paint()..color = Colors.white);
        break;

      default:
        // Hybrid / All platforms: sleek dark circle with KODA #C5FB06 multi-wave spark
        canvas.drawCircle(
          Offset(12.0 * s, 12.0 * s),
          10.0 * s,
          Paint()..color = kKodaLime.withValues(alpha: 0.16),
        );
        canvas.drawCircle(
          Offset(12.0 * s, 12.0 * s),
          9.6 * s,
          Paint()
            ..color = kKodaLime.withValues(alpha: 0.65)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.2 * s,
        );
        final spark = Path()
          ..moveTo(12.0 * s, 6.2 * s)
          ..quadraticBezierTo(12.6 * s, 11.4 * s, 17.8 * s, 12.0 * s)
          ..quadraticBezierTo(12.6 * s, 12.6 * s, 12.0 * s, 17.8 * s)
          ..quadraticBezierTo(11.4 * s, 12.6 * s, 6.2 * s, 12.0 * s)
          ..quadraticBezierTo(11.4 * s, 11.4 * s, 12.0 * s, 6.2 * s)
          ..close();
        canvas.drawPath(spark, Paint()..color = kKodaLime);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _KodaProviderLogoPainter old) => old.id != id;
}
