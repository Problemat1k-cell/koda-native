import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import '../widgets/koda_icons.dart';
import '../widgets/pulse_ribbon.dart';
import '../widgets/signal_art.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';
import 'playlist_screen.dart';
import 'wave_studio_screen.dart';

class FeedScreen extends StatelessWidget {
  final KodaAppState appState;
  const FeedScreen({super.key, required this.appState});

  void _openWaveStudio(BuildContext context) {
    appState.hapticLight();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => WaveStudioScreen(appState: appState)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final mood = appState.currentMoodPreset;
    final waveActive = appState.currentTrack != null && appState.playContext.startsWith('Моя волна');
    final wavePlaying = appState.isPlaying && waveActive;
    final upcoming = appState.waveTracks.take(3).toList();
    final wf = appState.waveFilters;
    final activeTags = wf.activeTags;
    final recent = appState.history.take(12).toList();

    return RefreshIndicator(
      color: p.lime,
      backgroundColor: p.surface2,
      onRefresh: () => appState.refreshWave(startPlayback: false),
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Твоя музыка', style: TextStyle(color: p.text3, fontSize: 12, fontWeight: FontWeight.w700, letterSpacing: .5)),
                            const SizedBox(height: 3),
                            Text('Для вас', style: TextStyle(color: p.text, fontSize: 30, letterSpacing: -1, fontWeight: FontWeight.w800)),
                          ],
                        ),
                      ),
                      DecoratedBox(
                        decoration: BoxDecoration(
                          color: p.lime.withValues(alpha: .12),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: p.lime.withValues(alpha: .25)),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          child: Row(mainAxisSize: MainAxisSize.min, children: [
                            Icon(Icons.auto_awesome_rounded, size: 13, color: p.lime),
                            const SizedBox(width: 5),
                            Text('умный микс', style: TextStyle(color: p.lime, fontSize: 11, fontWeight: FontWeight.w800)),
                          ]),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Row(children: [
                    Expanded(child: _quickMix(p, Icons.favorite_rounded, 'Любимые', pluralTracksRu(appState.likes.length), () { if (appState.likes.isNotEmpty) appState.playTracks(appState.likes, 0, contextLabel: 'Мне нравится'); else appState.showStatus('Добавьте любимые треки'); })),
                    const SizedBox(width: 8),
                    Expanded(child: _quickMix(p, Icons.download_done_rounded, 'Офлайн', pluralTracksRu(appState.offline.records.length), () { final tracks = appState.offline.records.map((r) => r.track).toList(); if (tracks.isNotEmpty) appState.playTracks(tracks, 0, contextLabel: 'Офлайн'); else appState.showStatus('Пока нет загрузок'); })),
                  ]),
                  const SizedBox(height: 18),
                  Text('Быстрые миксы', style: TextStyle(color: p.text, fontSize: 17, fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  SizedBox(
                    height: 104,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: 4,
                      separatorBuilder: (_, __) => const SizedBox(width: 10),
                      itemBuilder: (_, index) {
                        const mixes = [
                          ('Ночной вайб', 'night', 'Мягкий бас'),
                          ('Фонк на максимум', 'phonk', 'Громче, быстрее'),
                          ('В дорогу', 'drive', 'Ритм без пауз'),
                          ('Спокойный вечер', 'chill', 'Без суеты'),
                        ];
                        final mix = mixes[index];
                        return _mixCard(p, mix.$1, mix.$3, const [
                          'assets/art/gen_under.jpg',
                          'assets/art/gen_phonk.jpg',
                          'assets/art/col_drive.jpg',
                          'assets/art/col_night.jpg',
                        ][index], () {
                          appState.setMood(mix.$2, playNow: false);
                          appState.refreshWave(startPlayback: true);
                        });
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          // ==================== SIGNATURE KODA PULSE HERO CARD (UNIQUE KODA IDENTITY!) ====================
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 10, 18, 4),
              child: Container(
                padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomCenter,
                    colors: [
                      Color.lerp(p.surface, p.surface2, .38)!,
                      p.surface,
                      Color.lerp(p.surface, p.bg, .55)!,
                    ],
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: p.borderHi,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: p.lime.withValues(alpha: .045),
                      blurRadius: 34,
                      spreadRadius: 2,
                    ),
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.22),
                      blurRadius: 18,
                      offset: const Offset(0, 9),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Eyebrow + Wave Studio button
                    Row(
                      children: [
                        Expanded(
                          child: Row(
                            children: [
                              if (wavePlaying)
                                MiniAcousticBars(playing: true, color: p.lime, height: 11)
                              else
                                Container(
                                  width: 7,
                                  height: 7,
                                  decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle),
                                ),
                              const SizedBox(width: 7),
                              Flexible(
                                child: Text(
                                  'KODA SIGNAL',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.35,
                                    color: p.lime,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        KodaTapScale(
                          onTap: () => _openWaveStudio(context),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                            decoration: BoxDecoration(
                              color: p.surface2,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: wf.activeCount > 0 ? p.lime.withValues(alpha: 0.5) : p.border,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                KodaVectorIcon(
                                  KodaIconType.sliders,
                                  size: 13,
                                  color: wf.activeCount > 0 ? p.lime : p.text,
                                ),
                                const SizedBox(width: 5),
                                Text(
                                  wf.activeCount > 0 ? 'Фильтры (${wf.activeCount})' : 'Настроить',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w600,
                                    color: wf.activeCount > 0 ? p.lime : p.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 6),

                    // Truly infinite Ticker-driven KODA Sonic Field (ZERO loop seam!)
                    KodaSignalArt(mood: wf.mood),

                    const SizedBox(height: 4),

                    Text(
                      'Моя волна',
                      style: TextStyle(
                        fontSize: 25,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                        color: p.text,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      upcoming.isEmpty
                          ? mood.subtitle
                          : '${mood.subtitle} • ${upcoming.map((t) => t.primaryArtist).toSet().join(', ')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, color: p.text2),
                    ),

                    if (activeTags.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          ...activeTags.take(4).map((tag) {
                            return Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: p.lime.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: p.lime.withValues(alpha: 0.35)),
                              ),
                              child: Text(
                                tag,
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: p.lime),
                              ),
                            );
                          }),
                          GestureDetector(
                            onTap: () => appState.updateWaveFilters(const KodaWaveFilters(), launchNow: wavePlaying),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: p.surface2,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: p.border),
                              ),
                              child: Text(
                                'Без фильтров ×',
                                style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: p.text2),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],

                    const SizedBox(height: 14),

                    // Play CTA + Refresh Impulse
                    Row(
                      children: [
                        KodaTapScale(
                          scale: 0.90,
                          onTap: () {
                            if (waveActive) {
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
                            width: 52,
                            height: 52,
                            decoration: BoxDecoration(
                              color: p.text,
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: appState.loadingWave && appState.waveTracks.isEmpty
                                  ? SizedBox(
                                      width: 20,
                                      height: 20,
                                      child: CircularProgressIndicator(strokeWidth: 2.2, color: p.bg),
                                    )
                                  : KodaVectorIcon(
                                      wavePlaying ? KodaIconType.pause : KodaIconType.play,
                                      color: p.bg,
                                      size: 21,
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
                                wavePlaying ? 'Пауза' : waveActive ? 'Продолжить' : 'Слушать волну',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.text),
                              ),
                              const SizedBox(height: 1),
                              Text(
                                wf.proEnabled ? '${wf.bpm} BPM • Открытия ${wf.discovery}%' : 'Поток под ваш вкус',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: p.text2),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        KodaTapScale(
                          scale: 0.90,
                          onTap: () => appState.refreshWave(startPlayback: wavePlaying),
                          child: Container(
                            width: 40,
                            height: 40,
                            decoration: BoxDecoration(
                              color: p.surface2,
                              shape: BoxShape.circle,
                              border: Border.all(color: p.borderHi),
                            ),
                            child: Center(
                              child: appState.loadingWave
                                  ? SizedBox(
                                      width: 15,
                                      height: 15,
                                      child: CircularProgressIndicator(strokeWidth: 2, color: p.lime),
                                    )
                                  : Icon(CupertinoIcons.refresh, size: 18, color: p.lime),
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Clean Mood Rail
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
                                color: active ? p.text : p.surface2,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: active ? p.text : p.border),
                              ),
                              child: Text(
                                m.label,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w600,
                                  color: active ? p.bg : p.text2,
                                ),
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    // Next-Up Capsule
                    if (upcoming.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      KodaTapScale(
                        scale: 0.98,
                        onTap: () => appState.playTracks(appState.waveTracks, 0, contextLabel: 'Моя волна • ${mood.label}'),
                        child: Container(
                          height: 40,
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          decoration: BoxDecoration(
                            color: p.text.withValues(alpha: 0.045),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(color: p.border),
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
                                      child: TrackCoverArt(
                                        url: upcoming[i].cover,
                                        size: 22,
                                        radius: 6,
                                        fallbackArtist: upcoming[i].primaryArtist,
                                        fallbackTitle: upcoming[i].title,
                                      ),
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
                                  style: TextStyle(fontSize: 12, color: p.text2),
                                ),
                              ),
                              Icon(CupertinoIcons.chevron_right, size: 14, color: p.text3),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),

          if (recent.isNotEmpty) ...[
            SliverToBoxAdapter(child: Padding(padding: const EdgeInsets.fromLTRB(20, 22, 20, 10), child: Text('Слушали недавно', style: TextStyle(color: p.text, fontSize: 23, fontWeight: FontWeight.w800)))),
            SliverToBoxAdapter(child: SizedBox(height: 184, child: ListView.separated(scrollDirection: Axis.horizontal, padding: const EdgeInsets.symmetric(horizontal: 20), itemCount: recent.length, separatorBuilder: (_, __) => const SizedBox(width: 12), itemBuilder: (_, i) {
              final tracks = recent;
              final t = tracks[i];
              return KodaTapScale(onTap: () => appState.playTracks(tracks, i, contextLabel: 'Слушали недавно'), child: SizedBox(width: 124, child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Stack(alignment: Alignment.bottomRight, children: [TrackCoverArt(url: t.cover, size: 124, radius: 16, fallbackArtist: t.primaryArtist, fallbackTitle: t.title), Container(margin: const EdgeInsets.all(8), width: 34, height: 34, decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle), child: Icon(Icons.play_arrow_rounded, color: p.isLight ? Colors.white : Colors.black))]),
                const SizedBox(height: 8), Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.text, fontWeight: FontWeight.w700)), Text(t.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.text2, fontSize: 12)),
              ])));
            }))),
          ],
          // Scene section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Сцена', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.text)),
                  Row(
                    children: [
                      _regionTab(p, 'RU', appState.sceneRegion == 'RU', () => appState.setSceneRegion('RU')),
                      const SizedBox(width: 14),
                      _regionTab(p, 'GLOBAL', appState.sceneRegion == 'GLOBAL', () => appState.setSceneRegion('GLOBAL')),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 244,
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
                              height: 170,
                              decoration: BoxDecoration(
                                color: p.surface2,
                                border: Border.all(color: p.border),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: artist.picture.startsWith('http')
                                  ? CachedNetworkImage(
                                      imageUrl: artist.picture,
                                      httpHeaders: kImageHeaders,
                                      fit: BoxFit.cover,
                                      memCacheWidth: 360,
                                    )
                                  : Center(
                                      child: Text(
                                        artist.name.substring(0, math.min(2, artist.name.length)).toUpperCase(),
                                        style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: p.text3),
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            artist.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.text),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            artist.genre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, height: 1.2, color: p.text2),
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
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
              child: Text('Подборки', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.text)),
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
                          border: Border.all(color: p.border),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              const [
                                'assets/art/col_night.jpg',
                                'assets/art/col_drive.jpg',
                                'assets/art/col_focus.jpg',
                                'assets/art/col_under.jpg',
                              ][idx % 4],
                              fit: BoxFit.cover,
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
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.3,
                                      color: Colors.white.withValues(alpha: 0.65),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    col.title,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 14.5, height: 1.18, fontWeight: FontWeight.w800, color: Colors.white),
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

          // KODA Artist Releases (Approved Community Releases)
          if (appState.approvedReleases.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Релизы KODA', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.text)),
                    Text('${appState.approvedReleases.length}', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.lime)),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 192,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: appState.approvedReleases.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, idx) {
                    final rel = appState.approvedReleases[idx];
                    final allTracks = appState.approvedReleases.map((r) => r.toTrack()).toList();
                    return KodaTapScale(
                      onTap: () => appState.playTracks(allTracks, idx, contextLabel: 'Релизы KODA'),
                      child: SizedBox(
                        width: 136,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TrackCoverArt(url: rel.coverUrl, size: 136, radius: 16, fallbackArtist: rel.artist, fallbackTitle: rel.title),
                            const SizedBox(height: 6),
                            Text(rel.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: p.text)),
                            Text(rel.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: p.text2)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],

          // Stream tracks
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
              child: Text('Сейчас в потоке', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.text)),
            ),
          ),
          if (appState.waveTracks.isEmpty && appState.loadingWave)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Center(child: CircularProgressIndicator(color: p.lime)),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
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

  Widget _quickMix(KodaPalette p, IconData icon, String title, String subtitle, VoidCallback onTap) => KodaTapScale(onTap: onTap, child: Container(
    padding: const EdgeInsets.all(10), decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(10)), child: Row(children: [
      Container(width: 30, height: 30, decoration: BoxDecoration(color: p.lime.withValues(alpha: .15), borderRadius: BorderRadius.circular(8)), child: Icon(icon, color: p.lime, size: 20)), const SizedBox(width: 9),
      Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: p.text, fontWeight: FontWeight.w800, fontSize: 13)), Text(subtitle, style: TextStyle(color: p.text2, fontSize: 11))])),
    ]),
  ));

  Widget _mixCard(KodaPalette p, String title, String subtitle, String asset, VoidCallback onTap) {
    return KodaTapScale(
      scale: .97,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: SizedBox(
          width: 166,
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.asset(asset, fit: BoxFit.cover),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [Colors.black.withValues(alpha: .08), Colors.black.withValues(alpha: .82)],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(12),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.end,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(color: Colors.white, fontSize: 13.5, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: Colors.white.withValues(alpha: .72), fontSize: 11)),
                  ],
                ),
              ),
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  width: 27,
                  height: 27,
                  decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle),
                  child: Icon(Icons.play_arrow_rounded, color: p.bg, size: 17),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _regionTab(KodaPalette p, String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: active ? p.text : p.text3),
          ),
          const SizedBox(height: 3),
          Container(
            height: 2,
            width: 24,
            decoration: BoxDecoration(
              color: active ? p.text : Colors.transparent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}
