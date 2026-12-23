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
    'shadowraze',
    'CUPSIZE',
    'Скриптонит',
    'Playboi Carti',
  ];

  // Clean display order matching the platform picker sheet
  static const List<({KodaSearchProvider provider, String title, String subtitle})> _providerMenu = [
    (provider: KodaSearchProvider.auto, title: 'Все площадки', subtitle: 'Умный поиск сразу везде'),
    (provider: KodaSearchProvider.youtube, title: 'YouTube', subtitle: 'YouTube Music и редкие релизы'),
    (provider: KodaSearchProvider.soundcloud, title: 'SoundCloud', subtitle: 'Андерграунд, спид-апы и инди'),
    (provider: KodaSearchProvider.vk, title: 'VK', subtitle: 'Русская сцена и андерграунд'),
    (provider: KodaSearchProvider.yandex, title: 'Yandex', subtitle: 'Яндекс Музыка и альбомы'),
    (provider: KodaSearchProvider.deezer, title: 'Deezer', subtitle: 'Мировой каталог и чистые теги'),
    (provider: KodaSearchProvider.itunes, title: 'Apple', subtitle: 'Apple Music / iTunes каталог'),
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

  /// Sleek Dotify-inspired Platform Picker Bottom Sheet with Colored Vector Icons!
  void _openProviderSheet() {
    final p = KodaPalette.of(context);
    widget.store.hapticLight();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
          ),
          padding: EdgeInsets.fromLTRB(20, 10, 20, 18 + MediaQuery.of(ctx).padding.bottom),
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
              const SizedBox(height: 14),
              ..._providerMenu.map((item) {
                final active = _provider == item.provider;
                return KodaTapScale(
                  scale: 0.98,
                  onTap: () {
                    Navigator.pop(ctx);
                    _selectProvider(item.provider);
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 11),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 28,
                          height: 28,
                          child: Center(child: KodaProviderIcon(item.provider.id, size: 24)),
                        ),
                        const SizedBox(width: 15),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                item.title,
                                style: KodaType.title(
                                  active ? p.text : p.text2,
                                  size: 16.5,
                                  weight: active ? FontWeight.w700 : FontWeight.w500,
                                ),
                              ),
                              Text(item.subtitle, style: KodaType.caption(p.text3, size: 11.5)),
                            ],
                          ),
                        ),
                        if (active)
                          KodaVectorIcon(KodaIcon.check, size: 19, color: p.text, strokeWidth: 2.1),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final store = widget.store;
    final res = _result;

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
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

        // ==================== SEARCH BAR + CIRCULAR COLORED PROVIDER ICON BUTTON ====================
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    height: 48,
                    padding: const EdgeInsets.symmetric(horizontal: 15),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(999),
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
                            keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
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
                              padding: const EdgeInsets.all(5),
                              child: KodaVectorIcon(KodaIcon.close, size: 16, color: p.text2),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                // Circular Platform Icon Button (exact crisp aesthetic from user's reference!)
                KodaTapScale(
                  scale: 0.90,
                  onTap: _openProviderSheet,
                  child: Container(
                    width: 48,
                    height: 48,
                    decoration: BoxDecoration(
                      color: p.surface,
                      shape: BoxShape.circle,
                      border: Border.all(color: p.borderHi, width: 0.9),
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

        // Clean Filter Pills (`Всё · Треки · Альбомы · Артисты`)
        SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    KodaPill(label: 'Всё', height: 34, active: _filter == 'all', onTap: () => setState(() => _filter = 'all')),
                    const SizedBox(width: 8),
                    KodaPill(label: 'Треки', height: 34, active: _filter == 'tracks', onTap: () => setState(() => _filter = 'tracks')),
                    const SizedBox(width: 8),
                    KodaPill(label: 'Альбомы', height: 34, active: _filter == 'albums', onTap: () => setState(() => _filter = 'albums')),
                    const SizedBox(width: 8),
                    KodaPill(label: 'Артисты', height: 34, active: _filter == 'artists', onTap: () => setState(() => _filter = 'artists')),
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
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 6),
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
              padding: const EdgeInsets.only(top: 26, bottom: 170),
              child: KodaChartsCarousel(
                store: store,
                onOpenArtist: widget.onOpenArtist,
              ),
            ),
          ),
        ] else ...[


          // Prominent Top Artist Hit Row (matches screenshot: round photo + name + fans + chevron!)
          if ((_filter == 'all' || _filter == 'artists') && res.artists.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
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
                          width: 64,
                          height: 64,
                          color: p.surface2,
                          child: res.artists.first.picture.startsWith('http')
                              ? CachedNetworkImage(
                                  imageUrl: res.artists.first.picture,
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
                              'Артист · ${formatFansRu(res.artists.first.fans)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: KodaType.caption(p.text2, size: 13),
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
            if (res.artists.length > 1)
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: SizedBox(
                    height: 102,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: res.artists.length - 1,
                      separatorBuilder: (_, __) => const SizedBox(width: 14),
                      itemBuilder: (_, idx) {
                        final a = res.artists[idx + 1];
                        return KodaTapScale(
                          onTap: () {
                            store.addSearchHistory(_ctrl.text.trim().isNotEmpty ? _ctrl.text.trim() : a.name);
                            widget.onOpenArtist?.call(a.name, a.picture);
                          },
                          child: SizedBox(
                            width: 74,
                            child: Column(
                              children: [
                                ClipOval(
                                  child: Container(
                                    width: 64,
                                    height: 64,
                                    color: p.surface2,
                                    child: a.picture.startsWith('http')
                                        ? CachedNetworkImage(imageUrl: a.picture, httpHeaders: kKodaImageHeaders, fit: BoxFit.cover, memCacheWidth: 160)
                                        : Center(child: KodaVectorIcon(KodaIcon.profile, size: 24, color: p.text3)),
                                  ),
                                ),
                                const SizedBox(height: 6),
                                Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: KodaType.caption(p.text, size: 11.5, weight: FontWeight.w600)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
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
                child: Row(
                  children: [
                    Text('Треки', style: KodaType.section(p.text).copyWith(fontSize: 19)),
                    const SizedBox(width: 8),
                    KodaProviderIcon(_provider.id, size: 16),
                  ],
                ),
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
                      showProvider: _provider == KodaSearchProvider.auto,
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

}
