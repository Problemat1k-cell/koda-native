import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';

/// Full-card living fluid mesh gradient inspired by Yandex Music "Моя волна" & Apple Music Mesh.
class WaveMeshBackground extends StatefulWidget {
  final bool playing;
  final String mood;
  final Widget child;

  const WaveMeshBackground({
    super.key,
    required this.playing,
    required this.mood,
    required this.child,
  });

  @override
  State<WaveMeshBackground> createState() => _WaveMeshBackgroundState();
}

class _WaveMeshBackgroundState extends State<WaveMeshBackground> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 16),
    )..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  List<Color> _palette() {
    switch (widget.mood) {
      case 'phonk':
        return const [Color(0xFFFF2A5F), Color(0xFF8A1CFF), Color(0xFF2B0B3F)];
      case 'night':
        return const [Color(0xFF3A66FF), Color(0xFF7B42FF), Color(0xFF0E1D45)];
      case 'drive':
        return const [Color(0xFFFF5A2C), Color(0xFFFF1E6B), Color(0xFF3C1222)];
      case 'under':
        return const [Color(0xFF9333EA), Color(0xFF0EA5E9), Color(0xFF1F123B)];
      case 'sad':
        return const [Color(0xFF2563EB), Color(0xFF06B6D4), Color(0xFF101D36)];
      case 'chill':
        return const [Color(0xFF14B8A6), Color(0xFF3B82F6), Color(0xFF0B272E)];
      case 'energy':
        return const [Color(0xFFF59E0B), Color(0xFFEF4444), Color(0xFF331B0B)];
      default:
        return const [KodaColors.lime, Color(0xFF10B981), Color(0xFF11291D)];
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = _palette();
    return ClipRRect(
      borderRadius: BorderRadius.circular(28),
      child: Stack(
        children: [
          Positioned.fill(
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _ctrl,
                builder: (_, __) => CustomPaint(
                  painter: _MeshAuroraPainter(
                    t: _ctrl.value * math.pi * 2,
                    colors: colors,
                    playing: widget.playing,
                  ),
                ),
              ),
            ),
          ),
          // Subtle glass dark vignette so white typography is always razor-sharp
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withValues(alpha: 0.12),
                    Colors.black.withValues(alpha: 0.42),
                    const Color(0xDD0B0C0F),
                  ],
                  stops: const [0.0, 0.55, 1.0],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(
                  color: widget.playing
                      ? colors[0].withValues(alpha: 0.34)
                      : Colors.white.withValues(alpha: 0.09),
                ),
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

class _MeshAuroraPainter extends CustomPainter {
  final double t;
  final List<Color> colors;
  final bool playing;

  _MeshAuroraPainter({
    required this.t,
    required this.colors,
    required this.playing,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;

    canvas.drawRect(
      Rect.fromLTWH(0, 0, w, h),
      Paint()..color = const Color(0xFF0C0D11),
    );

    final speed = playing ? 1.8 : 0.7;
    final p = t * speed;
    final pulse = playing ? (0.5 + 0.5 * math.sin(p * 2.2)) : 0.25;

    void paintCloud(Offset center, double rx, double ry, Color col, double opacity) {
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.scale(1.0, ry / rx);
      final rect = Rect.fromCircle(center: Offset.zero, radius: rx);
      canvas.drawCircle(
        Offset.zero,
        rx,
        Paint()
          ..shader = RadialGradient(
            colors: [
              col.withValues(alpha: opacity),
              col.withValues(alpha: opacity * 0.35),
              col.withValues(alpha: 0.0),
            ],
            stops: const [0.0, 0.48, 1.0],
          ).createShader(rect),
      );
      canvas.restore();
    }

    // 3 large, slow, hypnotic organic light clouds drifting smoothly across the card
    paintCloud(
      Offset(w * (0.22 + 0.22 * math.sin(p * 0.7)), h * (0.24 + 0.14 * math.cos(p * 0.9))),
      w * (0.62 + pulse * 0.09),
      h * 0.58,
      colors[0],
      playing ? 0.34 : 0.19,
    );

    paintCloud(
      Offset(w * (0.80 + 0.16 * math.cos(p * 0.8)), h * (0.30 + 0.18 * math.sin(p * 0.6))),
      w * (0.58 + pulse * 0.07),
      h * 0.54,
      colors[1],
      playing ? 0.32 : 0.18,
    );

    paintCloud(
      Offset(w * (0.50 + 0.20 * math.sin(p * 0.5 + 1.4)), h * (0.68 + 0.10 * math.cos(p * 0.7))),
      w * 0.68,
      h * 0.50,
      colors[2],
      playing ? 0.48 : 0.32,
    );
  }

  @override
  bool shouldRepaint(covariant _MeshAuroraPainter old) =>
      old.t != t || old.playing != playing || old.colors[0] != colors[0];
}

/// Minimalist 4-bar live acoustic indicator for playing state.
class MiniAcousticBars extends StatefulWidget {
  final bool playing;
  final Color color;
  final double height;

  const MiniAcousticBars({
    super.key,
    required this.playing,
    this.color = KodaColors.lime,
    this.height = 16,
  });

  @override
  State<MiniAcousticBars> createState() => _MiniAcousticBarsState();
}

class _MiniAcousticBarsState extends State<MiniAcousticBars> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 900));
    if (widget.playing) _ctrl.repeat();
  }

  @override
  void didUpdateWidget(covariant MiniAcousticBars old) {
    super.didUpdateWidget(old);
    if (widget.playing && !_ctrl.isAnimating) {
      _ctrl.repeat();
    } else if (!widget.playing && _ctrl.isAnimating) {
      _ctrl.stop();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 18,
      height: widget.height,
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (_, __) {
          final t = _ctrl.value * math.pi * 2;
          return Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: List.generate(4, (i) {
              final factor = widget.playing
                  ? (0.28 + 0.72 * (0.5 + 0.5 * math.sin(t + i * 1.45)))
                  : (0.25 + (i % 2) * 0.15);
              return Container(
                width: 3,
                height: (widget.height * factor).clamp(3.0, widget.height),
                decoration: BoxDecoration(
                  color: widget.color,
                  borderRadius: BorderRadius.circular(2),
                ),
              );
            }),
          );
        },
      ),
    );
  }
}
