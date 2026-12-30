import 'dart:io';
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_dot_matrix_cover.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_wave_ribbon.dart';
import '../../../core/ui/koda_marquee.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../screens/koda_player_screen.dart';

/// KODA v5.2 Fully Customizable Mini-Player:
/// - 4 Layouts: `capsule`, `standard`, `minimal`, `deck` (swipeable card stack with Next peek)
/// - 3 Backgrounds: `standard` (frosted glass), `tint` (track color wash), `cover` (blurred artwork)
/// - 3 Cover Shapes: `circle`, `rounded`, `square`
/// - 4 Progress Indicators: `fill` (background wash), `line` (razor bar), `ring` (around Play), `none`
/// - 3 Corner Radii: `pill`, `rounded`, `sharp`
/// - Live glass blur & opacity settings + Hero morph to Full Player
class KodaMiniPlayer extends StatefulWidget {
  final KodaStore store;
  final void Function(String artistName, String picture)? onOpenArtist;
  final bool enableHero;
  final bool compactMorph;

  const KodaMiniPlayer({
    super.key,
    required this.store,
    this.onOpenArtist,
    this.enableHero = false,
    this.compactMorph = false,
  });

  @override
  State<KodaMiniPlayer> createState() => _KodaMiniPlayerState();
}

class _KodaMiniPlayerState extends State<KodaMiniPlayer> {
  double _deckDragX = 0.0;
  double _swipeDx = 0.0;

  Color _coverProgressAccent(KodaPalette p, KodaSettings s) {
    final raw = widget.store.dynamicTrackTint;
    final hsl = HSLColor.fromColor(raw);
    if (hsl.saturation < 0.14) return p.lime;
    return hsl
        .withSaturation(hsl.saturation.clamp(0.42, 0.92).toDouble())
        .withLightness(hsl.lightness.clamp(0.56, 0.72).toDouble())
        .toColor();
  }

