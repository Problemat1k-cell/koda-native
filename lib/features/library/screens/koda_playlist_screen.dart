import 'dart:math';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../../player/widgets/koda_mini_player.dart';
import '../../player/widgets/koda_queue_sheet.dart';

class KodaPlaylistScreen extends StatefulWidget {
  final String title;
  final String subtitle;
  final String cover;
  final List<KodaTrack> initialTracks;
  final Future<List<KodaTrack>> Function()? loader;
  final KodaStore store;
  final String? ownPlaylistId;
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
    if (_tracks.isEmpty && widget.loader != null) {
      _load();
    }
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
        final effectiveCover = widget.cover.startsWith('http')
            ? widget.cover
            : (_tracks.isNotEmpty
                ? _tracks.firstWhere((t) => t.cover.startsWith('http'), orElse: () => _tracks.first).cover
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

                  // Editorial Cover + Title + Play / Shuffle / Download
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 18),
                      child: Column(
                        children: [
                          KodaCoverArt(
                            url: effectiveCover,
                            size: 204,
                            radius: 20,
                            fallbackArtist: _tracks.isNotEmpty ? _tracks.first.primaryArtist : null,
                            fallbackTitle: _tracks.isNotEmpty ? _tracks.first.title : widget.title,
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
                            _tracks.isNotEmpty
                                ? '${widget.subtitle} · ${pluralTracksRu(_tracks.length)}'
                                : widget.subtitle,
                            textAlign: TextAlign.center,
                            style: KodaType.caption(p.text2, size: 13),
                          ),
                          const SizedBox(height: 18),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Expanded(
                                child: KodaTapScale(
                                  scale: 0.96,
                                  onTap: _tracks.isEmpty
                                      ? null
                                      : () => widget.store.playTracks(_tracks, 0, contextLabel: widget.title),
                                  child: Container(
                                    height: 46,
                                    decoration: BoxDecoration(
                                      color: p.accent,
                                      borderRadius: BorderRadius.circular(999),
                                    ),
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
                                onTap: _tracks.isEmpty
                                    ? null
                                    : () {
                                        final shuf = List<KodaTrack>.of(_tracks)..shuffle(Random());
                                        widget.store.playTracks(shuf, 0, contextLabel: widget.title);
                                      },
                                child: Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: p.surface2,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: p.border, width: 0.8),
                                  ),
                                  child: Center(child: KodaVectorIcon(KodaIcon.shuffle, size: 18, color: p.text)),
                                ),
                              ),
                              const SizedBox(width: 10),
                              KodaTapScale(
                                scale: 0.90,
                                onTap: _tracks.isEmpty
                                    ? null
                                    : () => widget.store.downloadAllTracks(_tracks, widget.title),
                                child: Container(
                                  width: 46,
                                  height: 46,
                                  decoration: BoxDecoration(
                                    color: p.surface2,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: p.border, width: 0.8),
                                  ),
                                  child: Center(
                                    child: KodaVectorIcon(
                                      KodaIcon.download,
                                      size: 18,
                                      color: widget.store.bulkDownloading ? p.liveAccent : p.text,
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
                    SliverFillRemaining(
                      child: Center(child: CircularProgressIndicator(color: p.accent)),
                    )
                  else if (_tracks.isEmpty)
                    SliverFillRemaining(
                      child: Center(
                        child: Text('Треков пока нет', style: KodaType.body(p.text2)),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: EdgeInsets.fromLTRB(10, 0, 10, hasCur ? 115 : 42),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (context, idx) {
                            final t = _tracks[idx];
                            return KodaTrackRow(
                              track: t,
                              store: widget.store,
                              onTap: () => widget.store.playTracks(_tracks, idx, contextLabel: widget.title),
                              onMore: () => showKodaTrackActionsSheet(
                                context,
                                widget.store,
                                t,
                                onOpenArtist: widget.onOpenArtist,
                              ),
                            );
                          },
                          childCount: _tracks.length,
                        ),
                      ),
                    ),
                ],
              ),
              if (hasCur)
                Positioned(
                  left: 14,
                  right: 14,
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
