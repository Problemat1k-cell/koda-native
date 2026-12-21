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

class _GenreHubCard {
  final String title;
  final String subtitle;
  final String waveGenre;
  final String waveMood;
  final List<String> fallbackSeeds;
  final List<int> bgColors;
  final int accentHex;
  const _GenreHubCard(
    this.title,
    this.subtitle,
    this.waveGenre,
    this.waveMood,
    this.fallbackSeeds,
    this.bgColors,
    this.accentHex,
  );
}

const List<_GenreHubCard> _kGenreHubs = [
  _GenreHubCard('Хип-хоп', 'Биты и флоу', 'Хип-хоп', '', ['Скриптонит', 'Macan', 'Friendly Thug 52 NGG', 'Kendrick Lamar'], [0xFF202A18, 0xFF101311], 0xFFC4EF72),
  _GenreHubCard('R&B', 'Неон и соул', 'R&B', 'chill', ['The Weeknd', 'ANIKV', 'Frank Ocean', 'SZA'], [0xFF291A34, 0xFF110F18], 0xFFC084FC),
  _GenreHubCard('Андерграунд', 'Новая школа', 'Андерграунд', 'under', ['Kai Angel', '9mice', 'madk1d', 'Playboi Carti'], [0xFF311622, 0xFF120E12], 0xFFFF4D8D),
  _GenreHubCard('Электроника', 'Синт и бас', 'Электроника', 'energy', ['Daft Punk', 'Fred again', 'Justice', 'Disclosure'], [0xFF142736, 0xFF0E1318], 0xFF38BDF8),
  _GenreHubCard('Альтернатива', 'Атмосфера', 'Альтернатива', 'night', ['SALUKI', 'Три дня дождя', 'Billie Eilish', 'Joji'], [0xFF2D2315, 0xFF13110E], 0xFFFACC15),
  _GenreHubCard('Фонк', 'Ночной дрифт', 'Фонк', 'phonk', ['DVRST', 'Kordhell', 'LXST CXNTURY', 'INTERWORLD'], [0xFF251833, 0xFF100E16], 0xFFFF3B6B),
];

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

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String val) {
    _debounce?.cancel();
    ++_seq; // Invalidate in-flight requests immediately, including when clearing.
    final q = val.trim();
    if (q.isEmpty) {
      setState(() {
        _searching = false;
        _result = null;
      });
      return;
    }
    setState(() => _searching = true);
    _debounce = Timer(const Duration(milliseconds: 300), () => _runSearch(q, saveHistory: false));
  }

  Future<void> _runSearch(String q, {bool saveHistory = false}) async {
    _debounce?.cancel();
    final mySeq = ++_seq;
    if (!mounted) return;
    setState(() => _searching = true);
    if (saveHistory) widget.appState.addSearchHistory(q);
    try {
      final res = await widget.appState.api.smartSearch(q);
      if (!mounted || mySeq != _seq) return;
      setState(() { _searching = false; _result = res; });
    } catch (_) {
      if (!mounted || mySeq != _seq) return;
      setState(() { _searching = false; _result = const KodaSearchResult(); });
      widget.appState.showStatus('Поиск недоступен. Попробуйте ещё раз.');
    }
  }

  void _openGenreCollection(BuildContext context, _GenreHubCard hub) {
    widget.appState.hapticLight();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => PlaylistScreen(
          title: hub.title,
          subtitle: 'Подборка KODA • ${hub.subtitle}',
          cover: '',
          tracks: const [],
          loader: () async {
            final res = await widget.appState.api.fetchWave(
              filters: KodaWaveFilters(
                mood: hub.waveMood,
                genres: [hub.waveGenre],
              ),
              seedArtists: hub.fallbackSeeds,
              limit: 24,
            );
            if (res.tracks.isNotEmpty) return res.tracks;
            return widget.appState.api.fetchCollectionTracks(hub.fallbackSeeds);
          },
          appState: widget.appState,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final res = _result;
    final app = widget.appState;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Найти музыку', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -.9, color: p.text)),
                const SizedBox(height: 4),
                Text('Треки, артисты, альбомы и подборки', style: TextStyle(fontSize: 13, color: p.text2)),
              ],
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              height: 54,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.borderHi),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .12), blurRadius: 16, offset: const Offset(0, 7))],
              ),
              child: Row(
                children: [
                  KodaVectorIcon(KodaIconType.search, size: 19, color: p.lime),
                  const SizedBox(width: 11),
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      onChanged: _onQueryChanged,
                      onSubmitted: (v) {
                        if (v.trim().isNotEmpty) _runSearch(v.trim(), saveHistory: true);
                      },
                      textInputAction: TextInputAction.search,
                      style: TextStyle(fontSize: 15, color: p.text),
                      decoration: InputDecoration(
                        hintText: 'Треки, артисты, альбомы',
                        filled: false,
                        contentPadding: EdgeInsets.zero,
                        hintStyle: TextStyle(color: p.text3),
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
                      child: Icon(CupertinoIcons.clear_circled_solid, size: 18, color: p.text2),
                    ),
                ],
              ),
            ),
          ),
        ),

        if (_ctrl.text.trim().isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    _filterChip(p, 'all', 'Всё'),
                    const SizedBox(width: 8),
                    _filterChip(p, 'tracks', 'Треки'),
                    const SizedBox(width: 8),
                    _filterChip(p, 'artists', 'Артисты'),
                    const SizedBox(width: 8),
                    _filterChip(p, 'albums', 'Альбомы'),
                  ],
                ),
              ),
            ),
          ),

        if (_searching)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 40),
              child: Center(child: CircularProgressIndicator(color: p.lime)),
            ),
          )
        else if (res == null) ...[
          // ==================== PERSISTENT SEARCH HISTORY ====================
          if (app.searchHistory.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 16, 8),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('История поиска', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: p.text2)),
                    GestureDetector(
                      onTap: app.clearSearchHistory,
                      child: Text('Очистить', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.text3)),
                    ),
                  ],
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: app.searchHistory.map((h) {
                    return Container(
                      padding: const EdgeInsets.only(left: 11, right: 6, top: 6, bottom: 6),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.border),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () {
                              _ctrl.text = h;
                              _runSearch(h, saveHistory: true);
                            },
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(CupertinoIcons.clock, size: 13, color: p.text3),
                                const SizedBox(width: 6),
                                Text(h, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.text)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          GestureDetector(
                            onTap: () => app.removeSearchHistory(h),
                            child: Icon(Icons.close_rounded, size: 15, color: p.text3),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],

          // Popular queries
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
              child: Text('Популярные запросы', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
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
                      _runSearch(q, saveHistory: true);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      decoration: BoxDecoration(
                        color: p.surface2,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.border),
                      ),
                      child: Text(q, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.text)),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          // Live Charts (RU / GLOBAL with fast iTunes covers!)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Чарты', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.text)),
                  Row(
                    children: [
                      _chartTab(p, 'RU', app.chartRegion == 'RU', () => app.loadChart('RU')),
                      const SizedBox(width: 14),
                      _chartTab(p, 'GLOBAL', app.chartRegion == 'GLOBAL', () => app.loadChart('GLOBAL')),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (app.loadingChart && app.currentChart.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 24),
                child: Center(child: CircularProgressIndicator(color: p.lime)),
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

          // ==================== CURATED GENRES & VIBES WITH CUSTOM VECTOR ILLUSTRATIONS ====================
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
              child: Text('Жанры и вайбы', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.text)),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate(
                (context, idx) {
                  final hub = _kGenreHubs[idx];
                  final accent = Color(hub.accentHex);
                  return KodaTapScale(
                    onTap: () => _openGenreCollection(context, hub),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: hub.bgColors.map((c) => Color(c)).toList(),
                          ),
                          border: Border.all(color: Colors.white.withValues(alpha: 0.10)),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              const [
                                'assets/art/gen_hiphop.jpg',
                                'assets/art/gen_rnb.jpg',
                                'assets/art/gen_under.jpg',
                                'assets/art/gen_elec.jpg',
                                'assets/art/gen_alt.jpg',
                                'assets/art/gen_phonk.jpg',
                              ][idx % 6],
                              fit: BoxFit.cover,
                            ),
                            Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Color(0x18000000), Color(0xCC07080B)],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Container(
                                    width: 7,
                                    height: 7,
                                    decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                                  ),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      FittedBox(
                                        fit: BoxFit.scaleDown,
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          hub.title,
                                          maxLines: 1,
                                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: Colors.white),
                                        ),
                                      ),
                                      const SizedBox(height: 1),
                                      Text(
                                        hub.subtitle,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w500, color: Colors.white.withValues(alpha: 0.65)),
                                      ),
                                    ],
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
                childCount: _kGenreHubs.length,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.65,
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
                    style: TextStyle(fontSize: 12.5, color: p.text2),
                    children: [
                      const TextSpan(text: 'Умный поиск: учтено '),
                      TextSpan(
                        text: res.altQuery,
                        style: TextStyle(color: p.lime, fontWeight: FontWeight.w700),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          if ((_filter == 'all' || _filter == 'artists') && res.artists.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                child: Text('Артисты', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: p.text)),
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
                        app.addSearchHistory(_ctrl.text.trim().isNotEmpty ? _ctrl.text.trim() : a.name);
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ArtistScreen(artistName: a.name, initialPicture: a.picture, appState: app),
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
                                child: a.picture.startsWith('http')
                                    ? CachedNetworkImage(imageUrl: a.picture, httpHeaders: kImageHeaders, fit: BoxFit.cover, memCacheWidth: 200)
                                    : Icon(CupertinoIcons.person_fill, color: p.text3, size: 30),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.text)),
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
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                child: Text('Альбомы', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: p.text)),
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
                        app.addSearchHistory(_ctrl.text.trim());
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
                            TrackCoverArt(url: alb.cover, size: 138, radius: 15, fallbackArtist: alb.artist, fallbackTitle: alb.title),
                            const SizedBox(height: 6),
                            Text(alb.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.text)),
                            Text(alb.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: p.text2)),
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
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 56),
                child: Center(child: Text('Ничего не найдено', style: TextStyle(fontSize: 16, color: p.text2))),
              ),
            )
          else if ((_filter == 'all' || _filter == 'tracks') && res.tracks.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text('Треки', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700, color: p.text)),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, idx) => KodaTrackTile(
                    track: res.tracks[idx],
                    appState: app,
                    onTap: () {
                      app.addSearchHistory(_ctrl.text.trim());
                      app.playTracks(res.tracks, idx, contextLabel: 'Поиск');
                    },
                  ),
                  childCount: res.tracks.length,
                ),
              ),
            ),
          ] else
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
        ],
      ],
    );
  }

  Widget _filterChip(KodaPalette p, String id, String label) {
    final active = _filter == id;
    return GestureDetector(
      onTap: () => setState(() => _filter = id),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(
          color: active ? p.text : p.surface2,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? p.text : p.border),
        ),
        child: Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: active ? p.bg : p.text2)),
      ),
    );
  }

  Widget _chartTab(KodaPalette p, String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: active ? p.text : p.text3)),
          const SizedBox(height: 3),
          Container(
            height: 2,
            width: 24,
            decoration: BoxDecoration(color: active ? p.text : Colors.transparent, borderRadius: BorderRadius.circular(2)),
          ),
        ],
      ),
    );
  }
}
