import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import '../widgets/koda_icons.dart';
import '../widgets/mini_player_bar.dart';
import '../widgets/pulse_ribbon.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';
import 'playlist_screen.dart';

class FriendProfileScreen extends StatefulWidget {
  final KodaFriend initialFriend;
  final KodaAppState appState;

  const FriendProfileScreen({
    super.key,
    required this.initialFriend,
    required this.appState,
  });

  @override
  State<FriendProfileScreen> createState() => _FriendProfileScreenState();
}

class _FriendProfileScreenState extends State<FriendProfileScreen> {
  bool _loading = true;
  KodaFriendProfileData? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await widget.appState.fetchFriendProfile(widget.initialFriend.tgId);
    // Use state helper that passes session token cleanly
    if (!mounted) return;
    setState(() {
      _loading = false;
      _data = res;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final d = _data;
        final friend = d?.friend ?? widget.initialFriend;
        final isFr = widget.appState.isFriendById(friend.tgId) || (d?.isFriend == true);
        final banner = bannerThemeById(friend.bannerTheme);
        final np = friend.nowPlaying;

        return Scaffold(
          backgroundColor: p.bg,
          body: Stack(
            children: [
              CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverAppBar(
                    expandedHeight: 170,
                    pinned: true,
                    backgroundColor: p.bg,
                    leading: Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: KodaTapScale(
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                          ),
                          child: const Icon(CupertinoIcons.chevron_left, color: Colors.white, size: 20),
                        ),
                      ),
                    ),
                    flexibleSpace: FlexibleSpaceBar(
                      background: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: banner.colors,
                          ),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (d != null && d.bannerUrl.startsWith('http'))
                              CachedNetworkImage(imageUrl: d.bannerUrl, httpHeaders: kImageHeaders, fit: BoxFit.cover, memCacheWidth: 700),
                            Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.black.withValues(alpha: 0.15), p.bg],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 76,
                                height: 76,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: (np != null && np.isPlaying && np.isFresh) ? p.lime : p.borderHi,
                                    width: 2.5,
                                  ),
                                  color: p.surface2,
                                ),
                                child: ClipOval(
                                  child: friend.avatarUrl.startsWith('http')
                                      ? CachedNetworkImage(imageUrl: friend.avatarUrl, httpHeaders: kImageHeaders, fit: BoxFit.cover, memCacheWidth: 200)
                                      : Icon(CupertinoIcons.person_fill, size: 32, color: p.text2),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Row(
                                      children: [
                                        Flexible(
                                          child: Text(
                                            friend.displayName,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.text),
                                          ),
                                        ),
                                        if (friend.isVerifiedArtist) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            width: 18,
                                            height: 18,
                                            decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle),
                                            child: const Icon(Icons.check_rounded, size: 13, color: Colors.black),
                                          ),
                                        ],
                                      ],
                                    ),
                                    if (friend.username.isNotEmpty)
                                      Text(friend.username, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.lime)),
                                    if (d?.tasteMatch != null) ...[
                                      const SizedBox(height: 5),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: p.lime.withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(999),
                                          border: Border.all(color: p.lime.withValues(alpha: 0.35)),
                                        ),
                                        child: Text(
                                          'Совпадение вкуса: ${d!.tasteMatch}%',
                                          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.lime),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (friend.bio.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(friend.bio, style: TextStyle(fontSize: 13.5, color: p.text2, height: 1.4)),
                          ],
                          const SizedBox(height: 14),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isFr ? p.surface2 : p.text,
                                foregroundColor: isFr ? p.text : p.bg,
                                minimumSize: const Size(double.infinity, 44),
                                elevation: 0,
                                side: isFr ? BorderSide(color: p.borderHi) : null,
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              ),
                              onPressed: () => widget.appState.toggleFriend(friend.tgId, add: !isFr),
                              child: Text(
                                isFr ? 'В друзьях ✓' : 'Добавить в друзья',
                                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14),
                              ),
                            ),
                          ),

                          // Live Now Playing card of the friend!
                          if (np != null && np.isFresh) ...[
                            const SizedBox(height: 14),
                            KodaTapScale(
                              scale: 0.98,
                              onTap: () => widget.appState.playTracks([np.toTrack()], 0, contextLabel: 'Слушает ${friend.displayName}'),
                              child: Container(
                                padding: const EdgeInsets.all(12),
                                decoration: BoxDecoration(
                                  color: p.surface,
                                  borderRadius: BorderRadius.circular(18),
                                  border: Border.all(color: np.isPlaying ? p.lime.withValues(alpha: 0.4) : p.border),
                                ),
                                child: Row(
                                  children: [
                                    TrackCoverArt(
                                      url: np.cover,
                                      size: 48,
                                      radius: 11,
                                      fallbackArtist: np.artist,
                                      fallbackTitle: np.title,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              if (np.isPlaying) ...[
                                                MiniAcousticBars(playing: true, color: p.lime, height: 10),
                                                const SizedBox(width: 6),
                                              ],
                                              Text(
                                                np.isPlaying ? 'СЕЙЧАС СЛУШАЕТ' : 'НЕДАВНО СЛУШАЛ',
                                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: p.lime),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 2),
                                          Text(np.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: p.text)),
                                          Text(np.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: p.text2)),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      width: 36,
                                      height: 36,
                                      decoration: BoxDecoration(color: p.text, shape: BoxShape.circle),
                                      child: Center(child: KodaVectorIcon(KodaIconType.play, size: 15, color: p.bg)),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),

                  if (_loading)
                    SliverFillRemaining(
                      child: Center(child: CircularProgressIndicator(color: p.lime)),
                    )
                  else if (d != null) ...[
                    if (!d.hideFavArtists && d.favoriteArtists.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                          child: Text('Любимые артисты', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 104,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: d.favoriteArtists.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 12),
                            itemBuilder: (context, idx) {
                              final a = d.favoriteArtists[idx];
                              return KodaTapScale(
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(builder: (_) => ArtistScreen(artistName: a.name, initialPicture: a.picture, appState: widget.appState)),
                                ),
                                child: SizedBox(
                                  width: 76,
                                  child: Column(
                                    children: [
                                      ClipOval(
                                        child: Container(
                                          width: 68,
                                          height: 68,
                                          color: p.surface2,
                                          child: a.picture.startsWith('http')
                                              ? CachedNetworkImage(imageUrl: a.picture, httpHeaders: kImageHeaders, fit: BoxFit.cover, memCacheWidth: 160)
                                              : Center(child: Text(a.name.substring(0, 1).toUpperCase(), style: TextStyle(fontWeight: FontWeight.w800, color: p.text2))),
                                        ),
                                      ),
                                      const SizedBox(height: 6),
                                      Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.text)),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                    if (!d.hidePlaylists && d.playlists.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 16, 20, 10),
                          child: Text('Плейлисты', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 180,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: d.playlists.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 12),
                            itemBuilder: (context, idx) {
                              final pl = d.playlists[idx];
                              return KodaTapScale(
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => PlaylistScreen(title: pl.title, subtitle: pluralTracksRu(pl.tracks.length), cover: pl.cover, tracks: pl.tracks, appState: widget.appState),
                                  ),
                                ),
                                child: SizedBox(
                                  width: 132,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      TrackCoverArt(url: pl.cover, size: 132, radius: 16),
                                      const SizedBox(height: 6),
                                      Text(pl.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.text)),
                                      Text(pluralTracksRu(pl.tracks.length), style: TextStyle(fontSize: 11.5, color: p.text2)),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                      ),
                    ],
                    if (!d.hideLikes && d.recentLikes.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                          child: Text('Любимые треки (${d.likesCount})', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
                        ),
                      ),
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(10, 0, 10, 120),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (_, idx) => KodaTrackTile(
                              track: d.recentLikes[idx],
                              appState: widget.appState,
                              onTap: () => widget.appState.playTracks(d.recentLikes, idx, contextLabel: 'Лайки • ${friend.displayName}'),
                            ),
                            childCount: d.recentLikes.length,
                          ),
                        ),
                      ),
                    ] else
                      const SliverToBoxAdapter(child: SizedBox(height: 120)),
                  ],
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
