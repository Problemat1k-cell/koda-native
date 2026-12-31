import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../../player/widgets/koda_track_sheets.dart';
import '../../social/widgets/koda_share_sheet.dart';
import 'koda_import_screen.dart';
import 'koda_playlist_screen.dart';

class KodaLibraryScreen extends StatefulWidget {
  final KodaStore store;
  final void Function(String artistName, String picture)? onOpenArtist;

  const KodaLibraryScreen({super.key, required this.store, this.onOpenArtist});

  @override
  State<KodaLibraryScreen> createState() => _KodaLibraryScreenState();
}

class _KodaLibraryScreenState extends State<KodaLibraryScreen> {
  String _tab = 'all';

  static const _tabs = [
    ('all', 'Коллекция'),
    ('playlists', 'Плейлисты'),
    ('artists', 'Артисты'),
    ('history', 'История'),
  ];

  void _openCreatePlaylistDialog() {
    final p = KodaPalette.of(context);
    final ctrl = TextEditingController();
    bool isPublic = true;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return Container(
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
              ),
              padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: p.text3.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(4)))),
                  const SizedBox(height: 16),
                  Text('Новый плейлист', style: KodaType.section(p.text)),
                  const SizedBox(height: 14),
                  TextField(
                    keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                    controller: ctrl,
                    autofocus: true,
                    style: KodaType.body(p.text),
                    decoration: InputDecoration(
                      hintText: 'Название плейлиста...',
                      hintStyle: KodaType.body(p.text3),
                      filled: true,
                      fillColor: p.surface2,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Публичный плейлист', style: KodaType.title(p.text, size: 14.5)),
                      Transform.scale(
                        scale: 0.85,
                        child: CupertinoSwitch(value: isPublic, activeTrackColor: p.lime, onChanged: (v) => setSheet(() => isPublic = v)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  KodaTapScale(
                    scale: 0.97,
                    onTap: () {
                      if (ctrl.text.trim().isNotEmpty) {
                        widget.store.createPlaylist(ctrl.text, isPublic: isPublic);
                        Navigator.pop(ctx);
                      }
                    },
                    child: Container(
                      width: double.infinity,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(14)),
                      child: Text('Создать', style: KodaType.title(p.onAccent, size: 15, weight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final store = widget.store;
    final offlineTracks = store.offline.entries.map((e) => e.track).toList();

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        SliverToBoxAdapter(
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 16, 12),
              child: Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 36,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: _tabs.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 18),
                        itemBuilder: (_, idx) {
                          final (id, label) = _tabs[idx];
                          final active = _tab == id;
                          return GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              store.hapticSelection();
                              setState(() => _tab = id);
                            },
                            child: Center(
                              child: AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 160),
                                style: TextStyle(
                                  fontFamily: KodaType.display,
                                  fontSize: 21,
                                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                                  letterSpacing: -0.45,
                                  color: active ? p.text : p.text3,
                                ),
                                child: Text(label),
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  KodaTapScale(
                    scale: 0.86,
                    onTap: () {
                      store.hapticLight();
                      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KodaImportScreen(store: store)));
                    },
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(color: p.surface, shape: BoxShape.circle, border: Border.all(color: p.border, width: 0.8)),
                      child: Center(child: KodaVectorIcon(KodaIcon.download, size: 16, color: p.text)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  KodaTapScale(
                    scale: 0.86,
                    onTap: _openCreatePlaylistDialog,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(color: p.surface, shape: BoxShape.circle, border: Border.all(color: p.border, width: 0.8)),
                      child: Center(child: KodaVectorIcon(KodaIcon.plus, size: 17, color: p.text)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),

        if (_tab == 'all') ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
              child: Row(
                children: [
                  Expanded(
                    child: _HeroTile(
                      icon: KodaIcon.heartFilled,
                      iconColor: p.lime,
                      title: 'Любимые',
                      subtitle: pluralTracksRu(store.likes.length),
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => KodaPlaylistScreen(
                            title: 'Любимые',
                            subtitle: 'Ваша коллекция',
                            initialTracks: store.likes,
                            store: store,
                            isLikesCollection: true,
                            onOpenArtist: widget.onOpenArtist,
                          ),
                        ),
                      ),
                      onPlay: store.likes.isEmpty ? null : () => store.playTracks(store.likes, 0, contextLabel: 'Любимые'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _HeroTile(
                      icon: KodaIcon.downloaded,
                      iconColor: p.text,
                      title: 'Скачанные',
                      subtitle: offlineTracks.isEmpty ? 'Нет треков' : '${offlineTracks.length} · ${store.offline.formattedSize()}',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => KodaPlaylistScreen(
                            title: 'Скачанные',
                            subtitle: store.offline.formattedSize(),
                            initialTracks: offlineTracks,
                            store: store,
                            onOpenArtist: widget.onOpenArtist,
                          ),
                        ),
                      ),
                      onPlay: offlineTracks.isEmpty ? null : () => store.playTracks(offlineTracks, 0, contextLabel: 'Офлайн'),
                    ),
                  ),
                ],
              ),
            ),
          ),

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                child: Row(
                  children: [
                    KodaPill(
                      label: 'Волна по любимому',
                      icon: KodaIcon.wave,
                      onTap: () => store.updateWaveConfig(
                        store.waveConfig.copyWith(mode: KodaWaveMode.favorites, novelty: 0.14),
                        relaunch: true,
                      ),
                    ),
                    const SizedBox(width: 8),
                    KodaPill(
                      label: store.bulkDownloading ? 'Остановить загрузку' : 'Скачать любимые',
                      icon: KodaIcon.download,
                      active: store.bulkDownloading,
                      limeActive: true,
                      onTap: store.likes.isEmpty ? null : () => store.downloadAllTracks(store.likes, 'Любимые'),
                    ),
                    const SizedBox(width: 8),
                    KodaPill(
                      label: 'Поделиться любимыми',
                      icon: KodaIcon.share,
                      onTap: store.likes.isEmpty
                          ? null
                          : () {
                              final profId = store.profile?.id ?? 0;
                              if (profId <= 0) {
                                store.showToast('Войдите в KODA ID, чтобы делиться любимыми треками');
                                return;
                              }
                              final cov = store.likes.firstWhere((t) => t.cover.startsWith('http'), orElse: () => store.likes.first).cover;
                              showKodaShareSheet(
                                context,
                                store,
                                title: 'Любимые · ${store.profile?.displayName ?? 'KODA'}',
                                subtitle: pluralTracksRu(store.likes.length),
                                coverUrl: cov,
                                shareUrl: KodaShareLinks.likesUrl(profId),
                                shareText: 'Мои любимые треки в KODA Music (${store.likes.length})',
                              );
                            },
                    ),
                    const SizedBox(width: 8),
                    KodaPill(
                      label: 'Перенос (VK / YT / YM / SC)',
                      icon: KodaIcon.externalLink,
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KodaImportScreen(store: store))),
                    ),
                  ],
                ),
              ),
            ),
          ),

          if (store.playlists.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                child: KodaSectionHeader(title: 'Плейлисты', actionLabel: 'Все', onAction: () => setState(() => _tab = 'playlists')),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 178,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: store.playlists.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, idx) {
                    final pl = store.playlists[idx];
                    return KodaTapScale(
                      onTap: () => _openPlaylist(pl),
                      child: SizedBox(
                        width: 128,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Stack(
                              children: [
                                KodaCoverArt(url: pl.cover, size: 128, radius: 14),
                                if (pl.canSync)
                                  Positioned(
                                    right: 6,
                                    top: 6,
                                    child: Container(
                                      padding: const EdgeInsets.all(4),
                                      decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.72), shape: BoxShape.circle),
                                      child: KodaVectorIcon(KodaIcon.refresh, size: 11, color: p.lime),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(pl.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5)),
                            Text(pluralTracksRu(pl.tracks.length), style: KodaType.caption(p.text2, size: 11.5)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],

          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
              child: const KodaSectionHeader(title: 'Любимые треки'),
            ),
          ),
          _buildTrackListSliver(p, store.likes, 'Любимые', 'Отмечайте треки сердцем — они появятся здесь'),
        ] else if (_tab == 'playlists') ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Text('Мои плейлисты · ${store.playlists.length}', style: KodaType.caption(p.text2, size: 13, weight: FontWeight.w600)),
            ),
          ),
          if (store.playlists.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: KodaCard(
                  onTap: _openCreatePlaylistDialog,
                  child: Row(
                    children: [
                      KodaVectorIcon(KodaIcon.plus, size: 20, color: p.lime),
                      const SizedBox(width: 12),
                      Expanded(child: Text('Создайте плейлист или перенесите из VK, YouTube, SoundCloud, Яндекса', style: KodaType.body(p.text2, size: 13.5))),
                    ],
                  ),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((_, idx) => _playlistTile(p, store.playlists[idx], own: true), childCount: store.playlists.length),
              ),
            ),
          if (store.communityPlaylists.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
                child: Text('Плейлисты пользователей', style: KodaType.caption(p.text2, size: 13, weight: FontWeight.w600)),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 170),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate((_, idx) => _playlistTile(p, store.communityPlaylists[idx], own: false), childCount: store.communityPlaylists.length),
              ),
            ),
          ] else
            const SliverToBoxAdapter(child: SizedBox(height: 170)),
        ] else if (_tab == 'artists') ...[
          if (store.favoriteArtists.isEmpty)
            SliverFillRemaining(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Text('Подпишитесь на любимых артистов — они появятся здесь', textAlign: TextAlign.center, style: KodaType.body(p.text2)),
                ),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 170),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, idx) {
                    final a = store.favoriteArtists[idx];
                    return ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                      leading: ClipOval(
                        child: Container(
                          width: 50,
                          height: 50,
                          color: p.surface2,
                          child: a.picture.startsWith('http')
                              ? CachedNetworkImage(imageUrl: kodaResolveImageUrl(a.picture), httpHeaders: kKodaImageHeaders, fit: BoxFit.cover, memCacheWidth: 150)
                              : Center(child: Text(a.name.substring(0, 1).toUpperCase(), style: KodaType.title(p.text2))),
                        ),
                      ),
                      title: Text(a.name, style: KodaType.title(p.text)),
                      subtitle: Text(formatFansRu(a.fans), style: KodaType.caption(p.text2, size: 12)),
                      trailing: KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
                      onTap: () => widget.onOpenArtist?.call(a.name, a.picture),
                    );
                  },
                  childCount: store.favoriteArtists.length,
                ),
              ),
            ),
        ] else
          _buildTrackListSliver(p, store.recentTracks, 'История', 'История прослушиваний пока пуста'),
      ],
    );
  }

  void _openPlaylist(KodaPlaylist pl, {bool own = true}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KodaPlaylistScreen(
          title: pl.title,
          subtitle: pl.authorName.isNotEmpty ? pl.authorName : pl.source,
          cover: pl.cover,
          initialTracks: pl.tracks,
          store: widget.store,
          ownPlaylistId: own ? pl.id : null,
          onOpenArtist: widget.onOpenArtist,
        ),
      ),
    );
  }

  Widget _playlistTile(KodaPalette p, KodaPlaylist pl, {required bool own}) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      leading: KodaCoverArt(url: pl.cover, size: 52, radius: 12),
      title: Text(pl.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text)),
      subtitle: Text(
        '${pluralTracksRu(pl.tracks.length)} · ${pl.authorName.isNotEmpty ? pl.authorName : pl.source}${pl.canSync ? ' · Sync' : ''}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: KodaType.caption(p.text2, size: 12),
      ),
      trailing: KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
      onTap: () => _openPlaylist(pl, own: own),
    );
  }

  Widget _buildTrackListSliver(KodaPalette p, List<KodaTrack> tracks, String ctx, String emptyMsg) {
    if (tracks.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Center(child: Text(emptyMsg, textAlign: TextAlign.center, style: KodaType.body(p.text2))),
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 170),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (context, idx) {
            final t = tracks[idx];
            return KodaTrackRow(
              track: t,
              store: widget.store,
              onTap: () => widget.store.playTracks(tracks, idx, contextLabel: ctx),
              onMore: () => showKodaTrackActionsSheet(
                context,
                widget.store,
                t,
                onOpenArtist: widget.onOpenArtist,
              ),
            );
          },
          childCount: tracks.length,
        ),
      ),
    );
  }
}

class _HeroTile extends StatelessWidget {
  final KodaIcon icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final VoidCallback? onPlay;

  const _HeroTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.onPlay,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return KodaCard(
      radius: 20,
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: SizedBox(
        height: 84,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                KodaVectorIcon(icon, size: 22, color: iconColor),
                if (onPlay != null)
                  KodaTapScale(
                    scale: 0.86,
                    onTap: onPlay,
                    child: Container(
                      width: 30,
                      height: 30,
                      decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle, border: Border.all(color: p.border)),
                      child: Center(child: KodaVectorIcon(KodaIcon.play, size: 12, color: p.text)),
                    ),
                  ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 16, weight: FontWeight.w700)),
                const SizedBox(height: 1),
                Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
