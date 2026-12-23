import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../theme/koda_theme.dart';

enum KodaIcon {
  home,
  library,
  search,
  profile,
  play,
  pause,
  next,
  prev,
  shuffle,
  repeat,
  repeatOne,
  heart,
  heartFilled,
  dislike,
  plus,
  check,
  download,
  downloaded,
  share,
  lyrics,
  queue,
  audioFx,
  sliders,
  moreVertical,
  moreHorizontal,
  chevronDown,
  chevronLeft,
  chevronRight,
  close,
  refresh,
  trash,
  edit,
  wave,
  moon,
  bolt,
  clock,
  users,
  userPlus,
  shield,
  settings,
  globe,
  headphones,
  musicNote,
  sort,
  filter,
  externalLink,
  lock,
  mic,
  focus,
  bookmark,
  rooms,
  chat,
  trophy,
  sparkles,
  vinyl,
  proxy,
  qrCode,
  palette,
  chartBar,
  store,
  devices,
  eyeOff,
  gesture,
  customize,
  typeFont,
  layers,
  bell,
  info,
  alignLeft,
  alignCenter,
}

/// Upgraded KODA v5.1 Vector Icon Pack:
/// - Sculpted SF-Symbol style rounded geometry (no sharp triangle spikes!)
/// - Native `filled` / duotone support for active navigation tabs and controls
class KodaVectorIcon extends StatelessWidget {
  final KodaIcon icon;
  final double size;
  final Color? color;
  final double strokeWidth;
  final bool filled;

  const KodaVectorIcon(
    this.icon, {
    super.key,
    this.size = 22,
    this.color,
    this.strokeWidth = 1.9,
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = color ?? KodaPalette.of(context).text;
    return CustomPaint(
      size: Size.square(size),
      painter: _KodaIconPainter(
        icon: icon,
        color: c,
        strokeWidth: strokeWidth,
        filled: filled,
      ),
    );
  }
}

class _KodaIconPainter extends CustomPainter {
  final KodaIcon icon;
  final Color color;
  final double strokeWidth;
  final bool filled;

  const _KodaIconPainter({
    required this.icon,
    required this.color,
    required this.strokeWidth,
    required this.filled,
  });

  Path _roundedTriangleRight(double s, double x1, double y1, double x2, double y2, double x3, double y3, double r) {
    return Path()
      ..moveTo(x1 * s, (y1 + r) * s)
      ..quadraticBezierTo(x1 * s, y1 * s, (x1 + r * 0.9) * s, (y1 + r * 0.52) * s)
      ..lineTo((x2 - r * 0.9) * s, (y2 - r * 0.52) * s)
      ..quadraticBezierTo(x2 * s, y2 * s, (x2 - r * 0.9) * s, (y2 + r * 0.52) * s)
      ..lineTo((x3 + r * 0.9) * s, (y3 - r * 0.52) * s)
      ..quadraticBezierTo(x3 * s, y3 * s, x3 * s, (y3 - r) * s)
      ..close();
  }

  Path _roundedTriangleLeft(double s, double x1, double y1, double x2, double y2, double x3, double y3, double r) {
    return Path()
      ..moveTo(x1 * s, (y1 + r) * s)
      ..quadraticBezierTo(x1 * s, y1 * s, (x1 - r * 0.9) * s, (y1 + r * 0.52) * s)
      ..lineTo((x2 + r * 0.9) * s, (y2 - r * 0.52) * s)
      ..quadraticBezierTo(x2 * s, y2 * s, (x2 + r * 0.9) * s, (y2 + r * 0.52) * s)
      ..lineTo((x3 - r * 0.9) * s, (y3 - r * 0.52) * s)
      ..quadraticBezierTo(x3 * s, y3 * s, x3 * s, (y3 - r) * s)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    final st = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fl = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final duo = Paint()
      ..color = color.withValues(alpha: 0.22)
      ..style = PaintingStyle.fill;

    switch (icon) {
      case KodaIcon.home:
        final house = Path()
          ..moveTo(3.6 * s, 10.6 * s)
          ..quadraticBezierTo(3.6 * s, 9.5 * s, 4.4 * s, 8.8 * s)
          ..lineTo(10.8 * s, 3.8 * s)
          ..quadraticBezierTo(12.0 * s, 2.9 * s, 13.2 * s, 3.8 * s)
          ..lineTo(19.6 * s, 8.8 * s)
          ..quadraticBezierTo(20.4 * s, 9.5 * s, 20.4 * s, 10.6 * s)
          ..lineTo(20.4 * s, 18.4 * s)
          ..quadraticBezierTo(20.4 * s, 20.5 * s, 18.3 * s, 20.5 * s)
          ..lineTo(5.7 * s, 20.5 * s)
          ..quadraticBezierTo(3.6 * s, 20.5 * s, 3.6 * s, 18.4 * s)
          ..close();
        if (filled) {
          canvas.drawPath(house, fl);
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(9.8 * s, 14.2 * s, 4.4 * s, 6.4 * s), Radius.circular(2.0 * s)),
            Paint()..color = Colors.black.withValues(alpha: 0.35),
          );
        } else {
          canvas.drawPath(house, st);
          canvas.drawPath(
            Path()
              ..moveTo(9.6 * s, 20.5 * s)
              ..lineTo(9.6 * s, 15.2 * s)
              ..quadraticBezierTo(9.6 * s, 13.8 * s, 11.0 * s, 13.8 * s)
              ..lineTo(13.0 * s, 13.8 * s)
              ..quadraticBezierTo(14.4 * s, 13.8 * s, 14.4 * s, 15.2 * s)
              ..lineTo(14.4 * s, 20.5 * s),
            st,
          );
        }
        break;