  void _openFullPlayer(BuildContext context) {
    widget.store.hapticLight();
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black.withValues(alpha: 0.52),
        transitionDuration: const Duration(milliseconds: 360),
        reverseTransitionDuration: const Duration(milliseconds: 280),
        pageBuilder: (_, __, ___) => KodaPlayerScreen(
          store: widget.store,
          onOpenArtist: widget.onOpenArtist,
        ),
        transitionsBuilder: (_, anim, __, child) {
          final curved = CurvedAnimation(
            parent: anim,
            curve: Curves.easeOutQuart,
            reverseCurve: Curves.easeInCubic,
          );
          final radius = (1.0 - curved.value) * 32.0;
          final scale = 0.92 + 0.08 * curved.value;
          return FadeTransition(
            opacity: CurvedAnimation(parent: anim, curve: const Interval(0.0, 0.55)),
            child: SlideTransition(
              position: Tween<Offset>(begin: const Offset(0, 0.14), end: Offset.zero).animate(curved),
              child: Transform.scale(
                scale: scale,
                alignment: Alignment.bottomCenter,
                child: ClipRRect(
                  borderRadius: BorderRadius.vertical(top: Radius.circular(radius)),
                  child: child,
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  double _resolveCornerRadius(KodaSettings s, {required double fallback}) {
    return switch (s.miniCornerStyle) {
      'sharp' => 10.0,
      'rounded' => 18.0,
      'pill' => 999.0,
      _ => fallback,
    };
  }

  double _resolveCoverRadius(KodaSettings s, double size) {
    return switch (s.miniCoverShape) {
      'circle' => size * 0.5,
      'square' => 4.0,
      _ => (size * 0.25).clamp(6.0, 12.0),
    };
  }

  Widget _coverWithOptionalHero(KodaTrack track, KodaSettings s, double size) {
    if (s.miniCoverShape == 'hidden' && !widget.compactMorph) {
      return const SizedBox.shrink();
    }
    final art = KodaCoverArt(
      url: track.cover,
      size: size,
      radius: _resolveCoverRadius(s, size),
      fallbackArtist: track.primaryArtist,
      fallbackTitle: track.title,
    );
    if (!widget.enableHero) return art;
    return Hero(tag: 'koda_active_cover', child: art);
  }

  void _runMiniSwipe(String action, KodaTrack track) {
    switch (action) {
      case 'next':
        widget.store.nextTrack(userInitiated: true);
        break;
      case 'prev':
        widget.store.previousTrack();
        break;
      case 'like':
        widget.store.toggleLike(track);
        break;
      default:
        break;
    }
  }

  Widget _buildSurfaceShell({
    required BuildContext context,
    required KodaTrack track,
    required KodaSettings s,
    required double height,
    required double radius,
    required Widget child,
  }) {
    final p = KodaPalette.of(context);
    final isDotMatrixBg = s.miniPlayerBg == 'dotmatrix';
    final isCoverBg = (s.miniPlayerBg == 'cover' && track.cover.startsWith('http')) || s.miniPlayerBg == 'dotmatrix';
    final isDarkArtBg = isCoverBg || isDotMatrixBg;
    final isTintBg = s.miniPlayerBg == 'tint';
    final progAccent = _coverProgressAccent(p, s);
    final glassAlpha = s.glassEnabled ? (s.glassTier == 'ultra' ? (s.glassOpacity * 0.86).clamp(0.45, 0.94).toDouble() : 0.91) : 0.96;
    final blurSigma = (s.glassTier == 'ultra' && !Platform.isAndroid) ? s.effectiveGlassBlur.clamp(0.0, 14.0).toDouble() : 0.0;
    final glassBase = p.isLight ? Colors.white : const Color(0xFF141519);

    final baseBg = isTintBg
        ? Color.lerp(glassBase, widget.store.dynamicTrackTint, p.isLight ? 0.18 : 0.26)!.withValues(alpha: glassAlpha)
        : (isDarkArtBg ? const Color(0xFF07080B) : glassBase.withValues(alpha: glassAlpha));
    final rimColor = isDarkArtBg
        ? Color.lerp(Colors.white.withValues(alpha: 0.18), progAccent.withValues(alpha: 0.42), 0.45)!
        : (p.isLight ? Colors.black : Colors.white).withValues(alpha: p.isLight ? 0.10 : 0.14);

    Widget inner = Container(
      height: height,
      decoration: BoxDecoration(
        color: baseBg,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: rimColor, width: 0.9),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isLight ? 0.14 : 0.54),
            blurRadius: 22,
            offset: const Offset(0, 9),
          ),
        ],
      ),
      child: Stack(
        children: [
          if (s.glassEnabled && !isDarkArtBg)
            Positioned(
              top: 0,
              left: 20,
              right: 20,
              height: 1.0,
              child: IgnorePointer(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        Colors.white.withValues(alpha: p.isLight ? 0.65 : 0.16),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
            ),
          if (isDotMatrixBg)
            Positioned.fill(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  KodaDotMatrixCover(
                    imageUrl: track.cover,
                    fallbackTint: progAccent,
                    dotStep: 5.4,
                    dotRadiusRatio: 0.37,
                    borderRadius: radius > 60 ? 32 : radius,
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Colors.black.withValues(alpha: 0.62),
                          Colors.black.withValues(alpha: 0.40),
                          Colors.black.withValues(alpha: 0.64),
                        ],
                        stops: const [0.0, 0.50, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (isCoverBg)
            Positioned.fill(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  CachedNetworkImage(
                    imageUrl: kodaResolveImageUrl(track.cover),
                    httpHeaders: kKodaImageHeaders,
                    fit: BoxFit.cover,
                    alignment: const Alignment(0.0, -0.22),
                    memCacheWidth: 420,
                    errorWidget: (_, __, ___) => const SizedBox.shrink(),
                  ),
                  DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                        colors: [
                          Colors.black.withValues(alpha: 0.62),
                          Colors.black.withValues(alpha: 0.28),
                          Colors.black.withValues(alpha: 0.64),
                        ],
                        stops: const [0.0, 0.52, 1.0],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          if (s.miniProgressStyle == 'fill')
            Positioned.fill(
              child: ValueListenableBuilder<Duration>(
                valueListenable: widget.store.positionNotifier,
                builder: (_, pos, __) {
                  final durSec = widget.store.durationNotifier.value.inSeconds > 0
                      ? widget.store.durationNotifier.value.inSeconds
                      : (track.duration > 0 ? track.duration : 1);
                  final double frac = (pos.inSeconds / durSec).clamp(0.0, 1.0).toDouble();
                  return FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: frac,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            progAccent.withValues(alpha: isDarkArtBg ? 0.22 : (p.isLight ? 0.14 : 0.13)),
                            progAccent.withValues(alpha: isDarkArtBg ? 0.08 : 0.05),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          if (s.miniProgressStyle == 'line')
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: ValueListenableBuilder<Duration>(
                valueListenable: widget.store.positionNotifier,
                builder: (_, pos, __) {
                  final durSec = widget.store.durationNotifier.value.inSeconds > 0
                      ? widget.store.durationNotifier.value.inSeconds
                      : (track.duration > 0 ? track.duration : 1);
                  final double frac = (pos.inSeconds / durSec).clamp(0.0, 1.0).toDouble();
                  return Container(
                    height: 2.6,
                    color: (isDarkArtBg ? Colors.white : p.text).withValues(alpha: 0.09),
                    alignment: Alignment.centerLeft,
                    child: FractionallySizedBox(
                      widthFactor: frac,
                      child: Container(
                        decoration: BoxDecoration(
                          color: progAccent,
                          boxShadow: [
                            BoxShadow(color: progAccent.withValues(alpha: 0.72), blurRadius: 8),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          child,
        ],
      ),
    );

    if (blurSigma > 0.5 && !isDarkArtBg) {
      inner = BackdropFilter(
        filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
        child: inner,
      );
    }

    return ClipRRect(
      borderRadius: BorderRadius.circular(radius),
      child: inner,
    );
  }

  Widget _playButton(KodaPalette p, KodaTrack track, KodaSettings s, {double size = 36, bool forceLightFg = false}) {
    final showRing = s.miniProgressStyle == 'ring';
    final accentCol = _coverProgressAccent(p, s);
    final btnBg = forceLightFg ? Colors.white.withValues(alpha: 0.14) : p.surface2;
    final btnBorder = forceLightFg ? accentCol.withValues(alpha: 0.36) : p.border;

    final core = KodaTapScale(
      scale: 0.86,
      onTap: widget.store.togglePlayPause,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: btnBg,
          shape: BoxShape.circle,
          border: Border.all(color: btnBorder, width: 0.8),
        ),
        child: Center(
          child: widget.store.loadingTrack
              ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 1.8, color: accentCol))
              : KodaVectorIcon(
                  widget.store.isPlaying ? KodaIcon.pause : KodaIcon.play,
                  size: size * 0.43,
                  color: forceLightFg ? Colors.white : accentCol,
                ),
        ),
      ),
    );

    if (!showRing) return core;

    return Stack(
      alignment: Alignment.center,
      children: [
        ValueListenableBuilder<Duration>(
          valueListenable: widget.store.positionNotifier,
          builder: (_, pos, __) {
            final durSec = widget.store.durationNotifier.value.inSeconds > 0
                ? widget.store.durationNotifier.value.inSeconds
                : (track.duration > 0 ? track.duration : 1);
            final frac = (pos.inSeconds / durSec).clamp(0.0, 1.0);
            return SizedBox(
              width: size + 5,
              height: size + 5,
              child: CircularProgressIndicator(
                value: frac.toDouble(),
                strokeWidth: 2.2,
                backgroundColor: (forceLightFg ? Colors.white : p.text).withValues(alpha: 0.14),
                valueColor: AlwaysStoppedAnimation<Color>(accentCol),
              ),
            );
          },
        ),
        core,
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final track = widget.store.currentTrack;
    if (track == null) return const SizedBox.shrink();

    final s = widget.store.settings;
    if (widget.compactMorph) {
      return GestureDetector(
        onTap: () => _openFullPlayer(context),
        onVerticalDragEnd: (d) {
          if ((d.primaryVelocity ?? 0) < -180) _openFullPlayer(context);
        },
        onHorizontalDragUpdate: (d) => setState(() => _swipeDx = (_swipeDx + d.delta.dx).clamp(-56.0, 56.0).toDouble()),
        onHorizontalDragCancel: () => setState(() => _swipeDx = 0.0),
        onHorizontalDragEnd: (d) {
          final v = d.primaryVelocity ?? 0;
          final dx = _swipeDx;
          setState(() => _swipeDx = 0.0);
          if (v < -210 || dx < -40) {
            _runMiniSwipe(s.swipeMiniLeft, track);
          } else if (v > 210 || dx > 40) {
            _runMiniSwipe(s.swipeMiniRight, track);
          }
        },
        child: AnimatedContainer(
          duration: _swipeDx == 0.0 ? const Duration(milliseconds: 220) : Duration.zero,
          curve: Curves.easeOutCubic,
          transform: Matrix4.translationValues(_swipeDx * 0.45, 0, 0),
          child: _buildCompactMorph(context, track, s),
        ),
      );
    }

    if (s.miniPlayerStyle == 'deck') {
      return _buildDeck(context, track, s);
    }

    return GestureDetector(
      onTap: () => _openFullPlayer(context),
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) < -180) _openFullPlayer(context);
      },
      onHorizontalDragUpdate: (d) => setState(() => _swipeDx = (_swipeDx + d.delta.dx).clamp(-64.0, 64.0).toDouble()),
      onHorizontalDragCancel: () => setState(() => _swipeDx = 0.0),
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        final dx = _swipeDx;
        setState(() => _swipeDx = 0.0);
        if (v < -210 || dx < -42) {
          _runMiniSwipe(s.swipeMiniLeft, track);
        } else if (v > 210 || dx > 42) {
          _runMiniSwipe(s.swipeMiniRight, track);
        }
      },
      child: AnimatedContainer(
        duration: _swipeDx == 0.0 ? const Duration(milliseconds: 220) : Duration.zero,
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(_swipeDx * 0.48, 0, 0),
        child: switch (s.miniPlayerStyle) {
          'standard' => _buildStandard(context, track, s),
          'minimal' => _buildMinimal(context, track, s),
          _ => _buildCapsule(context, track, s),
        },
      ),
    );
  }


  /// Ultra-sleek 50px pill used inside the scroll-collapsed 1-row Morph Dock!
  Widget _buildCompactMorph(BuildContext context, KodaTrack track, KodaSettings s) {
    final p = KodaPalette.of(context);
    final isCoverBg = (s.miniPlayerBg == 'cover' && track.cover.startsWith('http')) || s.miniPlayerBg == 'dotmatrix';
    final fg = isCoverBg ? Colors.white : p.text;
    final fg2 = isCoverBg ? Colors.white.withValues(alpha: 0.74) : p.text2;
    final specCol = _coverProgressAccent(p, s);

    return _buildSurfaceShell(
      context: context,
      track: track,
      s: s,
      height: 54,
      radius: 999,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(7, 0, 8, 0),
        child: Row(
          children: [
            _coverWithOptionalHero(track, s, 36),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KodaMarqueeText(
                    text: track.title,
                    gap: 28,
                    velocity: 28,
                    style: KodaType.title(fg, size: 13, weight: FontWeight.w700),
                  ),
                  Text(
                    track.artistsDisplay,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KodaType.caption(fg2, size: 11),
                  ),
                ],
              ),
            ),
            if (widget.store.isPlaying) ...[
              const SizedBox(width: 6),
              KodaMiniWaveBars(playing: true, color: specCol, height: 11),
            ],
            const SizedBox(width: 7),
            _playButton(p, track, s, size: 34, forceLightFg: isCoverBg),
          ],
        ),
      ),
    );
  }

  Widget _buildCapsule(BuildContext context, KodaTrack track, KodaSettings s) {
    final p = KodaPalette.of(context);
    final liked = widget.store.isLiked(track);
    final isCoverBg = (s.miniPlayerBg == 'cover' && track.cover.startsWith('http')) || s.miniPlayerBg == 'dotmatrix';
    final fg = isCoverBg ? Colors.white : p.text;
    final fg2 = isCoverBg ? Colors.white.withValues(alpha: 0.74) : p.text2;
    final specCol = _coverProgressAccent(p, s);

    return _buildSurfaceShell(
      context: context,
      track: track,
      s: s,
      height: 58,
      radius: _resolveCornerRadius(s, fallback: 999),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(9, 0, 10, 0),
        child: Row(
          children: [
            _coverWithOptionalHero(track, s, 40),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KodaMarqueeText(text: track.title, gap: 32, velocity: 28, style: KodaType.title(fg, size: 13.5, weight: FontWeight.w700)),
                  const SizedBox(height: 1),
                  Text(track.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(fg2, size: 11.5, weight: FontWeight.w400)),
                ],
              ),
            ),
            if (widget.store.isPlaying)
              Padding(
                padding: const EdgeInsets.only(right: 4),
                child: KodaMiniWaveBars(playing: true, color: specCol, height: 12),
              ),
            KodaTapScale(
              scale: 0.84,
              onTap: () => widget.store.toggleLike(track),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: KodaVectorIcon(liked ? KodaIcon.heartFilled : KodaIcon.heart, size: 18, color: liked ? specCol : fg2),
              ),
            ),
            _playButton(p, track, s, size: 36, forceLightFg: isCoverBg),
          ],
        ),
      ),
    );
  }

  Widget _buildStandard(BuildContext context, KodaTrack track, KodaSettings s) {
    final p = KodaPalette.of(context);
    final liked = widget.store.isLiked(track);
    final isCoverBg = (s.miniPlayerBg == 'cover' && track.cover.startsWith('http')) || s.miniPlayerBg == 'dotmatrix';
    final fg = isCoverBg ? Colors.white : p.text;
    final fg2 = isCoverBg ? Colors.white.withValues(alpha: 0.74) : p.text2;

    return _buildSurfaceShell(
      context: context,
      track: track,
      s: s,
      height: 62,
      radius: _resolveCornerRadius(s, fallback: 18),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: [
            _coverWithOptionalHero(track, s, 42),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KodaMarqueeText(text: track.title, gap: 32, velocity: 28, style: KodaType.title(fg, size: 14)),
                  Text(track.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(fg2, size: 12)),
                ],
              ),
            ),
            KodaTapScale(
              scale: 0.84,
              onTap: () => widget.store.toggleLike(track),
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: KodaVectorIcon(liked ? KodaIcon.heartFilled : KodaIcon.heart, size: 19, color: liked ? p.lime : fg2),
              ),
            ),
            _playButton(p, track, s, size: 36, forceLightFg: isCoverBg),
          ],
        ),
      ),
    );
  }

  Widget _buildMinimal(BuildContext context, KodaTrack track, KodaSettings s) {
    final p = KodaPalette.of(context);
    final isCoverBg = (s.miniPlayerBg == 'cover' && track.cover.startsWith('http')) || s.miniPlayerBg == 'dotmatrix';
    final fg = isCoverBg ? Colors.white : p.text;

    return _buildSurfaceShell(
      context: context,
      track: track,
      s: s,
      height: 46,
      radius: _resolveCornerRadius(s, fallback: 14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        child: Row(
          children: [
            _coverWithOptionalHero(track, s, 30),
            const SizedBox(width: 10),
            Expanded(
              child: KodaMarqueeText(
                text: '${track.title} · ${track.artistsDisplay}',
                gap: 32,
                velocity: 28,
                style: KodaType.caption(fg, size: 12.5, weight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 6),
            _playButton(p, track, s, size: 30, forceLightFg: isCoverBg),
          ],
        ),
      ),
    );
  }

  Widget _buildDeck(BuildContext context, KodaTrack track, KodaSettings s) {
    final p = KodaPalette.of(context);
    final next = widget.store.nextUpTrack;
    final liked = widget.store.isLiked(track);
    final isCoverBg = (s.miniPlayerBg == 'cover' && track.cover.startsWith('http')) || s.miniPlayerBg == 'dotmatrix';
    final fg = isCoverBg ? Colors.white : p.text;
    final fg2 = isCoverBg ? Colors.white.withValues(alpha: 0.72) : p.text2;
    final progressPull = (_deckDragX.abs() / 90.0).clamp(0.0, 1.0);
    final cardR = s.miniCornerStyle == 'sharp' ? 10.0 : 18.0;

    return SizedBox(
      height: 70,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          if (next != null)
            Positioned(
              left: 14 * (1.0 - progressPull * 0.5),
              right: 14 * (1.0 - progressPull * 0.5),
              top: 0,
              child: Opacity(
                opacity: 0.52 + 0.35 * progressPull,
                child: Container(
                  height: 54,
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: p.surface2,
                    borderRadius: BorderRadius.circular(cardR),
                    border: Border.all(color: p.border, width: 0.8),
                  ),
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: Padding(
                      padding: const EdgeInsets.only(top: 3),
                      child: Text(
                        'Далее: ${next.title} — ${next.primaryArtist}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KodaType.monoStyle(p.text3, size: 9.5, weight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          GestureDetector(
            onTap: () => _openFullPlayer(context),
            onVerticalDragEnd: (d) {
              if ((d.primaryVelocity ?? 0) < -180) _openFullPlayer(context);
            },
            onHorizontalDragUpdate: (d) {
              setState(() => _deckDragX = (_deckDragX + d.delta.dx).clamp(-120.0, 120.0));
            },
            onHorizontalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              final dx = _deckDragX;
              setState(() => _deckDragX = 0.0);
              if (dx < -54 || v < -280) {
                widget.store.nextTrack(userInitiated: true);
              } else if (dx > 54 || v > 280) {
                widget.store.previousTrack();
              }
            },
            onHorizontalDragCancel: () => setState(() => _deckDragX = 0.0),
            child: AnimatedContainer(
              duration: _deckDragX == 0 ? const Duration(milliseconds: 200) : Duration.zero,
              curve: Curves.easeOutCubic,
              transform: Matrix4.translationValues(_deckDragX, 0, 0)..rotateZ(_deckDragX * 0.00055),
              transformAlignment: Alignment.center,
              child: _buildSurfaceShell(
                context: context,
                track: track,
                s: s,
                height: 58,
                radius: cardR,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    children: [
                      _coverWithOptionalHero(track, s, 40),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            KodaMarqueeText(text: track.title, gap: 32, velocity: 28, style: KodaType.title(fg, size: 13.5, weight: FontWeight.w700)),
                            Text(track.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(fg2, size: 11.5)),
                          ],
                        ),
                      ),
                      KodaTapScale(
                        scale: 0.84,
                        onTap: () => widget.store.toggleLike(track),
                        child: Padding(
                          padding: const EdgeInsets.all(8),
                          child: KodaVectorIcon(liked ? KodaIcon.heartFilled : KodaIcon.heart, size: 18, color: liked ? p.lime : fg2),
                        ),
                      ),
                      _playButton(p, track, s, size: 34, forceLightFg: isCoverBg),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
