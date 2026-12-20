import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import '../widgets/mini_player_bar.dart';
import '../widgets/track_tile.dart';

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
  String _picture = '';
  List<KodaTrack> _tracks = [];

  @override
  void initState() {
    super.initState();
    _picture = widget.initialPicture;
    _load();
  }

  Future<void> _load() async {
    final res = await widget.appState.api.fetchArtistDiscography(widget.artistName);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _tracks = res.tracks;
      if (res.artist != null && res.artist!.picture.isNotEmpty) {
        _picture = res.artist!.picture;
      } else if (_picture.isEmpty && _tracks.isNotEmpty && _tracks.first.cover.isNotEmpty) {
        _picture = _tracks.first.cover;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        return Scaffold(
          backgroundColor: KodaColors.bg,
          body: Stack(
            children: [
              CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverAppBar(
                    expandedHeight: 290,
                    pinned: true,
                    backgroundColor: KodaColors.bg,
                    leading: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: GestureDetector(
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
                      title: Text(
                        widget.artistName,
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 20),
                      ),
                      background: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (_picture.startsWith('http'))
                            CachedNetworkImage(imageUrl: _picture, fit: BoxFit.cover, memCacheWidth: 700)
                          else
                            Container(color: KodaColors.surface2),
                          Container(
                            decoration: const BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0x44000000), Color(0x11000000), KodaColors.bg],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
                      child: Row(
                        children: [
                          ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.white,
                              foregroundColor: Colors.black,
                              shape: const StadiumBorder(),
                              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 11),
                            ),
                            onPressed: _tracks.isEmpty
                                ? null
                                : () => widget.appState.playTracks(_tracks, 0, contextLabel: widget.artistName),
                            icon: const Icon(CupertinoIcons.play_fill, size: 16),
                            label: const Text('Слушать', style: TextStyle(fontWeight: FontWeight.w700)),
                          ),
                          const SizedBox(width: 12),
                          Text(
                            _loading ? 'Загрузка...' : pluralTracksRu(_tracks.length),
                            style: const TextStyle(fontSize: 13, color: KodaColors.text2),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_loading)
                    const SliverFillRemaining(
                      child: Center(child: CircularProgressIndicator(color: KodaColors.lime)),
                    )
                  else if (_tracks.isEmpty)
                    const SliverFillRemaining(
                      child: Center(
                        child: Text('Треки не найдены', style: TextStyle(color: KodaColors.text2)),
                      ),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 110),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (_, idx) => KodaTrackTile(
                            track: _tracks[idx],
                            appState: widget.appState,
                            onTap: () => widget.appState.playTracks(_tracks, idx, contextLabel: widget.artistName),
                          ),
                          childCount: _tracks.length,
                        ),
                      ),
                    ),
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
