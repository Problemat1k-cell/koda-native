import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import 'track_tile.dart';

/// A lightweight animated stage used by the player. It gives the cover a
/// distinctive KODA identity without adding another image dependency.
class KodaArtworkStage extends StatefulWidget {
  final KodaTrack track;
  final double size;
  final bool playing;

  const KodaArtworkStage({
    super.key,
    required this.track,
    required this.size,
    required this.playing,
  });

  @override
  State<KodaArtworkStage> createState() => _KodaArtworkStageState();
}

class _KodaArtworkStageState extends State<KodaArtworkStage>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 9),
    );
    if (widget.playing) _controller.repeat();
  }

  @override
  void didUpdateWidget(covariant KodaArtworkStage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.playing && !_controller.isAnimating) {
      _controller.repeat();
    } else if (!widget.playing && _controller.isAnimating) {
      _controller.stop();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        return SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            fit: StackFit.expand,
            children: [
              CustomPaint(
                painter: _KodaArtworkPainter(
                  progress: _controller.value,
                  accent: p.lime,
                ),
              ),
              Center(
                child: Container(
                  width: widget.size * .73,
                  height: widget.size * .73,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(widget.size * .075),
                    boxShadow: [
                      BoxShadow(
                        color: p.lime.withValues(alpha: .18),
                        blurRadius: 28,
                        spreadRadius: 2,
                      ),
                      BoxShadow(
                        color: Colors.black.withValues(alpha: .42),
                        blurRadius: 22,
                        offset: const Offset(0, 14),
                      ),
                    ],
                  ),
                  child: TrackCoverArt(
                    url: widget.track.cover,
                    size: widget.size * .73,
                    radius: widget.size * .075,
                    fallbackArtist: widget.track.primaryArtist,
                    fallbackTitle: widget.track.title,
                  ),
                ),
              ),
              Positioned(
                left: widget.size * .08,
                top: widget.size * .08,
                child: _StagePill(
                  icon: Icons.graphic_eq_rounded,
                  text: widget.playing ? 'KODA LIVE' : 'KODA PLAYER',
                  color: p.lime,
                ),
              ),
              Positioned(
                right: widget.size * .08,
                bottom: widget.size * .08,
                child: Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: p.lime,
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(color: p.lime.withValues(alpha: .55), blurRadius: 12),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _StagePill extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;

  const _StagePill({required this.icon, required this.text, required this.color});

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: .48),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white.withValues(alpha: .12)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 5),
            Text(
              text,
              style: TextStyle(
                color: Colors.white.withValues(alpha: .92),
                fontSize: 9.5,
                fontWeight: FontWeight.w800,
                letterSpacing: 1.0,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _KodaArtworkPainter extends CustomPainter {
  final double progress;
  final Color accent;

  const _KodaArtworkPainter({required this.progress, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRRect(
      RRect.fromRectAndRadius(rect, const Radius.circular(30)),
      Paint()
        ..shader = LinearGradient(
          colors: [
            const Color(0xFF1F2731),
            Color.lerp(const Color(0xFF11151B), accent.withValues(alpha: .18), .45)!,
            const Color(0xFF090B0F),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ).createShader(rect),
    );

    final center = Offset(size.width * .5, size.height * .5);
    final orbitPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25
      ..color = accent.withValues(alpha: .23);
    for (var i = 0; i < 5; i++) {
      final oval = Rect.fromCenter(
        center: center,
        width: size.width * (.48 + i * .12),
        height: size.height * (.20 + i * .105),
      );
      canvas.save();
      canvas.translate(center.dx, center.dy);
      canvas.rotate(-.30 + progress * math.pi * 2 * (i.isEven ? .03 : -.03));
      canvas.translate(-center.dx, -center.dy);
      canvas.drawOval(oval, orbitPaint);
      canvas.restore();
    }

    final wavePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..color = accent.withValues(alpha: .62);
    final path = Path();
    for (var i = 0; i <= 80; i++) {
      final x = size.width * i / 80;
      final y = center.dy + math.sin(i / 9 + progress * math.pi * 2) * size.height * .035;
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    canvas.drawPath(path, wavePaint);

    final glow = Paint()
      ..shader = RadialGradient(
        colors: [accent.withValues(alpha: .16), Colors.transparent],
      ).createShader(Rect.fromCircle(center: center, radius: size.width * .45));
    canvas.drawCircle(center, size.width * .45, glow);
  }

  @override
  bool shouldRepaint(covariant _KodaArtworkPainter oldDelegate) {
    return oldDelegate.progress != progress || oldDelegate.accent != accent;
  }
}
