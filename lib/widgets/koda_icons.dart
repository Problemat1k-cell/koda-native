import 'dart:math' as math;
import 'package:flutter/material.dart';

class KodaTapScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final double scale;

  const KodaTapScale({
    super.key,
    required this.child,
    this.onTap,
    this.scale = 0.95,
  });

  @override
  State<KodaTapScale> createState() => _KodaTapScaleState();
}

class _KodaTapScaleState extends State<KodaTapScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap != null ? (_) => setState(() => _pressed = true) : null,
      onTapUp: widget.onTap != null ? (_) => setState(() => _pressed = false) : null,
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

enum KodaIconType {
  pulse,
  search,
  library,
  profile,
  settings,
  lyrics,
  queue,
  fx,
  download,
  downloaded,
  addPlaylist,
  sliders,
  play,
  pause,
  next,
  prev,
  dislike,
  share,
  importMusic,
}

class KodaVectorIcon extends StatelessWidget {
  final KodaIconType type;
  final double size;
  final Color color;
  final double strokeWidth;

  const KodaVectorIcon(
    this.type, {
    super.key,
    this.size = 22,
    this.color = Colors.white,
    this.strokeWidth = 1.9,
  });

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _KodaIconPainter(type: type, color: color, strokeWidth: strokeWidth),
    );
  }
}

class _KodaIconPainter extends CustomPainter {
  final KodaIconType type;
  final Color color;
  final double strokeWidth;

  _KodaIconPainter({required this.type, required this.color, required this.strokeWidth});