      case KodaIcon.library:
        // Sleek layered music collection cards (SF-style)
        if (filled) {
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(5.6 * s, 3.6 * s, 12.8 * s, 2.2 * s), Radius.circular(1.1 * s)),
            Paint()..color = color.withValues(alpha: 0.45),
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(3.4 * s, 7.0 * s, 17.2 * s, 13.2 * s), Radius.circular(3.6 * s)),
            fl,
          );
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(8.5 * s, 12.6 * s, 7.0 * s, 2.0 * s), Radius.circular(1.0 * s)),
            Paint()..color = Colors.black.withValues(alpha: 0.35),
          );
        } else {
          canvas.drawLine(Offset(6.2 * s, 4.4 * s), Offset(17.8 * s, 4.4 * s), st);
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(3.6 * s, 7.4 * s, 16.8 * s, 12.6 * s), Radius.circular(3.4 * s)),
            st,
          );
          canvas.drawLine(Offset(8.8 * s, 13.7 * s), Offset(15.2 * s, 13.7 * s), st);
        }
        break;

      case KodaIcon.search:
        if (filled) {
          canvas.drawCircle(Offset(10.6 * s, 10.6 * s), 6.8 * s, duo);
          final boldSt = Paint()
            ..color = color
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.45 * s
            ..strokeCap = StrokeCap.round;
          canvas.drawCircle(Offset(10.6 * s, 10.6 * s), 6.6 * s, boldSt);
          canvas.drawLine(Offset(15.6 * s, 15.6 * s), Offset(20.2 * s, 20.2 * s), boldSt);
        } else {
          canvas.drawCircle(Offset(10.6 * s, 10.6 * s), 6.6 * s, st);
          canvas.drawLine(Offset(15.6 * s, 15.6 * s), Offset(20.2 * s, 20.2 * s), st);
        }
        break;

      case KodaIcon.profile:
        if (filled) {
          canvas.drawCircle(Offset(12 * s, 7.8 * s), 4.0 * s, fl);
          final body = Path()
            ..moveTo(4.4 * s, 19.8 * s)
            ..cubicTo(4.8 * s, 15.0 * s, 7.8 * s, 13.6 * s, 12 * s, 13.6 * s)
            ..cubicTo(16.2 * s, 13.6 * s, 19.2 * s, 15.0 * s, 19.6 * s, 19.8 * s)
            ..quadraticBezierTo(19.6 * s, 20.8 * s, 18.4 * s, 20.8 * s)
            ..lineTo(5.6 * s, 20.8 * s)
            ..quadraticBezierTo(4.4 * s, 20.8 * s, 4.4 * s, 19.8 * s)
            ..close();
          canvas.drawPath(body, fl);
        } else {
          canvas.drawCircle(Offset(12 * s, 8.0 * s), 3.7 * s, st);
          final arc = Path()
            ..moveTo(4.6 * s, 20.2 * s)
            ..cubicTo(5.2 * s, 15.4 * s, 8.2 * s, 14.0 * s, 12 * s, 14.0 * s)
            ..cubicTo(15.8 * s, 14.0 * s, 18.8 * s, 15.4 * s, 19.4 * s, 20.2 * s);
          canvas.drawPath(arc, st);
        }
        break;

      case KodaIcon.play:
        // Smooth Apple-Music-grade rounded play glyph
        canvas.drawPath(_roundedTriangleRight(s, 7.0, 4.8, 19.6, 12.0, 7.0, 19.2, 2.2), fl);
        break;

      case KodaIcon.pause:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(5.8 * s, 4.8 * s, 4.4 * s, 14.4 * s), Radius.circular(2.0 * s)), fl);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(13.8 * s, 4.8 * s, 4.4 * s, 14.4 * s), Radius.circular(2.0 * s)), fl);
        break;

      case KodaIcon.next:
        canvas.drawPath(_roundedTriangleRight(s, 4.8, 5.6, 15.2, 12.0, 4.8, 18.4, 1.8), fl);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(16.4 * s, 5.8 * s, 2.8 * s, 12.4 * s), Radius.circular(1.4 * s)), fl);
        break;

      case KodaIcon.prev:
        canvas.drawPath(_roundedTriangleLeft(s, 19.2, 5.6, 8.8, 12.0, 19.2, 18.4, 1.8), fl);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(4.8 * s, 5.8 * s, 2.8 * s, 12.4 * s), Radius.circular(1.4 * s)), fl);
        break;

      case KodaIcon.shuffle:
        canvas.drawPath(Path()..moveTo(3.8 * s, 17.4 * s)..cubicTo(9.2 * s, 17.4 * s, 12.6 * s, 6.6 * s, 20.0 * s, 6.6 * s), st);
        canvas.drawPath(Path()..moveTo(3.8 * s, 6.6 * s)..cubicTo(7.4 * s, 6.6 * s, 9.4 * s, 8.8 * s, 10.6 * s, 10.4 * s), st);
        canvas.drawPath(Path()..moveTo(13.5 * s, 13.8 * s)..cubicTo(14.8 * s, 15.6 * s, 16.8 * s, 17.4 * s, 20.0 * s, 17.4 * s), st);
        canvas.drawPath(Path()..moveTo(17.4 * s, 4.2 * s)..lineTo(20.2 * s, 6.6 * s)..lineTo(17.4 * s, 9.0 * s), st);
        canvas.drawPath(Path()..moveTo(17.4 * s, 15.0 * s)..lineTo(20.2 * s, 17.4 * s)..lineTo(17.4 * s, 19.8 * s), st);
        break;

      case KodaIcon.repeat:
      case KodaIcon.repeatOne:
        canvas.drawPath(Path()..moveTo(4.4 * s, 11.2 * s)..lineTo(4.4 * s, 9.4 * s)..quadraticBezierTo(4.4 * s, 6.4 * s, 7.4 * s, 6.4 * s)..lineTo(19.4 * s, 6.4 * s), st);
        canvas.drawPath(Path()..moveTo(16.8 * s, 4.0 * s)..lineTo(19.6 * s, 6.4 * s)..lineTo(16.8 * s, 8.8 * s), st);
        canvas.drawPath(Path()..moveTo(19.6 * s, 12.8 * s)..lineTo(19.6 * s, 14.6 * s)..quadraticBezierTo(19.6 * s, 17.6 * s, 16.6 * s, 17.6 * s)..lineTo(4.6 * s, 17.6 * s), st);
        canvas.drawPath(Path()..moveTo(7.2 * s, 15.2 * s)..lineTo(4.4 * s, 17.6 * s)..lineTo(7.2 * s, 20.0 * s), st);
        if (icon == KodaIcon.repeatOne) {
          canvas.drawLine(Offset(12.2 * s, 9.8 * s), Offset(12.2 * s, 14.2 * s), st);
          canvas.drawLine(Offset(11.0 * s, 10.9 * s), Offset(12.2 * s, 9.8 * s), st);
        }
        break;

      case KodaIcon.heart:
      case KodaIcon.heartFilled:
        final h = Path()
          ..moveTo(12 * s, 20.2 * s)
          ..cubicTo(6.0 * s, 15.7 * s, 3.4 * s, 12.1 * s, 3.4 * s, 8.6 * s)
          ..cubicTo(3.4 * s, 5.8 * s, 5.6 * s, 4.0 * s, 8.2 * s, 4.0 * s)
          ..cubicTo(9.9 * s, 4.0 * s, 11.2 * s, 4.9 * s, 12 * s, 6.3 * s)
          ..cubicTo(12.8 * s, 4.9 * s, 14.1 * s, 4.0 * s, 15.8 * s, 4.0 * s)
          ..cubicTo(18.4 * s, 4.0 * s, 20.6 * s, 5.8 * s, 20.6 * s, 8.6 * s)
          ..cubicTo(20.6 * s, 12.1 * s, 18.0 * s, 15.7 * s, 12 * s, 20.2 * s)
          ..close();
        canvas.drawPath(h, (icon == KodaIcon.heartFilled || filled) ? fl : st);
        break;

      case KodaIcon.dislike:
        final h = Path()
          ..moveTo(12 * s, 19.6 * s)
          ..cubicTo(6.5 * s, 15.4 * s, 4.0 * s, 12.0 * s, 4.0 * s, 8.8 * s)
          ..cubicTo(4.0 * s, 6.2 * s, 6.0 * s, 4.4 * s, 8.4 * s, 4.4 * s)
          ..cubicTo(9.9 * s, 4.4 * s, 11.2 * s, 5.2 * s, 12 * s, 6.4 * s)
          ..cubicTo(12.8 * s, 5.2 * s, 14.1 * s, 4.4 * s, 15.6 * s, 4.4 * s)
          ..cubicTo(18.0 * s, 4.4 * s, 20.0 * s, 6.2 * s, 20.0 * s, 8.8 * s)
          ..cubicTo(20.0 * s, 12.0 * s, 17.5 * s, 15.4 * s, 12 * s, 19.6 * s);
        canvas.drawPath(h, st);
        canvas.drawPath(Path()..moveTo(12.0 * s, 6.6 * s)..lineTo(10.5 * s, 10.6 * s)..lineTo(13.4 * s, 12.4 * s)..lineTo(11.6 * s, 16.5 * s), st);
        break;

      case KodaIcon.plus:
        canvas.drawLine(Offset(12 * s, 5.0 * s), Offset(12 * s, 19.0 * s), st);
        canvas.drawLine(Offset(5.0 * s, 12 * s), Offset(19.0 * s, 12 * s), st);
        break;

      case KodaIcon.check:
        canvas.drawPath(Path()..moveTo(4.8 * s, 12.6 * s)..lineTo(9.8 * s, 17.4 * s)..lineTo(19.4 * s, 7.0 * s), st);
        break;

      case KodaIcon.download:
        canvas.drawLine(Offset(12 * s, 4.2 * s), Offset(12 * s, 14.8 * s), st);
        canvas.drawPath(Path()..moveTo(7.8 * s, 11.0 * s)..lineTo(12 * s, 15.2 * s)..lineTo(16.2 * s, 11.0 * s), st);
        canvas.drawPath(Path()..moveTo(4.4 * s, 16.4 * s)..lineTo(4.4 * s, 18.2 * s)..quadraticBezierTo(4.4 * s, 19.8 * s, 6.0 * s, 19.8 * s)..lineTo(18.0 * s, 19.8 * s)..quadraticBezierTo(19.6 * s, 19.8 * s, 19.6 * s, 18.2 * s)..lineTo(19.6 * s, 16.4 * s), st);
        break;

      case KodaIcon.downloaded:
        canvas.drawCircle(Offset(12 * s, 12 * s), 8.4 * s, duo);
        canvas.drawCircle(Offset(12 * s, 12 * s), 8.2 * s, st);
        canvas.drawPath(Path()..moveTo(8.4 * s, 12.3 * s)..lineTo(11.0 * s, 14.9 * s)..lineTo(15.8 * s, 9.6 * s), st);
        break;

      case KodaIcon.share:
        canvas.drawLine(Offset(12 * s, 14.5 * s), Offset(12 * s, 4.4 * s), st);
        canvas.drawPath(Path()..moveTo(8.2 * s, 8.2 * s)..lineTo(12 * s, 4.4 * s)..lineTo(15.8 * s, 8.2 * s), st);
        canvas.drawPath(
          Path()
            ..moveTo(5.6 * s, 12.4 * s)
            ..lineTo(5.6 * s, 17.8 * s)
            ..quadraticBezierTo(5.6 * s, 19.8 * s, 7.6 * s, 19.8 * s)
            ..lineTo(16.4 * s, 19.8 * s)
            ..quadraticBezierTo(18.4 * s, 19.8 * s, 18.4 * s, 17.8 * s)
            ..lineTo(18.4 * s, 12.4 * s),
          st,
        );
        break;

      case KodaIcon.lyrics:
        final bubble = RRect.fromRectAndRadius(Rect.fromLTWH(3.8 * s, 4.2 * s, 16.4 * s, 13.0 * s), Radius.circular(4.0 * s));
        canvas.drawRRect(bubble, duo);
        canvas.drawRRect(bubble, st);
        canvas.drawLine(Offset(7.4 * s, 9.0 * s), Offset(16.6 * s, 9.0 * s), st);
        canvas.drawLine(Offset(7.4 * s, 12.8 * s), Offset(13.4 * s, 12.8 * s), st);
        canvas.drawLine(Offset(9.0 * s, 17.4 * s), Offset(7.2 * s, 20.4 * s), st);
        break;

      case KodaIcon.queue:
        canvas.drawLine(Offset(4.2 * s, 6.8 * s), Offset(19.8 * s, 6.8 * s), st);
        canvas.drawLine(Offset(4.2 * s, 12.0 * s), Offset(19.8 * s, 12.0 * s), st);
        canvas.drawLine(Offset(4.2 * s, 17.2 * s), Offset(13.4 * s, 17.2 * s), st);
        canvas.drawPath(_roundedTriangleRight(s, 15.8, 15.0, 20.0, 17.2, 15.8, 19.4, 0.7), fl);
        break;

      case KodaIcon.audioFx:
      case KodaIcon.wave:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(3.4 * s, 9.4 * s, 2.2 * s, 5.2 * s), Radius.circular(1.1 * s)), fl);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(7.2 * s, 6.4 * s, 2.2 * s, 11.2 * s), Radius.circular(1.1 * s)), fl);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(11.0 * s, 3.8 * s, 2.2 * s, 16.4 * s), Radius.circular(1.1 * s)), fl);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(14.8 * s, 7.6 * s, 2.2 * s, 8.8 * s), Radius.circular(1.1 * s)), fl);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(18.6 * s, 10.0 * s, 2.2 * s, 4.0 * s), Radius.circular(1.1 * s)), fl);
        break;

      case KodaIcon.sliders:
        canvas.drawLine(Offset(4.2 * s, 7.0 * s), Offset(19.8 * s, 7.0 * s), st);
        canvas.drawLine(Offset(4.2 * s, 12.0 * s), Offset(19.8 * s, 12.0 * s), st);
        canvas.drawLine(Offset(4.2 * s, 17.0 * s), Offset(19.8 * s, 17.0 * s), st);
        canvas.drawCircle(Offset(9.2 * s, 7.0 * s), 2.3 * s, fl);
        canvas.drawCircle(Offset(15.4 * s, 12.0 * s), 2.3 * s, fl);
        canvas.drawCircle(Offset(10.8 * s, 17.0 * s), 2.3 * s, fl);
        break;

      case KodaIcon.moreVertical:
        canvas.drawCircle(Offset(12 * s, 5.6 * s), 1.65 * s, fl);
        canvas.drawCircle(Offset(12 * s, 12.0 * s), 1.65 * s, fl);
        canvas.drawCircle(Offset(12 * s, 18.4 * s), 1.65 * s, fl);
        break;

      case KodaIcon.moreHorizontal:
        canvas.drawCircle(Offset(5.6 * s, 12 * s), 1.65 * s, fl);
        canvas.drawCircle(Offset(12.0 * s, 12 * s), 1.65 * s, fl);
        canvas.drawCircle(Offset(18.4 * s, 12 * s), 1.65 * s, fl);
        break;

      case KodaIcon.chevronDown:
        canvas.drawPath(Path()..moveTo(6.0 * s, 9.2 * s)..lineTo(12 * s, 15.2 * s)..lineTo(18.0 * s, 9.2 * s), st);
        break;
      case KodaIcon.chevronLeft:
        canvas.drawPath(Path()..moveTo(14.8 * s, 6.0 * s)..lineTo(8.8 * s, 12 * s)..lineTo(14.8 * s, 18.0 * s), st);
        break;
      case KodaIcon.chevronRight:
        canvas.drawPath(Path()..moveTo(9.2 * s, 6.0 * s)..lineTo(15.2 * s, 12 * s)..lineTo(9.2 * s, 18.0 * s), st);
        break;
      case KodaIcon.close:
        canvas.drawLine(Offset(6.4 * s, 6.4 * s), Offset(17.6 * s, 17.6 * s), st);
        canvas.drawLine(Offset(17.6 * s, 6.4 * s), Offset(6.4 * s, 17.6 * s), st);
        break;
      case KodaIcon.refresh:
        // Exact clockwise arc from 3:30 (0.14*pi) -> 1:30 (-0.25*pi = 1.75*pi), sweep = 1.61*pi
        // Endpoint at -pi/4 on r=7.2 around (12,12) is exactly (17.09, 6.91)
        canvas.drawArc(
          Rect.fromCircle(center: Offset(12 * s, 12 * s), radius: 7.2 * s),
          math.pi * 0.14,
          math.pi * 1.61,
          false,
          st,
        );
        canvas.drawPath(
          Path()
            ..moveTo(17.1 * s, 3.4 * s)
            ..lineTo(17.1 * s, 6.9 * s)
            ..lineTo(13.6 * s, 6.9 * s),
          st,
        );
        break;
      case KodaIcon.trash:
        canvas.drawLine(Offset(4.5 * s, 6.8 * s), Offset(19.5 * s, 6.8 * s), st);
        canvas.drawPath(Path()..moveTo(9.2 * s, 6.8 * s)..lineTo(9.2 * s, 4.6 * s)..lineTo(14.8 * s, 4.6 * s)..lineTo(14.8 * s, 6.8 * s), st);
        canvas.drawPath(Path()..moveTo(6.6 * s, 6.8 * s)..lineTo(7.4 * s, 18.6 * s)..quadraticBezierTo(7.5 * s, 20.0 * s, 8.9 * s, 20.0 * s)..lineTo(15.1 * s, 20.0 * s)..quadraticBezierTo(16.5 * s, 20.0 * s, 16.6 * s, 18.6 * s)..lineTo(17.4 * s, 6.8 * s), st);
        break;
      case KodaIcon.edit:
        canvas.drawPath(Path()..moveTo(15.6 * s, 4.6 * s)..lineTo(19.4 * s, 8.4 * s)..lineTo(8.8 * s, 19.0 * s)..lineTo(4.6 * s, 19.4 * s)..lineTo(5.0 * s, 15.2 * s)..close(), st);
        break;
      case KodaIcon.moon:
        final p = Path()..moveTo(18.6 * s, 14.4 * s)..cubicTo(17.3 * s, 17.5 * s, 14.1 * s, 19.4 * s, 10.6 * s, 19.0 * s)..cubicTo(6.9 * s, 18.5 * s, 4.2 * s, 15.2 * s, 4.6 * s, 11.4 * s)..cubicTo(4.9 * s, 8.1 * s, 7.4 * s, 5.5 * s, 10.6 * s, 4.9 * s)..cubicTo(9.0 * s, 7.9 * s, 9.6 * s, 11.7 * s, 12.2 * s, 13.7 * s)..cubicTo(14.1 * s, 15.1 * s, 16.6 * s, 15.4 * s, 18.6 * s, 14.4 * s)..close();
        canvas.drawPath(p, filled ? fl : st);
        break;
      case KodaIcon.bolt:
        final p = Path()..moveTo(13.2 * s, 3.8 * s)..lineTo(6.2 * s, 13.2 * s)..lineTo(11.6 * s, 13.2 * s)..lineTo(10.8 * s, 20.2 * s)..lineTo(17.8 * s, 10.8 * s)..lineTo(12.4 * s, 10.8 * s)..close();
        canvas.drawPath(p, filled ? fl : st);
        break;
      case KodaIcon.clock:
        canvas.drawCircle(Offset(12 * s, 12 * s), 8.2 * s, st);
        canvas.drawLine(Offset(12 * s, 7.5 * s), Offset(12 * s, 12 * s), st);
        canvas.drawLine(Offset(12 * s, 12 * s), Offset(15.4 * s, 13.8 * s), st);
        break;
      case KodaIcon.users:
        canvas.drawCircle(Offset(9.4 * s, 8.6 * s), 3.1 * s, st);
        canvas.drawPath(Path()..moveTo(3.8 * s, 19.6 * s)..cubicTo(4.4 * s, 15.8 * s, 6.8 * s, 14.5 * s, 9.4 * s, 14.5 * s)..cubicTo(12.0 * s, 14.5 * s, 14.4 * s, 15.8 * s, 15.0 * s, 19.6 * s), st);
        canvas.drawCircle(Offset(16.0 * s, 9.4 * s), 2.5 * s, st);
        canvas.drawPath(Path()..moveTo(15.8 * s, 14.8 * s)..cubicTo(18.0 * s, 15.0 * s, 19.8 * s, 16.4 * s, 20.2 * s, 19.6 * s), st);
        break;
      case KodaIcon.userPlus:
        canvas.drawCircle(Offset(9.6 * s, 8.4 * s), 3.4 * s, st);
        canvas.drawPath(Path()..moveTo(3.8 * s, 19.8 * s)..cubicTo(4.4 * s, 15.8 * s, 6.8 * s, 14.5 * s, 9.6 * s, 14.5 * s)..cubicTo(12.4 * s, 14.5 * s, 14.8 * s, 15.8 * s, 15.4 * s, 19.8 * s), st);
        canvas.drawLine(Offset(18.2 * s, 8.4 * s), Offset(18.2 * s, 14.0 * s), st);
        canvas.drawLine(Offset(15.4 * s, 11.2 * s), Offset(21.0 * s, 11.2 * s), st);
        break;
      case KodaIcon.shield:
        final p = Path()..moveTo(12 * s, 3.8 * s)..lineTo(19.0 * s, 6.5 * s)..lineTo(19.0 * s, 12.0 * s)..cubicTo(19.0 * s, 16.4 * s, 15.8 * s, 19.2 * s, 12 * s, 20.4 * s)..cubicTo(8.2 * s, 19.2 * s, 5.0 * s, 16.4 * s, 5.0 * s, 12.0 * s)..lineTo(5.0 * s, 6.5 * s)..close();
        canvas.drawPath(p, duo);
        canvas.drawPath(p, st);
        break;
      case KodaIcon.settings:
        canvas.drawCircle(Offset(12 * s, 12 * s), 3.2 * s, st);
        canvas.drawCircle(Offset(12 * s, 12 * s), 6.8 * s, duo);
        canvas.drawCircle(Offset(12 * s, 12 * s), 6.8 * s, st);
        for (int i = 0; i < 6; i++) {
          final a = i * math.pi / 3;
          canvas.drawLine(Offset((12 + 6.8 * math.cos(a)) * s, (12 + 6.8 * math.sin(a)) * s), Offset((12 + 9.4 * math.cos(a)) * s, (12 + 9.4 * math.sin(a)) * s), st);
        }
        break;
      case KodaIcon.globe:
        canvas.drawCircle(Offset(12 * s, 12 * s), 8.2 * s, st);
        canvas.drawOval(Rect.fromCenter(center: Offset(12 * s, 12 * s), width: 7.4 * s, height: 16.4 * s), st);
        canvas.drawLine(Offset(4.2 * s, 12 * s), Offset(19.8 * s, 12 * s), st);
        break;
      case KodaIcon.headphones:
        canvas.drawArc(Rect.fromCircle(center: Offset(12 * s, 13.0 * s), radius: 7.6 * s), math.pi, math.pi, false, st);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(4.4 * s, 13.0 * s, 3.2 * s, 6.2 * s), Radius.circular(1.4 * s)), st);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(16.4 * s, 13.0 * s, 3.2 * s, 6.2 * s), Radius.circular(1.4 * s)), st);
        break;
      case KodaIcon.musicNote:
        canvas.drawCircle(Offset(8.2 * s, 17.5 * s), 2.5 * s, fl);
        canvas.drawCircle(Offset(16.8 * s, 15.8 * s), 2.5 * s, fl);
        canvas.drawLine(Offset(10.4 * s, 17.2 * s), Offset(10.4 * s, 6.4 * s), st);
        canvas.drawLine(Offset(19.0 * s, 15.5 * s), Offset(19.0 * s, 4.8 * s), st);
        canvas.drawLine(Offset(10.4 * s, 6.4 * s), Offset(19.0 * s, 4.8 * s), st);
        break;
      case KodaIcon.sort:
        canvas.drawLine(Offset(7.5 * s, 5.2 * s), Offset(7.5 * s, 18.8 * s), st);
        canvas.drawPath(Path()..moveTo(4.6 * s, 8.2 * s)..lineTo(7.5 * s, 5.2 * s)..lineTo(10.4 * s, 8.2 * s), st);
        canvas.drawLine(Offset(16.5 * s, 5.2 * s), Offset(16.5 * s, 18.8 * s), st);
        canvas.drawPath(Path()..moveTo(13.6 * s, 15.8 * s)..lineTo(16.5 * s, 18.8 * s)..lineTo(19.4 * s, 15.8 * s), st);
        break;
      case KodaIcon.filter:
        canvas.drawLine(Offset(4.5 * s, 6.8 * s), Offset(19.5 * s, 6.8 * s), st);
        canvas.drawLine(Offset(7.2 * s, 12.0 * s), Offset(16.8 * s, 12.0 * s), st);
        canvas.drawLine(Offset(10.0 * s, 17.2 * s), Offset(14.0 * s, 17.2 * s), st);
        break;
      case KodaIcon.externalLink:
        canvas.drawLine(Offset(7.2 * s, 16.8 * s), Offset(17.2 * s, 6.8 * s), st);
        canvas.drawPath(Path()..moveTo(10.2 * s, 6.8 * s)..lineTo(17.2 * s, 6.8 * s)..lineTo(17.2 * s, 13.8 * s), st);
        break;
      case KodaIcon.lock:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(5.2 * s, 10.6 * s, 13.6 * s, 9.2 * s), Radius.circular(2.6 * s)), st);
        canvas.drawArc(Rect.fromCenter(center: Offset(12 * s, 10.6 * s), width: 7.4 * s, height: 9.6 * s), math.pi, math.pi, false, st);
        break;
      case KodaIcon.mic:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(9.0 * s, 4.0 * s, 6.0 * s, 10.2 * s), Radius.circular(3.0 * s)), duo);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(9.0 * s, 4.0 * s, 6.0 * s, 10.2 * s), Radius.circular(3.0 * s)), st);
        canvas.drawArc(Rect.fromCircle(center: Offset(12 * s, 11.6 * s), radius: 5.8 * s), 0, math.pi, false, st);
        canvas.drawLine(Offset(12 * s, 17.4 * s), Offset(12 * s, 20.4 * s), st);
        break;
      case KodaIcon.focus:
        const m = 4.6;
        const l = 4.2;
        canvas.drawPath(Path()..moveTo(m * s, (m + l) * s)..lineTo(m * s, m * s)..lineTo((m + l) * s, m * s), st);
        canvas.drawPath(Path()..moveTo((24 - m - l) * s, m * s)..lineTo((24 - m) * s, m * s)..lineTo((24 - m) * s, (m + l) * s), st);
        canvas.drawPath(Path()..moveTo(m * s, (24 - m - l) * s)..lineTo(m * s, (24 - m) * s)..lineTo((m + l) * s, (24 - m) * s), st);
        canvas.drawPath(Path()..moveTo((24 - m - l) * s, (24 - m) * s)..lineTo((24 - m) * s, (24 - m) * s)..lineTo((24 - m) * s, (24 - m - l) * s), st);
        break;
      case KodaIcon.bookmark:
        final p = Path()..moveTo(6.2 * s, 4.6 * s)..lineTo(17.8 * s, 4.6 * s)..lineTo(17.8 * s, 19.6 * s)..lineTo(12 * s, 15.6 * s)..lineTo(6.2 * s, 19.6 * s)..close();
        canvas.drawPath(p, filled ? fl : st);
        break;
      case KodaIcon.rooms:
        canvas.drawCircle(Offset(12 * s, 12 * s), 2.5 * s, fl);
        canvas.drawArc(Rect.fromCircle(center: Offset(12 * s, 12 * s), radius: 5.6 * s), -math.pi * 0.72, math.pi * 0.44, false, st);
        canvas.drawArc(Rect.fromCircle(center: Offset(12 * s, 12 * s), radius: 5.6 * s), math.pi * 0.28, math.pi * 0.44, false, st);
        canvas.drawArc(Rect.fromCircle(center: Offset(12 * s, 12 * s), radius: 9.0 * s), -math.pi * 0.78, math.pi * 0.56, false, st);
        canvas.drawArc(Rect.fromCircle(center: Offset(12 * s, 12 * s), radius: 9.0 * s), math.pi * 0.22, math.pi * 0.56, false, st);
        break;
      case KodaIcon.chat:
        final b = Path()..moveTo(5.0 * s, 5.2 * s)..lineTo(19.0 * s, 5.2 * s)..quadraticBezierTo(20.4 * s, 5.2 * s, 20.4 * s, 6.8 * s)..lineTo(20.4 * s, 15.4 * s)..quadraticBezierTo(20.4 * s, 17.0 * s, 19.0 * s, 17.0 * s)..lineTo(9.4 * s, 17.0 * s)..lineTo(5.2 * s, 20.2 * s)..lineTo(5.2 * s, 17.0 * s)..quadraticBezierTo(3.6 * s, 17.0 * s, 3.6 * s, 15.4 * s)..lineTo(3.6 * s, 6.8 * s)..quadraticBezierTo(3.6 * s, 5.2 * s, 5.0 * s, 5.2 * s)..close();
        canvas.drawPath(b, duo);
        canvas.drawPath(b, st);
        break;
      case KodaIcon.trophy:
        canvas.drawPath(Path()..moveTo(7.4 * s, 4.8 * s)..lineTo(16.6 * s, 4.8 * s)..lineTo(16.0 * s, 11.4 * s)..cubicTo(15.8 * s, 14.2 * s, 14.1 * s, 15.8 * s, 12.0 * s, 15.8 * s)..cubicTo(9.9 * s, 15.8 * s, 8.2 * s, 14.2 * s, 8.0 * s, 11.4 * s)..close(), st);
        canvas.drawLine(Offset(12 * s, 15.8 * s), Offset(12 * s, 19.2 * s), st);
        canvas.drawLine(Offset(8.2 * s, 19.2 * s), Offset(15.8 * s, 19.2 * s), st);
        canvas.drawPath(Path()..moveTo(7.4 * s, 6.8 * s)..lineTo(4.6 * s, 6.8 * s)..quadraticBezierTo(4.4 * s, 11.0 * s, 7.8 * s, 11.2 * s), st);
        canvas.drawPath(Path()..moveTo(16.6 * s, 6.8 * s)..lineTo(19.4 * s, 6.8 * s)..quadraticBezierTo(19.6 * s, 11.0 * s, 16.2 * s, 11.2 * s), st);
        break;
      case KodaIcon.sparkles:
        final star = Path()..moveTo(12 * s, 3.8 * s)..quadraticBezierTo(12.8 * s, 11.2 * s, 20.2 * s, 12.0 * s)..quadraticBezierTo(12.8 * s, 12.8 * s, 12.0 * s, 20.2 * s)..quadraticBezierTo(11.2 * s, 12.8 * s, 3.8 * s, 12.0 * s)..quadraticBezierTo(11.2 * s, 11.2 * s, 12.0 * s, 3.8 * s)..close();
        canvas.drawPath(star, filled ? fl : duo);
        canvas.drawPath(star, st);
        break;
      case KodaIcon.vinyl:
        canvas.drawCircle(Offset(12 * s, 12 * s), 8.4 * s, duo);
        canvas.drawCircle(Offset(12 * s, 12 * s), 8.4 * s, st);
        canvas.drawCircle(Offset(12 * s, 12 * s), 2.8 * s, st);
        canvas.drawArc(Rect.fromCircle(center: Offset(12 * s, 12 * s), radius: 5.6 * s), -0.9, 1.3, false, st);
        break;
      case KodaIcon.proxy:
        canvas.drawCircle(Offset(6.2 * s, 12 * s), 2.3 * s, st);
        canvas.drawCircle(Offset(17.8 * s, 6.6 * s), 2.3 * s, st);
        canvas.drawCircle(Offset(17.8 * s, 17.4 * s), 2.3 * s, st);
        canvas.drawLine(Offset(8.3 * s, 11.0 * s), Offset(15.6 * s, 7.6 * s), st);
        canvas.drawLine(Offset(8.3 * s, 13.0 * s), Offset(15.6 * s, 16.4 * s), st);
        break;
      case KodaIcon.qrCode:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(4.4 * s, 4.4 * s, 5.6 * s, 5.6 * s), Radius.circular(1.2 * s)), st);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(14.0 * s, 4.4 * s, 5.6 * s, 5.6 * s), Radius.circular(1.2 * s)), st);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(4.4 * s, 14.0 * s, 5.6 * s, 5.6 * s), Radius.circular(1.2 * s)), st);
        canvas.drawRect(Rect.fromLTWH(14.2 * s, 14.2 * s, 2.2 * s, 2.2 * s), fl);
        canvas.drawRect(Rect.fromLTWH(17.4 * s, 17.4 * s, 2.2 * s, 2.2 * s), fl);
        canvas.drawRect(Rect.fromLTWH(17.4 * s, 14.2 * s, 2.2 * s, 2.2 * s), fl);
        break;
      case KodaIcon.palette:
        canvas.drawCircle(Offset(12 * s, 12 * s), 8.2 * s, st);
        canvas.drawCircle(Offset(9.0 * s, 9.4 * s), 1.3 * s, fl);
        canvas.drawCircle(Offset(14.8 * s, 9.0 * s), 1.3 * s, fl);
        canvas.drawCircle(Offset(15.6 * s, 13.8 * s), 1.3 * s, fl);
        canvas.drawCircle(Offset(9.2 * s, 14.4 * s), 1.3 * s, fl);
        break;
      case KodaIcon.chartBar:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(4.8 * s, 12.2 * s, 3.2 * s, 7.2 * s), Radius.circular(1.6 * s)), fl);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(10.4 * s, 5.6 * s, 3.2 * s, 13.8 * s), Radius.circular(1.6 * s)), fl);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(16.0 * s, 9.2 * s, 3.2 * s, 10.2 * s), Radius.circular(1.6 * s)), fl);
        break;
      case KodaIcon.store:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(4.8 * s, 8.2 * s, 14.4 * s, 11.4 * s), Radius.circular(2.4 * s)), st);
        canvas.drawArc(Rect.fromCenter(center: Offset(12 * s, 8.2 * s), width: 6.4 * s, height: 7.2 * s), math.pi, math.pi, false, st);
        break;
      case KodaIcon.devices:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(3.8 * s, 5.2 * s, 13.0 * s, 9.6 * s), Radius.circular(1.8 * s)), st);
        canvas.drawLine(Offset(7.5 * s, 18.2 * s), Offset(13.0 * s, 18.2 * s), st);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(14.8 * s, 10.2 * s, 5.4 * s, 9.2 * s), Radius.circular(1.3 * s)), st);
        break;
      case KodaIcon.eyeOff:
        canvas.drawPath(Path()..moveTo(3.8 * s, 12 * s)..cubicTo(6.4 * s, 7.6 * s, 9.2 * s, 6.6 * s, 12 * s, 6.6 * s)..cubicTo(14.8 * s, 6.6 * s, 17.6 * s, 7.6 * s, 20.2 * s, 12 * s), st);
        canvas.drawLine(Offset(4.5 * s, 4.5 * s), Offset(19.5 * s, 19.5 * s), st);
        break;
      case KodaIcon.gesture:
        canvas.drawPath(
          Path()
            ..moveTo(5.2 * s, 4.2 * s)
            ..lineTo(18.6 * s, 10.6 * s)
            ..lineTo(12.2 * s, 12.6 * s)
            ..lineTo(9.8 * s, 19.0 * s)
            ..close(),
          duo,
        );
        canvas.drawPath(
          Path()
            ..moveTo(5.2 * s, 4.2 * s)
            ..lineTo(18.6 * s, 10.6 * s)
            ..lineTo(12.2 * s, 12.6 * s)
            ..lineTo(9.8 * s, 19.0 * s)
            ..close(),
          st,
        );
        break;
      case KodaIcon.customize:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(3.8 * s, 4.4 * s, 16.4 * s, 15.2 * s), Radius.circular(3.2 * s)), duo);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(3.8 * s, 4.4 * s, 16.4 * s, 15.2 * s), Radius.circular(3.2 * s)), st);
        canvas.drawCircle(Offset(8.8 * s, 9.4 * s), 1.6 * s, fl);
        canvas.drawPath(Path()..moveTo(4.6 * s, 16.8 * s)..lineTo(10.0 * s, 12.0 * s)..lineTo(14.0 * s, 15.2 * s)..lineTo(16.8 * s, 12.6 * s)..lineTo(19.6 * s, 15.6 * s), st);
        break;
      case KodaIcon.typeFont:
        canvas.drawLine(Offset(5.0 * s, 6.0 * s), Offset(19.0 * s, 6.0 * s), st);
        canvas.drawLine(Offset(12.0 * s, 6.0 * s), Offset(12.0 * s, 19.0 * s), st);
        canvas.drawLine(Offset(8.8 * s, 19.0 * s), Offset(15.2 * s, 19.0 * s), st);
        break;
      case KodaIcon.layers:
        final topDiamond = Path()
          ..moveTo(12.0 * s, 4.2 * s)
          ..lineTo(20.0 * s, 8.6 * s)
          ..lineTo(12.0 * s, 13.0 * s)
          ..lineTo(4.0 * s, 8.6 * s)
          ..close();
        canvas.drawPath(topDiamond, duo);
        canvas.drawPath(topDiamond, st);
        canvas.drawPath(Path()..moveTo(4.0 * s, 12.6 * s)..lineTo(12.0 * s, 17.0 * s)..lineTo(20.0 * s, 12.6 * s), st);
        canvas.drawPath(Path()..moveTo(4.0 * s, 16.4 * s)..lineTo(12.0 * s, 20.6 * s)..lineTo(20.0 * s, 16.4 * s), st);
        break;
      case KodaIcon.bell:
        final b = Path()
          ..moveTo(18.0 * s, 15.6 * s)
          ..lineTo(18.0 * s, 10.2 * s)
          ..cubicTo(18.0 * s, 6.8 * s, 15.4 * s, 4.4 * s, 12.0 * s, 4.4 * s)
          ..cubicTo(8.6 * s, 4.4 * s, 6.0 * s, 6.8 * s, 6.0 * s, 10.2 * s)
          ..lineTo(6.0 * s, 15.6 * s)
          ..lineTo(4.4 * s, 17.4 * s)
          ..lineTo(19.6 * s, 17.4 * s)
          ..close();
        canvas.drawPath(b, duo);
        canvas.drawPath(b, st);
        canvas.drawArc(Rect.fromCenter(center: Offset(12.0 * s, 18.2 * s), width: 4.4 * s, height: 3.6 * s), 0, math.pi, false, st);
        break;
      case KodaIcon.info:
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 8.2 * s, st);
        canvas.drawLine(Offset(12.0 * s, 11.2 * s), Offset(12.0 * s, 16.2 * s), st);
        canvas.drawCircle(Offset(12.0 * s, 8.2 * s), 1.0 * s, fl);
        break;
      case KodaIcon.alignLeft:
        canvas.drawLine(Offset(4.2 * s, 7.0 * s), Offset(19.8 * s, 7.0 * s), st);
        canvas.drawLine(Offset(4.2 * s, 12.0 * s), Offset(14.6 * s, 12.0 * s), st);
        canvas.drawLine(Offset(4.2 * s, 17.0 * s), Offset(17.4 * s, 17.0 * s), st);
        break;
      case KodaIcon.alignCenter:
        canvas.drawLine(Offset(4.2 * s, 7.0 * s), Offset(19.8 * s, 7.0 * s), st);
        canvas.drawLine(Offset(6.8 * s, 12.0 * s), Offset(17.2 * s, 12.0 * s), st);
        canvas.drawLine(Offset(5.4 * s, 17.0 * s), Offset(18.6 * s, 17.0 * s), st);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _KodaIconPainter old) =>
      old.icon != icon || old.color != color || old.strokeWidth != strokeWidth || old.filled != filled;
}

class KodaExplicitBadge extends StatelessWidget {
  final bool uncensored;
  const KodaExplicitBadge({super.key, this.uncensored = false});

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4.5, vertical: 1.2),
      decoration: BoxDecoration(
        color: uncensored ? p.lime.withValues(alpha: 0.16) : p.surface3,
        borderRadius: BorderRadius.circular(4),
        border: uncensored ? Border.all(color: p.lime.withValues(alpha: 0.45), width: 0.8) : null,
      ),
      child: Text('E', style: KodaType.monoStyle(uncensored ? p.lime : p.text2, size: 9, weight: FontWeight.w700)),
    );
  }
}
