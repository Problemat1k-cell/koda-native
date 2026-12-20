import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import '../widgets/track_tile.dart';
import 'playlist_screen.dart';

class LibraryScreen extends StatefulWidget {
  final KodaAppState appState;
  const LibraryScreen({super.key, required this.appState});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _tab = 'likes';

  @override
  Widget build(BuildContext context) {
    final app = widget.appState;
    final offlineTracks = app.offline.records.map((r) => r.track).toList();

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        const SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(20, 14, 20, 12),
            child: Text('Медиатека', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: GestureDetector(
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => PlaylistScreen(
                      title: 'Мне нравится',
                      subtitle: pluralTracksRu(app.likes.length),
                      cover: app.likes.isNotEmpty ? app.likes.first.cover : '',
                      tracks: app.likes,
                      appState: app,
                    ),
                  ),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [KodaColors.lime.withValues(alpha: 0.16), KodaColors.surface],
                  ),
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: KodaColors.lime.withValues(alpha: 0.28)),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 58,
                      height: 58,
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFC8FF2E), Color(0xFF5FA812)],
                        ),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(CupertinoIcons.heart_fill, color: Colors.black, size: 28),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Мне нравится', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                          const SizedBox(height: 2),
                          Text(
                            app.likes.isEmpty ? 'Ваши любимые треки' : pluralTracksRu(app.likes.length),
                            style: const TextStyle(fontSize: 13, color: KodaColors.text2),
                          ),
                        ],
                      ),
                    ),
                    GestureDetector(
                      onTap: app.launchLikesWave,
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 11),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.09),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: KodaColors.borderHi),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(CupertinoIcons.waveform_path, size: 13, color: KodaColors.lime),
                            SizedBox(width: 5),
                            Text('Волна', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    GestureDetector(
                      onTap: app.likes.isEmpty
                          ? null
                          : () => app.playTracks(app.likes, 0, contextLabel: 'Мне нравится'),
                      child: Container(
                        width: 40,
                        height: 40,
                        decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                        child: const Icon(CupertinoIcons.play_fill, color: Colors.black, size: 17),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  _chip('likes', 'Мне нравится (${app.likes.length})'),
                  const SizedBox(width: 8),
                  _chip('offline', 'Скачанное (${offlineTracks.length})'),
                  const SizedBox(width: 8),
                  _chip('playlists', 'Плейлисты (${app.playlists.length})'),
                  const SizedBox(width: 8),
                  _chip('history', 'История'),
                ],
              ),
            ),
          ),
        ),

        if (_tab == 'likes')
          _buildTrackSliver(app.likes, 'Мне нравится', 'Пока нет любимых треков')
        else if (_tab == 'offline') ...[
          if (offlineTracks.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: KodaColors.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: KodaColors.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Офлайн на диске', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                          Text(
                            '${pluralTracksRu(offlineTracks.length)} • ${app.offline.formattedSize()}',
                            style: const TextStyle(fontSize: 12, color: KodaColors.text2),
                          ),
                        ],
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: Colors.black,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        ),
                        onPressed: () => app.playTracks(offlineTracks, 0, contextLabel: 'Офлайн'),
                        child: const Text('▶ Слушать', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          _buildTrackSliver(
            offlineTracks,
            'Офлайн',
            'Скачанных треков пока нет. Нажмите на стрелку загрузки рядом с треком или «Скачать всё» внутри «Мне нравится».',
          ),
        ] else if (_tab == 'playlists')
          app.playlists.isEmpty
              ? const SliverToBoxAdapter(
                  child: Padding(
                    padding: EdgeInsets.all(28),
                    child: Center(
                      child: Text(
                        'Плейлистов пока нет. Войдите через Telegram в профиле, чтобы синхронизировать ваши плейлисты.',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: KodaColors.text2),
                      ),
                    ),
                  ),
                )
              : SliverPadding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 175),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, idx) {
                        final pl = app.playlists[idx];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                          leading: TrackCoverArt(url: pl.cover, size: 54, radius: 12),
                          title: Text(pl.title, style: const TextStyle(fontWeight: FontWeight.w700)),
                          subtitle: Text(
                            '${pluralTracksRu(pl.tracks.length)} • ${pl.source}',
                            style: const TextStyle(color: KodaColors.text2, fontSize: 12.5),
                          ),
                          trailing: const Icon(CupertinoIcons.chevron_right, size: 16, color: KodaColors.text3),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => PlaylistScreen(
                                  title: pl.title,
                                  subtitle: pluralTracksRu(pl.tracks.length),
                                  cover: pl.cover,
                                  tracks: pl.tracks,
                                  appState: app,
                                ),
                              ),
                            );
                          },
                        );
                      },
                      childCount: app.playlists.length,
                    ),
                  ),
                )
        else
          _buildTrackSliver(app.history, 'История', 'История прослушиваний пока пуста'),
      ],
    );
  }

  Widget _chip(String id, String label) {
    final active = _tab == id;
    return GestureDetector(
      onTap: () {
        widget.appState.hapticSelection();
        setState(() => _tab = id);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? Colors.white : KodaColors.surface2,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? Colors.white : KodaColors.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: active ? Colors.black : KodaColors.text2,
          ),
        ),
      ),
    );
  }

  Widget _buildTrackSliver(List<KodaTrack> tracks, String ctxLabel, String emptyMsg) {
    if (tracks.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: Text(emptyMsg, textAlign: TextAlign.center, style: const TextStyle(color: KodaColors.text2)),
          ),
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 175),
      sliver: SliverList(
        delegate: SliverChildBuilderDelegate(
          (_, idx) => KodaTrackTile(
            track: tracks[idx],
            appState: widget.appState,
            onTap: () => widget.appState.playTracks(tracks, idx, contextLabel: ctxLabel),
          ),
          childCount: tracks.length,
        ),
      ),
    );
  }
}