  @override
  void paint(Canvas canvas, Size size) {
    final s = size.width / 24.0;
    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth * s
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    switch (type) {
      case KodaIconType.pulse:
        final p = Path()
          ..moveTo(2.5 * s, 12 * s)
          ..lineTo(6.2 * s, 12 * s)
          ..lineTo(9.2 * s, 4.5 * s)
          ..lineTo(14.8 * s, 19.5 * s)
          ..lineTo(17.8 * s, 12 * s)
          ..lineTo(21.5 * s, 12 * s);
        canvas.drawPath(p, stroke);
        break;
      case KodaIconType.search:
        canvas.drawCircle(Offset(10.8 * s, 10.8 * s), 6.6 * s, stroke);
        canvas.drawLine(Offset(15.8 * s, 15.8 * s), Offset(20.5 * s, 20.5 * s), stroke);
        break;
      case KodaIconType.library:
        canvas.drawLine(Offset(4 * s, 6.5 * s), Offset(20 * s, 6.5 * s), stroke);
        canvas.drawLine(Offset(4 * s, 12 * s), Offset(20 * s, 12 * s), stroke);
        canvas.drawLine(Offset(4 * s, 17.5 * s), Offset(13.5 * s, 17.5 * s), stroke);
        break;
      case KodaIconType.profile:
        canvas.drawCircle(Offset(12 * s, 8.2 * s), 3.8 * s, stroke);
        final arc = Path()
          ..moveTo(4.6 * s, 20.2 * s)
          ..cubicTo(5.6 * s, 15.8 * s, 8.5 * s, 14.5 * s, 12 * s, 14.5 * s)
          ..cubicTo(15.5 * s, 14.5 * s, 18.4 * s, 15.8 * s, 19.4 * s, 20.2 * s);
        canvas.drawPath(arc, stroke);
        break;
      case KodaIconType.settings:
        // Clean 8-tooth precision Apple-style gear
        final center = Offset(12 * s, 12 * s);
        final gearPath = Path();
        const teeth = 8;
        final rInner = 6.2 * s;
        final rOuter = 9.1 * s;
        for (int i = 0; i < teeth; i++) {
          final a0 = (i * 2 * math.pi) / teeth - 0.22;
          final a1 = (i * 2 * math.pi) / teeth + 0.22;
          final a2 = ((i + 0.5) * 2 * math.pi) / teeth - 0.16;
          final a3 = ((i + 0.5) * 2 * math.pi) / teeth + 0.16;
          final p0 = Offset(center.dx + rOuter * math.cos(a0), center.dy + rOuter * math.sin(a0));
          final p1 = Offset(center.dx + rOuter * math.cos(a1), center.dy + rOuter * math.sin(a1));
          final p2 = Offset(center.dx + rInner * math.cos(a2), center.dy + rInner * math.sin(a2));
          final p3 = Offset(center.dx + rInner * math.cos(a3), center.dy + rInner * math.sin(a3));
          if (i == 0) {
            gearPath.moveTo(p0.dx, p0.dy);
          } else {
            gearPath.lineTo(p0.dx, p0.dy);
          }
          gearPath.lineTo(p1.dx, p1.dy);
          gearPath.lineTo(p2.dx, p2.dy);
          gearPath.lineTo(p3.dx, p3.dy);
        }
        gearPath.close();
        canvas.drawPath(gearPath, stroke..strokeWidth = 1.65 * s);
        canvas.drawCircle(center, 2.8 * s, stroke..strokeWidth = 1.65 * s);
        break;
      case KodaIconType.lyrics:
        final p = Path()
          ..moveTo(4.5 * s, 5.5 * s)
          ..lineTo(19.5 * s, 5.5 * s)
          ..quadraticBezierTo(21 * s, 5.5 * s, 21 * s, 7 * s)
          ..lineTo(21 * s, 15 * s)
          ..quadraticBezierTo(21 * s, 16.5 * s, 19.5 * s, 16.5 * s)
          ..lineTo(9 * s, 16.5 * s)
          ..lineTo(4.5 * s, 20 * s)
          ..lineTo(4.5 * s, 16.5 * s)
          ..lineTo(4.5 * s, 7 * s)
          ..quadraticBezierTo(4.5 * s, 5.5 * s, 6 * s, 5.5 * s);
        canvas.drawPath(p, stroke);
        canvas.drawLine(Offset(8.2 * s, 10 * s), Offset(16.8 * s, 10 * s), stroke);
        canvas.drawLine(Offset(8.2 * s, 13 * s), Offset(13.8 * s, 13 * s), stroke);
        break;
      case KodaIconType.queue:
        canvas.drawLine(Offset(4 * s, 6.5 * s), Offset(19 * s, 6.5 * s), stroke);
        canvas.drawLine(Offset(4 * s, 12 * s), Offset(19 * s, 12 * s), stroke);
        canvas.drawLine(Offset(4 * s, 17.5 * s), Offset(13 * s, 17.5 * s), stroke);
        final tri = Path()
          ..moveTo(16.5 * s, 15.2 * s)
          ..lineTo(21 * s, 17.5 * s)
          ..lineTo(16.5 * s, 19.8 * s)
          ..close();
        canvas.drawPath(tri, fill);
        break;
      case KodaIconType.fx:
        canvas.drawLine(Offset(4.5 * s, 10 * s), Offset(4.5 * s, 14 * s), stroke);
        canvas.drawLine(Offset(8.5 * s, 6.5 * s), Offset(8.5 * s, 17.5 * s), stroke);
        canvas.drawLine(Offset(12.5 * s, 4 * s), Offset(12.5 * s, 20 * s), stroke);
        canvas.drawLine(Offset(16.5 * s, 7.5 * s), Offset(16.5 * s, 16.5 * s), stroke);
        canvas.drawLine(Offset(20.5 * s, 10 * s), Offset(20.5 * s, 14 * s), stroke);
        break;
      case KodaIconType.download:
        canvas.drawLine(Offset(12 * s, 4 * s), Offset(12 * s, 15 * s), stroke);
        final arr = Path()
          ..moveTo(7.5 * s, 11 * s)
          ..lineTo(12 * s, 15.5 * s)
          ..lineTo(16.5 * s, 11 * s);
        canvas.drawPath(arr, stroke);
        final tray = Path()
          ..moveTo(4.5 * s, 16.5 * s)
          ..lineTo(4.5 * s, 18.5 * s)
          ..quadraticBezierTo(4.5 * s, 20 * s, 6 * s, 20 * s)
          ..lineTo(18 * s, 20 * s)
          ..quadraticBezierTo(19.5 * s, 20 * s, 19.5 * s, 18.5 * s)
          ..lineTo(19.5 * s, 16.5 * s);
        canvas.drawPath(tray, stroke);
        break;
      case KodaIconType.downloaded:
        canvas.drawCircle(Offset(12 * s, 12 * s), 8.5 * s, stroke);
        final chk = Path()
          ..moveTo(8.3 * s, 12.2 * s)
          ..lineTo(10.8 * s, 14.8 * s)
          ..lineTo(15.8 * s, 9.4 * s);
        canvas.drawPath(chk, stroke);
        break;
      case KodaIconType.addPlaylist:
        canvas.drawLine(Offset(12 * s, 5.5 * s), Offset(12 * s, 18.5 * s), stroke);
        canvas.drawLine(Offset(5.5 * s, 12 * s), Offset(18.5 * s, 12 * s), stroke);
        break;
      case KodaIconType.sliders:
        canvas.drawLine(Offset(4 * s, 7 * s), Offset(20 * s, 7 * s), stroke);
        canvas.drawLine(Offset(4 * s, 12 * s), Offset(20 * s, 12 * s), stroke);
        canvas.drawLine(Offset(4 * s, 17 * s), Offset(20 * s, 17 * s), stroke);
        canvas.drawCircle(Offset(9 * s, 7 * s), 2.1 * s, fill);
        canvas.drawCircle(Offset(15.5 * s, 12 * s), 2.1 * s, fill);
        canvas.drawCircle(Offset(10.5 * s, 17 * s), 2.1 * s, fill);
        break;
      case KodaIconType.play:
        final p = Path()
          ..moveTo(7.5 * s, 5 * s)
          ..lineTo(19.5 * s, 12 * s)
          ..lineTo(7.5 * s, 19 * s)
          ..close();
        canvas.drawPath(p, fill);
        break;
      case KodaIconType.pause:
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(6.5 * s, 5 * s, 3.8 * s, 14 * s), Radius.circular(1.3 * s)), fill);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(13.7 * s, 5 * s, 3.8 * s, 14 * s), Radius.circular(1.3 * s)), fill);
        break;
      case KodaIconType.next:
        final p = Path()
          ..moveTo(5.5 * s, 6 * s)
          ..lineTo(14.8 * s, 12 * s)
          ..lineTo(5.5 * s, 18 * s)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(16.2 * s, 6 * s, 2.4 * s, 12 * s), Radius.circular(1.2 * s)), fill);
        break;
      case KodaIconType.prev:
        final p = Path()
          ..moveTo(18.5 * s, 6 * s)
          ..lineTo(9.2 * s, 12 * s)
          ..lineTo(18.5 * s, 18 * s)
          ..close();
        canvas.drawPath(p, fill);
        canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(5.4 * s, 6 * s, 2.4 * s, 12 * s), Radius.circular(1.2 * s)), fill);
        break;
      case KodaIconType.dislike:
        final heart = Path()
          ..moveTo(12 * s, 19.5 * s)
          ..cubicTo(6.5 * s, 15.2 * s, 4 * s, 11.8 * s, 4 * s, 8.6 * s)
          ..cubicTo(4 * s, 6.0 * s, 6.0 * s, 4.2 * s, 8.4 * s, 4.2 * s)
          ..cubicTo(9.9 * s, 4.2 * s, 11.2 * s, 5.0 * s, 12 * s, 6.2 * s)
          ..cubicTo(12.8 * s, 5.0 * s, 14.1 * s, 4.2 * s, 15.6 * s, 4.2 * s)
          ..cubicTo(18.0 * s, 4.2 * s, 20 * s, 6.0 * s, 20 * s, 8.6 * s)
          ..cubicTo(20 * s, 11.8 * s, 17.5 * s, 15.2 * s, 12 * s, 19.5 * s);
        canvas.drawPath(heart, stroke);
        canvas.drawLine(Offset(4.2 * s, 4.2 * s), Offset(19.8 * s, 19.8 * s), stroke);
        break;
      case KodaIconType.share:
        canvas.drawLine(Offset(12 * s, 14.5 * s), Offset(12 * s, 3.8 * s), stroke);
        final up = Path()
          ..moveTo(8 * s, 7.6 * s)
          ..lineTo(12 * s, 3.6 * s)
          ..lineTo(16 * s, 7.6 * s);
        canvas.drawPath(up, stroke);
        final box = Path()
          ..moveTo(5.5 * s, 11.5 * s)
          ..lineTo(5.5 * s, 18.5 * s)
          ..quadraticBezierTo(5.5 * s, 20 * s, 7 * s, 20 * s)
          ..lineTo(17 * s, 20 * s)
          ..quadraticBezierTo(18.5 * s, 20 * s, 18.5 * s, 18.5 * s)
          ..lineTo(18.5 * s, 11.5 * s);
        canvas.drawPath(box, stroke);
        break;
      case KodaIconType.importMusic:
        canvas.drawLine(Offset(12 * s, 4 * s), Offset(12 * s, 15.5 * s), stroke);
        final ar = Path()
          ..moveTo(8 * s, 11.5 * s)
          ..lineTo(12 * s, 15.8 * s)
          ..lineTo(16 * s, 11.5 * s);
        canvas.drawPath(ar, stroke);
        canvas.drawLine(Offset(5 * s, 19.5 * s), Offset(19 * s, 19.5 * s), stroke);
        break;
    }
  }

  @override
  bool shouldRepaint(covariant _KodaIconPainter old) =>
      old.type != type || old.color != color || old.strokeWidth != strokeWidth;
}
