import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../data/models/koda_models.dart';
import '../../features/library/screens/koda_playlist_screen.dart';
import '../../features/player/widgets/koda_track_sheets.dart';
import '../../state/koda_store.dart';
import '../theme/koda_theme.dart';
import 'koda_artwork.dart';
import 'koda_icons.dart';
import 'koda_provider_icons.dart';
import 'koda_surface.dart';

/// 4-Page Swipeable Charts Carousel (Tracks · Artists · Albums · Playlists)
/// with animated pill-dot indicator & RU / GLOBAL region switcher.
class KodaChartsCarousel extends StatefulWidget {
  final KodaStore store;
  final void Function(String artistName, String picture)? onOpenArtist;

  const KodaChartsCarousel({
    super.key,
    required this.store,
    this.onOpenArtist,
  });

  @override
  State<KodaChartsCarousel> createState() => _KodaChartsCarouselState();
}

class _KodaChartsCarouselState extends State<KodaChartsCarousel> {
  final PageController _pageCtrl = PageController();
  int _page = 0;

  static const _pageTitles = ['Треки', 'Артисты', 'Альбомы', 'Плейлисты'];

  @override
  void dispose() {
    _pageCtrl.dispose();
    super.dispose();
  }

  void _jumpTo(int idx) {
    if (_page == idx) return;
    widget.store.hapticSelection();
    setState(() => _page = idx);
    _pageCtrl.animateToPage(
      idx,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
    );
  }

