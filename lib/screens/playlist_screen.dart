import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import '../widgets/mini_player_bar.dart';
import '../widgets/track_tile.dart';

class PlaylistScreen extends StatelessWidget {
  final String title;
  final String subtitle;
  final String cover;
  final List<KodaTrack> tracks;
  final KodaAppState appState;

  const PlaylistScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.cover,
    required this.tracks,
    required this.appState,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: KodaColors.bg,
          appBar: AppBar(
            backgroundColor: KodaColors.bg,
            elevation: 0,
            title: Text(title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ),
          body: Stack(
            children: [
              CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
                      child: Column(
                        children: [
                          TrackCoverArt(url: cover, size: 150, radius: 22),
                          const SizedBox(height: 14),
                          Text(
                            title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(subtitle, style: const TextStyle(fontSize: 13, color: KodaColors.text2)),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(horizontal: 26, vertical: 12),
                            ),
                            onPressed: tracks.isEmpty
                                ? null
                                : () => appState.playTracks(tracks, 0, contextLabel: title),
                            icon: const Icon(CupertinoIcons.play_fill, size: 16),
                            label: const Text('Слушать всё', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(10, 0, 10, 110),
                    sliver: SliverList(
                      delegate: SliverChildBuilderDelegate(
                        (_, i) => KodaTrackTile(
                          track: tracks[i],
                          appState: appState,
                          onTap: () => appState.playTracks(tracks, i, contextLabel: title),
                        ),
                        childCount: tracks.length,
                      ),
                    ),
                  ),
                ],
              ),
              if (appState.currentTrack != null)
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 14 + MediaQuery.of(context).padding.bottom,
                  child: KodaMiniPlayerBar(appState: appState),
                ),
            ],
          ),
        );
      },
    );
  }
}
