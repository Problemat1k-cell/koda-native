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

/// KODA v6.1 Signature Editorial Duotone Vector Icon Pack:
/// - Custom sculpted Hi-Fi geometry on a unified 24x24 optical grid
/// - Subtle duotone inner depth fills + crisp rounded strokes for an unmistakable KODA identity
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
    this.strokeWidth = 1.85,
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
    final stThin = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = (strokeWidth * 0.86) * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final fl = Paint()
      ..color = color
      ..style = PaintingStyle.fill;
    final volFill = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(color, Colors.white, 0.28)!,
          color,
          Color.lerp(color, Colors.black, 0.22)!,
        ],
        stops: const [0.0, 0.55, 1.0],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;
    final volRim = Paint()
      ..color = Colors.white.withValues(alpha: 0.34)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85 * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final duo = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [color.withValues(alpha: 0.28), color.withValues(alpha: 0.09)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;
    final duoHi = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [color.withValues(alpha: 0.42), color.withValues(alpha: 0.16)],
      ).createShader(Rect.fromLTWH(0, 0, size.width, size.height))
      ..style = PaintingStyle.fill;

    switch (icon) {
      case KodaIcon.home:
        final house = Path()
          ..moveTo(3.2 * s, 10.9 * s)
          ..quadraticBezierTo(3.2 * s, 9.2 * s, 4.6 * s, 8.1 * s)
          ..lineTo(10.3 * s, 3.5 * s)
          ..quadraticBezierTo(12.0 * s, 2.2 * s, 13.7 * s, 3.5 * s)
          ..lineTo(19.4 * s, 8.1 * s)
          ..quadraticBezierTo(20.8 * s, 9.2 * s, 20.8 * s, 10.9 * s)
          ..lineTo(20.8 * s, 17.6 * s)
          ..quadraticBezierTo(20.8 * s, 20.6 * s, 17.8 * s, 20.6 * s)
          ..lineTo(6.2 * s, 20.6 * s)
          ..quadraticBezierTo(3.2 * s, 20.6 * s, 3.2 * s, 17.6 * s)
          ..close();
        if (filled) {
          canvas.drawPath(house, volFill);
          canvas.drawPath(house, volRim);
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(9.1 * s, 14.3 * s, 5.8 * s, 2.5 * s), Radius.circular(1.25 * s)),
            Paint()..color = Colors.black.withValues(alpha: 0.78),
          );
        } else {
          canvas.drawPath(house, duo);
          canvas.drawPath(house, st..strokeWidth = 2.0 * s);
          canvas.drawLine(Offset(9.6 * s, 16.0 * s), Offset(14.4 * s, 16.0 * s), st);
        }
        break;

      case KodaIcon.library:
        final tab = Path()
          ..moveTo(4.0 * s, 8.4 * s)
          ..lineTo(4.0 * s, 6.2 * s)
          ..quadraticBezierTo(4.0 * s, 4.2 * s, 6.0 * s, 4.2 * s)
          ..lineTo(9.8 * s, 4.2 * s)
          ..quadraticBezierTo(11.0 * s, 4.2 * s, 11.8 * s, 5.2 * s)
          ..lineTo(13.0 * s, 6.6 * s)
          ..lineTo(18.0 * s, 6.6 * s)
          ..quadraticBezierTo(20.2 * s, 6.6 * s, 20.2 * s, 8.8 * s)
          ..lineTo(20.2 * s, 17.6 * s)
          ..quadraticBezierTo(20.2 * s, 20.0 * s, 17.8 * s, 20.0 * s)
          ..lineTo(6.2 * s, 20.0 * s)
          ..quadraticBezierTo(3.8 * s, 20.0 * s, 3.8 * s, 17.6 * s)
          ..close();
        if (filled) {
          canvas.drawPath(tab, volFill);
          canvas.drawPath(tab, volRim);
          canvas.drawRRect(
            RRect.fromRectAndRadius(Rect.fromLTWH(7.4 * s, 12.2 * s, 9.2 * s, 2.2 * s), Radius.circular(1.1 * s)),
            Paint()..color = Colors.black.withValues(alpha: 0.72),
          );
        } else {
          canvas.drawPath(tab, duo);
          canvas.drawPath(tab, st..strokeWidth = 1.95 * s);
          canvas.drawLine(Offset(7.6 * s, 13.0 * s), Offset(16.4 * s, 13.0 * s), stThin);
        }
        break;

      case KodaIcon.search:
        final lens = Offset(10.5 * s, 10.5 * s);
        if (filled) {
          canvas.drawCircle(lens, 7.0 * s, volFill);
          canvas.drawCircle(lens, 4.0 * s, Paint()..color = Colors.black.withValues(alpha: 0.76));
          canvas.drawCircle(lens, 7.0 * s, volRim);
          canvas.drawLine(
            Offset(15.6 * s, 15.6 * s),
            Offset(20.5 * s, 20.5 * s),
            Paint()
              ..color = color
              ..style = PaintingStyle.stroke
              ..strokeWidth = 3.0 * s
              ..strokeCap = StrokeCap.round,
          );
        } else {
          canvas.drawCircle(lens, 6.7 * s, duo);
          canvas.drawCircle(lens, 6.7 * s, st..strokeWidth = 2.0 * s);
          canvas.drawLine(Offset(15.6 * s, 15.6 * s), Offset(20.4 * s, 20.4 * s), st..strokeWidth = 2.25 * s);
        }
        break;

      case KodaIcon.profile:
        final body = Path()
          ..moveTo(4.2 * s, 20.2 * s)
          ..cubicTo(4.2 * s, 15.3 * s, 7.6 * s, 13.6 * s, 12.0 * s, 13.6 * s)
          ..cubicTo(16.4 * s, 13.6 * s, 19.8 * s, 15.3 * s, 19.8 * s, 20.2 * s)
          ..close();
        if (filled) {
          canvas.drawCircle(Offset(12.0 * s, 7.8 * s), 4.3 * s, volFill);
          canvas.drawCircle(Offset(12.0 * s, 7.8 * s), 4.3 * s, volRim);
          canvas.drawPath(body, volFill);
          canvas.drawPath(body, volRim);
        } else {
          canvas.drawCircle(Offset(12.0 * s, 8.0 * s), 3.9 * s, duo);
          canvas.drawCircle(Offset(12.0 * s, 8.0 * s), 3.9 * s, st..strokeWidth = 1.95 * s);
          final bodyStroke = Path()
            ..moveTo(4.6 * s, 20.0 * s)
            ..cubicTo(5.0 * s, 15.8 * s, 8.1 * s, 14.2 * s, 12.0 * s, 14.2 * s)
            ..cubicTo(15.9 * s, 14.2 * s, 19.0 * s, 15.8 * s, 19.4 * s, 20.0 * s);
          canvas.drawPath(bodyStroke, st..strokeWidth = 1.95 * s);
        }
        break;

      case KodaIcon.play:
        final p = _roundedTriangleRight(s, 6.4, 4.3, 19.8, 12.0, 6.4, 19.7, 1.9);
        canvas.drawPath(p, fl);
        break;

      case KodaIcon.pause:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(5.8 * s, 4.4 * s, 4.6 * s, 15.2 * s), Radius.circular(2.1 * s)), fl);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(13.6 * s, 4.4 * s, 4.6 * s, 15.2 * s), Radius.circular(2.1 * s)), fl);
        break;

      case KodaIcon.next:
        canvas.drawPath(_roundedTriangleRight(s, 4.4, 5.4, 15.4, 12.0, 4.4, 18.6, 1.6), fl);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(17.1 * s, 5.4 * s, 2.7 * s, 13.2 * s), Radius.circular(1.35 * s)), fl);
        break;

      case KodaIcon.prev:
        canvas.drawPath(_roundedTriangleLeft(s, 19.6, 5.4, 8.6, 12.0, 19.6, 18.6, 1.6), fl);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(4.2 * s, 5.4 * s, 2.7 * s, 13.2 * s), Radius.circular(1.35 * s)), fl);
        break;

      case KodaIcon.shuffle:
        final p1 = Path()
          ..moveTo(3.4 * s, 7.2 * s)
          ..lineTo(7.4 * s, 7.2 * s)
          ..cubicTo(11.4 * s, 7.2 * s, 12.8 * s, 16.8 * s, 16.8 * s, 16.8 * s)
          ..lineTo(20.2 * s, 16.8 * s);
        final p2 = Path()
          ..moveTo(3.4 * s, 16.8 * s)
          ..lineTo(7.4 * s, 16.8 * s)
          ..cubicTo(11.4 * s, 16.8 * s, 12.8 * s, 7.2 * s, 16.8 * s, 7.2 * s)
          ..lineTo(20.2 * s, 7.2 * s);
        canvas.drawPath(p1, st);
        canvas.drawPath(p2, st);
        canvas.drawPath(Path()..moveTo(17.8 * s, 4.7 * s)..lineTo(20.5 * s, 7.2 * s)..lineTo(17.8 * s, 9.7 * s), st);
        canvas.drawPath(Path()..moveTo(17.8 * s, 14.3 * s)..lineTo(20.5 * s, 16.8 * s)..lineTo(17.8 * s, 19.3 * s), st);
        break;

      case KodaIcon.repeat:
      case KodaIcon.repeatOne:
        final top = Path()
          ..moveTo(17.5 * s, 4.2 * s)..lineTo(20.2 * s, 6.8 * s)..lineTo(17.5 * s, 9.4 * s)
          ..moveTo(3.8 * s, 11.4 * s)
          ..lineTo(3.8 * s, 9.2 * s)
          ..quadraticBezierTo(3.8 * s, 6.8 * s, 6.4 * s, 6.8 * s)
          ..lineTo(19.8 * s, 6.8 * s);
        final bot = Path()
          ..moveTo(6.5 * s, 19.8 * s)..lineTo(3.8 * s, 17.2 * s)..lineTo(6.5 * s, 14.6 * s)
          ..moveTo(20.2 * s, 12.6 * s)
          ..lineTo(20.2 * s, 14.8 * s)
          ..quadraticBezierTo(20.2 * s, 17.2 * s, 17.6 * s, 17.2 * s)
          ..lineTo(4.2 * s, 17.2 * s);
        canvas.drawPath(top, st);
        canvas.drawPath(bot, st);
        if (icon == KodaIcon.repeatOne) {
          canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 3.1 * s, duoHi);
          canvas.drawLine(Offset(12.0 * s, 10.3 * s), Offset(12.0 * s, 13.7 * s), stThin);
        }
        break;

      case KodaIcon.heart:
      case KodaIcon.heartFilled:
        final h = Path()
          ..moveTo(12.0 * s, 20.1 * s)
          ..cubicTo(11.5 * s, 19.7 * s, 3.2 * s, 14.6 * s, 3.2 * s, 8.8 * s)
          ..cubicTo(3.2 * s, 5.5 * s, 5.7 * s, 3.6 * s, 8.4 * s, 3.6 * s)
          ..cubicTo(10.1 * s, 3.6 * s, 11.4 * s, 4.5 * s, 12.0 * s, 5.8 * s)
          ..cubicTo(12.6 * s, 4.5 * s, 13.9 * s, 3.6 * s, 15.6 * s, 3.6 * s)
          ..cubicTo(18.3 * s, 3.6 * s, 20.8 * s, 5.5 * s, 20.8 * s, 8.8 * s)
          ..cubicTo(20.8 * s, 14.6 * s, 12.5 * s, 19.7 * s, 12.0 * s, 20.1 * s)
          ..close();
        if (icon == KodaIcon.heartFilled || filled) {
          canvas.drawPath(h, fl);
        } else {
          canvas.drawPath(h, duo);
          canvas.drawPath(h, st);
        }
        break;

      case KodaIcon.dislike:
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 8.6 * s, duo);
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 8.6 * s, st);
        canvas.drawLine(Offset(6.4 * s, 6.4 * s), Offset(17.6 * s, 17.6 * s), st);
        break;

      case KodaIcon.plus:
        canvas.drawLine(Offset(12.0 * s, 5.2 * s), Offset(12.0 * s, 18.8 * s), st);
        canvas.drawLine(Offset(5.2 * s, 12.0 * s), Offset(18.8 * s, 12.0 * s), st);
        break;

      case KodaIcon.check:
        canvas.drawPath(
          Path()..moveTo(4.8 * s, 12.6 * s)..lineTo(9.8 * s, 17.4 * s)..lineTo(19.2 * s, 6.8 * s),
          st..strokeWidth = (strokeWidth * 1.1) * s,
        );
        break;

      case KodaIcon.download:
        // Sculpted capsule tray + sleek descending arrow (clean, modern — no stiff bracket!)
        final tray = RRect.fromRectAndRadius(Rect.fromLTWH(3.8 * s, 15.6 * s, 16.4 * s, 4.6 * s), Radius.circular(2.3 * s));
        canvas.drawRRect(tray, duo);
        canvas.drawPath(
          Path()
            ..moveTo(4.2 * s, 16.2 * s)
            ..lineTo(4.2 * s, 17.6 * s)
            ..quadraticBezierTo(4.2 * s, 19.8 * s, 6.6 * s, 19.8 * s)
            ..lineTo(17.4 * s, 19.8 * s)
            ..quadraticBezierTo(19.8 * s, 19.8 * s, 19.8 * s, 17.6 * s)
            ..lineTo(19.8 * s, 16.2 * s),
          st,
        );
        canvas.drawLine(Offset(12.0 * s, 4.2 * s), Offset(12.0 * s, 14.4 * s), st);
        canvas.drawPath(
          Path()..moveTo(8.1 * s, 10.8 * s)..lineTo(12.0 * s, 14.8 * s)..lineTo(15.9 * s, 10.8 * s),
          st,
        );
        break;

      case KodaIcon.downloaded:
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 8.8 * s, duoHi);
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 8.8 * s, st);
        canvas.drawPath(Path()..moveTo(8.4 * s, 12.2 * s)..lineTo(10.9 * s, 14.7 * s)..lineTo(15.8 * s, 9.5 * s), st);
        break;

      case KodaIcon.share:
        final box = Path()
          ..moveTo(4.6 * s, 13.4 * s)
          ..lineTo(4.6 * s, 17.4 * s)
          ..quadraticBezierTo(4.6 * s, 19.8 * s, 7.0 * s, 19.8 * s)
          ..lineTo(17.0 * s, 19.8 * s)
          ..quadraticBezierTo(19.4 * s, 19.8 * s, 19.4 * s, 17.4 * s)
          ..lineTo(19.4 * s, 13.4 * s);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(4.6 * s, 14.0 * s, 14.8 * s, 5.8 * s), Radius.circular(2.4 * s)), duo);
        canvas.drawPath(box, st);
        canvas.drawLine(Offset(12.0 * s, 14.2 * s), Offset(12.0 * s, 4.4 * s), st);
        canvas.drawPath(Path()..moveTo(8.2 * s, 8.0 * s)..lineTo(12.0 * s, 4.2 * s)..lineTo(15.8 * s, 8.0 * s), st);
        break;

      case KodaIcon.lyrics:
        // Sculpted lyric speech card with kinetic sound lines
        final card = RRect.fromRectAndRadius(Rect.fromLTWH(3.4 * s, 4.2 * s, 17.2 * s, 13.6 * s), Radius.circular(4.2 * s));
        canvas.drawRRect(card, duo);
        canvas.drawRRect(card, st);
        canvas.drawLine(Offset(7.4 * s, 9.0 * s), Offset(16.6 * s, 9.0 * s), st);
        canvas.drawLine(Offset(7.4 * s, 12.8 * s), Offset(13.4 * s, 12.8 * s), st);
        canvas.drawPath(Path()..moveTo(8.6 * s, 17.8 * s)..lineTo(6.6 * s, 20.6 * s)..lineTo(11.6 * s, 17.8 * s), stThin);
        break;

      case KodaIcon.queue:
        canvas.drawLine(Offset(3.6 * s, 6.2 * s), Offset(19.6 * s, 6.2 * s), st);
        canvas.drawLine(Offset(3.6 * s, 11.4 * s), Offset(13.2 * s, 11.4 * s), st);
        canvas.drawLine(Offset(3.6 * s, 16.6 * s), Offset(11.4 * s, 16.6 * s), st);
        canvas.drawPath(_roundedTriangleRight(s, 15.6, 11.6, 20.8, 14.6, 15.6, 17.6, 0.9), fl);
        break;

      case KodaIcon.audioFx:
        // Signature KODA vertical waveform spectrum
        canvas.drawLine(Offset(4.0 * s, 10.2 * s), Offset(4.0 * s, 13.8 * s), st..strokeWidth = 2.1 * s);
        canvas.drawLine(Offset(8.0 * s, 6.4 * s), Offset(8.0 * s, 17.6 * s), st..strokeWidth = 2.1 * s);
        canvas.drawLine(Offset(12.0 * s, 3.8 * s), Offset(12.0 * s, 20.2 * s), st..strokeWidth = 2.1 * s);
        canvas.drawLine(Offset(16.0 * s, 7.6 * s), Offset(16.0 * s, 16.4 * s), st..strokeWidth = 2.1 * s);
        canvas.drawLine(Offset(20.0 * s, 10.6 * s), Offset(20.0 * s, 13.4 * s), st..strokeWidth = 2.1 * s);
        break;

      case KodaIcon.sliders:
        // Studio faders with duotone knob cores
        canvas.drawLine(Offset(4.0 * s, 7.0 * s), Offset(20.0 * s, 7.0 * s), stThin);
        canvas.drawLine(Offset(4.0 * s, 12.0 * s), Offset(20.0 * s, 12.0 * s), stThin);
        canvas.drawLine(Offset(4.0 * s, 17.0 * s), Offset(20.0 * s, 17.0 * s), stThin);
        for (final pt in [Offset(9.0 * s, 7.0 * s), Offset(15.5 * s, 12.0 * s), Offset(10.5 * s, 17.0 * s)]) {
          canvas.drawCircle(pt, 2.3 * s, Paint()..color = const Color(0xFF0E1015));
          canvas.drawCircle(pt, 2.3 * s, duoHi);
          canvas.drawCircle(pt, 2.3 * s, st);
        }
        break;

      case KodaIcon.moreVertical:
        for (final y in [5.6, 12.0, 18.4]) {
          canvas.drawCircle(Offset(12.0 * s, y * s), 1.65 * s, fl);
        }
        break;

      case KodaIcon.moreHorizontal:
        for (final x in [5.6, 12.0, 18.4]) {
          canvas.drawCircle(Offset(x * s, 12.0 * s), 1.65 * s, fl);
        }
        break;

      case KodaIcon.chevronDown:
        canvas.drawPath(Path()..moveTo(6.2 * s, 9.2 * s)..lineTo(12.0 * s, 15.0 * s)..lineTo(17.8 * s, 9.2 * s), st);
        break;

      case KodaIcon.chevronLeft:
        canvas.drawPath(Path()..moveTo(14.6 * s, 6.2 * s)..lineTo(8.8 * s, 12.0 * s)..lineTo(14.6 * s, 17.8 * s), st);
        break;

      case KodaIcon.chevronRight:
        canvas.drawPath(Path()..moveTo(9.4 * s, 6.2 * s)..lineTo(15.2 * s, 12.0 * s)..lineTo(9.4 * s, 17.8 * s), st);
        break;

      case KodaIcon.close:
        canvas.drawLine(Offset(6.4 * s, 6.4 * s), Offset(17.6 * s, 17.6 * s), st);
        canvas.drawLine(Offset(17.6 * s, 6.4 * s), Offset(6.4 * s, 17.6 * s), st);
        break;

      case KodaIcon.refresh:
        // Clean orbital sync arc + crisp arrowhead
        canvas.drawArc(Rect.fromCircle(center: Offset(12.0 * s, 12.0 * s), radius: 7.4 * s), -0.55, 5.15, false, st);
        canvas.drawPath(
          Path()..moveTo(17.6 * s, 4.4 * s)..lineTo(18.6 * s, 8.2 * s)..lineTo(14.8 * s, 8.6 * s),
          st,
        );
        break;

      case KodaIcon.trash:
        final bin = Path()
          ..moveTo(5.8 * s, 7.6 * s)
          ..lineTo(6.8 * s, 18.4 * s)
          ..quadraticBezierTo(7.0 * s, 20.2 * s, 8.8 * s, 20.2 * s)
          ..lineTo(15.2 * s, 20.2 * s)
          ..quadraticBezierTo(17.0 * s, 20.2 * s, 17.2 * s, 18.4 * s)
          ..lineTo(18.2 * s, 7.6 * s)
          ..close();
        canvas.drawPath(bin, duo);
        canvas.drawLine(Offset(4.0 * s, 7.2 * s), Offset(20.0 * s, 7.2 * s), st);
        canvas.drawPath(Path()..moveTo(9.0 * s, 7.2 * s)..lineTo(9.6 * s, 4.6 * s)..lineTo(14.4 * s, 4.6 * s)..lineTo(15.0 * s, 7.2 * s), st);
        canvas.drawPath(bin, st);
        canvas.drawLine(Offset(10.0 * s, 11.2 * s), Offset(10.3 * s, 16.4 * s), stThin);
        canvas.drawLine(Offset(14.0 * s, 11.2 * s), Offset(13.7 * s, 16.4 * s), stThin);
        break;

      case KodaIcon.edit:
        final pen = Path()
          ..moveTo(15.2 * s, 4.4 * s)
          ..lineTo(19.6 * s, 8.8 * s)
          ..lineTo(9.2 * s, 19.2 * s)
          ..lineTo(4.4 * s, 19.6 * s)
          ..lineTo(4.8 * s, 14.8 * s)
          ..close();
        canvas.drawPath(pen, duo);
        canvas.drawPath(pen, st);
        canvas.drawLine(Offset(13.0 * s, 6.6 * s), Offset(17.4 * s, 11.0 * s), stThin);
        break;

      case KodaIcon.wave:
        final w = Path()
          ..moveTo(2.4 * s, 12.0 * s)
          ..cubicTo(5.0 * s, 4.6 * s, 7.8 * s, 4.6 * s, 10.0 * s, 12.0 * s)
          ..cubicTo(12.2 * s, 19.4 * s, 15.0 * s, 19.4 * s, 17.4 * s, 12.0 * s)
          ..cubicTo(18.8 * s, 8.0 * s, 20.4 * s, 8.4 * s, 21.6 * s, 12.0 * s);
        canvas.drawPath(w, st);
        break;

      case KodaIcon.moon:
        final moon = Path()
          ..moveTo(19.2 * s, 14.4 * s)
          ..arcToPoint(Offset(9.6 * s, 4.8 * s), radius: Radius.circular(8.0 * s), clockwise: true, largeArc: true)
          ..arcToPoint(Offset(19.2 * s, 14.4 * s), radius: Radius.circular(6.6 * s), clockwise: false);
        canvas.drawPath(moon, duo);
        canvas.drawPath(moon, st);
        break;

      case KodaIcon.bolt:
        final b = Path()
          ..moveTo(13.4 * s, 3.0 * s)
          ..lineTo(5.4 * s, 13.4 * s)
          ..lineTo(11.4 * s, 13.4 * s)
          ..lineTo(10.4 * s, 21.0 * s)
          ..lineTo(18.6 * s, 10.6 * s)
          ..lineTo(12.6 * s, 10.6 * s)
          ..close();
        canvas.drawPath(b, duoHi);
        canvas.drawPath(b, st);
        break;

      case KodaIcon.clock:
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 8.6 * s, duo);
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 8.6 * s, st);
        canvas.drawPath(Path()..moveTo(12.0 * s, 7.6 * s)..lineTo(12.0 * s, 12.2 * s)..lineTo(15.4 * s, 14.0 * s), st);
        break;

      case KodaIcon.users:
        // Sculpted modern community duo with duotone heads
        canvas.drawCircle(Offset(9.2 * s, 8.6 * s), 3.3 * s, duo);
        canvas.drawCircle(Offset(9.2 * s, 8.6 * s), 3.3 * s, st);
        canvas.drawCircle(Offset(16.4 * s, 9.6 * s), 2.5 * s, duo);
        canvas.drawCircle(Offset(16.4 * s, 9.6 * s), 2.5 * s, stThin);
        final leftBody = Path()
          ..moveTo(3.4 * s, 19.6 * s)
          ..cubicTo(3.8 * s, 15.8 * s, 6.2 * s, 14.4 * s, 9.2 * s, 14.4 * s)
          ..cubicTo(12.2 * s, 14.4 * s, 14.6 * s, 15.8 * s, 15.0 * s, 19.6 * s);
        final rightBody = Path()
          ..moveTo(16.4 * s, 14.8 * s)
          ..cubicTo(18.6 * s, 15.0 * s, 20.2 * s, 16.4 * s, 20.6 * s, 19.4 * s);
        canvas.drawPath(leftBody, st);
        canvas.drawPath(rightBody, stThin);
        break;

      case KodaIcon.userPlus:
        canvas.drawCircle(Offset(9.6 * s, 8.4 * s), 3.5 * s, duo);
        canvas.drawCircle(Offset(9.6 * s, 8.4 * s), 3.5 * s, st);
        canvas.drawPath(
          Path()
            ..moveTo(3.6 * s, 19.6 * s)
            ..cubicTo(4.0 * s, 15.8 * s, 6.6 * s, 14.4 * s, 9.6 * s, 14.4 * s)
            ..cubicTo(12.6 * s, 14.4 * s, 15.0 * s, 15.8 * s, 15.4 * s, 19.6 * s),
          st,
        );
        canvas.drawLine(Offset(18.4 * s, 8.4 * s), Offset(18.4 * s, 13.6 * s), st);
        canvas.drawLine(Offset(15.8 * s, 11.0 * s), Offset(21.0 * s, 11.0 * s), st);
        break;

      case KodaIcon.shield:
        // Architectural faceted shield with inner duotone core + subtle dot emblem
        final sh = Path()
          ..moveTo(12.0 * s, 3.0 * s)
          ..lineTo(19.2 * s, 5.8 * s)
          ..lineTo(19.2 * s, 11.4 * s)
          ..cubicTo(19.2 * s, 16.2 * s, 15.9 * s, 19.4 * s, 12.0 * s, 21.0 * s)
          ..cubicTo(8.1 * s, 19.4 * s, 4.8 * s, 16.2 * s, 4.8 * s, 11.4 * s)
          ..lineTo(4.8 * s, 5.8 * s)
          ..close();
        canvas.drawPath(sh, duo);
        canvas.drawPath(sh, st);
        canvas.drawPath(Path()..moveTo(9.4 * s, 12.1 * s)..lineTo(11.3 * s, 14.0 * s)..lineTo(15.0 * s, 9.9 * s), stThin);
        break;

      case KodaIcon.settings:
        // Unique KODA Precision Octagonal Control Dial (replaces generic spiky gear!)
        final oct = Path();
        for (int i = 0; i < 8; i++) {
          final a = (i * math.pi / 4.0) + (math.pi / 8.0);
          final px = 12.0 * s + 8.9 * s * math.cos(a);
          final py = 12.0 * s + 8.9 * s * math.sin(a);
          if (i == 0) {
            oct.moveTo(px, py);
          } else {
            oct.lineTo(px, py);
          }
        }
        oct.close();
        canvas.drawPath(oct, duo);
        canvas.drawPath(oct, st);
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 3.3 * s, st);
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 1.15 * s, fl);
        break;

      case KodaIcon.globe:
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 8.6 * s, duo);
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 8.6 * s, st);
        canvas.drawOval(Rect.fromCenter(center: Offset(12.0 * s, 12.0 * s), width: 7.4 * s, height: 17.2 * s), stThin);
        canvas.drawLine(Offset(3.8 * s, 12.0 * s), Offset(20.2 * s, 12.0 * s), stThin);
        break;

      case KodaIcon.headphones:
        // Studio Over-Ear Hi-Fi Headphones with duotone plush earcups
        canvas.drawArc(Rect.fromCircle(center: Offset(12.0 * s, 12.4 * s), radius: 8.0 * s), math.pi, math.pi, false, st);
        final leftCup = RRect.fromRectAndRadius(Rect.fromLTWH(3.4 * s, 12.2 * s, 4.2 * s, 7.2 * s), Radius.circular(2.1 * s));
        final rightCup = RRect.fromRectAndRadius(Rect.fromLTWH(16.4 * s, 12.2 * s, 4.2 * s, 7.2 * s), Radius.circular(2.1 * s));
        canvas.drawRRect(leftCup, duoHi);
        canvas.drawRRect(rightCup, duoHi);
        canvas.drawRRect(leftCup, st);
        canvas.drawRRect(rightCup, st);
        break;

      case KodaIcon.musicNote:
        canvas.drawOval(Rect.fromCenter(center: Offset(7.8 * s, 17.2 * s), width: 5.2 * s, height: 4.0 * s), duoHi);
        canvas.drawOval(Rect.fromCenter(center: Offset(7.8 * s, 17.2 * s), width: 5.2 * s, height: 4.0 * s), st);
        canvas.drawOval(Rect.fromCenter(center: Offset(16.6 * s, 15.6 * s), width: 5.2 * s, height: 4.0 * s), duoHi);
        canvas.drawOval(Rect.fromCenter(center: Offset(16.6 * s, 15.6 * s), width: 5.2 * s, height: 4.0 * s), st);
        canvas.drawPath(
          Path()
            ..moveTo(10.3 * s, 17.0 * s)
            ..lineTo(10.3 * s, 6.2 * s)
            ..lineTo(19.1 * s, 4.4 * s)
            ..lineTo(19.1 * s, 15.4 * s),
          st,
        );
        break;

      case KodaIcon.sort:
        canvas.drawLine(Offset(4.0 * s, 7.0 * s), Offset(20.0 * s, 7.0 * s), st);
        canvas.drawLine(Offset(6.6 * s, 12.0 * s), Offset(17.4 * s, 12.0 * s), st);
        canvas.drawLine(Offset(9.4 * s, 17.0 * s), Offset(14.6 * s, 17.0 * s), st);
        break;

      case KodaIcon.filter:
        final f = Path()
          ..moveTo(3.8 * s, 5.2 * s)
          ..lineTo(20.2 * s, 5.2 * s)
          ..lineTo(14.0 * s, 12.4 * s)
          ..lineTo(14.0 * s, 18.8 * s)
          ..lineTo(10.0 * s, 16.8 * s)
          ..lineTo(10.0 * s, 12.4 * s)
          ..close();
        canvas.drawPath(f, duo);
        canvas.drawPath(f, st);
        break;

      case KodaIcon.externalLink:
        canvas.drawPath(
          Path()
            ..moveTo(14.2 * s, 4.6 * s)
            ..lineTo(19.4 * s, 4.6 * s)
            ..lineTo(19.4 * s, 9.8 * s)
            ..moveTo(19.0 * s, 5.0 * s)
            ..lineTo(11.4 * s, 12.6 * s),
          st,
        );
        canvas.drawPath(
          Path()
            ..moveTo(11.0 * s, 6.2 * s)
            ..lineTo(7.0 * s, 6.2 * s)
            ..quadraticBezierTo(4.6 * s, 6.2 * s, 4.6 * s, 8.6 * s)
            ..lineTo(4.6 * s, 17.0 * s)
            ..quadraticBezierTo(4.6 * s, 19.4 * s, 7.0 * s, 19.4 * s)
            ..lineTo(15.4 * s, 19.4 * s)
            ..quadraticBezierTo(17.8 * s, 19.4 * s, 17.8 * s, 17.0 * s)
            ..lineTo(17.8 * s, 13.0 * s),
          st,
        );
        break;

      case KodaIcon.lock:
        final body = RRect.fromRectAndRadius(Rect.fromLTWH(5.0 * s, 10.8 * s, 14.0 * s, 9.4 * s), Radius.circular(3.0 * s));
        canvas.drawRRect(body, duo);
        canvas.drawRRect(body, st);
        canvas.drawPath(
          Path()
            ..moveTo(8.2 * s, 10.8 * s)
            ..lineTo(8.2 * s, 7.8 * s)
            ..arcToPoint(Offset(15.8 * s, 7.8 * s), radius: Radius.circular(3.8 * s))
            ..lineTo(15.8 * s, 10.8 * s),
          st,
        );
        canvas.drawCircle(Offset(12.0 * s, 15.4 * s), 1.35 * s, fl);
        break;

      case KodaIcon.mic:
        final cap = RRect.fromRectAndRadius(Rect.fromLTWH(8.4 * s, 3.4 * s, 7.2 * s, 10.8 * s), Radius.circular(3.6 * s));
        canvas.drawRRect(cap, duoHi);
        canvas.drawRRect(cap, st);
        canvas.drawArc(Rect.fromLTWH(5.2 * s, 8.2 * s, 13.6 * s, 9.2 * s), 0.12, math.pi - 0.24, false, st);
        canvas.drawLine(Offset(12.0 * s, 17.4 * s), Offset(12.0 * s, 20.6 * s), st);
        canvas.drawLine(Offset(8.8 * s, 20.6 * s), Offset(15.2 * s, 20.6 * s), st);
        break;

      case KodaIcon.focus:
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 3.6 * s, duoHi);
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 3.6 * s, st);
        canvas.drawPath(Path()..moveTo(4.4 * s, 8.8 * s)..lineTo(4.4 * s, 6.2 * s)..quadraticBezierTo(4.4 * s, 4.4 * s, 6.2 * s, 4.4 * s)..lineTo(8.8 * s, 4.4 * s), st);
        canvas.drawPath(Path()..moveTo(15.2 * s, 4.4 * s)..lineTo(17.8 * s, 4.4 * s)..quadraticBezierTo(19.6 * s, 4.4 * s, 19.6 * s, 6.2 * s)..lineTo(19.6 * s, 8.8 * s), st);
        canvas.drawPath(Path()..moveTo(19.6 * s, 15.2 * s)..lineTo(19.6 * s, 17.8 * s)..quadraticBezierTo(19.6 * s, 19.6 * s, 17.8 * s, 19.6 * s)..lineTo(15.2 * s, 19.6 * s), st);
        canvas.drawPath(Path()..moveTo(8.8 * s, 19.6 * s)..lineTo(6.2 * s, 19.6 * s)..quadraticBezierTo(4.4 * s, 19.6 * s, 4.4 * s, 17.8 * s)..lineTo(4.4 * s, 15.2 * s), st);
        break;

      case KodaIcon.bookmark:
        final bm = Path()
          ..moveTo(6.2 * s, 5.4 * s)
          ..quadraticBezierTo(6.2 * s, 3.8 * s, 7.8 * s, 3.8 * s)
          ..lineTo(16.2 * s, 3.8 * s)
          ..quadraticBezierTo(17.8 * s, 3.8 * s, 17.8 * s, 5.4 * s)
          ..lineTo(17.8 * s, 20.0 * s)
          ..lineTo(12.0 * s, 16.0 * s)
          ..lineTo(6.2 * s, 20.0 * s)
          ..close();
        canvas.drawPath(bm, filled ? fl : duo);
        if (!filled) canvas.drawPath(bm, st);
        break;

      case KodaIcon.rooms:
        // Broadcast Jam Waves + Center Pulse Node
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 2.5 * s, fl);
        canvas.drawArc(Rect.fromCircle(center: Offset(12.0 * s, 12.0 * s), radius: 5.8 * s), -0.85, 1.7, false, st);
        canvas.drawArc(Rect.fromCircle(center: Offset(12.0 * s, 12.0 * s), radius: 5.8 * s), math.pi - 0.85, 1.7, false, st);
        canvas.drawArc(Rect.fromCircle(center: Offset(12.0 * s, 12.0 * s), radius: 9.2 * s), -0.78, 1.56, false, stThin);
        canvas.drawArc(Rect.fromCircle(center: Offset(12.0 * s, 12.0 * s), radius: 9.2 * s), math.pi - 0.78, 1.56, false, stThin);
        break;

      case KodaIcon.chat:
        final bub = Path()
          ..moveTo(4.0 * s, 7.6 * s)
          ..quadraticBezierTo(4.0 * s, 4.4 * s, 7.2 * s, 4.4 * s)
          ..lineTo(16.8 * s, 4.4 * s)
          ..quadraticBezierTo(20.0 * s, 4.4 * s, 20.0 * s, 7.6 * s)
          ..lineTo(20.0 * s, 14.2 * s)
          ..quadraticBezierTo(20.0 * s, 17.4 * s, 16.8 * s, 17.4 * s)
          ..lineTo(10.0 * s, 17.4 * s)
          ..lineTo(5.6 * s, 20.4 * s)
          ..lineTo(6.2 * s, 17.4 * s)
          ..quadraticBezierTo(4.0 * s, 17.0 * s, 4.0 * s, 14.2 * s)
          ..close();
        canvas.drawPath(bub, duo);
        canvas.drawPath(bub, st);
        break;

      case KodaIcon.trophy:
        final cup = Path()
          ..moveTo(7.2 * s, 4.2 * s)
          ..lineTo(16.8 * s, 4.2 * s)
          ..lineTo(16.2 * s, 11.4 * s)
          ..cubicTo(16.0 * s, 14.0 * s, 14.2 * s, 15.6 * s, 12.0 * s, 15.6 * s)
          ..cubicTo(9.8 * s, 15.6 * s, 8.0 * s, 14.0 * s, 7.8 * s, 11.4 * s)
          ..close();
        canvas.drawPath(cup, duo);
        canvas.drawPath(cup, st);
        canvas.drawLine(Offset(12.0 * s, 15.6 * s), Offset(12.0 * s, 19.6 * s), st);
        canvas.drawLine(Offset(8.2 * s, 19.8 * s), Offset(15.8 * s, 19.8 * s), st);
        canvas.drawArc(Rect.fromLTWH(3.4 * s, 5.4 * s, 4.0 * s, 5.4 * s), math.pi * 0.5, math.pi, false, stThin);
        canvas.drawArc(Rect.fromLTWH(16.6 * s, 5.4 * s, 4.0 * s, 5.4 * s), -math.pi * 0.5, math.pi, false, stThin);
        break;

      case KodaIcon.sparkles:
        // Signature KODA Editorial Twin-Star (big faceted diamond star + satellite micro-star)
        final star = Path()
          ..moveTo(11.0 * s, 3.0 * s)
          ..quadraticBezierTo(11.8 * s, 10.2 * s, 19.0 * s, 11.0 * s)
          ..quadraticBezierTo(11.8 * s, 11.8 * s, 11.0 * s, 19.0 * s)
          ..quadraticBezierTo(10.2 * s, 11.8 * s, 3.0 * s, 11.0 * s)
          ..quadraticBezierTo(10.2 * s, 10.2 * s, 11.0 * s, 3.0 * s)
          ..close();
        canvas.drawPath(star, duoHi);
        canvas.drawPath(star, st);
        final mini = Path()
          ..moveTo(18.6 * s, 15.4 * s)
          ..quadraticBezierTo(18.9 * s, 18.0 * s, 21.4 * s, 18.3 * s)
          ..quadraticBezierTo(18.9 * s, 18.6 * s, 18.6 * s, 21.2 * s)
          ..quadraticBezierTo(18.3 * s, 18.6 * s, 15.8 * s, 18.3 * s)
          ..quadraticBezierTo(18.3 * s, 18.0 * s, 18.6 * s, 15.4 * s)
          ..close();
        canvas.drawPath(mini, fl);
        break;

      case KodaIcon.vinyl:
        // Sculpted Hi-Fi Vinyl Record with groove arc & duotone label
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 8.8 * s, duo);
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 8.8 * s, st);
        canvas.drawArc(Rect.fromCircle(center: Offset(12.0 * s, 12.0 * s), radius: 5.8 * s), -2.4, 1.2, false, stThin);
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 3.0 * s, duoHi);
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 3.0 * s, stThin);
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 1.0 * s, fl);
        break;

      case KodaIcon.proxy:
        // Sleek Dual-Hop Gateway Relay Nodes (replaces old basic triangles!)
        canvas.drawCircle(Offset(6.4 * s, 12.0 * s), 2.5 * s, duoHi);
        canvas.drawCircle(Offset(6.4 * s, 12.0 * s), 2.5 * s, st);
        canvas.drawCircle(Offset(17.6 * s, 6.8 * s), 2.3 * s, duoHi);
        canvas.drawCircle(Offset(17.6 * s, 6.8 * s), 2.3 * s, st);
        canvas.drawCircle(Offset(17.6 * s, 17.2 * s), 2.3 * s, duoHi);
        canvas.drawCircle(Offset(17.6 * s, 17.2 * s), 2.3 * s, st);
        canvas.drawLine(Offset(8.7 * s, 10.9 * s), Offset(15.4 * s, 7.8 * s), stThin);
        canvas.drawLine(Offset(8.7 * s, 13.1 * s), Offset(15.4 * s, 16.2 * s), stThin);
        break;

      case KodaIcon.qrCode:
        for (final rect in [
          Rect.fromLTWH(4.0 * s, 4.0 * s, 6.0 * s, 6.0 * s),
          Rect.fromLTWH(14.0 * s, 4.0 * s, 6.0 * s, 6.0 * s),
          Rect.fromLTWH(4.0 * s, 14.0 * s, 6.0 * s, 6.0 * s),
        ]) {
          final rr = RRect.fromRectAndRadius(rect, Radius.circular(1.6 * s));
          canvas.drawRRect(rr, duo);
          canvas.drawRRect(rr, stThin);
        }
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(14.2 * s, 14.2 * s, 2.4 * s, 2.4 * s), Radius.circular(0.7 * s)), fl);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(17.8 * s, 17.8 * s, 2.4 * s, 2.4 * s), Radius.circular(0.7 * s)), fl);
        break;

      case KodaIcon.palette:
        // Sculpted Color Swatch Wheel (3 overlapping editorial chroma circles)
        canvas.drawCircle(Offset(12.0 * s, 8.2 * s), 4.6 * s, duo);
        canvas.drawCircle(Offset(8.4 * s, 14.6 * s), 4.6 * s, duo);
        canvas.drawCircle(Offset(15.6 * s, 14.6 * s), 4.6 * s, duo);
        canvas.drawCircle(Offset(12.0 * s, 8.2 * s), 4.6 * s, stThin);
        canvas.drawCircle(Offset(8.4 * s, 14.6 * s), 4.6 * s, stThin);
        canvas.drawCircle(Offset(15.6 * s, 14.6 * s), 4.6 * s, stThin);
        break;

      case KodaIcon.chartBar:
        // Sculpted rounded audio-bar analytics capsules with duotone bases
        final b1 = RRect.fromRectAndRadius(Rect.fromLTWH(4.4 * s, 12.6 * s, 3.6 * s, 7.2 * s), Radius.circular(1.8 * s));
        final b2 = RRect.fromRectAndRadius(Rect.fromLTWH(10.2 * s, 4.4 * s, 3.6 * s, 15.4 * s), Radius.circular(1.8 * s));
        final b3 = RRect.fromRectAndRadius(Rect.fromLTWH(16.0 * s, 8.8 * s, 3.6 * s, 11.0 * s), Radius.circular(1.8 * s));
        canvas.drawRRect(b1, duoHi);
        canvas.drawRRect(b2, fl);
        canvas.drawRRect(b3, duoHi);
        canvas.drawRRect(b1, stThin);
        canvas.drawRRect(b3, stThin);
        break;

      case KodaIcon.store:
        final bag = RRect.fromRectAndRadius(Rect.fromLTWH(4.4 * s, 7.8 * s, 15.2 * s, 12.4 * s), Radius.circular(3.2 * s));
        canvas.drawRRect(bag, duo);
        canvas.drawRRect(bag, st);
        canvas.drawPath(
          Path()
            ..moveTo(8.8 * s, 7.8 * s)
            ..lineTo(8.8 * s, 6.2 * s)
            ..arcToPoint(Offset(15.2 * s, 6.2 * s), radius: Radius.circular(3.2 * s))
            ..lineTo(15.2 * s, 7.8 * s),
          st,
        );
        break;

      case KodaIcon.devices:
        final mon = RRect.fromRectAndRadius(Rect.fromLTWH(3.4 * s, 5.0 * s, 13.4 * s, 9.8 * s), Radius.circular(2.2 * s));
        final ph = RRect.fromRectAndRadius(Rect.fromLTWH(14.8 * s, 9.6 * s, 5.8 * s, 9.6 * s), Radius.circular(1.8 * s));
        canvas.drawRRect(mon, duo);
        canvas.drawRRect(mon, st);
        canvas.drawLine(Offset(7.8 * s, 18.0 * s), Offset(12.2 * s, 18.0 * s), st);
        canvas.drawRRect(ph, Paint()..color = const Color(0xFF0E1015));
        canvas.drawRRect(ph, duoHi);
        canvas.drawRRect(ph, st);
        break;

      case KodaIcon.eyeOff:
        canvas.drawPath(
          Path()
            ..moveTo(3.4 * s, 12.0 * s)
            ..cubicTo(6.2 * s, 7.2 * s, 9.0 * s, 6.0 * s, 12.0 * s, 6.0 * s)
            ..cubicTo(15.0 * s, 6.0 * s, 17.8 * s, 7.2 * s, 20.6 * s, 12.0 * s)
            ..cubicTo(17.8 * s, 16.8 * s, 15.0 * s, 18.0 * s, 12.0 * s, 18.0 * s)
            ..cubicTo(9.0 * s, 18.0 * s, 6.2 * s, 16.8 * s, 3.4 * s, 12.0 * s),
          st,
        );
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 2.8 * s, duo);
        canvas.drawLine(Offset(4.6 * s, 4.6 * s), Offset(19.4 * s, 19.4 * s), st);
        break;

      case KodaIcon.gesture:
        // Kinetic swipe arc + directional node
        canvas.drawCircle(Offset(7.4 * s, 15.8 * s), 2.8 * s, duoHi);
        canvas.drawCircle(Offset(7.4 * s, 15.8 * s), 2.8 * s, st);
        canvas.drawPath(
          Path()
            ..moveTo(9.6 * s, 13.6 * s)
            ..quadraticBezierTo(13.2 * s, 8.8 * s, 18.6 * s, 6.8 * s),
          st,
        );
        canvas.drawPath(Path()..moveTo(15.2 * s, 5.4 * s)..lineTo(19.2 * s, 6.6 * s)..lineTo(17.6 * s, 10.4 * s), st);
        break;

      case KodaIcon.customize:
        // Editorial photo frame with sun orb & mountain horizon
        final fr = RRect.fromRectAndRadius(Rect.fromLTWH(3.6 * s, 4.6 * s, 16.8 * s, 14.8 * s), Radius.circular(3.4 * s));
        canvas.drawRRect(fr, duo);
        canvas.drawRRect(fr, st);
        canvas.drawCircle(Offset(8.8 * s, 9.4 * s), 1.6 * s, fl);
        canvas.drawPath(
          Path()..moveTo(4.8 * s, 17.6 * s)..lineTo(9.8 * s, 12.8 * s)..lineTo(13.4 * s, 15.8 * s)..lineTo(16.2 * s, 12.6 * s)..lineTo(19.6 * s, 16.6 * s),
          stThin,
        );
        break;

      case KodaIcon.typeFont:
        canvas.drawLine(Offset(4.6 * s, 6.0 * s), Offset(19.4 * s, 6.0 * s), st);
        canvas.drawLine(Offset(12.0 * s, 6.0 * s), Offset(12.0 * s, 19.2 * s), st);
        canvas.drawLine(Offset(8.8 * s, 19.2 * s), Offset(15.2 * s, 19.2 * s), st);
        break;

      case KodaIcon.layers:
        // Stacked Floating Glass Capsules (represents Mini-Player & UI Layers!)
        final top = Path()
          ..moveTo(12.0 * s, 4.2 * s)
          ..lineTo(20.2 * s, 8.6 * s)
          ..lineTo(12.0 * s, 13.0 * s)
          ..lineTo(3.8 * s, 8.6 * s)
          ..close();
        canvas.drawPath(top, duoHi);
        canvas.drawPath(top, st);
        canvas.drawPath(Path()..moveTo(3.8 * s, 13.0 * s)..lineTo(12.0 * s, 17.2 * s)..lineTo(20.2 * s, 13.0 * s), stThin);
        canvas.drawPath(Path()..moveTo(3.8 * s, 16.6 * s)..lineTo(12.0 * s, 20.6 * s)..lineTo(20.2 * s, 16.6 * s), stThin);
        break;

      case KodaIcon.bell:
        final bell = Path()
          ..moveTo(6.4 * s, 14.8 * s)
          ..lineTo(6.4 * s, 10.6 * s)
          ..arcToPoint(Offset(17.6 * s, 10.6 * s), radius: Radius.circular(5.6 * s))
          ..lineTo(17.6 * s, 14.8 * s)
          ..lineTo(19.4 * s, 17.2 * s)
          ..lineTo(4.6 * s, 17.2 * s)
          ..close();
        canvas.drawPath(bell, duo);
        canvas.drawPath(bell, st);
        canvas.drawArc(Rect.fromLTWH(9.8 * s, 18.0 * s, 4.4 * s, 2.6 * s), 0.1, math.pi - 0.2, false, st);
        break;

      case KodaIcon.info:
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 8.6 * s, duo);
        canvas.drawCircle(Offset(12.0 * s, 12.0 * s), 8.6 * s, st);
        canvas.drawCircle(Offset(12.0 * s, 8.2 * s), 1.15 * s, fl);
        canvas.drawLine(Offset(12.0 * s, 11.4 * s), Offset(12.0 * s, 16.4 * s), st);
        break;

      case KodaIcon.alignLeft:
        canvas.drawLine(Offset(4.2 * s, 7.0 * s), Offset(19.8 * s, 7.0 * s), st);
        canvas.drawLine(Offset(4.2 * s, 12.0 * s), Offset(14.8 * s, 12.0 * s), st);
        canvas.drawLine(Offset(4.2 * s, 17.0 * s), Offset(17.6 * s, 17.0 * s), st);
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
