import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_marquee.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../screens/koda_player_screen.dart';

/// 4 Selectable Mini-Player Styles:
/// - `capsule`: Floating frosted pill with left-to-right background progress wash
/// - `standard`: Obsidian card with razor-sharp 2px #C5FB06 lime top progress bar
/// - `minimal`: Ultra-compact 46px floating strip
/// - `deck`: Interactive layered card stack showing a live peek of `nextUpTrack` behind the active card!
class KodaMiniPlayer extends StatefulWidget {
  final KodaStore store;
  final void Function(String artistName, String picture)? onOpenArtist;
  final bool enableHero;

  const KodaMiniPlayer({
    super.key,
    required this.store,
    this.onOpenArtist,
    this.enableHero = false,
  });

  @override
  State<KodaMiniPlayer> createState() => _KodaMiniPlayerState();
}

class _KodaMiniPlayerState extends State<KodaMiniPlayer> {
  double _deckDragX = 0.0;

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

  Widget _coverWithOptionalHero(KodaTrack track, double size, double radius) {
    final art = KodaCoverArt(
      url: track.cover,
      size: size,
      radius: radius,
      fallbackArtist: track.primaryArtist,
      fallbackTitle: track.title,
    );
    if (!widget.enableHero) return art;
    return Hero(tag: 'koda_active_cover', child: art);
  }

