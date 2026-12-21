import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import '../widgets/mini_player_bar.dart';
import '../widgets/track_tile.dart';

class PlaylistScreen extends StatefulWidget {
  final String title;
  final String subtitle;
  final String cover;
  final List<KodaTrack> tracks;
  final Future<List<KodaTrack>> Function()? loader;
  final KodaAppState appState;

  const PlaylistScreen({
    super.key,
    required this.title,
    required this.subtitle,
    required this.cover,
    required this.tracks,
    this.loader,
    required this.appState,
  });

  @override
  State<PlaylistScreen> createState() => _PlaylistScreenState();
}

class _PlaylistScreenState extends State<PlaylistScreen> {
  List<KodaTrack> _tracks = [];
  bool _loading = false;
  String _filter = '';

  @override
  void initState() {
    super.initState();
    _tracks = List.of(widget.tracks);
    if (_tracks.isEmpty && widget.loader != null) {
      _loadAsync();
    }
  }

  Future<void> _loadAsync() async {
    setState(() => _loading = true);
    final loaded = await widget.loader!();
    if (!mounted) return;
    setState(() {
      _tracks = loaded;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filter.isEmpty
        ? _tracks
        : _tracks.where((t) => '${t.title} ${t.artistsDisplay}'.toLowerCase().contains(_filter.toLowerCase())).toList();

    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final cov = widget.cover.isNotEmpty
            ? widget.cover
            : (_tracks.isNotEmpty ? _tracks.first.cover : '');
        return Scaffold(
          backgroundColor: KodaColors.bg,
          appBar: AppBar(
            backgroundColor: KodaColors.bg,
            elevation: 0,
            title: Text(widget.title, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700)),
          ),
          body: Stack(
            children: [
              CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 14),
                      child: Column(
                        children: [
                          TrackCoverArt(url: cov, size: 154, radius: 22),
                          const SizedBox(height: 14),
                          Text(
                            widget.title,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _loading ? 'Загружаем треки...' : pluralTracksRu(_tracks.length),
                            style: const TextStyle(fontSize: 13, color: KodaColors.text2),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              ElevatedButton.icon(
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: Colors.white,
                                  foregroundColor: Colors.black,
                                  shape: const StadiumBorder(),
                                  padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 11),
                                ),
                                onPressed: _tracks.isEmpty
                                    ? null
                                    : () => widget.appState.playTracks(_tracks, 0, contextLabel: widget.title),
                                icon: const Icon(CupertinoIcons.play_fill, size: 16),
                                label: const Text('Слушать', style: TextStyle(fontWeight: FontWeight.w700)),
                              ),
                              const SizedBox(width: 10),
                              OutlinedButton.icon(
                                style: OutlinedButton.styleFrom(
                                  side: const BorderSide(color: KodaColors.borderHi),
                                  shape: const StadiumBorder(),
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
                                ),
                                onPressed: _tracks.isEmpty
                                    ? null
                                    : () => widget.appState.downloadAllTracks(_tracks, widget.title),
                                icon: Icon(
                                  widget.appState.bulkDownloading ? Icons.stop_rounded : CupertinoIcons.arrow_down_to_line,
                                  size: 16,
                                  color: KodaColors.lime,
                                ),
                                label: Text(
                                  widget.appState.bulkDownloading ? 'Стоп' : 'Скачать всё',
                                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                                ),
                              ),
                            ],
                          ),
                          if (_tracks.length > 6) ...[
                            const SizedBox(height: 14),
                            Container(
                              height: 42,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: KodaColors.surface2,
                                borderRadius: BorderRadius.circular(13),
                                border: Border.all(color: KodaColors.border),
                              ),
                              child: Row(
                                children: [
                                  const Icon(CupertinoIcons.search, size: 16, color: KodaColors.text2),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: TextField(
                                      onChanged: (v) => setState(() => _filter = v.trim()),
                                      style: const TextStyle(fontSize: 14, color: Colors.white),
                                      decoration: const InputDecoration(
                                        hintText: 'Фильтр по трекам...',
                                        hintStyle: TextStyle(color: KodaColors.text3),
                                        border: InputBorder.none,
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                  if (_loading)
                    const SliverFillRemaining(
                      child: Center(child: CircularProgressIndicator(color: KodaColors.lime)),
                    )
                  else
                    SliverPadding(
                      padding: const EdgeInsets.fromLTRB(10, 0, 10, 110),
                      sliver: SliverList(
                        delegate: SliverChildBuilderDelegate(
                          (_, i) => KodaTrackTile(
                            track: filtered[i],
                            appState: widget.appState,
                            onTap: () => widget.appState.playTracks(filtered, i, contextLabel: widget.title),
                          ),
                          childCount: filtered.length,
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
