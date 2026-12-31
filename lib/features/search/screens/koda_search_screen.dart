import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_charts_carousel.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_provider_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../../library/screens/koda_playlist_screen.dart';
import '../../player/widgets/koda_track_sheets.dart';
import '../widgets/koda_recognize_sheet.dart';

class KodaSearchScreen extends StatefulWidget {
  final KodaStore store;
  final void Function(String artistName, String picture)? onOpenArtist;

  const KodaSearchScreen({super.key, required this.store, this.onOpenArtist});

  @override
  State<KodaSearchScreen> createState() => _KodaSearchScreenState();
}

class _KodaSearchScreenState extends State<KodaSearchScreen> {
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  Timer? _deb;
  KodaSearchProvider _provider = KodaSearchProvider.auto;
  String _filter = 'all'; // all | tracks | albums | artists | playlists
  bool _searching = false;
  KodaSearchResult? _result;
  int _seq = 0;

  @override
  void initState() {
    super.initState();
    if (widget.store.currentChartBundle == null || widget.store.currentChartBundle!.isEmpty) {
      unawaited(widget.store.loadChart(widget.store.chartRegion));
    }
  }

  @override
  void dispose() {
    _deb?.cancel();
    _ctrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _onChanged(String val) {
    setState(() {});
    _deb?.cancel();
    final q = val.trim();
    if (q.isEmpty) {
      setState(() {
        _result = null;
        _searching = false;
      });
      return;
    }
    final instant = _buildInstantLocalPreview(q);
    if (instant != null && _result == null) {
      setState(() => _result = instant);
    }
    _deb = Timer(const Duration(milliseconds: 200), () => _run(q, saveHistory: false));
  }

  KodaSearchResult? _buildInstantLocalPreview(String q) {
    final norm = KodaTrack.normalizeSearchText(q);
    if (norm.length < 2) return null;
    final seenT = <String>{};
    final localTracks = <KodaTrack>[];
    for (final t in [...widget.store.likes, ...widget.store.recentTracks]) {
      if (KodaTrack.normalizeSearchText('${t.artistsDisplay} ${t.title}').contains(norm) && seenT.add(t.trackKey)) {
        localTracks.add(t);
        if (localTracks.length >= 6) break;
      }
    }
    final localArtists = widget.store.favoriteArtists
        .where((a) => KodaTrack.normalizeSearchText(a.name).contains(norm))
        .take(4)
        .toList();
    if (localTracks.isEmpty && localArtists.isEmpty) return null;
    return KodaSearchResult(tracks: localTracks, artists: localArtists);
  }

  Future<void> _run(String q, {required bool saveHistory}) async {
    final clean = q.trim();
    if (clean.isEmpty) return;
    final mySeq = ++_seq;
    final instant = _buildInstantLocalPreview(clean);
    setState(() {
      _searching = true;
      if (instant != null) _result = instant;
    });
    if (saveHistory) widget.store.addSearchHistory(clean);
    final res = await widget.store.api.search(clean, provider: _provider);
    if (!mounted || mySeq != _seq) return;
    setState(() {
      _searching = false;
      _result = res;
    });
  }

  List<KodaSearchPlaylist> _combinedPlaylists(KodaSearchResult res) {
    final qNorm = KodaTrack.normalizeSearchText(_ctrl.text);
    final out = <KodaSearchPlaylist>[];
    final seen = <String>{};

    if (qNorm.length >= 2) {
      for (final pl in [...widget.store.playlists, ...widget.store.communityPlaylists]) {
        final titleMatch = KodaTrack.normalizeSearchText(pl.title).contains(qNorm);
        final trackMatch = pl.tracks.any((t) =>
            KodaTrack.normalizeSearchText(t.artistsDisplay).contains(qNorm) ||
            KodaTrack.normalizeSearchText(t.title).contains(qNorm));
        if ((titleMatch || trackMatch) && seen.add('koda:${pl.id}')) {
          out.add(KodaSearchPlaylist(
            id: pl.id,
            title: pl.title,
            author: pl.authorName.isNotEmpty ? pl.authorName : 'KODA',
            cover: pl.cover.isNotEmpty ? pl.cover : (pl.tracks.isNotEmpty ? pl.tracks.first.cover : ''),
            provider: 'koda',
            trackCount: pl.tracks.length,
            tracks: pl.tracks,
          ));
        }
      }
    }

    for (final pl in res.playlists) {
      final k = '${pl.provider}:${pl.id}';
      if (seen.add(k)) out.add(pl);
    }
    return out;
  }

  void _openSearchPlaylist(KodaSearchPlaylist pl) {
    final store = widget.store;
    store.hapticLight();
    store.addSearchHistory(_ctrl.text.trim().isNotEmpty ? _ctrl.text.trim() : pl.title);
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KodaPlaylistScreen(
          title: pl.title,
          subtitle: pl.author.isNotEmpty ? 'Плейлист · ${pl.author}' : 'Плейлист',
          cover: pl.cover,
          initialTracks: pl.tracks,
          store: store,
          ownPlaylistId: pl.provider == 'koda' && store.playlists.any((p) => p.id == pl.id) ? pl.id : null,
          onOpenArtist: widget.onOpenArtist,
          loader: pl.tracks.length >= 4 ? null : () => store.api.fetchSearchPlaylistTracks(pl),
        ),
      ),
    );
  }

  void _openProviderSheet() {
    final p = KodaPalette.of(context);
    widget.store.hapticLight();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: p.borderHi, width: 0.85)),
        ),
        padding: EdgeInsets.fromLTRB(20, 12, 20, 22 + MediaQuery.of(ctx).padding.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: p.text3.withValues(alpha: 0.45),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text('Источник поиска', style: KodaType.section(p.text)),
            const SizedBox(height: 12),
            ...KodaSearchProvider.values.map((prov) {
              final active = _provider == prov;
              return KodaTapScale(
                scale: 0.98,
                onTap: () {
                  widget.store.hapticSelection();
                  setState(() => _provider = prov);
                  Navigator.pop(ctx);
                  if (_ctrl.text.trim().isNotEmpty) _run(_ctrl.text.trim(), saveHistory: false);
                },
                child: Container(
                  margin: const EdgeInsets.symmetric(vertical: 3),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
                  decoration: BoxDecoration(
                    color: active ? p.surface2 : Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      KodaProviderIcon(prov.id, size: 22),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Text(
                          prov.label,
                          style: KodaType.title(
                            active ? p.lime : p.text,
                            size: 15.5,
                            weight: active ? FontWeight.w700 : FontWeight.w500,
                          ),
                        ),
                      ),
                      if (active) KodaVectorIcon(KodaIcon.check, size: 18, color: p.lime),
                    ],
                  ),
                ),
              );
            }),
          ],
        ),
      ),
    );
  }

  Widget _softFilterChip(KodaPalette p, String id, String label) {
    final active = _filter == id;
    final onLime = p.lime.computeLuminance() > 0.45 ? Colors.black : Colors.white;
    return KodaTapScale(
      scale: 0.94,
      onTap: () {
        widget.store.hapticSelection();
        setState(() => _filter = id);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        height: 36,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? p.lime : p.surface2.withValues(alpha: p.isLight ? 0.90 : 0.72),
          borderRadius: BorderRadius.circular(999),
        ),
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            fontFamily: KodaType.activeFontFamily,
            fontSize: 13.5,
            fontWeight: active ? FontWeight.w700 : FontWeight.w500,
            color: active ? onLime : p.text2,
          ),
        ),
      ),
    );
  }

  Widget _searchTrackRow(KodaPalette p, KodaTrack t, List<KodaTrack> list, int idx) {
    final store = widget.store;
    final isCurrent = store.currentTrack?.trackKey == t.trackKey;
    return KodaTapScale(
      scale: 0.985,
      onTap: () {
        FocusManager.instance.primaryFocus?.unfocus();
        store.addSearchHistory(_ctrl.text.trim().isNotEmpty ? _ctrl.text.trim() : t.title);
        store.playTracks(list, idx, contextLabel: 'Поиск');
      },
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
        child: Row(
          children: [
            KodaCoverArt(
              url: t.cover,
              size: 50,
              radius: 11,
              fallbackArtist: t.primaryArtist,
              fallbackTitle: t.title,
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KodaType.title(
                      isCurrent ? p.lime : p.text,
                      size: 15,
                      weight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    t.artistsDisplay,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KodaType.caption(p.text2, size: 13, weight: FontWeight.w400),
                  ),
                ],
              ),
            ),
            if (t.duration > 0) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(
                  color: p.surface2.withValues(alpha: 0.78),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  formatDurationSec(t.duration),
                  style: KodaType.monoStyle(p.text2, size: 11.5, weight: FontWeight.w500),
                ),
              ),
            ],
            const SizedBox(width: 4),
            KodaTapScale(
              scale: 0.85,
              onTap: () => showKodaTrackActionsSheet(
                context,
                store,
                t,
                onOpenArtist: widget.onOpenArtist,
              ),
              child: Padding(
                padding: const EdgeInsets.all(6),
                child: KodaVectorIcon(KodaIcon.moreVertical, size: 17, color: p.text3),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final store = widget.store;
    final res = _result;
    final playlists = res != null ? _combinedPlaylists(res) : const <KodaSearchPlaylist>[];
    final topPad = MediaQuery.of(context).padding.top;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(18, topPad + 10, 18, 0),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    decoration: BoxDecoration(
                      color: p.surface2.withValues(alpha: p.isLight ? 0.92 : 0.72),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      children: [
                        KodaVectorIcon(KodaIcon.search, size: 19, color: p.text2),
                        const SizedBox(width: 11),
                        Expanded(
                          child: TextField(
                            controller: _ctrl,
                            focusNode: _focusNode,
                            onChanged: _onChanged,
                            onSubmitted: (v) {
                              if (v.trim().isNotEmpty) _run(v.trim(), saveHistory: true);
                            },
                            textInputAction: TextInputAction.search,
                            keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                            style: KodaType.body(p.text, size: 16, weight: FontWeight.w500),
                            decoration: InputDecoration(
                              hintText: 'Поиск',
                              hintStyle: KodaType.body(p.text3, size: 16),
                              border: InputBorder.none,
                              isDense: true,
                              contentPadding: EdgeInsets.zero,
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
                              padding: const EdgeInsets.all(5),
                              child: KodaVectorIcon(KodaIcon.close, size: 16, color: p.text2),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                KodaTapScale(
                  scale: 0.90,
                  onTap: () {
                    FocusManager.instance.primaryFocus?.unfocus();
                    showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => KodaRecognizeSheet(store: widget.store),
                    );
                  },
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: p.surface2.withValues(alpha: p.isLight ? 0.92 : 0.72),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: KodaVectorIcon(KodaIcon.mic, size: 20, color: p.lime),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                KodaTapScale(
                  scale: 0.90,
                  onTap: _openProviderSheet,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: p.surface2.withValues(alpha: p.isLight ? 0.92 : 0.72),
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: KodaProviderIcon(_provider.id, size: 22),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.only(top: 12, bottom: 4),
            child: ShaderMask(
              shaderCallback: (rect) => const LinearGradient(
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
                colors: [Colors.white, Colors.white, Colors.transparent],
                stops: [0.0, 0.90, 1.0],
              ).createShader(rect),
              blendMode: BlendMode.dstIn,
              child: SizedBox(
                height: 36,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 0, 32, 0),
                  children: [
                    _softFilterChip(p, 'all', 'Всё'),
                    const SizedBox(width: 8),
                    _softFilterChip(p, 'tracks', 'Треки'),
                    const SizedBox(width: 8),
                    _softFilterChip(p, 'albums', 'Альбомы'),
                    const SizedBox(width: 8),
                    _softFilterChip(p, 'artists', 'Артисты'),
                    const SizedBox(width: 8),
                    _softFilterChip(p, 'playlists', 'Плейлисты'),
                  ],
                ),
              ),
            ),
          ),
        ),

        if (_searching)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 52),
              child: Center(child: CircularProgressIndicator(color: p.lime)),
            ),
          )
        else if (res == null) ...[
          if (store.searchHistory.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
                child: KodaSectionHeader(title: 'Недавнее', actionLabel: 'Очистить', onAction: store.clearSearchHistory),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, idx) {
                    final h = store.searchHistory[idx];
                    return KodaTapScale(
                      scale: 0.985,
                      onTap: () {
                        FocusManager.instance.primaryFocus?.unfocus();
                        _ctrl.text = h;
                        _run(h, saveHistory: true);
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 9),
                        child: Row(
                          children: [
                            KodaVectorIcon(KodaIcon.clock, size: 18, color: p.text3),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(h, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.body(p.text, size: 15.5, weight: FontWeight.w500)),
                            ),
                            GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () => store.removeSearchHistory(h),
                              child: Padding(
                                padding: const EdgeInsets.all(6),
                                child: KodaVectorIcon(KodaIcon.close, size: 16, color: p.text3),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                  childCount: store.searchHistory.length,
                ),
              ),
            ),
          ],

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Text('Популярное', style: KodaType.caption(p.text2, size: 13.5, weight: FontWeight.w600)),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: store.trendingSearchQueries.map((q) {
                  return KodaTapScale(
                    scale: 0.94,
                    onTap: () {
                      FocusManager.instance.primaryFocus?.unfocus();
                      _ctrl.text = q;
                      _run(q, saveHistory: true);
                    },
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      decoration: BoxDecoration(
                        color: p.surface2.withValues(alpha: p.isLight ? 0.90 : 0.72),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(q, style: KodaType.caption(p.text2, size: 13, weight: FontWeight.w500)),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 24, bottom: 170),
              child: KodaChartsCarousel(
                store: store,
                onOpenArtist: widget.onOpenArtist,
              ),
            ),
          ),
        ] else ...[
          if (_filter == 'all' && res.artists.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 6),
                child: KodaTapScale(
                  scale: 0.98,
                  onTap: () {
                    final topA = res.artists.first;
                    store.addSearchHistory(_ctrl.text.trim().isNotEmpty ? _ctrl.text.trim() : topA.name);
                    widget.onOpenArtist?.call(topA.name, topA.picture);
                  },
                  child: Row(
                    children: [
                      ClipOval(
                        child: Container(
                          width: 62,
                          height: 62,
                          color: p.surface2,
                          child: res.artists.first.picture.startsWith('http')
                              ? CachedNetworkImage(
                                  imageUrl: kodaResolveImageUrl(res.artists.first.picture),
                                  httpHeaders: kKodaImageHeaders,
                                  fit: BoxFit.cover,
                                  memCacheWidth: 180,
                                )
                              : Center(child: KodaVectorIcon(KodaIcon.profile, size: 26, color: p.text3)),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              res.artists.first.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: KodaType.section(p.text).copyWith(fontSize: 19),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              res.artists.first.fans > 0
                                  ? 'Артист, ${formatFansRu(res.artists.first.fans)}'
                                  : 'Артист',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: KodaType.caption(p.text2, size: 13.5),
                            ),
                          ],
                        ),
                      ),
                      KodaVectorIcon(KodaIcon.chevronRight, size: 18, color: p.text3),
                    ],
                  ),
                ),
              ),
            ),

          if ((_filter == 'all' || _filter == 'tracks') && res.tracks.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: KodaSectionHeader(
                  title: 'Треки',
                  actionLabel: (_filter == 'all' && res.tracks.length > 4) ? 'Все' : null,
                  onAction: (_filter == 'all' && res.tracks.length > 4)
                      ? () => setState(() => _filter = 'tracks')
                      : null,
                ),
              ),
            ),
            SliverList(
              delegate: SliverChildBuilderDelegate(
                (context, idx) => _searchTrackRow(p, res.tracks[idx], res.tracks, idx),
                childCount: _filter == 'all' ? (res.tracks.length > 4 ? 4 : res.tracks.length) : res.tracks.length,
              ),
            ),
          ],

          if ((_filter == 'all' || _filter == 'artists') && res.artists.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                child: KodaSectionHeader(
                  title: 'Артисты',
                  actionLabel: (_filter == 'all' && res.artists.length > 4) ? 'Все' : null,
                  onAction: (_filter == 'all' && res.artists.length > 4)
                      ? () => setState(() => _filter = 'artists')
                      : null,
                ),
              ),
            ),
            if (_filter == 'all')
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 158,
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
                          width: 108,
                          child: Column(
                            children: [
                              ClipOval(
                                child: Container(
                                  width: 104,
                                  height: 104,
                                  color: p.surface2,
                                  child: a.picture.startsWith('http')
                                      ? CachedNetworkImage(
                                          imageUrl: kodaResolveImageUrl(a.picture),
                                          httpHeaders: kKodaImageHeaders,
                                          fit: BoxFit.cover,
                                          memCacheWidth: 220,
                                        )
                                      : Center(child: KodaVectorIcon(KodaIcon.profile, size: 32, color: p.text3)),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                a.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                textAlign: TextAlign.center,
                                style: KodaType.title(p.text, size: 13.5, weight: FontWeight.w700),
                              ),
                              if (a.fans > 0)
                                Text(
                                  formatFansRu(a.fans).replaceAll(' подписчиков', '').replaceAll(' слушателей', ''),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  textAlign: TextAlign.center,
                                  style: KodaType.caption(p.text2, size: 12),
                                ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, idx) {
                    final a = res.artists[idx];
                    return KodaTapScale(
                      scale: 0.985,
                      onTap: () => widget.onOpenArtist?.call(a.name, a.picture),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                        child: Row(
                          children: [
                            ClipOval(
                              child: Container(
                                width: 54,
                                height: 54,
                                color: p.surface2,
                                child: a.picture.startsWith('http')
                                    ? CachedNetworkImage(imageUrl: kodaResolveImageUrl(a.picture), httpHeaders: kKodaImageHeaders, fit: BoxFit.cover, memCacheWidth: 160)
                                    : Center(child: KodaVectorIcon(KodaIcon.profile, size: 22, color: p.text3)),
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15.5, weight: FontWeight.w700)),
                                  Text(a.fans > 0 ? formatFansRu(a.fans) : 'Исполнитель', style: KodaType.caption(p.text2, size: 12.5)),
                                ],
                              ),
                            ),
                            KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
                          ],
                        ),
                      ),
                    );
                  },
                  childCount: res.artists.length,
                ),
              ),
          ],

          if ((_filter == 'all' || _filter == 'albums') && res.albums.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                child: const KodaSectionHeader(title: 'Альбомы'),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 204,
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
                        store.addSearchHistory(_ctrl.text.trim().isNotEmpty ? _ctrl.text.trim() : alb.title);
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
                        width: 146,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            KodaCoverArt(
                              url: alb.cover,
                              size: 146,
                              radius: 15,
                              fallbackArtist: alb.artist,
                              fallbackTitle: alb.title,
                            ),
                            const SizedBox(height: 8),
                            Text(alb.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5, weight: FontWeight.w700)),
                            const SizedBox(height: 1),
                            Text(alb.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 13)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],

          if ((_filter == 'all' || _filter == 'playlists') && playlists.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
                child: const KodaSectionHeader(title: 'Плейлисты'),
              ),
            ),
            if (_filter == 'all')
              SliverToBoxAdapter(
                child: SizedBox(
                  height: 222,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.symmetric(horizontal: 20),
                    itemCount: playlists.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 12),
                    itemBuilder: (_, idx) {
                      final pl = playlists[idx];
                      return KodaTapScale(
                        onTap: () => _openSearchPlaylist(pl),
                        child: SizedBox(
                          width: 146,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Stack(
                                children: [
                                  KodaCoverArt(
                                    url: pl.cover,
                                    size: 146,
                                    radius: 15,
                                    fallbackArtist: pl.author,
                                    fallbackTitle: pl.title,
                                  ),
                                  if (widget.store.settings.showProviderBadges)
                                    Positioned(
                                      right: 7,
                                      bottom: 7,
                                      child: Container(
                                        padding: const EdgeInsets.all(4.5),
                                        decoration: BoxDecoration(
                                          color: Colors.black.withValues(alpha: 0.68),
                                          shape: BoxShape.circle,
                                        ),
                                        child: KodaProviderIcon(pl.provider == 'koda' ? 'auto' : pl.provider, size: 13),
                                      ),
                                    ),
                                ],
                              ),
                              const SizedBox(height: 7),
                              Text('Плейлист', style: KodaType.caption(p.text3, size: 11.5, weight: FontWeight.w500)),
                              Text(pl.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5, weight: FontWeight.w700)),
                              Text(pl.author, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12.5)),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              )
            else
              SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, idx) {
                    final pl = playlists[idx];
                    return KodaTapScale(
                      scale: 0.985,
                      onTap: () => _openSearchPlaylist(pl),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
                        child: Row(
                          children: [
                            KodaCoverArt(url: pl.cover, size: 54, radius: 11, fallbackArtist: pl.author, fallbackTitle: pl.title),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(pl.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15, weight: FontWeight.w700)),
                                  Text(
                                    pl.trackCount > 0 ? '${pl.author} · ${pluralTracksRu(pl.trackCount)}' : pl.author,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: KodaType.caption(p.text2, size: 12.5),
                                  ),
                                ],
                              ),
                            ),
                            if (widget.store.settings.showProviderBadges) ...[
                              KodaProviderIcon(pl.provider == 'koda' ? 'auto' : pl.provider, size: 16),
                              const SizedBox(width: 8),
                            ],
                            KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
                          ],
                        ),
                      ),
                    );
                  },
                  childCount: playlists.length,
                ),
              ),
          ],

          if (res.tracks.isEmpty && res.artists.isEmpty && res.albums.isEmpty && playlists.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.only(top: 72),
                child: Column(
                  children: [
                    KodaVectorIcon(KodaIcon.search, size: 36, color: p.text3),
                    const SizedBox(height: 12),
                    Text('Ничего не нашлось', style: KodaType.title(p.text, size: 16)),
                    const SizedBox(height: 4),
                    Text('Попробуйте сменить площадку справа от строки поиска', style: KodaType.caption(p.text2)),
                  ],
                ),
              ),
            ),

          const SliverToBoxAdapter(child: SizedBox(height: 175)),
        ],
      ],
    );
  }
}
