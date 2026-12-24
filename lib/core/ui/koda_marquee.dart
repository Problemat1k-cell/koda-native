import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';

/// Seamless 120fps unidirectional marquee with soft ShaderMask edge fades.
/// - If text fits within available width: renders a plain Text with zero Ticker overhead.
/// - If text overflows: pauses briefly at 0 so the start is readable, then glides
///   continuously left (`text + gap + text`) with flicker-free edge dissolves on both sides.
/// - Automatically mutes Ticker when offscreen via TickerMode.
class KodaMarqueeText extends StatefulWidget {
  final String text;
  final TextStyle style;
  final double gap;
  final double velocity; // logical px / sec
  final double initialDelaySec;
  final double fadeFraction;

  const KodaMarqueeText({
    super.key,
    required this.text,
    required this.style,
    this.gap = 46.0,
    this.velocity = 34.0,
    this.initialDelaySec = 1.2,
    this.fadeFraction = 0.08,
  });

  @override
  State<KodaMarqueeText> createState() => _KodaMarqueeTextState();
}

class _KodaMarqueeTextState extends State<KodaMarqueeText> with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  final ValueNotifier<double> _offsetNotifier = ValueNotifier<double>(0.0);
  Duration _last = Duration.zero;
  double _holdRemaining = 0.0;
  double _cycleWidth = 0.0;
  bool _overflows = false;
  bool _hasCompletedFirstCycle = false;

  @override
  void initState() {
    super.initState();
    _holdRemaining = widget.initialDelaySec;
    _ticker = createTicker(_onTick);
    _ticker.muted = true;
    _ticker.start();
  }

  @override
  void didUpdateWidget(covariant KodaMarqueeText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.text != widget.text) {
      _offsetNotifier.value = 0.0;
      _holdRemaining = widget.initialDelaySec;
      _hasCompletedFirstCycle = false;
      _last = Duration.zero;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTickerMute();
  }

  void _syncTickerMute() {
    final shouldRun = _overflows && _cycleWidth > 1.0 && TickerMode.of(context);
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

    if (!_overflows || _cycleWidth <= 1.0) return;

    if (_holdRemaining > 0) {
      _holdRemaining -= dt;
      return;
    }

    double next = _offsetNotifier.value + dt * widget.velocity;
    if (next >= _cycleWidth) {
      next -= _cycleWidth;
      _hasCompletedFirstCycle = true;
    }
    _offsetNotifier.value = next;
  }

  @override
  void dispose() {
    _ticker.dispose();
    _offsetNotifier.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    final dir = Directionality.of(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth;
        if (!maxW.isFinite || maxW <= 0) {
          return Text(
            widget.text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: widget.style,
          );
        }

        final tp = TextPainter(
          text: TextSpan(text: widget.text, style: widget.style),
          maxLines: 1,
          textDirection: dir,
          textScaler: textScaler,
        )..layout(minWidth: 0, maxWidth: double.infinity);

        final textW = tp.width;
        final textH = tp.height;
        final overflows = textW > maxW + 1.5;

        if (_overflows != overflows || (_cycleWidth - (textW + widget.gap)).abs() > 0.5) {
          _overflows = overflows;
          _cycleWidth = textW + widget.gap;
          if (!overflows && _offsetNotifier.value != 0.0) {
            _offsetNotifier.value = 0.0;
            _hasCompletedFirstCycle = false;
          }
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _syncTickerMute();
          });
        }

        if (!overflows) {
          return Text(
            widget.text,
            maxLines: 1,
            softWrap: false,
            style: widget.style,
          );
        }

        final fade = widget.fadeFraction.clamp(0.03, 0.16);
        final singleCopy = Text(
          widget.text,
          maxLines: 1,
          softWrap: false,
          style: widget.style,
        );

        return SizedBox(
          width: maxW,
          height: textH,
          child: ValueListenableBuilder<double>(
            valueListenable: _offsetNotifier,
            builder: (_, offset, child) {
              // Smoothly ramp left fade from 0 -> 1 during the first 16px, then keep it active permanently across wraps!
              final leftFadeStrength = _hasCompletedFirstCycle
                  ? 1.0
                  : (offset / 16.0).clamp(0.0, 1.0);
              final leftColor = Color.lerp(Colors.white, Colors.transparent, leftFadeStrength)!;
              return ShaderMask(
                blendMode: BlendMode.dstIn,
                shaderCallback: (rect) => LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [leftColor, Colors.white, Colors.white, Colors.transparent],
                  stops: [0.0, fade * leftFadeStrength, 1.0 - fade, 1.0],
                ).createShader(rect),
                child: ClipRect(
                  child: OverflowBox(
                    maxWidth: double.infinity,
                    maxHeight: textH,
                    alignment: Alignment.centerLeft,
                    child: Transform.translate(
                      offset: Offset(-offset, 0),
                      child: child,
                    ),
                  ),
                ),
              );
            },
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                singleCopy,
                SizedBox(width: widget.gap),
                singleCopy,
              ],
            ),
          ),
        );
      },
    );
  }
}
