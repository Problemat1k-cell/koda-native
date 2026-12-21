import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import '../widgets/koda_icons.dart';
import '../widgets/mini_player_bar.dart';
import '../widgets/track_tile.dart';
import 'playlist_screen.dart';

class ArtistScreen extends StatefulWidget {
  final String artistName;
  final String initialPicture;
  final KodaAppState appState;

  const ArtistScreen({
    super.key,
    required this.artistName,
    this.initialPicture = '',
    required this.appState,
  });

  @override
  State<ArtistScreen> createState() => _ArtistScreenState();
}

class _ArtistScreenState extends State<ArtistScreen> {
  bool _loading = true;
  KodaArtistFullData? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await widget.appState.api.fetchArtistFull(
      widget.artistName,
      initialPicture: widget.initialPicture,
    );
    if (!mounted) return;
    setState(() {
      _loading = false;
      _data = res;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final p = KodaPalette.of(context);
        final d = _data;
        final picture = (d != null && d.artist.picture.isNotEmpty) ? d.artist.picture : widget.initialPicture;
        final allTracks = d?.allTracks ?? const <KodaTrack>[];
        final topFive = allTracks.take(5).toList();
        final albums = d?.albums ?? const <KodaAlbum>[];
        final collabs = allTracks.where((t) => t.artists.length > 1).toList();
        final similar = d?.similarArtists ?? const <KodaArtist>[];
        final followed = widget.appState.isFavoriteArtist(widget.artistName);

        return Scaffold(
          backgroundColor: p.bg,
          body: Stack(
            children: [
              CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverAppBar(
                    expandedHeight: 300,
                    pinned: true,
                    backgroundColor: p.bg,
                    leading: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: KodaTapScale(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            shape: BoxShape.circle,
                            border: Border.all(color: KodaColors.borderHi),
                          ),
                          child: const Icon(CupertinoIcons.chevron_left, color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                    flexibleSpace: FlexibleSpaceBar(
                      background: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (picture.startsWith('http'))
                            CachedNetworkImage(imageUrl: picture, httpHeaders: kImageHeaders, fit: BoxFit.cover, memCacheWidth: 720)
                          else
                            Container(color: KodaColors.surface2),
                          Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0x55000000), Color(0x18000000), KodaColors.bg],
                                stops: [0.0, 0.45, 1.0],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 20,
                            right: 20,
                            bottom: 16,
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Flexible(
                                      child: Text(
                                        d?.artist.name ?? widget.artistName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 32,
                                          fontWeight: FontWeight.w800,
                                          letterSpacing: -0.6,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Container(
                                      width: 20,
                                      height: 20,
                                      decoration: const BoxDecoration(color: KodaColors.lime, shape: BoxShape.circle),
                                      child: const Icon(Icons.check_rounded, size: 14, color: Colors.black),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  _loading
                                      ? 'Загружаем полную дискографию...'
                                      : '${formatFansRu(d?.artist.fans ?? 0)} • ${pluralTracksRu(allTracks.length)}',
                                  style: const TextStyle(fontSize: 13, color: KodaColors.text2),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // CTA Row: Listen + Wave + Follow
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 6),
                      child: Wrap(
                        spacing: 9,
                        runSpacing: 8,
                        children: [
                          KodaTapScale(
                            onTap: allTracks.isEmpty
                                ? null
                                : () => widget.appState.playTracks(allTracks, 0, contextLabel: widget.artistName),
                            child: Container(
                              height: 40,
                              padding: const EdgeInsets.symmetric(horizontal: 20),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  KodaVectorIcon(KodaIconType.play, size: 15, color: Colors.black),
                                  SizedBox(width: 6),
                                  Text('Слушать', style: TextStyle(color: Colors.black, fontWeight: FontWeight.w700, fontSize: 14)),
                                ],
                              ),
                            ),
                          ),
                          KodaTapScale(
                            onTap: () => widget.appState.launchArtistWave(widget.artistName),
                            child: Container(
                              height: 40,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                color: p.surface2,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: KodaColors.border),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  KodaVectorIcon(KodaIconType.pulse, size: 15, color: KodaColors.lime),
                                  SizedBox(width: 6),
                                  Text('Волна', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
                                ],
                              ),
                            ),
                          ),
                          KodaTapScale(
                            onTap: () => widget.appState.toggleFavoriteArtist(
                              d?.artist ?? KodaArtist(name: widget.artistName, picture: picture),
                            ),
                            child: Container(
                              height: 40,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              decoration: BoxDecoration(
                                color: p.surface2,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(
                                  color: followed ? KodaColors.lime : KodaColors.border,
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(
                                    followed ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                                    size: 15,
                                    color: followed ? KodaColors.lime : Colors.white,
                                  ),
                                  const SizedBox(width: 6),
                                  Text(
                                    followed ? 'Любимый' : 'В любимые',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 13.5,
                                      color: followed ? KodaColors.lime : Colors.white,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  if (_loading)
                    const SliverFillRemaining(
                      child: Center(child: CircularProgressIndicator(color: KodaColors.lime)),
                    )
                  else ...[
                    // Popular Tracks (Top 5 + Clickable Header to open ALL N tracks!)
                    SliverToBoxAdapter(
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: allTracks.isEmpty
                            ? null
                            : () {
                                Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => PlaylistScreen(
                                      title: '${widget.artistName} — Все треки',
                                      subtitle: pluralTracksRu(allTracks.length),
                                      cover: picture,
                                      tracks: allTracks,
                                      appState: widget.appState,
                                    ),
                                  ),
                                );
                              },
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Row(
                                children: [
                                  Text('Популярные треки', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                                  SizedBox(width: 4),
                                  Icon(CupertinoIcons.chevron_right, size: 17, color: KodaColors.text2),
                                ],
                              ),
                              if (allTracks.length > 5)
                                Text(
                                  'Все ${allTracks.length}',
                                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: KodaColors.lime),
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
                          (_, idx) => KodaTrackTile(
                            track: topFive[idx],
                            appState: widget.appState,
                            onTap: () => widget.appState.playTracks(allTracks, idx, contextLabel: widget.artistName),
                          ),
                          childCount: topFive.length,
                        ),
                      ),
                    ),

                    // Albums & EP Carousel
                    if (albums.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              const Text('Альбомы и EP', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                              Text('${albums.length}', style: const TextStyle(fontSize: 13, color: KodaColors.text2)),
                            ],
                          ),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 196,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: albums.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 12),
                            itemBuilder: (context, idx) {
                              final alb = albums[idx];
                              return KodaTapScale(
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => PlaylistScreen(
                                        title: alb.title,
                                        subtitle: '${alb.artist}${alb.year.isNotEmpty ? ' • ${alb.year}' : ''}',
                                        cover: alb.cover,
                                        tracks: const [],
                                        loader: () => widget.appState.api.fetchAlbumTracks(alb),
                                        appState: widget.appState,
                                      ),
                                    ),
                                  );
                                },
                                child: SizedBox(
                                  width: 142,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      TrackCoverArt(url: alb.cover, size: 142, radius: 16),
                                      const SizedBox(height: 7),
                                      Text(
                                        alb.title,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.text),
                                      ),
                                      Text(
                                        alb.year.isNotEmpty ? alb.year : alb.artist,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 12, color: p.text2),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],

                    // Collabs / Features
                    if (collabs.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => PlaylistScreen(
                                  title: 'Фиты • ${widget.artistName}',
                                  subtitle: pluralTracksRu(collabs.length),
                                  cover: picture,
                                  tracks: collabs,
                                  appState: widget.appState,
                                ),
                              ),
                            );
                          },
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(20, 22, 20, 8),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                const Text('Фиты и совместки', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                                if (collabs.length > 5)
                                  Text('Все ${collabs.length}', style: const TextStyle(fontSize: 13, color: KodaColors.text2)),
                              ],
                            ),
                          ),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (_, idx) => KodaTrackTile(
                              track: collabs[idx],
                              appState: widget.appState,
                              onTap: () => widget.appState.playTracks(collabs, idx, contextLabel: 'Фиты • ${widget.artistName}'),
                            ),
                            childCount: collabs.length > 5 ? 5 : collabs.length,
                          ),
                        ),
                      ),
                    ],

                    // Similar Artists
                    if (similar.isNotEmpty) ...[
                      const SliverToBoxAdapter(
                        child: Padding(
                          padding: EdgeInsets.fromLTRB(20, 22, 20, 12),
                          child: Text('Похожие артисты', style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800)),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 112,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: similar.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 12),
                            itemBuilder: (context, idx) {
                              final r = similar[idx];
                              return KodaTapScale(
                                onTap: () {
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => ArtistScreen(
                                        artistName: r.name,
                                        initialPicture: r.picture,
                                        appState: widget.appState,
                                      ),
                                    ),
                                  );
                                },
                                child: SizedBox(
                                  width: 82,
                                  child: Column(
                                    children: [
                                      ClipOval(
                                        child: Container(
                                          width: 74,
                                          height: 74,
                                          color: p.surface2,
                                          child: r.picture.startsWith('http')
                                              ? CachedNetworkImage(imageUrl: r.picture, httpHeaders: kImageHeaders, fit: BoxFit.cover, memCacheWidth: 200)
                                              : Center(
                                                  child: Text(
                                                    r.name.substring(0, r.name.length >= 2 ? 2 : 1).toUpperCase(),
                                                    style: const TextStyle(fontWeight: FontWeight.w800, color: KodaColors.text2),
                                                  ),
                                                ),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(
                                        r.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        textAlign: TextAlign.center,
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.text),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                    const SliverToBoxAdapter(child: SizedBox(height: 120)),
                  ],
                ],
              ),
              if (widget.appState.currentTrack != null)
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 14 + MediaQuery.of(context).padding.bottom,
                  child: KodaMiniPlayerBar(appState: widget.appState),
                ),
            ],
          ),
        );
      },
    );
  }
}
