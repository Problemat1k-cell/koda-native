import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../theme/koda_theme.dart';

/// KODA v5.5 Flagship Borderless 120fps Wave Visualizers:
/// - `matrix` («Матрица» — DEFAULT): Mesmerizing generative 3D kinetic dot-matrix wave spanning edge-to-edge
///   with luminous wave crests, depth scaling & seamless fade into pure OLED background.
/// - `nebula` («Туманность»): Ultra-soft borderless volumetric nebula clouds with zero outlines.
/// - `silk` («Шёлк»): Flowing Spatial Audio luminous silk contour waves.
/// - `orb` («Сфера»): Clean 3D iridescent plasma sphere with dual orbital rings.
class KodaWaveRibbon extends StatefulWidget {
  final bool playing;
  final bool active;
  final double energy; // 0.0 .. 1.0
  final String style; // 'matrix' | 'nebula' | 'silk' | 'orb'
  final Color? accentOverride;
  final double height;

  const KodaWaveRibbon({
    super.key,
    required this.playing,
    this.active = true,
    this.energy = 0.55,
    this.style = 'matrix',
    this.accentOverride,
    this.height = 280,
  });

  @override
  State<KodaWaveRibbon> createState() => _KodaWaveRibbonState();
}

class _KodaWaveRibbonState extends State<KodaWaveRibbon>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  late final Ticker _ticker;
  double _phase = 0.0;
  double _smoothEnergy = 0.38;
  Duration _last = Duration.zero;
  Duration _lastPaint = Duration.zero;
  bool _appResumed = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _ticker = createTicker(_onTick);
    _ticker.muted = !widget.active;
    _ticker.start();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    final resumed = state == AppLifecycleState.resumed;
    if (_appResumed != resumed) {
      _appResumed = resumed;
      _syncTickerMute();
    }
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
    final shouldRun = widget.active && _appResumed && TickerMode.of(context);
    if (_ticker.muted == shouldRun) {
      _ticker.muted = !shouldRun;
      if (shouldRun) {
        _last = Duration.zero;
        _lastPaint = Duration.zero;
      }
    }
  }

  void _onTick(Duration elapsed) {
    // Thermal guard: throttle repaint to ~38fps when playing & ~16fps when paused (vs 120Hz ProMotion burn!)
    final minFrameUs = widget.playing ? 26000 : 62000;
    if (_lastPaint != Duration.zero && (elapsed - _lastPaint).inMicroseconds < minFrameUs) {
      return;
    }
    _lastPaint = elapsed;

    final dt = _last == Duration.zero
        ? 0.026
        : ((elapsed - _last).inMicroseconds / 1000000.0).clamp(0.004, 0.08);
    _last = elapsed;
    final target = widget.playing ? widget.energy.clamp(0.40, 1.0) : 0.22;
    _smoothEnergy += (target - _smoothEnergy) * (dt * 4.0).clamp(0.0, 1.0);
    final speed = widget.playing ? (1.25 + _smoothEnergy * 1.45) : 0.42;
    _phase += dt * speed;
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _ticker.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final accent = widget.accentOverride ?? p.lime;
    final effectiveStyle = switch (widget.style) {
      'matrix' || 'nebula' || 'silk' || 'orb' => widget.style,
      'liquid' => 'nebula',
      'aurora' => 'silk',
      _ => 'matrix',
    };

    return RepaintBoundary(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: CustomPaint(
          painter: switch (effectiveStyle) {
            'nebula' => _KodaVolumetricNebulaPainter(
                phase: _phase,
                energy: _smoothEnergy,
                accent: accent,
                secondary: p.text,
                isLight: p.isLight,
              ),
            'silk' => _KodaSilkWavesPainter(
                phase: _phase,
                energy: _smoothEnergy,
                accent: accent,
                secondary: p.text,
                isLight: p.isLight,
              ),
            'orb' => _KodaOrbitalSpherePainter(
                phase: _phase,
                energy: _smoothEnergy,
                accent: accent,
                secondary: p.text,
                isLight: p.isLight,
              ),
            _ => _KodaKineticMatrixPainter(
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

/// 1) «Матрица» (`matrix` — FLAGSHIP DEFAULT):
/// Borderless 3D kinetic halftone dot-matrix wave undulating edge-to-edge on pure OLED canvas.
/// Inspired by Nothing OS / Apple Acoustic Matrix — crisp luminous dots that brighten & bloom at wave crests!
class _KodaKineticMatrixPainter extends CustomPainter {
  final double phase;
  final double energy;
  final Color accent;
  final Color secondary;
  final bool isLight;

  const _KodaKineticMatrixPainter({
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
    final cy = h * 0.50;

    // Detect monochrome accent (white on dark or black on light) to apply cool ice-silver sheen
    final isMono = (accent.r - accent.g).abs() < 0.06 && (accent.g - accent.b).abs() < 0.06;
    final Color crestColor = isMono
        ? (isLight ? const Color(0xFF1E293B) : const Color(0xFFD6ECFF))
        : accent;
    final Color coreHighlight = isLight ? const Color(0xFF090A0D) : Colors.white;

    // Subtle atmospheric ambient glow behind the wave spine (fades smoothly into pure black)
    final glowCenter = Offset(w * (0.50 + 0.14 * math.sin(phase * 0.45)), cy);
    canvas.drawCircle(
      glowCenter,
      w * 0.48,
      Paint()
        ..shader = RadialGradient(
          colors: [
            crestColor.withValues(alpha: (isLight ? 0.10 : 0.16) * (0.55 + energy * 0.65)),
            crestColor.withValues(alpha: 0.0),
          ],
          stops: const [0.0, 1.0],
        ).createShader(Rect.fromCircle(center: glowCenter, radius: w * 0.48)),
    );

    // Generative 2D dot grid warped by 2 intersecting 3D wave surfaces!
    const int cols = 34;
    const int rows = 12;
    final double dx = w / (cols - 1);
    final double bandH = h * 0.68;
    final double dy = bandH / (rows - 1);
    final double startY = cy - bandH * 0.5;
    final double amp = h * (0.13 + energy * 0.16);

    final Paint dotPaint = Paint()..style = PaintingStyle.fill;

    for (int r = 0; r < rows; r++) {
      final double nr = r / (rows - 1); // 0..1 top to bottom
      final double depthFactor = 0.55 + 0.45 * math.sin(nr * math.pi);
      // Row-level vertical fade so top & bottom dissolve seamlessly into black
      final double rowFade = math.pow(math.sin(nr * math.pi), 0.72).toDouble();

      for (int c = 0; c < cols; c++) {
        final double nc = c / (cols - 1); // 0..1 left to right
        final double edgeFade = math.pow(math.sin(nc * math.pi), 0.35).toDouble();

        // Dual traveling harmonic wave interference
        final double w1 = math.sin(nc * math.pi * 2.5 - phase * 1.15 + nr * 2.1);
        final double w2 = math.cos(nc * math.pi * 4.2 + phase * 0.85 - nr * 3.2) * 0.52;
        final double w3 = math.sin((nc * 1.6 + nr * 1.4) * math.pi * 2.0 + phase * 0.60) * 0.28;
        final double combined = (w1 + w2 + w3) / 1.80; // roughly -1..1

        // Ribbon spine concentration (dots near the dynamic wave spine shine brightest!)
        final double spineY = 0.5 + 0.24 * math.sin(nc * math.pi * 2.1 - phase * 0.95) +
            0.12 * math.cos(nc * math.pi * 3.6 + phase * 0.72);
        final double distToSpine = (nr - spineY).abs();
        final double crest = math.exp(-distToSpine * distToSpine * 19.0);

        final double x = c * dx;
        final double y = startY + r * dy + combined * amp * (0.45 + 0.55 * crest);

        // Dot radius scales organically with wave crest + energy
        final double intensity = (crest * 0.78 + (combined * 0.5 + 0.5) * 0.22).clamp(0.0, 1.0);
        final double radius = (0.75 + intensity * (1.85 + energy * 0.85)) * depthFactor;
        final double alpha = ((0.08 + intensity * (0.86 + energy * 0.14)) * rowFade * edgeFade).clamp(0.0, 0.98);

        if (alpha < 0.05) continue;

        final Color dotColor = Color.lerp(crestColor, coreHighlight, (intensity * intensity).clamp(0.0, 0.85))!;
        dotPaint.color = dotColor.withValues(alpha: alpha);
        canvas.drawCircle(Offset(x, y), radius, dotPaint);

        // Soft bloom halo on brightest crest peaks
        if (intensity > 0.80 && !isLight) {
          dotPaint.color = crestColor.withValues(alpha: (alpha * 0.22).clamp(0.0, 0.28));
          canvas.drawCircle(Offset(x, y), radius * 2.4, dotPaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _KodaKineticMatrixPainter old) =>
      old.phase != phase || old.energy != energy || old.accent != accent;
}

/// 2) «Туманность» (`nebula`) — Borderless Soft Volumetric Nebula Cloud (ZERO hard outlines!)
class _KodaVolumetricNebulaPainter extends CustomPainter {
  final double phase;
  final double energy;
  final Color accent;
  final Color secondary;
  final bool isLight;

  const _KodaVolumetricNebulaPainter({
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
    final isMono = (accent.r - accent.g).abs() < 0.06 && (accent.g - accent.b).abs() < 0.06;

    final Color c1;
    final Color c2;
    final Color c3;
    if (isMono) {
      // Rich editorial violet + crimson + warm amber (matching the approved Nebula mockup!)
      c1 = const Color(0xFF7C3AED);
      c2 = const Color(0xFFE11D48);
      c3 = const Color(0xFFF59E0B);
    } else {
      final hsv = HSVColor.fromColor(accent);
      c1 = accent;
      c2 = hsv.withHue((hsv.hue + 44) % 360).withSaturation((hsv.saturation * 0.94).clamp(0.45, 0.96)).toColor();
      c3 = hsv.withHue((hsv.hue + 305) % 360).withSaturation((hsv.saturation * 0.90).clamp(0.42, 0.94)).toColor();
    }

    final clouds = [
      (
        Offset(w * (0.42 + 0.14 * math.sin(phase * 0.42)), h * (0.42 + 0.12 * math.cos(phase * 0.51))),
        w * (0.44 + 0.08 * energy),
        c1.withValues(alpha: isLight ? 0.34 : 0.56),
      ),
      (
        Offset(w * (0.62 + 0.13 * math.cos(phase * 0.38)), h * (0.38 + 0.14 * math.sin(phase * 0.47))),
        w * (0.40 + 0.09 * energy),
        c2.withValues(alpha: isLight ? 0.30 : 0.52),
      ),
      (
        Offset(w * (0.56 + 0.15 * math.sin(phase * 0.56 + 1.5)), h * (0.58 + 0.10 * math.cos(phase * 0.43))),
        w * (0.36 + 0.08 * energy),
        c3.withValues(alpha: isLight ? 0.28 : 0.48),
      ),
      (
        Offset(w * (0.48 + 0.10 * math.cos(phase * 0.62)), h * (0.48 + 0.08 * math.sin(phase * 0.58))),
        w * (0.24 + 0.06 * energy),
        Colors.white.withValues(alpha: isLight ? 0.16 : 0.20),
      ),
    ];

    for (final (center, radius, color) in clouds) {
      canvas.drawCircle(
        center,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              color,
              color.withValues(alpha: color.a * 0.42),
              color.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.46, 1.0],
          ).createShader(Rect.fromCircle(center: center, radius: radius)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _KodaVolumetricNebulaPainter old) =>
      old.phase != phase || old.energy != energy || old.accent != accent;
}

/// 3) «Шёлк» (`silk`) — Luminous Spatial Audio Flowing Ribbons
class _KodaSilkWavesPainter extends CustomPainter {
  final double phase;
  final double energy;
  final Color accent;
  final Color secondary;
  final bool isLight;

  const _KodaSilkWavesPainter({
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
    final cy = h * 0.50;
    final isMono = (accent.r - accent.g).abs() < 0.06 && (accent.g - accent.b).abs() < 0.06;

    final Color c1 = isMono ? (isLight ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0)) : accent;
    final Color c2 = isMono
        ? const Color(0xFFA78BFA)
        : HSVColor.fromColor(accent).withHue((HSVColor.fromColor(accent).hue + 52) % 360).toColor();

    canvas.drawCircle(
      Offset(w * 0.5, cy),
      w * 0.45,
      Paint()
        ..shader = RadialGradient(
          colors: [c1.withValues(alpha: isLight ? 0.12 : 0.18), Colors.transparent],
        ).createShader(Rect.fromCircle(center: Offset(w * 0.5, cy), radius: w * 0.45)),
    );

    const int strands = 6;
    const int steps = 72;
    final double amp = h * (0.14 + energy * 0.20);

    for (int s = 0; s < strands; s++) {
      final path = Path();
      final double t = s / (strands - 1);
      final double freq = 1.3 + s * 0.28;
      final double shift = s * 0.72;
      final double sAmp = amp * (0.65 + 0.35 * math.sin(t * math.pi));
      final Color col = Color.lerp(c1, c2, t)!;

      for (int i = 0; i <= steps; i++) {
        final double nx = i / steps;
        final double env = math.pow(math.sin(nx * math.pi), 1.15).toDouble();
        final double y = cy +
            (math.sin(nx * math.pi * 2.0 * freq + phase * (0.85 + s * 0.08) + shift) * 0.68 +
                    math.cos(nx * math.pi * 3.4 - phase * 0.72 + shift) * 0.32) *
                sAmp *
                env;
        if (i == 0) {
          path.moveTo(nx * w, y);
        } else {
          path.lineTo(nx * w, y);
        }
      }

      canvas.drawPath(
        path,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeCap = StrokeCap.round
          ..strokeWidth = (s == 2 || s == 3) ? 2.2 : 1.1
          ..shader = LinearGradient(
            colors: [
              col.withValues(alpha: 0.0),
              col.withValues(alpha: (s == 2 || s == 3) ? 0.85 : 0.36),
              (isLight ? secondary : Colors.white).withValues(alpha: (s == 2 || s == 3) ? 0.92 : 0.42),
              col.withValues(alpha: (s == 2 || s == 3) ? 0.85 : 0.36),
              col.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.20, 0.50, 0.80, 1.0],
          ).createShader(Rect.fromLTWH(0, 0, w, h)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _KodaSilkWavesPainter old) =>
      old.phase != phase || old.energy != energy || old.accent != accent;
}

/// 4) «Сфера» (`orb`) — Clean 3D Iridescent Sphere with Dual Tilted Orbits
class _KodaOrbitalSpherePainter extends CustomPainter {
  final double phase;
  final double energy;
  final Color accent;
  final Color secondary;
  final bool isLight;

  const _KodaOrbitalSpherePainter({
    required this.phase,
    required this.energy,
    required this.accent,
    required this.secondary,
    required this.isLight,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.50, size.height * 0.48);
    final baseR = math.min(size.width, size.height) * (0.21 + energy * 0.05);
    final isMono = (accent.r - accent.g).abs() < 0.06 && (accent.g - accent.b).abs() < 0.06;

    final Color c1 = isMono ? (isLight ? const Color(0xFF334155) : const Color(0xFFDCE7F7)) : accent;
    final Color c2 = isMono
        ? const Color(0xFF94A3B8)
        : HSVColor.fromColor(accent).withHue((HSVColor.fromColor(accent).hue + 52) % 360).toColor();

    canvas.drawCircle(
      center,
      baseR * 2.5,
      Paint()
        ..shader = RadialGradient(
          colors: [c1.withValues(alpha: isLight ? 0.18 : 0.24), Colors.transparent],
        ).createShader(Rect.fromCircle(center: center, radius: baseR * 2.5)),
    );

    for (int rIdx = 0; rIdx < 2; rIdx++) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate((rIdx == 0 ? 0.30 : -0.38) + math.sin(phase * 0.35 + rIdx) * 0.12);
      final oval = Rect.fromCenter(
        center: Offset.zero,
        width: baseR * (3.1 + rIdx * 0.42),
        height: baseR * (1.0 + rIdx * 0.22),
      );
      canvas.drawOval(
        oval,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = rIdx == 0 ? 1.5 : 1.0
          ..shader = SweepGradient(
            transform: GradientRotation(phase * (rIdx == 0 ? 0.75 : -0.60)),
            colors: [
              Colors.transparent,
              c1.withValues(alpha: 0.78),
              Colors.white.withValues(alpha: isLight ? 0.40 : 0.85),
              Colors.transparent,
            ],
          ).createShader(oval),
      );
      canvas.restore();
    }

    canvas.drawCircle(
      center,
      baseR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.34, -0.34),
          radius: 1.05,
          colors: [
            Colors.white.withValues(alpha: isLight ? 0.88 : 0.94),
            c1.withValues(alpha: 0.88),
            c2.withValues(alpha: 0.62),
            Colors.black.withValues(alpha: isLight ? 0.12 : 0.70),
          ],
          stops: const [0.0, 0.32, 0.68, 1.0],
        ).createShader(Rect.fromCircle(center: center, radius: baseR)),
    );
  }

  @override
  bool shouldRepaint(covariant _KodaOrbitalSpherePainter old) =>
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
      if (_last != Duration.zero && (elapsed - _last).inMicroseconds < 40000) return;
      final dt = _last == Duration.zero ? 0.04 : ((elapsed - _last).inMicroseconds / 1000000.0).clamp(0.004, 0.08);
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