  @override
  Widget build(BuildContext context) {
    final track = widget.store.currentTrack;
    if (track == null) return const SizedBox.shrink();

    final style = widget.store.settings.miniPlayerStyle;
    if (style == 'deck') {
      return _buildDeck(context, track);
    }

    return GestureDetector(
      onTap: () => _openFullPlayer(context),
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) < -180) _openFullPlayer(context);
      },
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v < -240) {
          widget.store.nextTrack(userInitiated: true);
        } else if (v > 240) {
          widget.store.previousTrack();
        }
      },
      child: switch (style) {
        'standard' => _buildStandard(context, track),
        'minimal' => _buildMinimal(context, track),
        _ => _buildCapsule(context, track),
      },
    );
  }

  Widget _buildCapsule(BuildContext context, KodaTrack track) {
    final p = KodaPalette.of(context);
    final liked = widget.store.isLiked(track);

    return ClipRRect(
      borderRadius: BorderRadius.circular(999),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          height: 58,
          decoration: BoxDecoration(
            color: p.glass,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: p.borderHi, width: 0.8),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: p.isLight ? 0.12 : 0.45),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: ValueListenableBuilder<Duration>(
                  valueListenable: widget.store.positionNotifier,
                  builder: (_, pos, __) {
                    final durSec = widget.store.durationNotifier.value.inSeconds > 0
                        ? widget.store.durationNotifier.value.inSeconds
                        : (track.duration > 0 ? track.duration : 1);
                    final frac = (pos.inSeconds / durSec).clamp(0.0, 1.0);
                    return FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: frac,
                      child: Container(color: p.lime.withValues(alpha: p.isLight ? 0.12 : 0.09)),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(9, 0, 10, 0),
                child: Row(
                  children: [
                    _coverWithOptionalHero(track, 40, 20),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          KodaMarqueeText(text: track.title, gap: 32, velocity: 28, style: KodaType.title(p.text, size: 13.5, weight: FontWeight.w700)),
                          const SizedBox(height: 1),
                          Text(track.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5, weight: FontWeight.w400)),
                        ],
                      ),
                    ),
                    KodaTapScale(
                      scale: 0.84,
                      onTap: () => widget.store.toggleLike(track),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: KodaVectorIcon(liked ? KodaIcon.heartFilled : KodaIcon.heart, size: 18, color: liked ? p.lime : p.text2),
                      ),
                    ),
                    KodaTapScale(
                      scale: 0.86,
                      onTap: widget.store.togglePlayPause,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle, border: Border.all(color: p.border)),
                        child: Center(
                          child: widget.store.loadingTrack
                              ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 1.8, color: p.lime))
                              : KodaVectorIcon(widget.store.isPlaying ? KodaIcon.pause : KodaIcon.play, size: 15.5, color: p.lime),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStandard(BuildContext context, KodaTrack track) {
    final p = KodaPalette.of(context);
    final liked = widget.store.isLiked(track);

    return ClipRRect(
      borderRadius: BorderRadius.circular(18),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
        child: Container(
          height: 62,
          decoration: BoxDecoration(
            color: p.glass,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: p.borderHi, width: 0.8),
          ),
          child: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: ValueListenableBuilder<Duration>(
                  valueListenable: widget.store.positionNotifier,
                  builder: (_, pos, __) {
                    final durSec = widget.store.durationNotifier.value.inSeconds > 0
                        ? widget.store.durationNotifier.value.inSeconds
                        : (track.duration > 0 ? track.duration : 1);
                    return LinearProgressIndicator(
                      value: (pos.inSeconds / durSec).clamp(0.0, 1.0),
                      minHeight: 2.0,
                      backgroundColor: p.text.withValues(alpha: 0.06),
                      valueColor: AlwaysStoppedAnimation<Color>(p.lime),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    _coverWithOptionalHero(track, 42, 10),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          KodaMarqueeText(text: track.title, gap: 32, velocity: 28, style: KodaType.title(p.text, size: 14)),
                          Text(track.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
                        ],
                      ),
                    ),
                    KodaTapScale(
                      scale: 0.84,
                      onTap: () => widget.store.toggleLike(track),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: KodaVectorIcon(liked ? KodaIcon.heartFilled : KodaIcon.heart, size: 19, color: liked ? p.lime : p.text2),
                      ),
                    ),
                    KodaTapScale(
                      scale: 0.86,
                      onTap: widget.store.togglePlayPause,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: widget.store.loadingTrack
                            ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 1.8, color: p.lime))
                            : KodaVectorIcon(widget.store.isPlaying ? KodaIcon.pause : KodaIcon.play, size: 20, color: p.lime),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMinimal(BuildContext context, KodaTrack track) {
    final p = KodaPalette.of(context);
    return ClipRRect(
      borderRadius: BorderRadius.circular(14),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
        child: Container(
          height: 46,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: p.glass,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: p.border, width: 0.8),
          ),
          child: Row(
            children: [
              _coverWithOptionalHero(track, 30, 7),
              const SizedBox(width: 10),
              Expanded(
                child: KodaMarqueeText(
                  text: '${track.title} · ${track.artistsDisplay}',
                  gap: 32,
                  velocity: 28,
                  style: KodaType.caption(p.text, size: 12.5, weight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 6),
              KodaTapScale(
                scale: 0.84,
                onTap: widget.store.togglePlayPause,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: KodaVectorIcon(widget.store.isPlaying ? KodaIcon.pause : KodaIcon.play, size: 17, color: p.lime),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Style 4: Interactive Swipeable Deck (`Колода`) showing a subtle peek of nextUpTrack underneath!
  Widget _buildDeck(BuildContext context, KodaTrack track) {
    final p = KodaPalette.of(context);
    final next = widget.store.nextUpTrack;
    final liked = widget.store.isLiked(track);
    final progressPull = (_deckDragX.abs() / 90.0).clamp(0.0, 1.0);

    return SizedBox(
      height: 70,
      child: Stack(
        alignment: Alignment.bottomCenter,
        clipBehavior: Clip.none,
        children: [
          // Back card peek (`nextUpTrack`)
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
                    borderRadius: BorderRadius.circular(18),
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

          // Foreground draggable active card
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
              child: ClipRRect(
                borderRadius: BorderRadius.circular(18),
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                  child: Container(
                    height: 58,
                    decoration: BoxDecoration(
                      color: p.glass,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: p.borderHi, width: 0.9),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: p.isLight ? 0.14 : 0.50),
                          blurRadius: 18,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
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
                              return LinearProgressIndicator(
                                value: (pos.inSeconds / durSec).clamp(0.0, 1.0),
                                minHeight: 2.0,
                                backgroundColor: p.text.withValues(alpha: 0.06),
                                valueColor: AlwaysStoppedAnimation<Color>(p.lime),
                              );
                            },
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Row(
                            children: [
                              _coverWithOptionalHero(track, 40, 10),
                              const SizedBox(width: 11),
                              Expanded(
                                child: Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    KodaMarqueeText(text: track.title, gap: 32, velocity: 28, style: KodaType.title(p.text, size: 13.5, weight: FontWeight.w700)),
                                    Text(track.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5)),
                                  ],
                                ),
                              ),
                              KodaTapScale(
                                scale: 0.84,
                                onTap: () => widget.store.toggleLike(track),
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: KodaVectorIcon(liked ? KodaIcon.heartFilled : KodaIcon.heart, size: 18, color: liked ? p.lime : p.text2),
                                ),
                              ),
                              KodaTapScale(
                                scale: 0.86,
                                onTap: widget.store.togglePlayPause,
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle, border: Border.all(color: p.border)),
                                  child: Center(
                                    child: widget.store.loadingTrack
                                        ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 1.8, color: p.lime))
                                        : KodaVectorIcon(widget.store.isPlaying ? KodaIcon.pause : KodaIcon.play, size: 15, color: p.lime),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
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
