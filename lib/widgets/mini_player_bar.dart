import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../screens/full_player_screen.dart';
import '../state/app_state.dart';
import 'koda_icons.dart';
import 'track_tile.dart';

class KodaMiniPlayerBar extends StatelessWidget {
  final KodaAppState appState;
  const KodaMiniPlayerBar({super.key, required this.appState});

  void _openFullPlayer(BuildContext context) {
    appState.hapticLight();
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black.withValues(alpha: 0.5),
        transitionDuration: const Duration(milliseconds: 320),
        reverseTransitionDuration: const Duration(milliseconds: 250),
        pageBuilder: (_, __, ___) => FullPlayerScreen(appState: appState),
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
    final p = KodaPalette.of(context);
    final curTrack = appState.currentTrack;
    if (curTrack == null) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () => _openFullPlayer(context),
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v < -250) appState.nextTrack();
        if (v > 250) appState.previousTrack();
      },
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) < -200) _openFullPlayer(context);
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            height: 62,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [p.surface2.withValues(alpha: .96), p.surface.withValues(alpha: .98)],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: p.borderHi),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: p.isLight ? 0.05 : 0.16),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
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
                    valueListenable: appState.positionNotifier,
                    builder: (_, pos, __) {
                      final durSec = appState.durationNotifier.value.inSeconds > 0
                          ? appState.durationNotifier.value.inSeconds
                          : (curTrack.duration > 0 ? curTrack.duration : 1);
                      final progress = (pos.inSeconds / durSec).clamp(0.0, 1.0);
                      return LinearProgressIndicator(
                        value: progress,
                        minHeight: 2,
                        backgroundColor: p.text.withValues(alpha: 0.08),
                        valueColor: AlwaysStoppedAnimation<Color>(p.lime),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    children: [
                      TrackCoverArt(
                        url: curTrack.cover,
                        size: 44,
                        radius: 11,
                        fallbackArtist: curTrack.primaryArtist,
                        fallbackTitle: curTrack.title,
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              curTrack.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              curTrack.artistsDisplay,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontSize: 12, color: p.text2),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => appState.toggleLike(curTrack),
                        icon: Icon(
                          appState.isLiked(curTrack) ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                          size: 20,
                          color: appState.isLiked(curTrack) ? p.lime : p.text2,
                        ),
                      ),
                      KodaTapScale(
                        scale: 0.90,
                        onTap: appState.togglePlayPause,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            color: p.lime,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: appState.loadingTrack
                                ? SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: p.text),
                                  )
                                : KodaVectorIcon(
                                    appState.isPlaying ? KodaIconType.pause : KodaIconType.play,
                                    color: p.bg,
                                    size: 22,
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
      ),
    );
  }
}
