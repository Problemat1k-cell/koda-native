import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import '../widgets/koda_icons.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';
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
                      decoration: BoxDecoration(
                        color: p.text3,
                        borderRadius: BorderRadius.circular(4),
                      ),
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
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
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
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: p.text,
                        foregroundColor: p.bg,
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
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 12),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Медиатека', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.6, color: p.text)),
                KodaTapScale(
                  onTap: _openCreatePlaylistDialog,
                  child: Container(
                    height: 36,
                    padding: const EdgeInsets.symmetric(horizontal: 13),
                    decoration: BoxDecoration(
                      color: p.text,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        KodaVectorIcon(KodaIconType.addPlaylist, size: 15, color: p.bg),
                        const SizedBox(width: 5),
                        Text('Создать', style: TextStyle(color: p.bg, fontSize: 13, fontWeight: FontWeight.w700)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),

        // Full-Width Kinetic "Моя волна по коллекции" Banner
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 18),
            child: KodaTapScale(
              scale: 0.97,
              onTap: app.launchLikesWave,
              child: Container(
                height: 66,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFFC8FF2E), Color(0xFF39D98A), Color(0xFF159B78)],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: KodaColors.lime.withValues(alpha: 0.22),
                      blurRadius: 20,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: const [
                    Text(
                      'МОЯ ВОЛНА ПО КОЛЛЕКЦИИ',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.3,
                        color: Color(0xBF000000),
                      ),
                    ),
                    SizedBox(height: 2),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        KodaVectorIcon(KodaIconType.play, size: 16, color: Colors.black),
                        SizedBox(width: 6),
                        Text(
                          'Слушать волну по лайкам',
                          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w900, color: Colors.black),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),

        // "Мне нравится ›" Editorial Header + Quick Play & Download
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 2, 20, 10),
            child: Row(
              children: [
                Expanded(
                  child: GestureDetector(
                    behavior: HitTestBehavior.opaque,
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
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            gradient: const LinearGradient(
                              colors: [Color(0xFFC8FF2E), Color(0xFF5FA812)],
                            ),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: const Icon(CupertinoIcons.heart_fill, color: Colors.black, size: 22),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      'Мне нравится',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text),
                                    ),
                                  ),
                                  const SizedBox(width: 3),
                                  Icon(CupertinoIcons.chevron_right, size: 17, color: p.text2),
                                ],
                              ),
                              Text(
                                app.likes.isEmpty ? 'Ваши любимые треки' : pluralTracksRu(app.likes.length),
                                style: TextStyle(fontSize: 12.5, color: p.text2),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                if (app.likes.isNotEmpty) ...[
                  KodaTapScale(
                    scale: 0.90,
                    onTap: () => app.downloadAllTracks(app.likes, 'Мне нравится'),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: p.surface2,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.border),
                      ),
                      child: Center(
                        child: KodaVectorIcon(
                          KodaIconType.download,
                          size: 16,
                          color: app.bulkDownloading ? p.lime : p.text,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  KodaTapScale(
                    scale: 0.90,
                    onTap: () => app.playTracks(app.likes, 0, contextLabel: 'Мне нравится'),
                    child: Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(color: p.text, shape: BoxShape.circle),
                      child: Center(
                        child: KodaVectorIcon(KodaIconType.play, size: 16, color: p.bg),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),

        // Horizontal 3-Row Swipeable Preview of "Мне нравится" (Clean, Zero Clutter!)
        if (app.likes.isNotEmpty)
          SliverToBoxAdapter(
            child: SizedBox(
              height: app.likes.length >= 3 ? 196 : (app.likes.length * 66.0),
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 14),
                itemCount: ((app.likes.take(15).length + 2) ~/ 3),
                itemBuilder: (context, colIdx) {
                  final start = colIdx * 3;
                  final colWidth = MediaQuery.of(context).size.width * 0.84;
                  return SizedBox(
                    width: colWidth,
                    child: Column(
                      children: List.generate(3, (rowIdx) {
                        final idx = start + rowIdx;
                        if (idx >= app.likes.length) return const SizedBox.shrink();
                        return KodaTrackTile(
                          track: app.likes[idx],
                          appState: app,
                          compact: true,
                          onTap: () => app.playTracks(app.likes, idx, contextLabel: 'Мне нравится'),
                        );
                      }),
                    ),
                  );
                },
              ),
            ),
          ),

        // Category Chips
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              child: Row(
                children: [
                  _chip(p, 'likes', 'Все лайки (${app.likes.length})'),
                  const SizedBox(width: 8),
                  _chip(p, 'offline', 'Скачанное (${offlineTracks.length})'),
                  const SizedBox(width: 8),
                  _chip(p, 'playlists', 'Плейлисты (${app.playlists.length})'),
                  const SizedBox(width: 8),
                  _chip(p, 'artists', 'Исполнители (${app.favoriteArtists.length})'),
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
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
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
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Офлайн на диске', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.text)),
                          Text(
                            '${pluralTracksRu(offlineTracks.length)} • ${app.offline.formattedSize()}',
                            style: TextStyle(fontSize: 12, color: p.text2),
                          ),
                        ],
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
            'Скачанных треков пока нет. Нажмите на стрелку загрузки рядом с треком или на кнопку загрузки у «Мне нравится».',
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
                child: Text('Нажмите «+ Создать» сверху, чтобы собрать свой плейлист', style: TextStyle(color: p.text2, fontSize: 13.5)),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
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
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 175),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, idx) => _playlistRow(p, app.communityPlaylists[idx], app),
                  childCount: app.communityPlaylists.length,
                ),
              ),
            ),
          ] else
            const SliverToBoxAdapter(child: SizedBox(height: 175)),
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
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 175),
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
                                  ? CachedNetworkImage(imageUrl: a.picture, fit: BoxFit.cover, memCacheWidth: 160)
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
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: active ? p.text : p.surface2,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? p.text : p.border),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: active ? p.bg : p.text2,
          ),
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
