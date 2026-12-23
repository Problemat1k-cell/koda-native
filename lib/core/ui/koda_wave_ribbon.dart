import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../theme/koda_theme.dart';

/// KODA v5.3 Next-Gen 120fps Audio-Reactive Wave Visualizers:
/// - `aurora` («Аврора»): Living luminous liquid-plasma ribbons & drifting nebula mesh
/// - `orb` («Сфера»): 3D-like harmonic plasma orb with Fourier wave contour & orbiting micro-sparks
/// - `ribbon` («Лента»): Signature multi-strand KODA neon silk waves
/// - `bars` («Спектр»): Mirror-symmetric spectrum bars with floating peak-hold caps
/// Automatically mutes its Ticker when offscreen or inactive for zero wasted battery.
class KodaWaveRibbon extends StatefulWidget {
  final bool playing;
  final bool active;
  final double energy; // 0.0 .. 1.0
  final String style; // 'aurora' | 'orb' | 'ribbon' | 'bars'
  final Color? accentOverride;
  final double height;

  const KodaWaveRibbon({
    super.key,
    required this.playing,
    this.active = true,
    this.energy = 0.55,
    this.style = 'aurora',
    this.accentOverride,
    this.height = 176,
  });

  @override
  State<KodaWaveRibbon> createState() => _KodaWaveRibbonState();
}

class _KodaWaveRibbonState extends State<KodaWaveRibbon> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _phase = 0.0;
  double _smoothEnergy = 0.35;
  Duration _last = Duration.zero;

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
    final target = widget.playing ? widget.energy.clamp(0.28, 1.0) : 0.16;
    _smoothEnergy += (target - _smoothEnergy) * (dt * 4.5).clamp(0.0, 1.0);
    final speed = widget.playing ? (1.25 + _smoothEnergy * 1.45) : 0.36;
    _phase += dt * speed;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final accent = widget.accentOverride ?? p.lime;
    final effectiveStyle = widget.style == 'pulse' ? 'aurora' : widget.style;

    return RepaintBoundary(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: CustomPaint(
          painter: switch (effectiveStyle) {
            'bars' => _KodaSpectrumBarsPainter(
                phase: _phase,
                energy: _smoothEnergy,
                accent: accent,
                secondary: p.text,
                isLight: p.isLight,
              ),
            'orb' => _KodaHarmonicOrbPainter(
                phase: _phase,
                energy: _smoothEnergy,
                accent: accent,
                secondary: p.text,
                isLight: p.isLight,
              ),
            'ribbon' => _KodaWaveRibbonPainter(
                phase: _phase,
                energy: _smoothEnergy,
                accent: accent,
                secondary: p.text,
                isLight: p.isLight,
              ),
            _ => _KodaAuroraPlasmaPainter(
                phase: _phase,
                energy: _smoothEnergy,
                accent: accent,
                secondary: p.text,
                isLight: p.isLight,
              ),
          },
        ),
      ),
    );
  }
}

/// 1) «Аврора» — Living Liquid-Plasma Aurora Mesh + Luminous Silk Interference Curtains
class _KodaAuroraPlasmaPainter extends CustomPainter {
  final double phase;
  final double energy;
  final Color accent;
  final Color secondary;
  final bool isLight;

