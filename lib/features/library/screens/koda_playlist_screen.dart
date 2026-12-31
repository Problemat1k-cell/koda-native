import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../../player/widgets/koda_mini_player.dart';
import '../../player/widgets/koda_track_sheets.dart';
import '../../social/widgets/koda_share_sheet.dart';

class KodaPlaylistScreen extends StatefulWidget {
  final String title;
  final String subtitle;
  final String cover;
  final List<KodaTrack> initialTracks;
  final Future<List<KodaTrack>> Function()? loader;
  final KodaStore store;
  final String? ownPlaylistId;
  final KodaPlaylist? saveablePlaylist;
  final bool isLikesCollection;
  final void Function(String artistName, String picture)? onOpenArtist;

  const KodaPlaylistScreen({
    super.key,
    required this.title,
    required this.subtitle,
    this.cover = '',
    this.initialTracks = const [],
    this.loader,
    required this.store,
    this.ownPlaylistId,
    this.saveablePlaylist,
    this.isLikesCollection = false,
    this.onOpenArtist,
  });

  @override
  State<KodaPlaylistScreen> createState() => _KodaPlaylistScreenState();
}

class _KodaPlaylistScreenState extends State<KodaPlaylistScreen> {
  late List<KodaTrack> _tracks;
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    _tracks = List<KodaTrack>.of(widget.initialTracks);
    if (_tracks.isEmpty && widget.loader != null) _load();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final fetched = await widget.loader!();
      if (mounted) {
        setState(() {
          _tracks = fetched;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        // If viewing an owned playlist, stay live-bound to KodaStore so Riff Live Sync updates immediately!
        KodaPlaylist? livePl;
        if (widget.ownPlaylistId != null) {
          for (final pl in widget.store.playlists) {
            if (pl.id == widget.ownPlaylistId) {
              livePl = pl;
              break;
            }
          }
        }
        final tracks = livePl != null ? livePl.tracks : _tracks;
        final canSync = livePl?.canSync == true;
        final syncing = livePl != null && widget.store.isSyncingPlaylist(livePl.id);
        final effectiveCover = widget.cover.startsWith('http')
            ? widget.cover
            : (tracks.isNotEmpty
                ? tracks.firstWhere((t) => t.cover.startsWith('http'), orElse: () => tracks.first).cover
                : '');

        final hasCur = widget.store.currentTrack != null;
        return Scaffold(
          backgroundColor: p.bg,
          body: Stack(
            children: [
              CustomScrollView(
            physics: const BouncingScrollPhysics(),
            slivers: [
              SliverAppBar(
                pinned: true,
                backgroundColor: p.bg,
                foregroundColor: p.text,
                leading: KodaTapScale(
                  scale: 0.86,
                  onTap: () => Navigator.of(context).pop(),
                  child: Center(child: KodaVectorIcon(KodaIcon.chevronLeft, size: 22, color: p.text)),
                ),
                actions: [
                  if (canSync && livePl != null)
                    Padding(
                      padding: const EdgeInsets.only(right: 6),
                      child: Center(
                        child: KodaPill(
                          label: syncing ? 'Обновляем...' : 'Обновить',
                          icon: KodaIcon.refresh,
                          height: 32,
                          active: syncing,
                          limeActive: true,
                          onTap: syncing ? null : () => widget.store.syncPlaylist(livePl!.id),
                        ),
                      ),
                    ),
                  if (widget.saveablePlaylist != null)
                    Builder(
                      builder: (_) {
                        final alreadySaved = widget.store.playlists.any((pl) => pl.id == widget.saveablePlaylist!.id);
                        return Padding(
                          padding: const EdgeInsets.only(right: 10),
                          child: Center(
                            child: KodaPill(
                              label: alreadySaved ? 'Сохранено' : 'В плейлисты',
                              icon: alreadySaved ? KodaIcon.check : KodaIcon.plus,
                              height: 32,
                              active: true,
                              limeActive: alreadySaved,
                              onTap: alreadySaved ? null : () => widget.store.savePlaylistToLibrary(widget.saveablePlaylist!),
                            ),
                          ),
                        );
                      },
                    ),
                  if (widget.isLikesCollection || widget.ownPlaylistId != null || widget.saveablePlaylist != null)
                    IconButton(
                      onPressed: () {
                        final profId = widget.store.profile?.id ?? 0;
                        if (widget.isLikesCollection) {
                          if (profId <= 0) {
                            widget.store.showToast('Войдите в KODA ID, чтобы делиться любимыми треками');
                            return;
                          }
                          showKodaShareSheet(
                            context,
                            widget.store,
                            title: 'Любимые · ${widget.store.profile?.displayName ?? 'KODA'}',
                            subtitle: pluralTracksRu(tracks.length),
                            coverUrl: effectiveCover,
                            shareUrl: KodaShareLinks.likesUrl(profId),
                            shareText: 'Мои любимые треки в KODA Music (${tracks.length})',
                          );
                        } else {
                          final plId = widget.ownPlaylistId ?? widget.saveablePlaylist?.id ?? '';
                          if (plId.isEmpty) return;
                          showKodaShareSheet(
                            context,
                            widget.store,
                            title: widget.title,
                            subtitle: pluralTracksRu(tracks.length),
                            coverUrl: effectiveCover,
                            shareUrl: KodaShareLinks.playlistUrl(plId),
                            shareText: 'Плейлист «${widget.title}» в KODA Music (${tracks.length} треков)',
                          );
                        }
                      },
                      icon: KodaVectorIcon(KodaIcon.share, size: 19, color: p.lime),
                    ),
                  if (widget.ownPlaylistId != null)
                    IconButton(
                      onPressed: () {
                        widget.store.deletePlaylist(widget.ownPlaylistId!);
                        Navigator.of(context).pop();
                      },
                      icon: KodaVectorIcon(KodaIcon.trash, size: 19, color: p.danger),
                    ),
                ],
              ),

              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                  child: Column(
                    children: [
                      KodaCoverArt(
                        url: effectiveCover,
                        size: 200,
                        radius: 20,
                        fallbackArtist: tracks.isNotEmpty ? tracks.first.primaryArtist : null,
                        fallbackTitle: tracks.isNotEmpty ? tracks.first.title : widget.title,
                      ),
                      const SizedBox(height: 18),
                      Text(
                        widget.title,
                        textAlign: TextAlign.center,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: KodaType.screenTitle(p.text).copyWith(fontSize: 24),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        tracks.isNotEmpty
                            ? '${widget.subtitle} · ${pluralTracksRu(tracks.length)}'
                            : widget.subtitle,
                        textAlign: TextAlign.center,
                        style: KodaType.caption(p.text2, size: 13),
                      ),
                      const SizedBox(height: 18),
                      Row(
                        children: [
                          Expanded(
                            child: KodaTapScale(
                              scale: 0.96,
                              onTap: tracks.isEmpty
                                  ? null
                                  : () => widget.store.playTracks(tracks, 0, contextLabel: widget.title),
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
                                    widget.store.playTracks(shuf, 0, contextLabel: widget.title);
                                  },
                            child: Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle, border: Border.all(color: p.border)),
                              child: Center(child: KodaVectorIcon(KodaIcon.shuffle, size: 18, color: p.text)),
                            ),
                          ),
                          const SizedBox(width: 10),
                          KodaTapScale(
                            scale: 0.90,
                            onTap: tracks.isEmpty
                                ? null
                                : () => widget.store.downloadAllTracks(tracks, widget.title),
                            child: Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle, border: Border.all(color: p.border)),
                              child: Center(
                                child: KodaVectorIcon(
                                  KodaIcon.download,
                                  size: 18,
                                  color: widget.store.bulkDownloading ? p.lime : p.text,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),

              if (_loading)
                SliverFillRemaining(child: Center(child: CircularProgressIndicator(color: p.lime)))
              else if (tracks.isEmpty)
                SliverFillRemaining(child: Center(child: Text('Треков пока нет', style: KodaType.body(p.text2))))
              else
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(10, 0, 10, hasCur ? 116 : 48),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, idx) {
                        final t = tracks[idx];
                        return KodaTrackRow(
                          track: t,
                          store: widget.store,
                          onTap: () => widget.store.playTracks(tracks, idx, contextLabel: widget.title),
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
                ),
            ],
              ),
              if (hasCur)
                Positioned(
                  left: 12,
                  right: 12,
                  bottom: 14 + MediaQuery.of(context).padding.bottom,
                  child: KodaMiniPlayer(store: widget.store, onOpenArtist: widget.onOpenArtist),
                ),
            ],
          ),
        );
      },
    );
  }
}
