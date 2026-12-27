import 'dart:math';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../../library/screens/koda_playlist_screen.dart';
import '../../player/widgets/koda_mini_player.dart';
import '../../player/widgets/koda_track_sheets.dart';

class KodaArtistScreen extends StatefulWidget {
  final String artistName;
  final String initialPicture;
  final KodaStore store;

  const KodaArtistScreen({
    super.key,
    required this.artistName,
    this.initialPicture = '',
    required this.store,
  });

  @override
  State<KodaArtistScreen> createState() => _KodaArtistScreenState();
}

class _KodaArtistScreenState extends State<KodaArtistScreen> {
  bool _loading = true;
  KodaArtistFull? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await widget.store.api.fetchArtistFull(widget.artistName, initialPicture: widget.initialPicture);
    if (mounted) {
      setState(() {
        _data = res;
        _loading = false;
      });
    }
  }

  void _openArtist(String name, String pic) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KodaArtistScreen(artistName: name, initialPicture: pic, store: widget.store),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final d = _data;
        final artist = d?.artist ?? KodaArtist(name: widget.artistName, picture: widget.initialPicture);
        final pic = artist.picture.startsWith('http') ? artist.picture : widget.initialPicture;
        final fav = widget.store.isFavoriteArtist(artist.name);
        final tracks = d?.topTracks ?? const <KodaTrack>[];
        final albums = d?.albums ?? const <KodaAlbum>[];
        final related = d?.related ?? const <KodaArtist>[];
        final hasCur = widget.store.currentTrack != null;

        return Scaffold(
          backgroundColor: p.bg,
          body: Stack(
            children: [
              CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverAppBar(
                    expandedHeight: 280,
                    pinned: true,
                    backgroundColor: p.bg,
                    foregroundColor: p.text,
                    leading: Padding(
                      padding: const EdgeInsets.all(8),
                      child: KodaTapScale(
                        scale: 0.86,
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white.withValues(alpha: 0.16), width: 0.8),
                          ),
                          child: const Center(child: KodaVectorIcon(KodaIcon.chevronLeft, size: 20, color: Colors.white)),
                        ),
                      ),
                    ),
                    flexibleSpace: FlexibleSpaceBar(
                      background: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (pic.startsWith('http'))
                            CachedNetworkImage(imageUrl: kodaResolveImageUrl(pic), httpHeaders: kKodaImageHeaders, fit: BoxFit.cover, memCacheWidth: 720)
                          else
                            Container(
                              color: p.surface2,
                              child: Center(
                                child: Text(
                                  artist.name.isNotEmpty ? artist.name.substring(0, min(2, artist.name.length)).toUpperCase() : 'K',
                                  style: KodaType.heroDisplay(p.text3).copyWith(fontSize: 56),
                                ),
                              ),
                            ),
                          Container(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Colors.black.withValues(alpha: 0.18), Colors.black.withValues(alpha: 0.45), p.bg],
                                stops: const [0.0, 0.58, 1.0],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 20,
                            right: 20,
                            bottom: 14,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(artist.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: KodaType.heroDisplay(p.text).copyWith(fontSize: 30)),
                                const SizedBox(height: 4),
                                Text(
                                  artist.genre.isNotEmpty ? '${formatFansRu(artist.fans)} · ${artist.genre}' : formatFansRu(artist.fans),
                                  style: KodaType.caption(p.text2, size: 13),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
                      child: Row(
                        children: [
                          Expanded(
                            child: KodaTapScale(
                              scale: 0.96,
                              onTap: tracks.isEmpty ? null : () => widget.store.playTracks(tracks, 0, contextLabel: artist.name),
                              child: Container(
                                height: 46,
                                decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(999)),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    KodaVectorIcon(KodaIcon.play, size: 17, color: p.onAccent),
                                    const SizedBox(width: 7),
                                    Text('Слушать', style: KodaType.title(p.onAccent, size: 14.5, weight: FontWeight.w700)),
                                  ],
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          KodaTapScale(
                            scale: 0.90,
                            onTap: tracks.isEmpty
                                ? null
                                : () {
                                    final shuf = List<KodaTrack>.of(tracks)..shuffle(Random());
                                    widget.store.playTracks(shuf, 0, contextLabel: artist.name);
                                  },
                            child: Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(color: p.surface, shape: BoxShape.circle, border: Border.all(color: p.border, width: 0.8)),
                              child: Center(child: KodaVectorIcon(KodaIcon.shuffle, size: 18, color: p.text)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          KodaTapScale(
                            scale: 0.92,
                            onTap: () => widget.store.toggleFavoriteArtist(artist.copyWith(picture: pic)),
                            child: Container(
                              height: 46,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                color: fav ? p.lime.withValues(alpha: 0.14) : p.surface,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: fav ? p.lime.withValues(alpha: 0.5) : p.border, width: 0.8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  KodaVectorIcon(fav ? KodaIcon.heartFilled : KodaIcon.heart, size: 16, color: fav ? p.lime : p.text),
                                  const SizedBox(width: 6),
                                  Text(fav ? 'В любимых' : 'Нравится', style: KodaType.caption(fav ? p.lime : p.text, size: 13, weight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (_loading)
                    SliverFillRemaining(child: Center(child: CircularProgressIndicator(color: p.lime)))
                  else ...[
                    if (tracks.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                          child: KodaTapScale(
                            scale: 0.985,
                            onTap: () {
                              widget.store.hapticLight();
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(
                                  builder: (_) => KodaPlaylistScreen(
                                    title: 'Все треки · ${artist.name}',
                                    subtitle: 'Полный каталог со всех площадок',
                                    cover: pic,
                                    store: widget.store,
                                    onOpenArtist: _openArtist,
                                    loader: () => widget.store.api.fetchArtistAllTracks(
                                      artist.name,
                                      existing: tracks,
                                    ),
                                  ),
                                ),
                              );
                            },
                            child: Row(
                              children: [
                                Text('Популярное', style: KodaType.section(p.text)),
                                const SizedBox(width: 6),
                                KodaVectorIcon(KodaIcon.chevronRight, size: 19, color: p.text2),
                                const Spacer(),
                                Text(
                                  'Все треки',
                                  style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, idx) {
                              final t = tracks[idx];
                              return KodaTrackRow(
                                track: t,
                                store: widget.store,
                                rank: idx + 1,
                                showProvider: true,
                                onTap: () => widget.store.playTracks(tracks, idx, contextLabel: artist.name),
                                onMore: () => showKodaTrackActionsSheet(context, widget.store, t, onOpenArtist: _openArtist),
                              );
                            },
                            childCount: min(8, tracks.length),
                          ),
                        ),
                      ),
                    ],

                    if (albums.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
                          child: const KodaSectionHeader(title: 'Альбомы и релизы'),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 190,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: albums.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 12),
                            itemBuilder: (_, idx) {
                              final alb = albums[idx];
                              return KodaTapScale(
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => KodaPlaylistScreen(
                                      title: alb.title,
                                      subtitle: alb.year.isNotEmpty ? '${alb.artist} · ${alb.year}' : alb.artist,
                                      cover: alb.cover,
                                      store: widget.store,
                                      onOpenArtist: _openArtist,
                                      loader: () => widget.store.api.fetchAlbumTracks(alb),
                                    ),
                                  ),
                                ),
                                child: SizedBox(
                                  width: 136,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      KodaCoverArt(url: alb.cover, size: 136, radius: 14, fallbackArtist: alb.artist, fallbackTitle: alb.title),
                                      const SizedBox(height: 7),
                                      Text(alb.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5)),
                                      if (alb.year.isNotEmpty) Text(alb.year, style: KodaType.monoStyle(p.text2, size: 11.5)),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],

                    if (related.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
                          child: const KodaSectionHeader(title: 'Похожие исполнители'),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 110,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: related.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 14),
                            itemBuilder: (_, idx) {
                              final r = related[idx];
                              return KodaTapScale(
                                onTap: () => _openArtist(r.name, r.picture),
                                child: SizedBox(
                                  width: 78,
                                  child: Column(
                                    children: [
                                      ClipOval(
                                        child: Container(
                                          width: 70,
                                          height: 70,
                                          color: p.surface2,
                                          child: r.picture.startsWith('http')
                                              ? CachedNetworkImage(imageUrl: kodaResolveImageUrl(r.picture), httpHeaders: kKodaImageHeaders, fit: BoxFit.cover, memCacheWidth: 160)
                                              : Center(child: Text(r.name.substring(0, 1).toUpperCase(), style: KodaType.title(p.text2))),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(r.name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: KodaType.caption(p.text, size: 12, weight: FontWeight.w600)),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],

                    SliverToBoxAdapter(child: SizedBox(height: hasCur ? 120 : 48)),
                  ],
                ],
              ),
              if (hasCur)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 14 + MediaQuery.of(context).padding.bottom,
                  child: KodaMiniPlayer(store: widget.store, onOpenArtist: _openArtist),
                ),
            ],
          ),
        );
      },
    );
  }
}