  const _KodaAuroraPlasmaPainter({
    required this.phase,
    required this.energy,
    required this.accent,
    required this.secondary,
    required this.isLight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cy = h * 0.52;

    final hsv = HSVColor.fromColor(accent);
    final hueShiftA = hsv.withHue((hsv.hue + 48) % 360).withSaturation((hsv.saturation * 0.92).clamp(0.45, 0.95)).toColor();
    final hueShiftB = hsv.withHue((hsv.hue + 305) % 360).withSaturation((hsv.saturation * 0.85).clamp(0.40, 0.92)).toColor();

    final blobs = [
      (
        Offset(w * (0.28 + 0.16 * math.sin(phase * 0.52)), cy + h * 0.14 * math.cos(phase * 0.68)),
        w * (0.34 + 0.06 * energy),
        accent.withValues(alpha: isLight ? 0.22 : 0.26),
      ),
      (
        Offset(w * (0.72 + 0.14 * math.cos(phase * 0.44)), cy - h * 0.12 * math.sin(phase * 0.61)),
        w * (0.32 + 0.05 * energy),
        hueShiftA.withValues(alpha: isLight ? 0.18 : 0.22),
      ),
      (
        Offset(w * (0.50 + 0.18 * math.sin(phase * 0.71 + 1.3)), cy + h * 0.08 * math.sin(phase * 0.53)),
        w * (0.28 + 0.05 * energy),
        hueShiftB.withValues(alpha: isLight ? 0.15 : 0.18),
      ),
    ];

    for (final (center, radius, col) in blobs) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [col, col.withValues(alpha: 0.0)],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }

    final ampBase = h * (0.13 + energy * 0.22);
    const steps = 64;
    final layers = [
      (color: hueShiftB, freq: 1.5, speed: 0.82, offset: 0.0, alpha: 0.40, stroke: 1.4, fillAlpha: 0.12),
      (color: hueShiftA, freq: 2.2, speed: 1.15, offset: 1.7, alpha: 0.65, stroke: 1.8, fillAlpha: 0.16),
      (color: accent, freq: 2.8, speed: 1.45, offset: 3.1, alpha: 0.96, stroke: 2.3, fillAlpha: 0.20),
    ];

    for (final layer in layers) {
      final path = Path();
      final fill = Path();
      for (int i = 0; i <= steps; i++) {
        final nx = i / steps;
        final x = nx * w;
        final env = math.pow(math.sin(nx * math.pi), 1.35).toDouble();
        final w1 = math.sin(nx * math.pi * 2 * layer.freq + phase * layer.speed + layer.offset);
        final w2 = 0.45 * math.cos(nx * math.pi * 3.6 - phase * (layer.speed * 0.72) + layer.offset);
        final y = cy + (w1 + w2) * ampBase * env;
        if (i == 0) {
          path.moveTo(x, y);
          fill.moveTo(x, h);
          fill.lineTo(x, y);
        } else {
          path.lineTo(x, y);
          fill.lineTo(x, y);
        }
      }
      fill.lineTo(w, h);
      fill.close();

      canvas.drawPath(
        fill,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              layer.color.withValues(alpha: layer.fillAlpha * (0.6 + 0.5 * energy)),
              layer.color.withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromLTWH(0, cy - ampBase, w, h)),
      );

      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = layer.stroke
          ..shader = LinearGradient(
            colors: [
              layer.color.withValues(alpha: 0.0),
              layer.color.withValues(alpha: layer.alpha),
              secondary.withValues(alpha: isLight ? 0.25 : 0.70),
              layer.color.withValues(alpha: layer.alpha),
              layer.color.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.22, 0.50, 0.78, 1.0],
          ).createShader(Rect.fromLTWH(0, 0, w, h)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _KodaAuroraPlasmaPainter old) =>
      old.phase != phase || old.energy != energy || old.accent != accent;
}

/// 2) «Сфера» — 3D-like Harmonic Plasma Orb with Fourier Morphing Rim & Orbiting Sparks
class _KodaHarmonicOrbPainter extends CustomPainter {
  final double phase;
  final double energy;
  final Color accent;
  final Color secondary;
  final bool isLight;

