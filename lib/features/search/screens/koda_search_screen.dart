import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../../library/screens/koda_playlist_screen.dart';
import '../../player/widgets/koda_track_sheets.dart';

class _GenreDef {
  final String title;
  final String subtitle;
  final String waveGenre;
  final KodaWaveScenario scenario;
  final List<String> seeds;
  final Color tint;

  const _GenreDef(this.title, this.subtitle, this.waveGenre, this.scenario, this.seeds, this.tint);
}

const List<_GenreDef> _kGenres = [
  _GenreDef('Андерграунд', 'Новая школа', 'Андерграунд', KodaWaveScenario.night, ['Kai Angel', '9mice', 'madk1d', 'FORTUNA 812'], Color(0xFFFF4D8D)),
  _GenreDef('Хип-хоп', 'Биты и флоу', 'Хип-хоп', KodaWaveScenario.auto, ['Скриптонит', 'Friendly Thug 52 NGG', 'Macan', 'Kendrick Lamar'], Color(0xFFC5FB06)),
  _GenreDef('Фонк', 'Ночной дрифт', 'Фонк', KodaWaveScenario.gym, ['DVRST', 'Kordhell', 'LXST CXNTURY', 'INTERWORLD'], Color(0xFFFF3B6B)),
  _GenreDef('R&B', 'Неон и соул', 'R&B', KodaWaveScenario.chill, ['The Weeknd', 'ANIKV', 'Frank Ocean', 'SZA'], Color(0xFFA78BFA)),
  _GenreDef('Электроника', 'Синт и бас', 'Электроника', KodaWaveScenario.drive, ['Fred again', 'Daft Punk', 'Justice', 'Disclosure'], Color(0xFF38BDF8)),
  _GenreDef('Альтернатива', 'Инди и вайб', 'Альтернатива', KodaWaveScenario.sad, ['SALUKI', 'CUPSIZE', 'Billie Eilish', 'Joji'], Color(0xFFFBBF24)),
];

class KodaSearchScreen extends StatefulWidget {
  final KodaStore store;
  final void Function(String artistName, String picture)? onOpenArtist;

  const KodaSearchScreen({super.key, required this.store, this.onOpenArtist});

  @override
  State<KodaSearchScreen> createState() => _KodaSearchScreenState();
}

class _KodaSearchScreenState extends State<KodaSearchScreen> {
  final _ctrl = TextEditingController();
  Timer? _debounce;
  bool _searching = false;
  KodaSearchResult? _result;
  KodaSearchProvider _provider = KodaSearchProvider.auto;
  String _filter = 'all';
  int _seq = 0;

  static const _popular = [
    'Kai Angel',
    'madk1d',
    '9mice',
    'FORTUNA 812',
    'Скриптонит',
    'CUPSIZE',
    'SALUKI',
    'Playboi Carti',
  ];

