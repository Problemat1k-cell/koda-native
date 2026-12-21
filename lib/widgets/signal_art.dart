import 'dart:math' as math;
import 'package:flutter/material.dart';

/// KODA Signal: concentric, interleaved musical contours drawn at device resolution.
class KodaSignalArt extends StatelessWidget {
  final String mood;
  const KodaSignalArt({super.key, required this.mood});
  @override
  Widget build(BuildContext context) => ClipRRect(
    borderRadius: BorderRadius.circular(18),
    child: SizedBox(height: 122, width: double.infinity,
      child: CustomPaint(painter: _SignalPainter(mood))),
  );
}
class _SignalPainter extends CustomPainter {
  final String mood;
  const _SignalPainter(this.mood);
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = const LinearGradient(
      colors: [Color(0xFF17291F), Color(0xFF111510), Color(0xFF25361C)],
      begin: Alignment.topLeft, end: Alignment.bottomRight).createShader(rect));
    final phase = mood.codeUnits.fold<int>(0, (a,b) => a+b) * .007;
    final cx = size.width * .64;
    final cy = size.height * .51;
    final radius = size.height * .43;
    for (var i = 0; i < 30; i++) {
      final path = Path();
      final scale = .43 + i * .039;
      for (var j = 0; j <= 180; j++) {
        final a = j / 180 * math.pi * 2;
        final r = radius * scale * (1 + .21 * math.cos(3*a + phase + i*.12) + .08 * math.sin(5*a-i*.1));
        final x = cx + r * math.cos(a) * 1.8;
        final y = cy + r * math.sin(a) * .88 + (x-cx)*.10;
        if (j == 0) {path.moveTo(x,y);} else {path.lineTo(x,y);}
      }
      path.close();
      canvas.drawPath(path, Paint()..style = PaintingStyle.stroke..strokeWidth = .7
        ..color = Color.lerp(const Color(0xFF507D63), const Color(0xFFD8F6A2), i/29)!.withValues(alpha: .28 + i*.019));
    }
    final paint = Paint()..color = const Color(0xFFD8F6A2).withValues(alpha: .62);
    for (var i=0;i<5;i++) {canvas.drawCircle(Offset(17.0+i*6, size.height-16), 1.2, paint);}
  }
  @override
  bool shouldRepaint(covariant _SignalPainter oldDelegate) => oldDelegate.mood != mood;
}