  const _KodaHarmonicOrbPainter({
    required this.phase,
    required this.energy,
    required this.accent,
    required this.secondary,
    required this.isLight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.5);
    final baseR = math.min(size.width, size.height) * (0.31 + energy * 0.06);

    final hsv = HSVColor.fromColor(accent);
    final altColor = hsv.withHue((hsv.hue + 56) % 360).withSaturation((hsv.saturation * 0.9).clamp(0.45, 0.95)).toColor();

    canvas.drawCircle(
      center,
      baseR * 1.95,
      Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: isLight ? 0.24 : 0.30),
            altColor.withValues(alpha: isLight ? 0.10 : 0.14),
            Colors.transparent,
          ],
          stops: const [0.0, 0.45, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: baseR * 1.95)),
    );

    const segments = 72;
    for (int ring = 0; ring < 3; ring++) {
      final path = Path();
      final rScale = 1.18 - ring * 0.14;
      final amp = baseR * (0.08 + energy * 0.13) * (1.0 - ring * 0.2);
      final freqA = 3.0 + ring;
      final freqB = 5.0 - ring;
      final speedDir = ring.isEven ? 1.0 : -1.2;

      for (int i = 0; i <= segments; i++) {
        final theta = (i / segments) * math.pi * 2.0;
        final deform = math.sin(theta * freqA + phase * speedDir + ring * 1.3) * 0.62 +
            math.cos(theta * freqB - phase * (speedDir * 1.35)) * 0.38;
        final r = baseR * rScale + deform * amp;
        final x = center.dx + r * math.cos(theta);
        final y = center.dy + r * math.sin(theta);
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      path.close();

      if (ring == 2) {
        canvas.drawPath(
          path,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(-0.32, -0.34),
              radius: 1.05,
              colors: [
                Colors.white.withValues(alpha: isLight ? 0.72 : 0.82),
                accent.withValues(alpha: 0.90),
                altColor.withValues(alpha: 0.68),
                Colors.black.withValues(alpha: isLight ? 0.10 : 0.55),
              ],
              stops: const [0.0, 0.32, 0.70, 1.0],
            ).createShader(Rect.fromCircle(center: center, radius: baseR * 1.2)),
        );
      } else {
        canvas.drawPath(
          path,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = ring == 0 ? 1.35 : 1.9
            ..color = (ring == 0 ? altColor : accent).withValues(alpha: ring == 0 ? 0.45 : 0.78),
        );
      }
    }

    for (int i = 0; i < 16; i++) {
      final a = phase * (0.45 + (i % 4) * 0.14) + i * (math.pi * 2 / 16);
      final orbitX = baseR * (1.32 + (i % 3) * 0.24 + energy * 0.18);
      final orbitY = baseR * (0.68 + (i % 2) * 0.34);
      final tilt = (i.isEven ? 0.38 : -0.44);
      final rawX = orbitX * math.cos(a);
      final rawY = orbitY * math.sin(a);
      final rx = rawX * math.cos(tilt) - rawY * math.sin(tilt);
      final ry = rawX * math.sin(tilt) + rawY * math.cos(tilt);
      final depth = 0.5 + 0.5 * math.sin(a);
      final dotR = (1.1 + depth * 1.8) * (0.85 + energy * 0.35);
      canvas.drawCircle(
        Offset(center.dx + rx, center.dy + ry),
        dotR,
        Paint()..color = (i % 3 == 0 ? secondary : accent).withValues(alpha: 0.22 + depth * 0.68),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _KodaHarmonicOrbPainter old) =>
      old.phase != phase || old.energy != energy || old.accent != accent;
}

/// 3) «Лента» — Signature KODA Multi-Strand Silk Ribbon
class _KodaWaveRibbonPainter extends CustomPainter {
  final double phase;
  final double energy;
  final Color accent;
  final Color secondary;
  final bool isLight;

