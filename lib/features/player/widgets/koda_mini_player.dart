import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../screens/koda_player_screen.dart';

/// 3 Dotify Mini-Player Styles selectable in Settings:
/// - `capsule`: Floating frosted pill whose BACKGROUND smoothly fills left-to-right with track progress!
/// - `standard`: Sleek rounded card with crisp 2px top progress line
/// - `minimal`: Ultra-compact slim floating bar
class KodaMiniPlayer extends StatelessWidget {
  final KodaStore store;
  final void Function(String artistName, String picture)? onOpenArtist;

  const KodaMiniPlayer({
    super.key,
    required this.store,
    this.onOpenArtist,
  });

  void _openFullPlayer(BuildContext context) {
    store.hapticLight();
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black.withValues(alpha: 0.55),
        transitionDuration: const Duration(milliseconds: 300),
        reverseTransitionDuration: const Duration(milliseconds: 240),
        pageBuilder: (_, __, ___) => KodaPlayerScreen(store: store, onOpenArtist: onOpenArtist),
        transitionsBuilder: (_, anim, __, child) {
          final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
          return SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 1), end: Offset.zero).animate(curved),
            child: child,
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final track = store.currentTrack;
    if (track == null) return const SizedBox.shrink();

    final style = store.settings.miniPlayerStyle;
    return GestureDetector(
      onTap: () => _openFullPlayer(context),
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) < -180) _openFullPlayer(context);
      },
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v < -250) {
          store.nextTrack(userInitiated: true);
        } else if (v > 250) {
          store.previousTrack();
        }
      },
      child: switch (style) {
        'standard' => _buildStandard(context, track),
        'minimal' => _buildMinimal(context, track),
        _ => _buildCapsule(context, track),
      },
    );
  }

  /// Style 1 (Default): Dotify Signature Floating Capsule with Background Progress Fill!
  Widget _buildCapsule(BuildContext context, KodaTrack track) {
    final p = KodaPalette.of(context);
    final liked = store.isLiked(track);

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
              // Smooth left-to-right background progress wash (Dotify signature!)
              Positioned.fill(
                child: ValueListenableBuilder<Duration>(
                  valueListenable: store.positionNotifier,
                  builder: (_, pos, __) {
                    final durSec = store.durationNotifier.value.inSeconds > 0
                        ? store.durationNotifier.value.inSeconds
                        : (track.duration > 0 ? track.duration : 1);
                    final frac = (pos.inSeconds / durSec).clamp(0.0, 1.0);
                    return FractionallySizedBox(
                      alignment: Alignment.centerLeft,
                      widthFactor: frac,
                      child: Container(
                        color: p.text.withValues(alpha: p.isLight ? 0.08 : 0.10),
                      ),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(9, 0, 10, 0),
                child: Row(
                  children: [
                    KodaCoverArt(
                      url: track.cover,
                      size: 40,
                      radius: 20,
                      fallbackArtist: track.primaryArtist,
                      fallbackTitle: track.title,
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            track.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KodaType.title(p.text, size: 13.5, weight: FontWeight.w700),
                          ),
                          const SizedBox(height: 1),
                          Text(
                            track.artistsDisplay,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KodaType.caption(p.text2, size: 11.5, weight: FontWeight.w400),
                          ),
                        ],
                      ),
                    ),
                    KodaTapScale(
                      scale: 0.84,
                      onTap: () => store.toggleLike(track),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: KodaVectorIcon(
                          liked ? KodaIcon.heartFilled : KodaIcon.heart,
                          size: 18,
                          color: liked ? p.liveAccent : p.text2,
                        ),
                      ),
                    ),
                    KodaTapScale(
                      scale: 0.86,
                      onTap: store.togglePlayPause,
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: p.surface3.withValues(alpha: 0.85),
                          shape: BoxShape.circle,
                        ),
                        child: Center(
                          child: store.loadingTrack
                              ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 1.8, color: p.text))
                              : KodaVectorIcon(
                                  store.isPlaying ? KodaIcon.pause : KodaIcon.play,
                                  size: 16,
                                  color: p.text,
                                ),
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

  /// Style 2: Standard Rounded Card with 2px Top Progress Hairline
  Widget _buildStandard(BuildContext context, KodaTrack track) {
    final p = KodaPalette.of(context);
    final liked = store.isLiked(track);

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
                  valueListenable: store.positionNotifier,
                  builder: (_, pos, __) {
                    final durSec = store.durationNotifier.value.inSeconds > 0
                        ? store.durationNotifier.value.inSeconds
                        : (track.duration > 0 ? track.duration : 1);
                    return LinearProgressIndicator(
                      value: (pos.inSeconds / durSec).clamp(0.0, 1.0),
                      minHeight: 2.0,
                      backgroundColor: p.text.withValues(alpha: 0.06),
                      valueColor: AlwaysStoppedAnimation<Color>(p.liveAccent),
                    );
                  },
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Row(
                  children: [
                    KodaCoverArt(
                      url: track.cover,
                      size: 42,
                      radius: 10,
                      fallbackArtist: track.primaryArtist,
                      fallbackTitle: track.title,
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14)),
                          Text(track.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
                        ],
                      ),
                    ),
                    KodaTapScale(
                      scale: 0.84,
                      onTap: () => store.toggleLike(track),
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: KodaVectorIcon(liked ? KodaIcon.heartFilled : KodaIcon.heart, size: 19, color: liked ? p.liveAccent : p.text2),
                      ),
                    ),
                    KodaTapScale(
                      scale: 0.86,
                      onTap: store.togglePlayPause,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: store.loadingTrack
                            ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 1.8, color: p.text))
                            : KodaVectorIcon(store.isPlaying ? KodaIcon.pause : KodaIcon.play, size: 20, color: p.text),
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

  /// Style 3: Ultra-Compact Minimal Bar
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
              KodaCoverArt(
                url: track.cover,
                size: 30,
                radius: 7,
                fallbackArtist: track.primaryArtist,
                fallbackTitle: track.title,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  '${track.title} · ${track.artistsDisplay}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KodaType.caption(p.text, size: 12.5, weight: FontWeight.w600),
                ),
              ),
              const SizedBox(width: 6),
              KodaTapScale(
                scale: 0.84,
                onTap: store.togglePlayPause,
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: KodaVectorIcon(store.isPlaying ? KodaIcon.pause : KodaIcon.play, size: 17, color: p.text),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
