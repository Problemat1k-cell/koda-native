import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../theme/koda_theme.dart';

/// KODA v5.4 Flagship 120fps Full-Bleed Wave Visualizers:
/// - `liquid` («Жидкая волна» — default): Living organic metaball plasma mesh + breathing harmonic aura + stardust (Yandex Wave + Apple Siri Mesh inspired)
/// - `aurora` («Аврора»): Volumetric full-bleed northern lights curtains with shimmering luminous crests
/// - `orb` («Сфера»): Deep 3D iridescent glass/plasma sphere with Fresnel rim, dual orbital rings & bokeh sparks
/// - `bars` («Спектр»): Modern neon frequency wave with mirrored glow, smooth spline wave & peak-hold diamonds
class KodaWaveRibbon extends StatefulWidget {
  final bool playing;
  final bool active;
  final double energy; // 0.0 .. 1.0
  final String style; // 'liquid' | 'aurora' | 'orb' | 'bars'
  final Color? accentOverride;
  final double height;

  const KodaWaveRibbon({
    super.key,
    required this.playing,
    this.active = true,
    this.energy = 0.55,
    this.style = 'liquid',
    this.accentOverride,
    this.height = 240,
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
    final target = widget.playing ? widget.energy.clamp(0.35, 1.0) : 0.18;
    _smoothEnergy += (target - _smoothEnergy) * (dt * 4.2).clamp(0.0, 1.0);
    final speed = widget.playing ? (1.15 + _smoothEnergy * 1.40) : 0.34;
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
    final effectiveStyle = (widget.style == 'pulse' || widget.style == 'ribbon') ? 'liquid' : widget.style;

    return RepaintBoundary(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: CustomPaint(
          painter: switch (effectiveStyle) {
            'aurora' => _KodaAuroraCurtainsPainter(
                phase: _phase,
                energy: _smoothEnergy,
                accent: accent,
                secondary: p.text,
                isLight: p.isLight,
              ),
            'orb' => _KodaPlasmaOrbPainter(
                phase: _phase,
                energy: _smoothEnergy,
                accent: accent,
                secondary: p.text,
                isLight: p.isLight,
              ),
            'bars' => _KodaNeonSpectrumPainter(
                phase: _phase,
                energy: _smoothEnergy,
                accent: accent,
                secondary: p.text,
                isLight: p.isLight,
              ),
            _ => _KodaLiquidMeshPainter(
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

/// 1) «Жидкая волна» (`liquid`) — Living Organic Plasma Mesh + Iridescent Morphing Contours + Stardust
class _KodaLiquidMeshPainter extends CustomPainter {
  final double phase;
  final double energy;
  final Color accent;
  final Color secondary;
  final bool isLight;

  const _KodaLiquidMeshPainter({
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
    final cx = w * 0.56;
    final cy = h * 0.44;

    final hsv = HSVColor.fromColor(accent);
    final colA = accent;
    final colB = hsv.withHue((hsv.hue + 48) % 360).withSaturation((hsv.saturation * 0.95).clamp(0.50, 0.98)).toColor();
    final colC = hsv.withHue((hsv.hue + 295) % 360).withSaturation((hsv.saturation * 0.90).clamp(0.45, 0.96)).toColor();

    // 1. Deep multi-blob drifting liquid mesh across entire card
    final blobs = [
      (
        Offset(w * (0.24 + 0.16 * math.sin(phase * 0.42)), h * (0.38 + 0.16 * math.cos(phase * 0.51))),
        w * (0.52 + 0.08 * energy),
        colC.withValues(alpha: isLight ? 0.24 : 0.36),
      ),
      (
        Offset(w * (0.74 + 0.15 * math.cos(phase * 0.37)), h * (0.32 + 0.18 * math.sin(phase * 0.49))),
        w * (0.50 + 0.10 * energy),
        colA.withValues(alpha: isLight ? 0.28 : 0.40),
      ),
      (
        Offset(w * (0.52 + 0.18 * math.sin(phase * 0.58 + 1.4)), h * (0.56 + 0.14 * math.sin(phase * 0.44))),
        w * (0.44 + 0.08 * energy),
        colB.withValues(alpha: isLight ? 0.22 : 0.32),
      ),
    ];

    for (final (center, r, color) in blobs) {
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..shader = RadialGradient(
            colors: [color, color.withValues(alpha: color.a * 0.35), Colors.transparent],
            stops: const [0.0, 0.48, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: r)),
      );
    }

    // 2. Organic living Yandex-style morphing liquid core (2 overlapping translucent fluid shapes)
    final baseR = math.min(w, h) * (0.26 + energy * 0.075);
    const segs = 72;
    for (int layer = 0; layer < 2; layer++) {
      final path = Path();
      final rMul = layer == 0 ? 1.18 : 0.88;
      final dir = layer == 0 ? 1.0 : -1.28;
      final shift = layer * 1.9;
      final amp = baseR * (0.14 + energy * 0.18);

      for (int i = 0; i <= segs; i++) {
        final th = (i / segs) * math.pi * 2.0;
        final d1 = math.sin(th * 3.0 + phase * dir + shift) * 0.52;
        final d2 = math.cos(th * 5.0 - phase * (dir * 1.15) + shift) * 0.30;
        final d3 = math.sin(th * 2.0 + phase * 0.65) * 0.18;
        final r = baseR * rMul + (d1 + d2 + d3) * amp;
        final px = cx + r * math.cos(th) * 1.24;
        final py = cy + r * math.sin(th) * 0.86;
        if (i == 0) {
          path.moveTo(px, py);
        } else {
          path.lineTo(px, py);
        }
      }
      path.close();

      // Translucent iridescent plasma fill
      canvas.drawPath(
        path,
        Paint()
          ..shader = RadialGradient(
            center: Alignment(layer == 0 ? -0.35 : 0.30, -0.35),
            radius: 1.15,
            colors: layer == 0
                ? [
                    colA.withValues(alpha: isLight ? 0.30 : 0.42),
                    colB.withValues(alpha: isLight ? 0.16 : 0.24),
                    Colors.transparent,
                  ]
                : [
                    Colors.white.withValues(alpha: isLight ? 0.45 : 0.38),
                    colC.withValues(alpha: isLight ? 0.25 : 0.36),
                    colA.withValues(alpha: 0.08),
                  ],
          ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: baseR * 1.6)),
      );

      // Luminous specular silk rim
      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = layer == 0 ? 1.4 : 2.1
          ..shader = SweepGradient(
            transform: GradientRotation(phase * (layer == 0 ? 0.4 : -0.6)),
            colors: [
              colA.withValues(alpha: 0.88),
              Colors.white.withValues(alpha: isLight ? 0.40 : 0.72),
              colC.withValues(alpha: 0.72),
              colB.withValues(alpha: 0.45),
              colA.withValues(alpha: 0.88),
            ],
          ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: baseR * 1.5)),
      );
    }

    // 3. Soft drifting bokeh micro-stardust across the card
    for (int i = 0; i < 20; i++) {
      final seed = i * 1.6180339;
      final t = ((phase * (0.12 + (i % 5) * 0.03) + seed) % 1.0);
      final px = w * (0.08 + ((seed * 3.7) % 0.84)) + math.sin(phase * 0.7 + i) * 14.0;
      final py = h * (0.92 - t * 0.86);
      final env = math.sin(t * math.pi);
      final radius = (1.1 + (i % 3) * 0.95) * (0.85 + energy * 0.4);
      final col = (i % 3 == 0) ? Colors.white : (i % 2 == 0 ? colA : colB);
      canvas.drawCircle(
        Offset(px, py),
        radius,
        Paint()..color = col.withValues(alpha: (env * (0.35 + energy * 0.45)).clamp(0.0, 0.85)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _KodaLiquidMeshPainter old) =>
      old.phase != phase || old.energy != energy || old.accent != accent;
}

/// 2) «Аврора» (`aurora`) — Full-Bleed Volumetric Northern Lights Curtains
class _KodaAuroraCurtainsPainter extends CustomPainter {
  final double phase;
  final double energy;
  final Color accent;
  final Color secondary;
  final bool isLight;

  const _KodaAuroraCurtainsPainter({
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
    final cy = h * 0.48;

    final hsv = HSVColor.fromColor(accent);
    final shiftA = hsv.withHue((hsv.hue + 52) % 360).withSaturation((hsv.saturation * 0.92).clamp(0.45, 0.96)).toColor();
    final shiftB = hsv.withHue((hsv.hue + 300) % 360).withSaturation((hsv.saturation * 0.88).clamp(0.42, 0.94)).toColor();

    // Soft atmospheric backdrop blooms
    for (final (ox, oy, r, col) in [
      (w * (0.25 + 0.14 * math.sin(phase * 0.45)), h * 0.35, w * 0.46, accent.withValues(alpha: isLight ? 0.22 : 0.30)),
      (w * (0.76 + 0.12 * math.cos(phase * 0.39)), h * 0.42, w * 0.44, shiftA.withValues(alpha: isLight ? 0.18 : 0.26)),
      (w * (0.50 + 0.16 * math.sin(phase * 0.62)), h * 0.60, w * 0.40, shiftB.withValues(alpha: isLight ? 0.16 : 0.22)),
    ]) {
      canvas.drawCircle(
        Offset(ox, oy),
        r,
        Paint()
          ..shader = RadialGradient(colors: [col, Colors.transparent])
              .createShader(Rect.fromCircle(center: Offset(ox, oy), radius: r)),
      );
    }

    final ampBase = h * (0.14 + energy * 0.22);
    const steps = 68;
    final layers = [
      (color: shiftB, freq: 1.4, speed: 0.78, offset: 0.0, alpha: 0.48, stroke: 1.5, fillAlpha: 0.18),
      (color: shiftA, freq: 2.0, speed: 1.12, offset: 1.8, alpha: 0.72, stroke: 2.0, fillAlpha: 0.22),
      (color: accent, freq: 2.6, speed: 1.42, offset: 3.3, alpha: 0.98, stroke: 2.6, fillAlpha: 0.26),
    ];

    for (final layer in layers) {
      final path = Path();
      final fill = Path();
      for (int i = 0; i <= steps; i++) {
        final nx = i / steps;
        final x = nx * w;
        final env = math.pow(math.sin(nx * math.pi), 1.05).toDouble();
        final w1 = math.sin(nx * math.pi * 2 * layer.freq + phase * layer.speed + layer.offset);
        final w2 = 0.48 * math.cos(nx * math.pi * 3.4 - phase * (layer.speed * 0.72) + layer.offset);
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
              layer.color.withValues(alpha: layer.fillAlpha * (0.65 + 0.45 * energy)),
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
              Colors.white.withValues(alpha: isLight ? 0.40 : 0.82),
              layer.color.withValues(alpha: layer.alpha),
              layer.color.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.20, 0.50, 0.80, 1.0],
          ).createShader(Rect.fromLTWH(0, 0, w, h)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _KodaAuroraCurtainsPainter old) =>
      old.phase != phase || old.energy != energy || old.accent != accent;
}

/// 3) «Сфера» (`orb`) — 3D Iridescent Plasma Sphere + Dual Tilted Orbital Rings + Sparks
class _KodaPlasmaOrbPainter extends CustomPainter {
  final double phase;
  final double energy;
  final Color accent;
  final Color secondary;
  final bool isLight;

  const _KodaPlasmaOrbPainter({
    required this.phase,
    required this.energy,
    required this.accent,
    required this.secondary,
    required this.isLight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.56, size.height * 0.44);
    final baseR = math.min(size.width, size.height) * (0.24 + energy * 0.055);

    final hsv = HSVColor.fromColor(accent);
    final altColor = hsv.withHue((hsv.hue + 56) % 360).withSaturation((hsv.saturation * 0.92).clamp(0.45, 0.96)).toColor();

    // Wide nebula halo
    canvas.drawCircle(
      center,
      baseR * 2.4,
      Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: isLight ? 0.26 : 0.34),
            altColor.withValues(alpha: isLight ? 0.12 : 0.18),
            Colors.transparent,
          ],
          stops: const [0.0, 0.48, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: baseR * 2.4)),
    );

    // 2 tilted luminous orbital rings around the sphere
    for (int rIdx = 0; rIdx < 2; rIdx++) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate((rIdx == 0 ? 0.34 : -0.42) + math.sin(phase * 0.35 + rIdx) * 0.12);
      final oval = Rect.fromCenter(
        center: Offset.zero,
        width: baseR * (3.1 + rIdx * 0.45),
        height: baseR * (1.05 + rIdx * 0.22),
      );
      canvas.drawOval(
        oval,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = rIdx == 0 ? 1.7 : 1.2
          ..shader = SweepGradient(
            transform: GradientRotation(phase * (rIdx == 0 ? 0.8 : -0.65)),
            colors: [
              Colors.transparent,
              (rIdx == 0 ? accent : altColor).withValues(alpha: 0.85),
              Colors.white.withValues(alpha: 0.72),
              Colors.transparent,
            ],
          ).createShader(oval),
      );
      canvas.restore();
    }

    // 3D morphing sphere body
    const segments = 72;
    final orbPath = Path();
    final amp = baseR * (0.06 + energy * 0.10);
    for (int i = 0; i <= segments; i++) {
      final theta = (i / segments) * math.pi * 2.0;
      final deform = math.sin(theta * 3.0 + phase) * 0.6 + math.cos(theta * 5.0 - phase * 1.3) * 0.4;
      final r = baseR + deform * amp;
      final x = center.dx + r * math.cos(theta);
      final y = center.dy + r * math.sin(theta);
      if (i == 0) {
        orbPath.moveTo(x, y);
      } else {
        orbPath.lineTo(x, y);
      }
    }
    orbPath.close();

    canvas.drawPath(
      orbPath,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.34, -0.36),
          radius: 1.05,
          colors: [
            Colors.white.withValues(alpha: isLight ? 0.82 : 0.90),
            accent.withValues(alpha: 0.92),
            altColor.withValues(alpha: 0.75),
            Colors.black.withValues(alpha: isLight ? 0.10 : 0.62),
          ],
          stops: const [0.0, 0.30, 0.68, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: baseR * 1.2)),
    );

    // 18 orbiting micro-sparks
    for (int i = 0; i < 18; i++) {
      final a = phase * (0.45 + (i % 4) * 0.14) + i * (math.pi * 2 / 18);
      final orbitX = baseR * (1.35 + (i % 3) * 0.28 + energy * 0.20);
      final orbitY = baseR * (0.62 + (i % 2) * 0.32);
      final tilt = i.isEven ? 0.36 : -0.44;
      final rawX = orbitX * math.cos(a);
      final rawY = orbitY * math.sin(a);
      final rx = rawX * math.cos(tilt) - rawY * math.sin(tilt);
      final ry = rawX * math.sin(tilt) + rawY * math.cos(tilt);
      final depth = 0.5 + 0.5 * math.sin(a);
      final dotR = (1.1 + depth * 2.0) * (0.85 + energy * 0.35);
      canvas.drawCircle(
        Offset(center.dx + rx, center.dy + ry),
        dotR,
        Paint()..color = (i % 3 == 0 ? secondary : accent).withValues(alpha: 0.24 + depth * 0.70),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _KodaPlasmaOrbPainter old) =>
      old.phase != phase || old.energy != energy || old.accent != accent;
}

/// 4) «Спектр» (`bars`) — Redesigned Luminous Neon Frequency Spectrum (NO dull flat dots!)
class _KodaNeonSpectrumPainter extends CustomPainter {
  final double phase;
  final double energy;
  final Color accent;
  final Color secondary;
  final bool isLight;

  const _KodaNeonSpectrumPainter({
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
    final cy = h * 0.47;

    final hsv = HSVColor.fromColor(accent);
    final alt = hsv.withHue((hsv.hue + 48) % 360).withSaturation((hsv.saturation * 0.92).clamp(0.45, 0.96)).toColor();

    // Rich neon bass glow behind spectrum
    canvas.drawCircle(
      Offset(w * 0.5, cy),
      w * 0.45,
      Paint()
        ..shader = RadialGradient(
          colors: [
            accent.withValues(alpha: (isLight ? 0.20 : 0.28) * (0.5 + energy * 0.7)),
            alt.withValues(alpha: isLight ? 0.10 : 0.14),
            Colors.transparent,
          ],
          stops: const [0.0, 0.50, 1.0],
        ).createShader(Rect.fromCircle(center: Offset(w * 0.5, cy), radius: w * 0.45)),
    );

    // Smooth luminous harmonic silk wave weaving behind the bars
    final wavePath = Path();
    const waveSteps = 56;
    for (int i = 0; i <= waveSteps; i++) {
      final nx = i / waveSteps;
      final env = math.sin(nx * math.pi);
      final wy = cy + math.sin(nx * math.pi * 4.0 + phase * 2.2) * h * (0.10 + energy * 0.16) * env;
      if (i == 0) {
        wavePath.moveTo(nx * w, wy);
      } else {
        wavePath.lineTo(nx * w, wy);
      }
    }
    canvas.drawPath(
      wavePath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0
        ..color = alt.withValues(alpha: 0.42),
    );

    // 32 vibrant mirror-glow neon frequency bars
    const barCount = 32;
    final usableW = w - 32.0;
    final step = usableW / barCount;
    final barW = (step * 0.56).clamp(3.2, 6.4);

    for (int i = 0; i < barCount; i++) {
      final nx = (i + 0.5) / barCount;
      final env = math.pow(math.sin(nx * math.pi), 0.72).toDouble();
      final wave = 0.34 +
          0.38 * (0.5 + 0.5 * math.sin(phase * 2.8 + i * 0.46)) +
          0.28 * (0.5 + 0.5 * math.cos(phase * 4.1 - i * 0.84));
      final barH = (h * (0.14 + energy * 0.52) * env * wave).clamp(8.0, h * 0.58);
      final x = 16.0 + i * step + (step - barW) * 0.5;
      final topY = cy - barH * 0.52;

      final barRect = Rect.fromLTWH(x, topY, barW, barH);
      canvas.drawRRect(
        RRect.fromRectAndRadius(barRect, Radius.circular(barW * 0.5)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.white.withValues(alpha: isLight ? 0.65 : 0.92),
              accent.withValues(alpha: 0.96),
              alt.withValues(alpha: 0.72),
            ],
            stops: const [0.0, 0.38, 1.0],
          ).createShader(barRect),
      );

      // Floating glowing peak-hold dot above active bars
      if (barH > h * 0.22) {
        final capY = (topY - 7.0).clamp(12.0, h);
        canvas.drawCircle(
          Offset(x + barW * 0.5, capY),
          barW * 0.44,
          Paint()..color = accent.withValues(alpha: 0.85),
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant _KodaNeonSpectrumPainter old) =>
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
