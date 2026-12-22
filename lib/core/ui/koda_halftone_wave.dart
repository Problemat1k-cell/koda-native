import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../theme/koda_theme.dart';

class KodaHalftoneWave extends StatefulWidget {
  final bool playing;
  final double energy;
  final Color? colorOverride;

  const KodaHalftoneWave({
    super.key,
    required this.playing,
    this.energy = 0.5,
    this.colorOverride,
  });

  @override
  State<KodaHalftoneWave> createState() => _KodaHalftoneWaveState();
}

class _KodaHalftoneWaveState extends State<KodaHalftoneWave> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _time = 0.0;
  double _smoothPlay = 0.25;
  double _touchStrength = 0.0;
  double _touchTarget = 0.0;
  Offset _touchNorm = const Offset(0.5, 0.5);

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick)..start();
  }

  void _onTick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 0.016
        : ((elapsed - _last).inMicroseconds / 1000000.0).clamp(0.001, 0.05);
    _last = elapsed;
    final rate = widget.playing ? (0.85 + widget.energy * 0.75) : 0.34;
    _time += dt * rate;
    final targetPlay = widget.playing ? 1.0 : 0.28;
    _smoothPlay += (targetPlay - _smoothPlay) * (dt * 3.8).clamp(0.0, 1.0);
    _touchStrength += (_touchTarget - _touchStrength) * (dt * 6.5).clamp(0.0, 1.0);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _updateTouch(Offset localPos, BuildContext ctx) {
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || box.size.isEmpty) return;
    _touchNorm = Offset(
      (localPos.dx / box.size.width).clamp(0.05, 0.95),
      (localPos.dy / box.size.height).clamp(0.05, 0.95),
    );
    _touchTarget = 1.0;
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanDown: (d) => _updateTouch(d.localPosition, context),
      onPanUpdate: (d) => _updateTouch(d.localPosition, context),
      onPanEnd: (_) => _touchTarget = 0.0,
      onPanCancel: () => _touchTarget = 0.0,
      child: SizedBox(
        height: 214,
        width: double.infinity,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _HalftoneCloudPainter(
              t: _time,
              play: _smoothPlay,
              touchStrength: _touchStrength,
              touchNorm: _touchNorm,
              dotColor: widget.colorOverride ?? p.text,
            ),
          ),
        ),
      ),
    );
  }
}

class _HalftoneCloudPainter extends CustomPainter {
  final double t;
  final double play;
  final double touchStrength;
  final Offset touchNorm;
  final Color dotColor;

  const _HalftoneCloudPainter({
    required this.t,
    required this.play,
    required this.touchStrength,
    required this.touchNorm,
    required this.dotColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    const spacing = 7.4;
    final cols = (w / spacing).floor();
    final rows = (h / spacing).floor();
    final offsetX = (w - (cols - 1) * spacing) * 0.5;
    final offsetY = (h - (rows - 1) * spacing) * 0.5;
    final aspect = w / h;

    final pulse = 1.0 + 0.09 * math.sin(t * 2.1) * play;
    final lobes = <({double x, double y, double r})>[
      (x: 0.37 + 0.08 * math.sin(t * 0.72), y: 0.43 + 0.11 * math.cos(t * 0.61), r: 0.25 * pulse),
      (x: 0.62 + 0.08 * math.cos(t * 0.66 + 1.1), y: 0.54 + 0.10 * math.sin(t * 0.78 + 0.5), r: 0.23 * pulse),
      (x: 0.49 + 0.11 * math.sin(t * 0.53 + 2.4), y: 0.58 + 0.09 * math.cos(t * 0.84 + 1.7), r: 0.21),
      (x: 0.46 + 0.09 * math.cos(t * 0.89 + 3.1), y: 0.35 + 0.08 * math.sin(t * 0.59 + 2.0), r: 0.18),
    ];

    final paint = Paint()..style = PaintingStyle.fill;
    const maxRadius = spacing * 0.44;

    for (int r = 0; r < rows; r++) {
      final py = offsetY + r * spacing;
      final ny = py / h;
      for (int c = 0; c < cols; c++) {
        final px = offsetX + c * spacing;
        final nx = px / w;

        double field = 0.0;
        for (final lobe in lobes) {
          final dx = (nx - lobe.x) * aspect;
          final dy = ny - lobe.y;
          final d2 = dx * dx + dy * dy + 0.012;
          field += (lobe.r * lobe.r) / d2;
        }
        if (touchStrength > 0.02) {
          final tdx = (nx - touchNorm.dx) * aspect;
          final tdy = ny - touchNorm.dy;
          final td2 = tdx * tdx + tdy * tdy + 0.016;
          field += (0.042 * touchStrength) / td2;
        }

        final norm = ((field - 1.18) / 1.85).clamp(0.0, 1.0);
        if (norm <= 0.04) continue;
        final eased = math.pow(norm, 0.78).toDouble();
        paint.color = dotColor.withValues(alpha: (0.28 + 0.72 * eased).clamp(0.0, 1.0));
        canvas.drawCircle(Offset(px, py), maxRadius * eased, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _HalftoneCloudPainter old) => true;
}

class KodaMiniWaveBars extends StatefulWidget {
  final bool playing;
  final Color? color;
  final double height;

  const KodaMiniWaveBars({super.key, required this.playing, this.color, this.height = 14});

  @override
  State<KodaMiniWaveBars> createState() => _KodaMiniWaveBarsState();
}

class _KodaMiniWaveBarsState extends State<KodaMiniWaveBars> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _t = 0.0;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker((elapsed) {
      final dt = _last == Duration.zero ? 0.016 : ((elapsed - _last).inMicroseconds / 1000000.0).clamp(0.001, 0.05);
      _last = elapsed;
      if (widget.playing) {
        _t += dt * 7.4;
        if (mounted) setState(() {});
      }
    })..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.color ?? KodaPalette.of(context).text;
    return SizedBox(
      width: 15,
      height: widget.height,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(4, (i) {
          final factor = widget.playing
              ? (0.25 + 0.75 * (0.5 + 0.5 * math.sin(_t + i * 1.45)))
              : (0.28 + (i % 2) * 0.16);
          return Container(
            width: 2.3,
            height: (widget.height * factor).clamp(2.5, widget.height),
            decoration: BoxDecoration(color: c, borderRadius: BorderRadius.circular(1.5)),
          );
        }),
      ),
    );
  }
}