  @override
  void dispose() {
    _debounce?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onChanged(String val) {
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
    _debounce = Timer(const Duration(milliseconds: 280), () => _run(q, saveHistory: false));
  }

  Future<void> _run(String q, {bool saveHistory = false}) async {
    final mySeq = ++_seq;
    if (saveHistory) widget.store.addSearchHistory(q);
    final res = await widget.store.api.search(q, provider: _provider);
    if (!mounted || mySeq != _seq) return;
    setState(() {
      _searching = false;
      _result = res;
    });
  }

  void _selectProvider(KodaSearchProvider next) {
    if (_provider == next) return;
    widget.store.hapticSelection();
    setState(() => _provider = next);
    if (_ctrl.text.trim().isNotEmpty) {
      setState(() => _searching = true);
      _run(_ctrl.text.trim(), saveHistory: false);
    }
  }

  void _openGenre(_GenreDef g) {
    widget.store.hapticLight();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KodaPlaylistScreen(
          title: g.title,
          subtitle: g.subtitle,
          store: widget.store,
          onOpenArtist: widget.onOpenArtist,
          loader: () async {
            final res = await widget.store.api.fetchServerWaveCandidates(
              config: KodaWaveConfig(scenario: g.scenario, genres: [g.waveGenre]),
              seedArtists: g.seeds,
              limit: 24,
            );
            if (res.tracks.isNotEmpty) return res.tracks;
            return widget.store.api.fetchCollectionTracks(g.seeds);
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final store = widget.store;
    final res = _result;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
              child: Text('Поиск', style: KodaType.screenTitle(p.text)),
            ),
          ),
        ),

        // Search Input Bar
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.border, width: 0.8),
              ),
              child: Row(
                children: [
                  KodaVectorIcon(KodaIcon.search, size: 18, color: p.text2),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextField(
                      controller: _ctrl,
                      onChanged: _onChanged,
                      onSubmitted: (v) {
                        if (v.trim().isNotEmpty) _run(v.trim(), saveHistory: true);
                      },
                      textInputAction: TextInputAction.search,
                      style: KodaType.body(p.text, size: 15),
                      decoration: InputDecoration(
                        hintText: 'Треки, артисты, релизы...',
                        hintStyle: KodaType.body(p.text3, size: 15),
                        border: InputBorder.none,
                        isDense: true,
                      ),
                    ),
                  ),
                  if (_ctrl.text.isNotEmpty)
                    KodaTapScale(
                      scale: 0.86,
                      onTap: () {
                        _ctrl.clear();
                        _onChanged('');
                      },
                      child: Padding(
                        padding: const EdgeInsets.all(6),
                        child: KodaVectorIcon(KodaIcon.close, size: 16, color: p.text2),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),

        // 1-Tap 7-Provider Selector Strip: Все · VK · YouTube · SoundCloud · Яндекс · Apple · Deezer
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 11),
            child: SizedBox(
              height: 34,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: KodaSearchProvider.values.length,
                separatorBuilder: (_, __) => const SizedBox(width: 7),
                itemBuilder: (_, idx) {
                  final prov = KodaSearchProvider.values[idx];
                  return KodaPill(
                    label: prov.label,
                    height: 32,
                    active: _provider == prov,
                    limeActive: prov != KodaSearchProvider.auto,
                    onTap: () => _selectProvider(prov),
                  );
                },
              ),
            ),
          ),
        ),

        if (_ctrl.text.trim().isNotEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 2),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    KodaPill(label: 'Всё', height: 30, active: _filter == 'all', onTap: () => setState(() => _filter = 'all')),
                    const SizedBox(width: 8),
                    KodaPill(label: 'Треки', height: 30, active: _filter == 'tracks', onTap: () => setState(() => _filter = 'tracks')),
                    const SizedBox(width: 8),
                    KodaPill(label: 'Артисты', height: 30, active: _filter == 'artists', onTap: () => setState(() => _filter = 'artists')),
                    const SizedBox(width: 8),
                    KodaPill(label: 'Альбомы', height: 30, active: _filter == 'albums', onTap: () => setState(() => _filter = 'albums')),
                  ],
                ),
              ),
            ),
          ),

        if (_searching)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 44),
              child: Center(child: CircularProgressIndicator(color: p.lime)),
            ),
          )
        else if (res == null) ...[
          if (store.searchHistory.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
                child: KodaSectionHeader(title: 'Недавние запросы', actionLabel: 'Очистить', onAction: store.clearSearchHistory),
              ),
            ),
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: store.searchHistory.map((h) {
                    return Container(
                      height: 34,
                      padding: const EdgeInsets.only(left: 11, right: 6),
                      decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(999), border: Border.all(color: p.border, width: 0.8)),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          GestureDetector(
                            onTap: () {
                              _ctrl.text = h;
                              _run(h, saveHistory: true);
                            },
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                KodaVectorIcon(KodaIcon.clock, size: 13, color: p.text3),
                                const SizedBox(width: 6),
                                Text(h, style: KodaType.caption(p.text, size: 12.5, weight: FontWeight.w600)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 4),
                          GestureDetector(
                            onTap: () => store.removeSearchHistory(h),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: KodaVectorIcon(KodaIcon.close, size: 13, color: p.text3),
                            ),
                          ),
                        ],
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 10),
              child: Text('Популярное', style: KodaType.caption(p.text2, size: 13.5, weight: FontWeight.w600)),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _popular.map((q) {
                  return KodaPill(
                    label: q,
                    height: 34,
                    onTap: () {
                      _ctrl.text = q;
                      _run(q, saveHistory: true);
                    },
                  );
                }).toList(),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Чарты', style: KodaType.section(p.text)),
                  Row(
                    children: [
                      _chartTab(p, 'RU', store.chartRegion == 'RU', () => store.loadChart('RU')),
                      const SizedBox(width: 14),
                      _chartTab(p, 'GLOBAL', store.chartRegion == 'GLOBAL', () => store.loadChart('GLOBAL')),
                    ],
                  ),
                ],
              ),
            ),
          ),
          if (store.loadingChart && store.currentChart.isEmpty)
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
                  (context, idx) {
                    final t = store.currentChart[idx];
                    return KodaTrackRow(
                      track: t,
                      store: store,
                      rank: idx + 1,
                      onTap: () => store.playTracks(store.currentChart, idx, contextLabel: 'Чарт ${store.chartRegion}'),
                      onMore: () => showKodaTrackActionsSheet(
                        context,
                        store,
                        t,
                        onOpenArtist: widget.onOpenArtist,
                      ),
                    );
                  },
                  childCount: store.currentChart.length,
                ),
              ),
            ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
              child: Text('Жанры и настроения', style: KodaType.section(p.text)),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 170),
            sliver: SliverGrid(
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.72,
              ),
              delegate: SliverChildBuilderDelegate(
                (_, idx) {
                  final g = _kGenres[idx];
                  return KodaTapScale(
                    scale: 0.96,
                    onTap: () => _openGenre(g),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [g.tint.withValues(alpha: p.isLight ? 0.14 : 0.12), p.surface],
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: p.border, width: 0.8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(width: 7, height: 7, decoration: BoxDecoration(color: g.tint, shape: BoxShape.circle)),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                alignment: Alignment.centerLeft,
                                child: Text(g.title, maxLines: 1, style: KodaType.title(p.text, size: 16, weight: FontWeight.w700)),
                              ),
                              const SizedBox(height: 2),
                              Text(g.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5, weight: FontWeight.w400)),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                },
                childCount: _kGenres.length,
              ),
            ),
          ),
        ] else ...[
          if (res.altQuery.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: Text('Умный поиск: учтено «${res.altQuery}»', style: KodaType.caption(p.text2, size: 12.5)),
              ),
            ),

          if ((_filter == 'all' || _filter == 'artists') && res.artists.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                child: Text('Артисты', style: KodaType.section(p.text).copyWith(fontSize: 18)),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 108,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: res.artists.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 14),
                  itemBuilder: (_, idx) {
                    final a = res.artists[idx];
                    return KodaTapScale(
                      onTap: () {
                        store.addSearchHistory(_ctrl.text.trim().isNotEmpty ? _ctrl.text.trim() : a.name);
                        widget.onOpenArtist?.call(a.name, a.picture);
                      },
                      child: SizedBox(
                        width: 78,
                        child: Column(
                          children: [
                            ClipOval(
                              child: Container(
                                width: 70,
                                height: 70,
                                color: p.surface2,
                                child: a.picture.startsWith('http')
                                    ? CachedNetworkImage(imageUrl: a.picture, httpHeaders: kKodaImageHeaders, fit: BoxFit.cover, memCacheWidth: 180)
                                    : Center(child: KodaVectorIcon(KodaIcon.profile, size: 26, color: p.text3)),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: KodaType.caption(p.text, size: 12, weight: FontWeight.w600)),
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
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                child: Text('Альбомы', style: KodaType.section(p.text).copyWith(fontSize: 18)),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 188,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: res.albums.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, idx) {
                    final alb = res.albums[idx];
                    return KodaTapScale(
                      onTap: () {
                        store.addSearchHistory(_ctrl.text.trim());
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => KodaPlaylistScreen(
                              title: alb.title,
                              subtitle: alb.artist,
                              cover: alb.cover,
                              store: store,
                              onOpenArtist: widget.onOpenArtist,
                              loader: () => store.api.fetchAlbumTracks(alb),
                            ),
                          ),
                        );
                      },
                      child: SizedBox(
                        width: 134,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            KodaCoverArt(url: alb.cover, size: 134, radius: 14, fallbackArtist: alb.artist, fallbackTitle: alb.title),
                            const SizedBox(height: 6),
                            Text(alb.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5)),
                            Text(alb.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12, weight: FontWeight.w400)),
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
                child: Center(child: Text('Ничего не найдено по источнику «${_provider.label}»', style: KodaType.body(p.text2, size: 14.5))),
              ),
            )
          else if ((_filter == 'all' || _filter == 'tracks') && res.tracks.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                child: Text('Треки · ${_provider.label}', style: KodaType.section(p.text).copyWith(fontSize: 18)),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 170),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, idx) {
                    final t = res.tracks[idx];
                    return KodaTrackRow(
                      track: t,
                      store: store,
                      showProvider: true,
                      onTap: () {
                        store.addSearchHistory(_ctrl.text.trim());
                        store.playTracks(res.tracks, idx, contextLabel: 'Поиск · ${_provider.label}');
                      },
                      onMore: () => showKodaTrackActionsSheet(
                        context,
                        store,
                        t,
                        onOpenArtist: widget.onOpenArtist,
                      ),
                    );
                  },
                  childCount: res.tracks.length,
                ),
              ),
            ),
          ] else
            const SliverToBoxAdapter(child: SizedBox(height: 170)),
        ],
      ],
    );
  }

  Widget _chartTab(KodaPalette p, String label, bool active, VoidCallback onTap) {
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
