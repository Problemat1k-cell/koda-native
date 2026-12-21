import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import '../widgets/koda_icons.dart';
import '../widgets/pulse_ribbon.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';
import 'playlist_screen.dart';

class FeedScreen extends StatelessWidget {
  final KodaAppState appState;
  const FeedScreen({super.key, required this.appState});

  void _openWaveStudioSheet(BuildContext context) {
    appState.hapticLight();
    KodaWaveFilters draft = appState.waveFilters;
    const scenes = ['Всё', 'RU', 'Global'];
    const langs = ['Любой', 'Русский', 'Иностранный'];
    const eras = ['Любая', 'Свежее (24–26)', '2020-е', '2010-е', '2000-е', '90-е'];
    const genres = ['Хип-хоп', 'R&B', 'Андерграунд', 'Трэп', 'Альтернатива', 'Поп', 'Рок', 'Фонк'];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF131317),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            Widget chipGroup(List<String> opts, String selected, ValueChanged<String> onPick) {
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: opts.map((o) {
                  final on = selected == o;
                  return GestureDetector(
                    onTap: () => setSheet(() => onPick(o)),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                      decoration: BoxDecoration(
                        color: on ? Colors.white : KodaColors.surface2,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: on ? Colors.white : KodaColors.border),
                      ),
                      child: Text(
                        o,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: on ? Colors.black : KodaColors.text2,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            }

            return DraggableScrollableSheet(
              initialChildSize: 0.78,
              maxChildSize: 0.92,
              minChildSize: 0.5,
              expand: false,
              builder: (_, sc) {
                return ListView(
                  controller: sc,
                  padding: const EdgeInsets.fromLTRB(20, 10, 20, 32),
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Настройка волны', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                        TextButton(
                          onPressed: () => setSheet(() => draft = const KodaWaveFilters()),
                          child: const Text('Сбросить', style: TextStyle(color: KodaColors.text2)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    const Text('СЦЕНА', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.3, color: KodaColors.text2)),
                    const SizedBox(height: 8),
                    chipGroup(scenes, draft.scene, (v) => draft = draft.copyWith(scene: v)),
                    const SizedBox(height: 16),
                    const Text('ЯЗЫК', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.3, color: KodaColors.text2)),
                    const SizedBox(height: 8),
                    chipGroup(langs, draft.lang, (v) => draft = draft.copyWith(lang: v)),
                    const SizedBox(height: 16),
                    const Text('ЭПОХА', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.3, color: KodaColors.text2)),
                    const SizedBox(height: 8),
                    chipGroup(eras, draft.era, (v) => draft = draft.copyWith(era: v)),
                    const SizedBox(height: 16),
                    const Text('ЖАНРЫ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.3, color: KodaColors.text2)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: genres.map((g) {
                        final on = draft.genres.contains(g);
                        return GestureDetector(
                          onTap: () {
                            setSheet(() {
                              final next = List<String>.of(draft.genres);
                              if (on) {
                                next.remove(g);
                              } else {
                                next.add(g);
                              }
                              draft = draft.copyWith(genres: next);
                            });
                          },
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                            decoration: BoxDecoration(
                              color: on ? KodaColors.lime : KodaColors.surface2,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: on ? KodaColors.lime : KodaColors.border),
                            ),
                            child: Text(
                              g,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: on ? Colors.black : KodaColors.text2,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Без ИИ-треков и ремиксов', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                              Text('Только оригинальные студийные версии', style: TextStyle(fontSize: 12, color: KodaColors.text2)),
                            ],
                          ),
                        ),
                        Transform.scale(
                          scale: 0.86,
                          child: CupertinoSwitch(
                            value: draft.noAiTracks,
                            activeTrackColor: KodaColors.lime,
                            onChanged: (v) => setSheet(() => draft = draft.copyWith(noAiTracks: v)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Только с вокалом', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                              Text('Пропускать инструменталы', style: TextStyle(fontSize: 12, color: KodaColors.text2)),
                            ],
                          ),
                        ),
                        Transform.scale(
                          scale: 0.86,
                          child: CupertinoSwitch(
                            value: draft.vocalOnly,
                            activeTrackColor: KodaColors.lime,
                            onChanged: (v) => setSheet(() => draft = draft.copyWith(vocalOnly: v)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                        ),
                        onPressed: () {
                          Navigator.pop(ctx);
                          appState.updateWaveFilters(draft, launchNow: true);
                        },
                        child: const Text('Применить и запустить волну', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 15)),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final mood = appState.currentMoodPreset;
    final wavePlaying = appState.isPlaying && appState.playContext.startsWith('Моя волна');
    final upcoming = appState.waveTracks.take(3).toList();
    final filterCount = appState.waveFilters.activeCount;

    return RefreshIndicator(
      color: KodaColors.lime,
      backgroundColor: KodaColors.surface2,
      onRefresh: () => appState.refreshWave(startPlayback: false),
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          // HERO: LIVING MESH AURORA "МОЯ ВОЛНА"
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
              child: WaveMeshBackground(
                playing: wavePlaying,
                mood: appState.selectedMood,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Clean non-crowded top bar
                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.34),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (wavePlaying)
                                  const MiniAcousticBars(playing: true, height: 11)
                                else
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: const BoxDecoration(color: KodaColors.lime, shape: BoxShape.circle),
                                  ),
                                const SizedBox(width: 6),
                                const Text(
                                  'МОЯ ВОЛНА',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.2,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Spacer(),
                          KodaTapScale(
                            onTap: () => _openWaveStudioSheet(context),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.36),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: filterCount > 0 ? KodaColors.lime.withValues(alpha: 0.5) : Colors.white.withValues(alpha: 0.12),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  KodaVectorIcon(
                                    KodaIconType.sliders,
                                    size: 13,
                                    color: filterCount > 0 ? KodaColors.lime : Colors.white,
                                  ),
                                  const SizedBox(width: 5),
                                  Text(
                                    filterCount > 0 ? 'Фильтры ($filterCount)' : 'Настроить',
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      fontWeight: FontWeight.w600,
                                      color: filterCount > 0 ? KodaColors.lime : Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 30),

                      // Hero Title + Play Action
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          KodaTapScale(
                            scale: 0.90,
                            onTap: () {
                              if (wavePlaying) {
                                appState.togglePlayPause();
                              } else if (appState.waveTracks.isNotEmpty) {
                                appState.playTracks(
                                  appState.waveTracks,
                                  0,
                                  contextLabel: 'Моя волна • ${mood.label}',
                                );
                              } else {
                                appState.refreshWave(startPlayback: true);
                              }
                            },
                            child: Container(
                              width: 58,
                              height: 58,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.45),
                                    blurRadius: 18,
                                    offset: const Offset(0, 8),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: appState.loadingWave && appState.waveTracks.isEmpty
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.black),
                                      )
                                    : KodaVectorIcon(
                                        wavePlaying ? KodaIconType.pause : KodaIconType.play,
                                        color: Colors.black,
                                        size: 24,
                                      ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 14),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text(
                                  'Моя волна',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 27, fontWeight: FontWeight.w800, letterSpacing: -0.6, height: 1.1),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  wavePlaying
                                      ? 'Играет • ${mood.subtitle}'
                                      : (upcoming.isEmpty
                                          ? mood.subtitle
                                          : upcoming.map((t) => t.primaryArtist).toSet().join(', ')),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.72)),
                                ),
                              ],
                            ),
                          ),
                          KodaTapScale(
                            scale: 0.90,
                            onTap: () => appState.refreshWave(startPlayback: wavePlaying),
                            child: Container(
                              width: 38,
                              height: 38,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.1),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                              ),
                              child: Center(
                                child: appState.loadingWave
                                    ? const SizedBox(
                                        width: 15,
                                        height: 15,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: KodaColors.lime),
                                      )
                                    : const Icon(CupertinoIcons.refresh, size: 17, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 18),

                      // Mood Rail
                      SizedBox(
                        height: 35,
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
                                  color: active ? Colors.white : Colors.black.withValues(alpha: 0.34),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: active ? Colors.white : Colors.white.withValues(alpha: 0.12),
                                  ),
                                ),
                                child: Text(
                                  m.label,
                                  style: TextStyle(
                                    fontSize: 12.5,
                                    fontWeight: FontWeight.w600,
                                    color: active ? Colors.black : Colors.white.withValues(alpha: 0.8),
                                  ),
                                ),
                              ),
                            );
                          },
                        ),
                      ),

                      if (upcoming.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.36),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
                          ),
                          child: Row(
                            children: [
                              SizedBox(
                                width: 22.0 + (upcoming.length - 1) * 14.0,
                                height: 22,
                                child: Stack(
                                  children: List.generate(upcoming.length, (i) {
                                    return Positioned(
                                      left: i * 14.0,
                                      child: TrackCoverArt(url: upcoming[i].cover, size: 22, radius: 6),
                                    );
                                  }),
                                ),
                              ),
                              const SizedBox(width: 9),
                              Expanded(
                                child: Text(
                                  'Далее: ${upcoming.map((t) => t.title).join(' • ')}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12, color: KodaColors.text2),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ),
          ),

          // Scene section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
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
                  return KodaTapScale(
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
                                  ? CachedNetworkImage(imageUrl: artist.picture, fit: BoxFit.cover, memCacheWidth: 360)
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

          // 2x2 Curated Collections
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 22, 20, 12),
              child: Text('Подборки', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate(
                (context, idx) {
                  final col = appState.collections[idx];
                  return KodaTapScale(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PlaylistScreen(
                            title: col.title,
                            subtitle: col.tag,
                            cover: col.cover,
                            tracks: const [],
                            loader: () => appState.api.fetchCollectionTracks(col.queries),
                            appState: appState,
                          ),
                        ),
                      );
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: col.colors.map((c) => Color(c)).toList(),
                          ),
                          border: Border.all(color: KodaColors.border),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (col.cover.startsWith('http'))
                              Opacity(
                                opacity: 0.42,
                                child: CachedNetworkImage(imageUrl: col.cover, fit: BoxFit.cover, memCacheWidth: 320),
                              ),
                            Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Color(0x220A0A0C), Color(0xDF0A0A0C)],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    col.tag,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.3,
                                      color: KodaColors.text2,
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    col.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                childCount: appState.collections.length,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.5,
              ),
            ),
          ),

          // Stream tracks
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 24, 20, 10),
              child: Text('Сейчас в потоке', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            ),
          ),
          if (appState.waveTracks.isEmpty && appState.loadingWave)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 36),
                child: Center(child: CircularProgressIndicator(color: KodaColors.lime)),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 175),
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
