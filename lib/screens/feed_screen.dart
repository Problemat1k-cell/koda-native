import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/pulse_ribbon.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';

class FeedScreen extends StatelessWidget {
  final KodaAppState appState;
  const FeedScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    final mood = appState.currentMoodPreset;
    final wavePlaying = appState.isPlaying && appState.playContext.startsWith('Моя волна');

    return RefreshIndicator(
      color: KodaColors.lime,
      backgroundColor: KodaColors.surface2,
      onRefresh: () => appState.refreshWave(startPlayback: false),
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
              child: Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Color(0xFF1D1F25), KodaColors.surface],
                  ),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(
                    color: wavePlaying ? KodaColors.lime.withValues(alpha: 0.35) : KodaColors.border,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Row(
                          children: [
                            Container(
                              width: 7,
                              height: 7,
                              decoration: const BoxDecoration(
                                color: KodaColors.lime,
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 7),
                            const Text(
                              'МОЯ ВОЛНА • NATIVE',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.4,
                                color: KodaColors.lime,
                              ),
                            ),
                          ],
                        ),
                        GestureDetector(
                          onTap: () => appState.refreshWave(startPlayback: false),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                            decoration: BoxDecoration(
                              color: KodaColors.surface2,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: KodaColors.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (appState.loadingWave)
                                  const SizedBox(
                                    width: 12,
                                    height: 12,
                                    child: CircularProgressIndicator(strokeWidth: 1.8, color: KodaColors.lime),
                                  )
                                else
                                  const Icon(CupertinoIcons.waveform_path, size: 13, color: KodaColors.lime),
                                const SizedBox(width: 5),
                                const Text('Обновить', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    PulseRibbonWidget(playing: wavePlaying, mood: appState.selectedMood),
                    const SizedBox(height: 6),
                    const Text(
                      'Моя волна',
                      style: TextStyle(fontSize: 28, fontWeight: FontWeight.w800, letterSpacing: -0.6),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      mood.subtitle,
                      style: const TextStyle(fontSize: 13, color: KodaColors.text2),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () {
                            if (wavePlaying) {
                              appState.togglePlayPause();
                            } else {
                              appState.playTracks(
                                appState.waveTracks,
                                0,
                                contextLabel: 'Моя волна • ${mood.label}',
                              );
                            }
                          },
                          child: Container(
                            width: 52,
                            height: 52,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Icon(
                                wavePlaying ? CupertinoIcons.pause_fill : CupertinoIcons.play_fill,
                                color: Colors.black,
                                size: 22,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                wavePlaying ? 'Волна играет' : 'Слушать волну',
                                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                appState.waveTracks.take(3).map((t) => t.primaryArtist).toSet().join(', '),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(fontSize: 12, color: KodaColors.text2),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: KodaAppState.moods.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 7),
                        itemBuilder: (_, idx) {
                          final m = KodaAppState.moods[idx];
                          final active = appState.selectedMood == m.id;
                          return GestureDetector(
                            onTap: () => appState.setMood(m.id, playNow: wavePlaying),
                            child: AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              padding: const EdgeInsets.symmetric(horizontal: 14),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: active ? Colors.white : Colors.white.withValues(alpha: 0.06),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: active ? Colors.white : KodaColors.border),
                              ),
                              child: Text(
                                m.label,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                  color: active ? Colors.black : KodaColors.text2,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Сцена', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  Row(
                    children: [
                      _regionTab('RU', appState.sceneRegion == 'RU', () => appState.setSceneRegion('RU')),
                      const SizedBox(width: 14),
                      _regionTab('GLOBAL', appState.sceneRegion == 'GLOBAL', () => appState.setSceneRegion('GLOBAL')),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 224,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: appState.currentScene.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, idx) {
                  final artist = appState.currentScene[idx];
                  return GestureDetector(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ArtistScreen(
                            artistName: artist.name,
                            initialPicture: artist.picture,
                            appState: appState,
                          ),
                        ),
                      );
                    },
                    child: SizedBox(
                      width: 144,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Container(
                              width: 144,
                              height: 174,
                              decoration: BoxDecoration(
                                color: KodaColors.surface2,
                                border: Border.all(color: KodaColors.border),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: artist.picture.startsWith('http')
                                  ? CachedNetworkImage(imageUrl: artist.picture, fit: BoxFit.cover)
                                  : Center(
                                      child: Text(
                                        artist.name.substring(0, math.min(2, artist.name.length)).toUpperCase(),
                                        style: TextStyle(
                                          fontSize: 30,
                                          fontWeight: FontWeight.w800,
                                          color: Colors.white.withValues(alpha: 0.2),
                                        ),
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            artist.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600),
                          ),
                          Text(
                            artist.genre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 12, color: KodaColors.text2),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 22, 20, 10),
              child: Text('Сейчас в потоке', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(10, 0, 10, 170),
            sliver: SliverList(
              delegate: SliverChildBuilderDelegate(
                (_, idx) {
                  final t = appState.waveTracks[idx];
                  return KodaTrackTile(
                    track: t,
                    appState: appState,
                    onTap: () => appState.playTracks(
                      appState.waveTracks,
                      idx,
                      contextLabel: 'Моя волна • ${mood.label}',
                    ),
                  );
                },
                childCount: appState.waveTracks.length,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _regionTab(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: active ? Colors.white : KodaColors.text3,
            ),
          ),
          const SizedBox(height: 3),
          Container(
            height: 2,
            width: 24,
            decoration: BoxDecoration(
              color: active ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}
