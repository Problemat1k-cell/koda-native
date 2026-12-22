import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../theme/koda_theme.dart';

/// KODA's signature 120fps Acoustic Visualizer with 3 selectable styles:
/// - `ribbon`: 3-layer silk harmonic wave inspired by the official KODA 'K' wave slice
/// - `bars`: Precision studio spectrum bars with #C5FB06 lime peak caps
/// - `pulse`: Concentric OLED acoustic shockwave rings reacting to energy & touch
class KodaWaveRibbon extends StatefulWidget {
  final bool playing;
  final bool active;
  final double energy; // 0.0 .. 1.0
  final String style; // 'ribbon' | 'bars' | 'pulse'
  final Color? accentOverride;
  final double height;

  const KodaWaveRibbon({
    super.key,
    required this.playing,
    this.active = true,
    this.energy = 0.55,
    this.style = 'ribbon',
    this.accentOverride,
    this.height = 176,
  });

  @override
  State<KodaWaveRibbon> createState() => _KodaWaveRibbonState();
}

class _KodaWaveRibbonState extends State<KodaWaveRibbon> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _last = Duration.zero;
  double _time = 0.0;
  double _smoothPlay = 0.25;
  double _touchStrength = 0.0;
  double _touchTarget = 0.0;
  double _touchX = 0.5;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_onTick);
    _ticker.muted = !widget.active;
    _ticker.start();
  }

  @override
  void didUpdateWidget(covariant KodaWaveRibbon oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTickerMute();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTickerMute();
  }

  void _syncTickerMute() {
    final shouldRun = widget.active && TickerMode.of(context);
    if (_ticker.muted == shouldRun) {
      _ticker.muted = !shouldRun;
      if (shouldRun) _last = Duration.zero;
    }
  }

  void _onTick(Duration elapsed) {
    final dt = _last == Duration.zero
        ? 0.016
        : ((elapsed - _last).inMicroseconds / 1000000.0).clamp(0.001, 0.05);
    _last = elapsed;

    final rate = widget.playing ? (1.15 + widget.energy * 1.10) : 0.42;
    _time += dt * rate;

    final targetPlay = widget.playing ? 1.0 : 0.26;
    _smoothPlay += (targetPlay - _smoothPlay) * (dt * 4.2).clamp(0.0, 1.0);
    _touchStrength += (_touchTarget - _touchStrength) * (dt * 7.5).clamp(0.0, 1.0);
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _onTouch(Offset localPos, BuildContext ctx) {
    final box = ctx.findRenderObject() as RenderBox?;
    if (box == null || box.size.width <= 0) return;
    _touchX = (localPos.dx / box.size.width).clamp(0.04, 0.96);
    _touchTarget = 1.0;
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onPanDown: (d) => _onTouch(d.localPosition, context),
      onPanUpdate: (d) => _onTouch(d.localPosition, context),
      onPanEnd: (_) => _touchTarget = 0.0,
      onPanCancel: () => _touchTarget = 0.0,
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: RepaintBoundary(
          child: CustomPaint(
            painter: _KodaVisualizerPainter(
              style: widget.style,
              t: _time,
              play: _smoothPlay,
              energy: widget.energy,
              touchStrength: _touchStrength,
              touchX: _touchX,
              lineColor: p.text,
              accent: widget.accentOverride ?? p.lime,
            ),
          ),
        ),
      ),
    );
  }
}

class _KodaVisualizerPainter extends CustomPainter {
  final String style;
  final double t;
  final double play;
  final double energy;
  final double touchStrength;
  final double touchX;
  final Color lineColor;
  final Color accent;

  const _KodaVisualizerPainter({
    required this.style,
    required this.t,
    required this.play,
    required this.energy,
    required this.touchStrength,
    required this.touchX,
    required this.lineColor,
    required this.accent,
  });

  @override
  void paint(Canvas canvas, Size size) {
    switch (style) {
      case 'bars':
        _paintBars(canvas, size);
        break;
      case 'pulse':
        _paintPulse(canvas, size);
        break;
      default:
        _paintRibbon(canvas, size);
    }
  }

  double _waveY(double nx, double cy, double amp, double freq, double phase, double speedMul) {
    final env = math.pow(math.sin(nx * math.pi), 1.35).toDouble();
    final primary = math.sin(nx * freq * math.pi - t * speedMul + phase);
    final harmonic = 0.42 * math.cos(nx * (freq * 1.68) * math.pi + t * (speedMul * 0.77) + phase * 1.4);
    final micro = 0.16 * math.sin(nx * 11.2 - t * 2.1 + phase);
    final touchLift = touchStrength > 0.01
        ? -26.0 * touchStrength * math.exp(-math.pow((nx - touchX) * 7.2, 2))
        : 0.0;
    return cy + (primary + harmonic + micro) * amp * env + touchLift * env;
  }