  const _KodaWaveRibbonPainter({
    required this.phase,
    required this.energy,
    required this.accent,
    required this.secondary,
    required this.isLight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cy = h * 0.52;
    final amp = h * (0.11 + energy * 0.23);

    final haloPaint = Paint()
      ..shader = RadialGradient(
        center: Alignment.center,
        radius: 0.68,
        colors: [
          accent.withValues(alpha: (isLight ? 0.12 : 0.18) * (0.4 + energy)),
          accent.withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRect(Rect.fromLTWH(0, 0, w, h), haloPaint);

    const strands = 4;
    const steps = 68;
    for (int s = 0; s < strands; s++) {
      final path = Path();
      final isHero = s == 1;
      final f1 = 1.55 + s * 0.34;
      final f2 = 3.1 + s * 0.46;
      final pShift = s * 1.12;
      final strandAmp = amp * (isHero ? 1.0 : (0.64 - s * 0.07));

      for (int i = 0; i <= steps; i++) {
        final nx = i / steps;
        final x = nx * w;
        final env = math.pow(math.sin(nx * math.pi), 1.45).toDouble();
        final y = cy +
            (math.sin(nx * math.pi * 2 * f1 + phase + pShift) * 0.68 +
                    math.sin(nx * math.pi * 2 * f2 - phase * 1.38 + pShift) * 0.32) *
                strandAmp *
                env;
        if (i == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }

      final alpha = isHero ? 0.96 : (0.28 + (strands - s) * 0.09);
      final paint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = isHero ? 2.6 : 1.25
        ..shader = LinearGradient(
          colors: [
            accent.withValues(alpha: 0.0),
            (isHero ? accent : secondary).withValues(alpha: alpha),
            accent.withValues(alpha: isHero ? 1.0 : alpha * 0.8),
            accent.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 0.24, 0.76, 1.0],
        ).createShader(Rect.fromLTWH(0, 0, w, h));

      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _KodaWaveRibbonPainter old) =>
      old.phase != phase || old.energy != energy || old.accent != accent;
}

/// 4) «Спектр» — Symmetric Spectrum Equalizer with Peak-Hold Floating Caps
class _KodaSpectrumBarsPainter extends CustomPainter {
  final double phase;
  final double energy;
  final Color accent;
  final Color secondary;
  final bool isLight;

  const _KodaSpectrumBarsPainter({
    required this.phase,
    required this.energy,
    required this.accent,
    required this.secondary,
    required this.isLight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final cy = h * 0.52;
    const barCount = 30;
    final step = w / (barCount + 2);
    final barW = (step * 0.50).clamp(3.0, 6.2);

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 0.62,
          colors: [accent.withValues(alpha: isLight ? 0.12 : 0.16), Colors.transparent],
        ).createShader(Rect.fromLTWH(0, 0, w, h)),
    );

    for (int i = 0; i < barCount; i++) {
      final nx = (i + 1) / (barCount + 1);
      final env = math.pow(math.sin(nx * math.pi), 0.85).toDouble();
      final wave = 0.5 +
          0.32 * math.sin(phase * 2.5 + i * 0.52) +
          0.18 * math.cos(phase * 3.7 - i * 0.92);
      final barH = (h * (0.10 + energy * 0.64) * env * wave).clamp(6.0, h * 0.78);
      final x = (i + 1.5) * step - barW * 0.5;
      final topY = cy - barH * 0.5;
      final centerBias = 1.0 - (nx - 0.5).abs() * 1.4;

      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(x, topY, barW, barH), Radius.circular(barW * 0.5)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              accent.withValues(alpha: (0.45 + 0.55 * centerBias).clamp(0.25, 1.0)),
              secondary.withValues(alpha: isLight ? 0.22 : 0.45),
              accent.withValues(alpha: (0.45 + 0.55 * centerBias).clamp(0.25, 1.0)),
            ],
          ).createShader(Rect.fromLTWH(x, topY, barW, barH)),
      );

      if (barH > h * 0.24) {
        final capY = (topY - 5.5).clamp(4.0, h);
        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromLTWH(x, capY, barW, 2.4), Radius.circular(barW * 0.5)),
          Paint()..color = accent.withValues(alpha: 0.78),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _KodaSpectrumBarsPainter old) =>
      old.phase != phase || old.energy != energy || old.accent != accent;
}

class KodaMiniWaveBars extends StatefulWidget {
  final bool playing;
  final Color color;
  final double height;

  const KodaMiniWaveBars({
    super.key,
    required this.playing,
    this.color = kKodaLime,
    this.height = 14,
  });

  @override
  State<KodaMiniWaveBars> createState() => _KodaMiniWaveBarsState();
}

class _KodaMiniWaveBarsState extends State<KodaMiniWaveBars> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  double _t = 0.0;
  Duration _last = Duration.zero;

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
    return SizedBox(
      width: 14,
      height: widget.height,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(3, (i) {
          final frac = widget.playing ? (0.30 + 0.70 * (0.5 + 0.5 * math.sin(_t + i * 1.65))) : 0.28;
          return Container(
            width: 2.6,
            height: (widget.height * frac).clamp(3.0, widget.height),
            decoration: BoxDecoration(color: widget.color, borderRadius: BorderRadius.circular(2)),
          );
        }),
      ),
    );
  }
}
