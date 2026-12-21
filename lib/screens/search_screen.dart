import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import '../widgets/koda_icons.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';
import 'playlist_screen.dart';

class SearchScreen extends StatefulWidget {
  final KodaAppState appState;
  const SearchScreen({super.key, required this.appState});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _ctrl = TextEditingController();
  Timer? _debounce;
  bool _searching = false;
  KodaSearchResult? _result;
  String _filter = 'all';
  int _seq = 0;

  static const List<String> _popular = [
    'madk1d', 'Скриптонит', 'ANIKV', 'SALUKI',
    'Kai Angel', 'Овсянкин', 'The Weeknd', 'Travis Scott',
  ];

  static const List<(String, String, List<int>)> _genres = [
    ('Хип-хоп', 'Скриптонит', [0xFF242920, 0xFF121314]),
    ('R&B', 'The Weeknd', [0xFF281B2F, 0xFF121116]),
    ('Андерграунд', 'Kai Angel', [0xFF2E1920, 0xFF121012]),
    ('Электроника', 'Daft Punk', [0xFF172630, 0xFF101316]),
    ('Альтернатива', 'SALUKI', [0xFF2C2418, 0xFF131210]),
    ('Фонк', 'Kordhell', [0xFF241B30, 0xFF111015]),
  ];

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String val) {
    _debounce?.cancel();
    final q = val.trim();
    if (q.isEmpty) {
      setState(() {
        _searching = false;
        _result = null;
      });
      return;
    }
    setState(() => _searching = true);
    _debounce = Timer(const Duration(milliseconds: 300), () => _runSearch(q));
  }

  Future<void> _runSearch(String q) async {
    final mySeq = ++_seq;
    final res = await widget.appState.api.smartSearch(q);
    if (!mounted || mySeq != _seq) return;
    setState(() {
      _searching = false;
      _result = res;
    });
  }

  @override
  Widget build(BuildContext context) {
    final res = _result;
    final app = widget.appState;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Text('Поиск', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: KodaColors.surface2,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: KodaColors.border),
              ),
              child: Row(
                children: [
                  const KodaVectorIcon(KodaIconType.search, size: 17, color: KodaColors.text2),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      onChanged: _onQueryChanged,
                      style: const TextStyle(fontSize: 15, color: Colors.white),
                      decoration: const InputDecoration(
                        hintText: 'Треки, артисты, альбомы...',
                        hintStyle: TextStyle(color: KodaColors.text3),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  if (_ctrl.text.isNotEmpty)
                    GestureDetector(
                      onTap: () {
                        _ctrl.clear();
                        _onQueryChanged('');
                      },
                      child: const Icon(CupertinoIcons.clear_circled_solid, size: 18, color: KodaColors.text2),
                    ),
                ],
              ),
            ),
          ),
        ),

        // Search filter pills (when typing or searching)
        if (_ctrl.text.trim().isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _filterChip('all', 'Всё'),
                    const SizedBox(width: 8),
                    _filterChip('tracks', 'Треки'),
                    const SizedBox(width: 8),
                    _filterChip('artists', 'Артисты'),
                    const SizedBox(width: 8),
                    _filterChip('albums', 'Альбомы'),
                  ],
                ),
              ),
            ),
          ),

        if (_searching)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator(color: KodaColors.lime)),
            ),
          )
        else if (res == null) ...[
          // DISCOVER MODE (Matches Web App!)
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 18, 20, 10),
              child: Text('Популярное', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: KodaColors.text2)),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _popular.map((q) {
                  return KodaTapScale(
                    onTap: () {
                      _ctrl.text = q;
                      _onQueryChanged(q);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: KodaColors.surface2,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: KodaColors.border),
                      ),
                      child: Text(q, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Live Charts (RU / GLOBAL)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Чарты', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
                  Row(
                    children: [
                      _chartTab('RU', app.chartRegion == 'RU', () => app.loadChart('RU')),
                      const SizedBox(width: 14),
                      _chartTab('GLOBAL', app.chartRegion == 'GLOBAL', () => app.loadChart('GLOBAL')),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (app.loadingChart && app.currentChart.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator(color: KodaColors.lime)),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, idx) => KodaTrackTile(
                    track: app.currentChart[idx],
                    appState: app,
                    rankNumber: idx + 1,
                    onTap: () => app.playTracks(app.currentChart, idx, contextLabel: 'Чарт ${app.chartRegion}'),
                  ),
                  childCount: app.currentChart.length,
                ),
              ),
            ),

          // Genres & Vibes 2x2 Grid
          const SliverToBoxAdapter(
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, 22, 20, 12),
              child: Text('Жанры и вайбы', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800)),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 175),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate(
                (_, idx) {
                  final g = _genres[idx];
                  return KodaTapScale(
                    onTap: () {
                      _ctrl.text = g.$2;
                      _onQueryChanged(g.$2);
                    },
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: g.$3.map((c) => Color(c)).toList(),
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: KodaColors.border),
                      ),
                      child: Align(
                        alignment: Alignment.bottomLeft,
                        child: Text(
                          g.$1,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                      ),
                    ),
                  );
                },
                childCount: _genres.length,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.9,
              ),
            ),
          ),
        ] else ...[
          if (res.altQuery.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: RichText(
                  text: TextSpan(
                    style: const TextStyle(fontSize: 12.5, color: KodaColors.text2),
                    children: [
                      const TextSpan(text: 'Умный поиск: учтено '),
                      TextSpan(
                        text: res.altQuery,
                        style: const TextStyle(color: KodaColors.lime, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          if ((_filter == 'all' || _filter == 'artists') && res.artists.isNotEmpty) ...[
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 10),
                child: Text('Артисты', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 110,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: res.artists.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, idx) {
                    final a = res.artists[idx];
                    return KodaTapScale(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ArtistScreen(
                              artistName: a.name,
                              initialPicture: a.picture,
                              appState: app,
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
                                color: KodaColors.surface2,
                                child: a.picture.startsWith('http')
                                    ? CachedNetworkImage(imageUrl: a.picture, httpHeaders: kImageHeaders, fit: BoxFit.cover, memCacheWidth: 200)
                                    : const Icon(CupertinoIcons.person_fill, color: KodaColors.text3, size: 30),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              a.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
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

          if ((_filter == 'all' || _filter == 'albums') && res.albums.isNotEmpty) ...[
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 10),
                child: Text('Альбомы', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 192,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: res.albums.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (context, idx) {
                    final alb = res.albums[idx];
                    return KodaTapScale(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => PlaylistScreen(
                              title: alb.title,
                              subtitle: alb.artist,
                              cover: alb.cover,
                              tracks: const [],
                              loader: () => app.api.fetchAlbumTracks(alb),
                              appState: app,
                            ),
                          ),
                        );
                      },
                      child: SizedBox(
                        width: 138,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            TrackCoverArt(url: alb.cover, size: 138, radius: 15),
                            const SizedBox(height: 6),
                            Text(alb.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                            Text(alb.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: KodaColors.text2)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],

          if (res.tracks.isEmpty && res.artists.isEmpty && res.albums.isEmpty)
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.only(top: 56),
                child: Center(
                  child: Text('Ничего не найдено', style: TextStyle(fontSize: 16, color: KodaColors.text2)),
                ),
              ),
            )
          else if ((_filter == 'all' || _filter == 'tracks') && res.tracks.isNotEmpty) ...[
            const SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text('Треки', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700)),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 175),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, idx) => KodaTrackTile(
                    track: res.tracks[idx],
                    appState: app,
                    onTap: () => app.playTracks(res.tracks, idx, contextLabel: 'Поиск'),
                  ),
                  childCount: res.tracks.length,
                ),
              ),
            ),
          ] else
            const SliverToBoxAdapter(child: SizedBox(height: 175)),
        ],
      ],
    );
  }

  Widget _filterChip(String id, String label) {
    final active = _filter == id;
    return GestureDetector(
      onTap: () => setState(() => _filter = id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? Colors.white : KodaColors.surface2,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? Colors.white : KodaColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: active ? Colors.black : KodaColors.text2,
          ),
        ),
      ),
    );
  }

  Widget _chartTab(String label, bool active, VoidCallback onTap) {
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
