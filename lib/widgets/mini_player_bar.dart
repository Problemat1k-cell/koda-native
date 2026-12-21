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
    final curTrack = appState.currentTrack;
    if (curTrack == null) return const SizedBox.shrink();

    return GestureDetector(
      onTap: () => _openFullPlayer(context),
      onVerticalDragEnd: (d) {
        if ((d.primaryVelocity ?? 0) < -200) _openFullPlayer(context);
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 22, sigmaY: 22),
          child: Container(
            height: 64,
            decoration: BoxDecoration(
              color: const Color(0xD816161B),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withValues(alpha: 0.11)),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.55),
                  blurRadius: 24,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Stack(
              children: [
                Positioned(
                  top: 0,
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
                        minHeight: 2.2,
                        backgroundColor: Colors.white.withValues(alpha: 0.08),
                        valueColor: const AlwaysStoppedAnimation<Color>(KodaColors.lime),
                      );
                    },
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Row(
                    children: [
                      TrackCoverArt(url: curTrack.cover, size: 44, radius: 10),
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
                              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              curTrack.artistsDisplay,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(fontSize: 12, color: KodaColors.text2),
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => appState.toggleLike(curTrack),
                        icon: Icon(
                          appState.isLiked(curTrack) ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                          size: 20,
                          color: appState.isLiked(curTrack) ? KodaColors.lime : KodaColors.text2,
                        ),
                      ),
                      KodaTapScale(
                        scale: 0.90,
                        onTap: appState.togglePlayPause,
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: const BoxDecoration(
                            color: Colors.white,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: appState.loadingTrack
                                ? const SizedBox(
                                    width: 16,
                                    height: 16,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                                  )
                                : KodaVectorIcon(
                                    appState.isPlaying ? KodaIconType.pause : KodaIconType.play,
                                    color: Colors.black,
                                    size: 18,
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