  void _openAllTracks(List<KodaTrack> tracks, String region) {
    if (tracks.isEmpty) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KodaPlaylistScreen(
          title: 'Чарт треков · $region',
          subtitle: 'Главные хиты прямо сейчас',
          cover: tracks.first.cover,
          initialTracks: tracks,
          store: widget.store,
          onOpenArtist: widget.onOpenArtist,
        ),
      ),
    );
  }

  void _openEditorialPlaylist(KodaEditorialPlaylist pl) {
    widget.store.hapticLight();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KodaPlaylistScreen(
          title: pl.title,
          subtitle: pl.subtitle,
          cover: pl.cover,
          initialTracks: pl.tracks,
          store: widget.store,
          onOpenArtist: widget.onOpenArtist,
          loader: pl.tracks.isNotEmpty
              ? null
              : () async {
                  final sc = pl.providerId == 'soundcloud'
                      ? await Future.wait(pl.seeds.take(3).map((s) => widget.store.api.soundcloud.searchTracks(s, limit: 6)))
                      : const <List<KodaTrack>>[];
                  if (sc.isNotEmpty) {
                    final merged = <KodaTrack>[];
                    final seen = <String>{};
                    for (final b in sc) {
                      for (final t in b) {
                        if (seen.add(t.trackKey)) merged.add(t);
                      }
                    }
                    if (merged.length >= 6) return merged;
                  }
                  return widget.store.api.fetchCollectionTracks(pl.seeds);
                },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final store = widget.store;
    final bundle = store.currentChartBundle;
    final tracks = bundle?.tracks ?? store.currentChart;
    final artists = bundle?.artists ?? const <KodaArtist>[];
    final albums = bundle?.albums ?? const <KodaAlbum>[];
    final playlists = bundle?.playlists ?? const <KodaEditorialPlaylist>[];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header: `Чарты` + animated 4-dot indicator + `RU / GLOBAL`
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Text('Чарты', style: KodaType.section(p.text)),
              const SizedBox(width: 10),
              // Interactive 4-dot page indicator (like video_2.mp4!)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(4, (i) {
                  final active = _page == i;
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: () => _jumpTo(i),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3, vertical: 6),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOutCubic,
                        width: active ? 18 : 6,
                        height: 6,
                        decoration: BoxDecoration(
                          color: active ? p.lime : p.text3.withValues(alpha: 0.40),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  );
                }),
              ),
              const Spacer(),
              _regionBtn(p, 'RU', store.chartRegion == 'RU', () => store.loadChart('RU')),
              const SizedBox(width: 12),
              _regionBtn(p, 'GLOBAL', store.chartRegion == 'GLOBAL', () => store.loadChart('GLOBAL')),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // 4 Quick Category Pills (synced with PageView swipe!)
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: List.generate(4, (i) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: KodaPill(
                    label: _pageTitles[i],
                    height: 32,
                    active: _page == i,
                    onTap: () => _jumpTo(i),
                  ),
                );
              }),
            ),
          ),
        ),
        const SizedBox(height: 12),

        if (store.loadingChart && tracks.isEmpty)
          SizedBox(
            height: 290,
            child: Center(child: CircularProgressIndicator(color: p.lime)),
          )
        else
          SizedBox(
            height: 344,
            child: PageView(
              controller: _pageCtrl,
              physics: const BouncingScrollPhysics(),
              onPageChanged: (i) {
                if (_page != i) {
                  widget.store.hapticSelection();
                  setState(() => _page = i);
                }
              },
              children: [
                // PAGE 0: TRACKS (Top 5 inline + "Все треки >")
                _buildTracksPage(p, store, tracks),
                // PAGE 1: ARTISTS (Top 5 ranked artists with circular photos)
                _buildArtistsPage(p, artists),
                // PAGE 2: ALBUMS (Top 5 ranked albums/releases)
                _buildAlbumsPage(p, albums),
                // PAGE 3: PLAYLISTS (Curated multi-platform + KODA playlists)
                _buildPlaylistsPage(p, playlists),
              ],
            ),
          ),
      ],
    );
  }

  Widget _buildTracksPage(KodaPalette p, KodaStore store, List<KodaTrack> tracks) {
    if (tracks.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Не удалось загрузить чарт', style: KodaType.caption(p.text2)),
            const SizedBox(height: 10),
            KodaPill(
              label: 'Обновить',
              icon: KodaIcon.refresh,
              height: 34,
              active: true,
              onTap: () => store.loadChart(store.chartRegion, force: true),
            ),
          ],
        ),
      );
    }
    final shown = tracks.take(5).toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 10),
      child: Column(
        children: [
          ...List.generate(shown.length, (idx) {
            final t = shown[idx];
            return KodaTrackRow(
              track: t,
              store: store,
              rank: idx + 1,
              onTap: () => store.playTracks(tracks, idx, contextLabel: 'Чарт ${store.chartRegion}'),
              onMore: () => showKodaTrackActionsSheet(
                context,
                store,
                t,
                onOpenArtist: widget.onOpenArtist,
              ),
            );
          }),
          if (tracks.length > 5)
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 4, 10, 0),
              child: KodaTapScale(
                scale: 0.97,
                onTap: () => _openAllTracks(tracks, store.chartRegion),
                child: Container(
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.border, width: 0.8),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Все ${tracks.length} треков чарта', style: KodaType.caption(p.text2, size: 12, weight: FontWeight.w600)),
                      const SizedBox(width: 4),
                      KodaVectorIcon(KodaIcon.chevronRight, size: 13, color: p.text3),
                    ],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildArtistsPage(KodaPalette p, List<KodaArtist> artists) {
    if (artists.isEmpty) {
      return Center(child: Text('Артисты чарта загружаются...', style: KodaType.caption(p.text2)));
    }
    final shown = artists.take(5).toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: KodaCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          children: List.generate(shown.length, (idx) {
            final a = shown[idx];
            final pic = widget.store.cachedArtistPic(a.name) ?? a.picture;
            return Column(
              children: [
                KodaTapScale(
                  scale: 0.985,
                  onTap: () => widget.onOpenArtist?.call(a.name, pic),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 24,
                          child: Text(
                            '${idx + 1}',
                            textAlign: TextAlign.center,
                            style: KodaType.monoStyle(idx == 0 ? p.lime : p.text3, size: 12.5, weight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 10),
                        ClipOval(
                          child: Container(
                            width: 46,
                            height: 46,
                            color: p.surface2,
                            child: pic.startsWith('http')
                                ? CachedNetworkImage(imageUrl: kodaResolveImageUrl(pic), httpHeaders: kKodaImageHeaders, fit: BoxFit.cover, memCacheWidth: 140)
                                : Center(child: Text(a.name.substring(0, 1).toUpperCase(), style: KodaType.title(p.text2))),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15)),
                              Text(a.genre.isNotEmpty ? a.genre : 'Исполнитель', style: KodaType.caption(p.text2, size: 12)),
                            ],
                          ),
                        ),
                        KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
                      ],
                    ),
                  ),
                ),
                if (idx < shown.length - 1) Divider(height: 1, color: p.border),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildAlbumsPage(KodaPalette p, List<KodaAlbum> albums) {
    if (albums.isEmpty) {
      return Center(child: Text('Альбомы чарта загружаются...', style: KodaType.caption(p.text2)));
    }
    final shown = albums.take(5).toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: KodaCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          children: List.generate(shown.length, (idx) {
            final alb = shown[idx];
            return Column(
              children: [
                KodaTapScale(
                  scale: 0.985,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => KodaPlaylistScreen(
                        title: alb.title,
                        subtitle: alb.artist,
                        cover: alb.cover,
                        store: widget.store,
                        onOpenArtist: widget.onOpenArtist,
                        loader: () => widget.store.api.fetchAlbumTracks(alb),
                      ),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 7),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 24,
                          child: Text(
                            '${idx + 1}',
                            textAlign: TextAlign.center,
                            style: KodaType.monoStyle(idx == 0 ? p.lime : p.text3, size: 12.5, weight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 10),
                        KodaCoverArt(url: alb.cover, size: 46, radius: 10, fallbackArtist: alb.artist, fallbackTitle: alb.title),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(alb.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
                              Text(alb.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
                            ],
                          ),
                        ),
                        KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
                      ],
                    ),
                  ),
                ),
                if (idx < shown.length - 1) Divider(height: 1, color: p.border),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _buildPlaylistsPage(KodaPalette p, List<KodaEditorialPlaylist> playlists) {
    if (playlists.isEmpty) {
      return Center(child: Text('Плейлисты загружаются...', style: KodaType.caption(p.text2)));
    }
    final shown = playlists.take(math.min(5, playlists.length)).toList();
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: KodaCard(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          children: List.generate(shown.length, (idx) {
            final pl = shown[idx];
            return Column(
              children: [
                KodaTapScale(
                  scale: 0.985,
                  onTap: () => _openEditorialPlaylist(pl),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Row(
                      children: [
                        KodaCoverArt(url: pl.cover, size: 48, radius: 11, fallbackArtist: pl.source, fallbackTitle: pl.title),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(pl.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
                                  ),
                                  if (widget.store.settings.showProviderBadges) ...[
                                    const SizedBox(width: 6),
                                    KodaProviderIcon(pl.providerId, size: 14),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 2),
                              Text(pl.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
                            ],
                          ),
                        ),
                        KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
                      ],
                    ),
                  ),
                ),
                if (idx < shown.length - 1) Divider(height: 1, color: p.border),
              ],
            );
          }),
        ),
      ),
    );
  }

  Widget _regionBtn(KodaPalette p, String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: KodaType.monoStyle(active ? p.text : p.text3, size: 11.5, weight: FontWeight.w700, spacing: 0.6)),
          const SizedBox(height: 3),
          Container(height: 1.8, width: 20, color: active ? p.lime : Colors.transparent),
        ],
      ),
    );
  }
}
