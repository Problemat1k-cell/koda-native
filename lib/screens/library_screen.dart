import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import '../widgets/koda_icons.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';
import 'import_screen.dart';
import 'playlist_screen.dart';

class LibraryScreen extends StatefulWidget {
  final KodaAppState appState;
  const LibraryScreen({super.key, required this.appState});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  String _tab = 'likes';

  void _openCreatePlaylistDialog() {
    final p = KodaPalette.of(context);
    final ctrl = TextEditingController();
    bool isPub = true;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(color: p.text3, borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text('Новый плейлист', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
                  const SizedBox(height: 12),
                  TextField(
                    controller: ctrl,
                    autofocus: true,
                    style: TextStyle(color: p.text, fontSize: 15),
                    decoration: InputDecoration(
                      hintText: 'Название плейлиста...',
                      hintStyle: TextStyle(color: p.text3),
                      filled: true,
                      fillColor: p.surface2,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Публичный плейлист', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text)),
                      Transform.scale(
                        scale: 0.86,
                        child: CupertinoSwitch(
                          value: isPub,
                          activeTrackColor: p.lime,
                          onChanged: (v) => setSheet(() => isPub = v),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: p.text,
                        foregroundColor: p.bg,
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () {
                        if (ctrl.text.trim().isNotEmpty) {
                          widget.appState.createPlaylist(ctrl.text, isPublic: isPub);
                          Navigator.pop(ctx);
                        }
                      },
                      child: const Text('Создать', style: TextStyle(fontWeight: FontWeight.w700)),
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
    final app = widget.appState;
    final offlineTracks = app.offline.records.map((r) => r.track).toList();

    return CustomScrollView(
      physics: const BouncingScrollPhysics(),
      slivers: [
        // Header with Перенос (Import) & Создать
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 18, 12),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Медиатека', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.9, color: p.text)),
              const SizedBox(height: 4),
              Text('Всё, что хочется переслушать', style: TextStyle(fontSize: 13, color: p.text2)),
              const SizedBox(height: 12),
              Wrap(spacing: 8, runSpacing: 8, children: [
                KodaTapScale(
                  onTap: () {
                    app.hapticLight();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => ImportScreen(appState: app)),
                    );
                  },
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: p.surface2,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        KodaVectorIcon(KodaIconType.importMusic, size: 14, color: p.lime),
                        const SizedBox(width: 5),
                        Text('Импорт', style: TextStyle(color: p.text, fontSize: 12.5, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
                KodaTapScale(
                  onTap: _openCreatePlaylistDialog,
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    decoration: BoxDecoration(
                      color: p.text,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        KodaVectorIcon(KodaIconType.addPlaylist, size: 14, color: p.bg),
                        const SizedBox(width: 4),
                        Text('Создать', style: TextStyle(color: p.bg, fontSize: 12.5, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
              ]),
            ]),
          ),
        ),

        // Signature KODA Glassmorphic "Мне нравится" Card (Zero Clipping, Clean 2-row Layout!)
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: KodaTapScale(
              scale: 0.98,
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
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF3B2855), Color(0xFF1B1429)],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: Colors.white.withValues(alpha: .08)),
                    boxShadow: [
                      BoxShadow(color: const Color(0xFF8A5BD3).withValues(alpha: .12), blurRadius: 28, offset: const Offset(0, 12)),
                    ],
                  ),
                  child: Stack(
                    children: [
                      Padding(
                        padding: const EdgeInsets.all(15),
                        child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 54,
                          height: 54,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFB78AFF), Color(0xFF6D3BB5)],
                            ),
                            borderRadius: BorderRadius.circular(15),
                          ),
                          child: const Icon(CupertinoIcons.heart_fill, color: Colors.black, size: 26),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Мне нравится',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                app.likes.isEmpty ? 'Ваши любимые треки' : pluralTracksRu(app.likes.length),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 13, color: p.text2),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        KodaTapScale(
                          scale: 0.90,
                          onTap: app.likes.isEmpty
                              ? null
                              : () => app.playTracks(app.likes, 0, contextLabel: 'Мне нравится'),
                          child: Container(
                            width: 42,
                            height: 42,
                            decoration: BoxDecoration(color: p.text, shape: BoxShape.circle),
                            child: Center(
                              child: KodaVectorIcon(KodaIconType.play, color: p.bg, size: 18),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: KodaTapScale(
                            onTap: app.launchLikesWave,
                            child: Container(
                              height: 38,
                              decoration: BoxDecoration(
                                color: p.text.withValues(alpha: 0.07),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: p.border),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  KodaVectorIcon(KodaIconType.pulse, size: 14, color: p.lime),
                                  const SizedBox(width: 6),
                                  Flexible(child: Text('Волна по лайкам', maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.text))),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        KodaTapScale(
                          onTap: app.likes.isEmpty
                              ? null
                              : () => app.downloadAllTracks(app.likes, 'Мне нравится'),
                          child: Container(
                            height: 38,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            decoration: BoxDecoration(
                              color: p.text.withValues(alpha: 0.07),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: p.border),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                KodaVectorIcon(
                                  KodaIconType.download,
                                  size: 14,
                                  color: app.bulkDownloading ? p.lime : p.text,
                                ),
                                const SizedBox(width: 6),
                                Text(
                                  app.bulkDownloading ? 'Стоп' : 'Офлайн',
                                  style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.text),
                                ),
                              ],
                            ),
                          ),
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
            ),
          ),
        ),

        // Category Chips
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  _chip(p, 'likes', 'Любимое ${app.likes.length}'),
                  const SizedBox(width: 8),
                  _chip(p, 'offline', 'Офлайн ${offlineTracks.length}'),
                  const SizedBox(width: 8),
                  _chip(p, 'playlists', 'Плейлисты ${app.playlists.length}'),
                  const SizedBox(width: 8),
                  _chip(p, 'artists', 'Артисты ${app.favoriteArtists.length}'),
                  const SizedBox(width: 8),
                  _chip(p, 'history', 'История'),
                ],
              ),
            ),
          ),
        ),

        if (_tab == 'likes')
          _buildTrackSliver(p, app.likes, 'Мне нравится', 'Пока нет любимых треков')
        else if (_tab == 'offline') ...[
          if (offlineTracks.isNotEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Офлайн на диске', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.text)),
                            Text(
                              '${pluralTracksRu(offlineTracks.length)} • ${app.offline.formattedSize()}',
                              style: TextStyle(fontSize: 12, color: p.text2),
                            ),
                          ],
                        ),
                      ),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: p.text,
                          foregroundColor: p.bg,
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
            p,
            offlineTracks,
            'Офлайн',
            'Скачанных треков пока нет. Нажмите на стрелку загрузки рядом с треком или кнопку «Офлайн» выше.',
          ),
        ] else if (_tab == 'playlists') ...[
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 4),
              child: Text('Мои плейлисты (${app.playlists.length})', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.text2)),
            ),
          ),
          if (app.playlists.isEmpty)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Text('Нажмите «+ Создать» или «Перенос» сверху', style: TextStyle(color: p.text2, fontSize: 13.5)),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 14),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, idx) => _playlistRow(p, app.playlists[idx], app),
                  childCount: app.playlists.length,
                ),
              ),
            ),
          if (app.communityPlaylists.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 4),
                child: Text('Плейлисты пользователей', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.text2)),
              ),
            ),
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 16),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, idx) => _playlistRow(p, app.communityPlaylists[idx], app),
                  childCount: app.communityPlaylists.length,
                ),
              ),
            ),
          ] else
            const SliverToBoxAdapter(child: SizedBox(height: 16)),
        ] else if (_tab == 'artists')
          app.favoriteArtists.isEmpty
              ? SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Center(
                      child: Text(
                        'Любимых исполнителей пока нет. Откройте любого артиста и нажмите «В любимые».',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: p.text2),
                      ),
                    ),
                  ),
                )
              : SliverPadding(
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (_, idx) {
                        final a = app.favoriteArtists[idx];
                        return ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                          leading: ClipOval(
                            child: Container(
                              width: 52,
                              height: 52,
                              color: p.surface2,
                              child: a.picture.startsWith('http')
                                  ? CachedNetworkImage(
                                      imageUrl: a.picture,
                                      httpHeaders: kImageHeaders,
                                      fit: BoxFit.cover,
                                      memCacheWidth: 160,
                                    )
                                  : Center(
                                      child: Text(
                                        a.name.substring(0, a.name.length >= 2 ? 2 : 1).toUpperCase(),
                                        style: TextStyle(fontWeight: FontWeight.w800, color: p.text2),
                                      ),
                                    ),
                            ),
                          ),
                          title: Text(a.name, style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                          subtitle: Text(formatFansRu(a.fans), style: TextStyle(color: p.text2, fontSize: 12.5)),
                          trailing: Icon(CupertinoIcons.chevron_right, size: 16, color: p.text3),
                          onTap: () {
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => ArtistScreen(
                                  artistName: a.name,
                                  initialPicture: a.picture,
                                  appState: app,
                                ),
                              ),
                            );
                          },
                        );
                      },
                      childCount: app.favoriteArtists.length,
                    ),
                  ),
                )
        else
          _buildTrackSliver(p, app.history, 'История', 'История прослушиваний пока пуста'),
      ],
    );
  }

  Widget _playlistRow(KodaPalette p, KodaPlaylist pl, KodaAppState app) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      leading: TrackCoverArt(url: pl.cover, size: 52, radius: 12),
      title: Text(pl.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
      subtitle: Text(
        '${pluralTracksRu(pl.tracks.length)} • ${pl.authorName.isNotEmpty ? pl.authorName : pl.source}',
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(color: p.text2, fontSize: 12.5),
      ),
      trailing: Icon(CupertinoIcons.chevron_right, size: 16, color: p.text3),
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
  }

  Widget _chip(KodaPalette p, String id, String label) {
    final active = _tab == id;
    return GestureDetector(
      onTap: () {
        widget.appState.hapticSelection();
        setState(() => _tab = id);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.fromLTRB(2, 8, 2, 7),
        decoration: BoxDecoration(
          border: Border(bottom: BorderSide(color: active ? p.lime : Colors.transparent, width: 2)),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 12.5, fontWeight: active ? FontWeight.w700 : FontWeight.w600, color: active ? p.text : p.text2),
        ),
      ),
    );
  }

  Widget _buildTrackSliver(KodaPalette p, List<KodaTrack> tracks, String ctxLabel, String emptyMsg) {
    if (tracks.isEmpty) {
      return SliverToBoxAdapter(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Center(
            child: Text(emptyMsg, textAlign: TextAlign.center, style: TextStyle(color: p.text2)),
          ),
        ),
      );
    }
    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(10, 0, 10, 16),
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