  void _paintRibbon(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cy = h * 0.52;
    const steps = 96;

    canvas.drawLine(
      Offset(0, cy),
      Offset(w, cy),
      Paint()
        ..color = lineColor.withValues(alpha: 0.06)
        ..strokeWidth = 0.8,
    );

    final baseAmp = (16.0 + 26.0 * play) * (0.72 + 0.48 * energy);
    final layers = <({double amp, double freq, double phase, double speed, double width, double alpha})>[
      (amp: baseAmp * 0.72, freq: 2.6, phase: 2.1, speed: 1.05, width: 1.1, alpha: 0.14),
      (amp: baseAmp * 0.88, freq: 3.1, phase: 1.05, speed: 1.32, width: 1.4, alpha: 0.28),
      (amp: baseAmp, freq: 2.35, phase: 0.0, speed: 1.55, width: 2.4, alpha: 0.92),
    ];

    for (int li = 0; li < layers.length; li++) {
      final l = layers[li];
      final path = Path();
      for (int i = 0; i <= steps; i++) {
        final nx = i / steps;
        final x = nx * w;
        final y = _waveY(nx, cy, l.amp, l.freq, l.phase, l.speed);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }

      if (li == layers.length - 1) {
        final fillPath = Path.from(path)
          ..lineTo(w, h)
          ..lineTo(0, h)
          ..close();
        canvas.drawPath(
          fillPath,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [accent.withValues(alpha: 0.09 * play + 0.03), Colors.transparent],
            ).createShader(Rect.fromLTWH(0, cy - baseAmp, w, baseAmp + h * 0.5)),
        );
      }

      final strokePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = l.width
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round;

      if (li == layers.length - 1) {
        strokePaint.shader = LinearGradient(
          colors: [
            lineColor.withValues(alpha: 0.0),
            lineColor.withValues(alpha: l.alpha),
            accent.withValues(alpha: 0.85 * play + 0.25),
            lineColor.withValues(alpha: l.alpha),
            lineColor.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.16, 0.52, 0.84, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, h));
      } else {
        strokePaint.shader = LinearGradient(
          colors: [
            lineColor.withValues(alpha: 0.0),
            lineColor.withValues(alpha: l.alpha),
            lineColor.withValues(alpha: l.alpha),
            lineColor.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.18, 0.82, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, h));
      }
      canvas.drawPath(path, strokePaint);
    }

    final dotNx = 0.24 + 0.52 * (0.5 + 0.5 * math.sin(t * 0.65));
    final dotX = dotNx * w;
    final dotY = _waveY(dotNx, cy, baseAmp, 2.35, 0.0, 1.55);
    canvas.drawCircle(
      Offset(dotX, dotY),
      10.0 + 4.0 * play,
      Paint()
        ..color = accent.withValues(alpha: 0.16 + 0.14 * play)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
    );
    canvas.drawCircle(Offset(dotX, dotY), 4.0 + 1.0 * play, Paint()..color = accent);
  }

  void _paintBars(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cy = h * 0.54;
    const count = 34;
    final step = w / count;
    final barW = (step * 0.44).clamp(2.4, 5.2);
    final maxHalf = h * 0.38;

    for (int i = 0; i < count; i++) {
      final nx = (i + 0.5) / count;
      final env = math.pow(math.sin(nx * math.pi), 0.95).toDouble();
      final v1 = 0.5 + 0.5 * math.sin(nx * 10.5 - t * 2.5 + i * 0.35);
      final v2 = 0.5 + 0.5 * math.cos(nx * 18.0 + t * 1.9);
      final touch = touchStrength > 0.01 ? math.exp(-math.pow((nx - touchX) * 6.5, 2)) * 0.55 * touchStrength : 0.0;
      final level = ((0.12 + (v1 * 0.55 + v2 * 0.45) * (0.25 + 0.75 * play) * (0.65 + 0.45 * energy) + touch) * env)
          .clamp(0.06, 1.0);

      final halfH = maxHalf * level;
      final x = i * step + (step - barW) * 0.5;
      final isPeak = level > 0.68 && play > 0.5;

      final barRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(x, cy - halfH, barW, halfH * 2),
        Radius.circular(barW * 0.5),
      );
      canvas.drawRRect(
        barRect,
        Paint()..color = isPeak ? accent.withValues(alpha: 0.92) : lineColor.withValues(alpha: 0.18 + 0.62 * level),
      );
    }
  }

  void _paintPulse(Canvas canvas, Size size) {
    final center = Offset(size.width * (0.5 + (touchX - 0.5) * 0.16 * touchStrength), size.height * 0.52);
    final maxR = math.min(size.width, size.height) * 0.46;

    for (int i = 0; i < 4; i++) {
      final phase = (t * 0.42 + i * 0.25) % 1.0;
      final r = maxR * (0.18 + 0.82 * phase);
      final alpha = (1.0 - phase) * (0.14 + 0.36 * play);
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = i == 0 ? 2.0 : 1.2
          ..color = (i == 0 ? accent : lineColor).withValues(alpha: alpha.clamp(0.0, 1.0)),
      );
    }

    final coreR = 14.0 + 6.0 * math.sin(t * 2.8) * play + 6.0 * touchStrength;
    canvas.drawCircle(
      center,
      coreR + 10,
      Paint()
        ..color = accent.withValues(alpha: 0.14 + 0.12 * play)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
    );
    canvas.drawCircle(center, coreR, Paint()..color = lineColor.withValues(alpha: 0.92));
    canvas.drawCircle(center, coreR * 0.42, Paint()..color = accent);
  }

  @override
  bool shouldRepaint(covariant _KodaVisualizerPainter old) => true;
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
      _t += dt * 7.4;
      if (mounted) setState(() {});
    });
    _ticker.muted = !widget.playing;
    _ticker.start();
  }

  @override
  void didUpdateWidget(covariant KodaMiniWaveBars oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncMiniMute();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncMiniMute();
  }

  void _syncMiniMute() {
    final shouldRun = widget.playing && TickerMode.of(context);
    if (_ticker.muted == shouldRun) {
      _ticker.muted = !shouldRun;
      if (shouldRun) _last = Duration.zero;
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.color ?? KodaPalette.of(context).lime;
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
