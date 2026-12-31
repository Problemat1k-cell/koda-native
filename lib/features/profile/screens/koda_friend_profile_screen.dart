import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../core/ui/koda_wave_ribbon.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../../library/screens/koda_playlist_screen.dart';
import '../../player/widgets/koda_mini_player.dart';
import '../../player/widgets/koda_track_sheets.dart';
import '../../social/screens/koda_blind_quiz_screen.dart';
import '../../social/screens/koda_dm_chat_screen.dart';
import '../../social/widgets/koda_jam_sheet.dart';

class KodaFriendProfileScreen extends StatefulWidget {
  final KodaFriend initialFriend;
  final KodaStore store;
  final void Function(String artistName, String picture)? onOpenArtist;

  const KodaFriendProfileScreen({
    super.key,
    required this.initialFriend,
    required this.store,
    this.onOpenArtist,
  });

  @override
  State<KodaFriendProfileScreen> createState() => _KodaFriendProfileScreenState();
}

class _KodaFriendProfileScreenState extends State<KodaFriendProfileScreen> {
  bool _loading = true;
  bool _creatingBlend = false;
  KodaFriendProfile? _data;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await widget.store.fetchFriendProfile(widget.initialFriend.tgId);
    if (mounted) {
      setState(() {
        _data = res;
        _loading = false;
      });
    }
  }

  Widget _buildFriendPinnedQuote(KodaPalette p, KodaPinnedQuote pq) {
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 12, 12, 11),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: p.lime.withValues(alpha: 0.30), width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 3,
                height: (pq.lines.length * 19.0).clamp(22.0, 72.0).toDouble(),
                margin: const EdgeInsets.only(right: 10, top: 2),
                decoration: BoxDecoration(color: p.lime, borderRadius: BorderRadius.circular(999)),
              ),
              Expanded(
                child: Text(
                  '«${pq.lines.join('\n')}»',
                  style: KodaType.body(p.text, size: 13.5, weight: FontWeight.w600).copyWith(fontStyle: FontStyle.italic, height: 1.36),
                ),
              ),
            ],
          ),
          const SizedBox(height: 9),
          KodaTapScale(
            scale: 0.98,
            onTap: () async {
              final sr = await widget.store.api.search('${pq.trackArtist} ${pq.trackTitle}'.trim());
              if (sr.tracks.isNotEmpty) {
                widget.store.playTracks([sr.tracks.first], 0, contextLabel: 'Цитата друга');
              }
            },
            child: Row(
              children: [
                KodaCoverArt(url: pq.trackCover, size: 28, radius: 7),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    '${pq.trackTitle} · ${pq.trackArtist}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KodaType.caption(p.text2, size: 11.5, weight: FontWeight.w600),
                  ),
                ),
                KodaVectorIcon(KodaIcon.play, size: 13, color: p.lime),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final d = _data;
        final friend = d?.friend ?? widget.initialFriend;
        final isFr = widget.store.isFriend(friend.tgId) || (d?.isFriend == true);
        final isReqReceived = !isFr && (widget.store.hasIncomingRequestFrom(friend.tgId) || (d?.requestReceived == true));
        final isReqSent = !isFr && !isReqReceived && (widget.store.isOutgoingRequestSent(friend.tgId) || (d?.requestSent == true));
        final banner = bannerThemeById(friend.bannerTheme);
        final np = friend.nowPlaying;
        final isLive = np != null && np.isPlaying && np.isFresh;
        final hasCur = widget.store.currentTrack != null;

        return Scaffold(
          backgroundColor: p.bg,
          body: Stack(
            children: [
              CustomScrollView(
                physics: const BouncingScrollPhysics(),
                slivers: [
                  SliverAppBar(
                    expandedHeight: 168,
                    pinned: true,
                    backgroundColor: p.bg,
                    foregroundColor: p.text,
                    leading: Padding(
                      padding: const EdgeInsets.all(8),
                      child: KodaTapScale(
                        scale: 0.86,
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.55),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white.withValues(alpha: 0.16), width: 0.8),
                          ),
                          child: const Center(child: KodaVectorIcon(KodaIcon.chevronLeft, size: 20, color: Colors.white)),
                        ),
                      ),
                    ),
                    flexibleSpace: FlexibleSpaceBar(
                      background: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: banner.colors),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (d != null && d.bannerUrl.isNotEmpty)
                              KodaSmartImage(source: d.bannerUrl, fit: BoxFit.cover, memCacheWidth: 720),
                            Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.black.withValues(alpha: 0.14), p.bg],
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
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 14),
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
                                  border: Border.all(color: isLive ? p.lime : p.borderHi, width: isLive ? 2.4 : 1.5),
                                  color: p.surface2,
                                ),
                                child: ClipOval(
                                  child: friend.avatarUrl.isNotEmpty
                                      ? KodaSmartImage(source: friend.avatarUrl, memCacheWidth: 200)
                                      : Center(child: KodaVectorIcon(KodaIcon.profile, size: 30, color: p.text2)),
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
                                            style: KodaType.section(p.text).copyWith(fontSize: 22),
                                          ),
                                        ),
                                        if (friend.isVerifiedArtist) ...[
                                          const SizedBox(width: 6),
                                          Container(
                                            width: 18,
                                            height: 18,
                                            decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle),
                                            child: const Center(child: KodaVectorIcon(KodaIcon.check, size: 11, color: Colors.black, strokeWidth: 2.5)),
                                          ),
                                        ],
                                      ],
                                    ),
                                    if (friend.username.isNotEmpty)
                                      Text(friend.username, style: KodaType.caption(p.text2, size: 13.5, weight: FontWeight.w600)),
                                    if (d?.tasteMatch != null) ...[
                                      const SizedBox(height: 6),
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                                        decoration: BoxDecoration(
                                          color: p.lime.withValues(alpha: 0.14),
                                          borderRadius: BorderRadius.circular(999),
                                          border: Border.all(color: p.lime.withValues(alpha: 0.38), width: 0.8),
                                        ),
                                        child: Text('Совпадение вкуса · ${d!.tasteMatch}%', style: KodaType.caption(p.lime, size: 11.5, weight: FontWeight.w700)),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                          if (friend.bio.isNotEmpty) ...[
                            const SizedBox(height: 10),
                            Text(friend.bio, style: KodaType.body(p.text2, size: 13.5)),
                          ],
                          if (d != null && d.pinnedQuote != null && !d.pinnedQuote!.isEmpty) ...[
                            const SizedBox(height: 12),
                            _buildFriendPinnedQuote(p, d.pinnedQuote!),
                          ],
                          const SizedBox(height: 16),

                          if (isReqReceived)
                            Row(
                              children: [
                                Expanded(
                                  child: KodaTapScale(
                                    scale: 0.97,
                                    onTap: () async {
                                      await widget.store.respondFriendRequest(friend.tgId, accept: true);
                                      unawaited(_load());
                                    },
                                    child: Container(
                                      height: 44,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(999)),
                                      child: Text('Принять заявку', style: KodaType.title(p.onAccent, size: 14, weight: FontWeight.w700)),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: KodaTapScale(
                                    scale: 0.97,
                                    onTap: () async {
                                      await widget.store.respondFriendRequest(friend.tgId, accept: false);
                                      unawaited(_load());
                                    },
                                    child: Container(
                                      height: 44,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(999), border: Border.all(color: p.borderHi, width: 0.8)),
                                      child: Text('Отклонить', style: KodaType.title(p.text2, size: 14, weight: FontWeight.w600)),
                                    ),
                                  ),
                                ),
                              ],
                            )
                          else
                            KodaTapScale(
                              scale: 0.97,
                              onTap: () async {
                                await widget.store.toggleFriend(friend.tgId, add: !(isFr || isReqSent));
                                unawaited(_load());
                              },
                              child: Container(
                                width: double.infinity,
                                height: 44,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: (isFr || isReqSent) ? p.surface : p.accent,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: (isFr || isReqSent) ? p.borderHi : p.accent, width: 0.8),
                                ),
                                child: Text(
                                  isFr ? 'В друзьях' : (isReqSent ? 'Заявка отправлена' : 'Добавить в друзья'),
                                  style: KodaType.title((isFr || isReqSent) ? p.text : p.onAccent, size: 14, weight: FontWeight.w700),
                                ),
                              ),
                            ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              Expanded(
                                child: KodaTapScale(
                                  scale: 0.96,
                                  onTap: () => Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => KodaDmChatScreen(
                                        store: widget.store,
                                        friendTgId: friend.tgId,
                                        friendName: friend.displayName,
                                        friendAvatar: friend.avatarUrl,
                                      ),
                                    ),
                                  ),
                                  child: Container(
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: p.surface2,
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: p.borderHi, width: 0.8),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        KodaVectorIcon(KodaIcon.chat, size: 15, color: p.text),
                                        const SizedBox(width: 6),
                                        Text('Написать', style: KodaType.caption(p.text, size: 13, weight: FontWeight.w700)),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: KodaTapScale(
                                  scale: 0.96,
                                  onTap: () {
                                    showModalBottomSheet<void>(
                                      context: context,
                                      isScrollControlled: true,
                                      backgroundColor: Colors.transparent,
                                      builder: (_) => KodaJamSheet(
                                        store: widget.store,
                                        initialFriendName: friend.displayName,
                                        initialFriendTgId: friend.tgId,
                                      ),
                                    );
                                  },
                                  child: Container(
                                    height: 42,
                                    decoration: BoxDecoration(
                                      color: p.lime.withValues(alpha: 0.14),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: p.lime.withValues(alpha: 0.42), width: 0.8),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        KodaVectorIcon(KodaIcon.rooms, size: 15, color: p.lime),
                                        const SizedBox(width: 6),
                                        Text('Эфир Jam', style: KodaType.caption(p.lime, size: 13, weight: FontWeight.w700)),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          if (isFr && d != null) ...[
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: KodaTapScale(
                                    scale: 0.96,
                                    onTap: _creatingBlend
                                        ? null
                                        : () async {
                                            setState(() => _creatingBlend = true);
                                            final pl = await widget.store.createBlendWithFriend(d, saveImmediately: false);
                                            if (!context.mounted) return;
                                            setState(() => _creatingBlend = false);
                                            Navigator.of(context).push(
                                              MaterialPageRoute<void>(
                                                builder: (_) => KodaPlaylistScreen(
                                                  title: pl.title,
                                                  subtitle: 'Общий микс на двоих · нажмите «В плейлисты», чтобы сохранить',
                                                  cover: pl.cover,
                                                  initialTracks: pl.tracks,
                                                  store: widget.store,
                                                  saveablePlaylist: pl,
                                                  onOpenArtist: widget.onOpenArtist,
                                                ),
                                              ),
                                            );
                                          },
                                    child: Container(
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: p.surface2,
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(color: p.border, width: 0.8),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          if (_creatingBlend)
                                            SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 1.8, color: p.lime))
                                          else
                                            KodaVectorIcon(KodaIcon.sparkles, size: 14, color: p.lime),
                                          const SizedBox(width: 6),
                                          Text('Blend на двоих', style: KodaType.caption(p.text, size: 12.5, weight: FontWeight.w700)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: KodaTapScale(
                                    scale: 0.96,
                                    onTap: () => Navigator.of(context).push(
                                      MaterialPageRoute<void>(
                                        builder: (_) => KodaBlindQuizScreen(
                                          store: widget.store,
                                          pool: [...d.recentLikes, ...widget.store.likes],
                                          title: 'Тест вкуса · ${friend.displayName}',
                                        ),
                                      ),
                                    ),
                                    child: Container(
                                      height: 40,
                                      decoration: BoxDecoration(
                                        color: p.surface2,
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(color: p.border, width: 0.8),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          KodaVectorIcon(KodaIcon.trophy, size: 14, color: p.lime),
                                          const SizedBox(width: 6),
                                          Text('Слепой тест', style: KodaType.caption(p.text, size: 12.5, weight: FontWeight.w700)),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Builder(
                              builder: (_) {
                                final myArts = widget.store.favoriteArtists.map((a) => a.name).toSet();
                                final myArtsLow = myArts.map((a) => a.toLowerCase()).toSet();
                                final frArts = d.favoriteArtists.map((a) => a.name).toList();
                                final frArtsLow = frArts.map((a) => a.toLowerCase()).toSet();
                                final uniqueForFriend = frArts.where((a) => !myArtsLow.contains(a.toLowerCase())).take(2).toList();
                                final uniqueForMe = myArts.where((a) => !frArtsLow.contains(a.toLowerCase())).take(2).toList();
                                KodaTrack? bridgeTrack;
                                for (final ft in d.recentLikes) {
                                  if (myArtsLow.contains(ft.primaryArtist.toLowerCase())) {
                                    bridgeTrack = ft;
                                    break;
                                  }
                                }
                                bridgeTrack ??= d.recentLikes.isNotEmpty ? d.recentLikes.first : null;
                                final bt = bridgeTrack;
                                if (bt == null && uniqueForFriend.isEmpty) return const SizedBox.shrink();
                                return Padding(
                                  padding: const EdgeInsets.only(top: 12),
                                  child: KodaCard(
                                    radius: 18,
                                    padding: const EdgeInsets.all(13),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text('РАДАР ВКУСА', style: KodaType.monoStyle(p.lime, size: 10, weight: FontWeight.w800, spacing: 1.4)),
                                        if (bt != null) ...[
                                          const SizedBox(height: 8),
                                          KodaTapScale(
                                            scale: 0.98,
                                            onTap: () => widget.store.playTracks([bt], 0, contextLabel: 'Трек-мост'),
                                            child: Row(
                                              children: [
                                                KodaCoverArt(url: bt.cover, size: 40, radius: 9),
                                                const SizedBox(width: 10),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment: CrossAxisAlignment.start,
                                                    children: [
                                                      Text('Трек-мост для вас двоих', style: KodaType.caption(p.text3, size: 11)),
                                                      Text('${bt.primaryArtist} — ${bt.title}', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5)),
                                                    ],
                                                  ),
                                                ),
                                                KodaVectorIcon(KodaIcon.play, size: 16, color: p.lime),
                                              ],
                                            ),
                                          ),
                                        ],
                                        if (uniqueForFriend.isNotEmpty || uniqueForMe.isNotEmpty) ...[
                                          const SizedBox(height: 10),
                                          Text(
                                            'Открытия друг для друга: ${[...uniqueForFriend, ...uniqueForMe].join(' · ')}',
                                            style: KodaType.caption(p.text2, size: 12),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ],

                          if (np != null && np.isFresh) ...[
                            const SizedBox(height: 14),
                            KodaCard(
                              padding: const EdgeInsets.all(12),
                              onTap: () => widget.store.playTracks([np.toTrack()], 0, contextLabel: 'Слушает ${friend.displayName}'),
                              child: Row(
                                children: [
                                  KodaCoverArt(url: np.cover, size: 48, radius: 10, fallbackArtist: np.artist, fallbackTitle: np.title),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            if (isLive) ...[
                                              KodaMiniWaveBars(playing: true, color: p.lime, height: 10),
                                              const SizedBox(width: 6),
                                            ],
                                            Text(
                                              isLive ? 'СЕЙЧАС СЛУШАЕТ' : 'НЕДАВНО СЛУШАЛ',
                                              style: KodaType.monoStyle(isLive ? p.lime : p.text3, size: 10, weight: FontWeight.w700, spacing: 0.9),
                                            ),
                                          ],
                                        ),
                                        const SizedBox(height: 2),
                                        Text(np.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
                                        Text(np.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
                                      ],
                                    ),
                                  ),
                                  Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle),
                                    child: Center(child: KodaVectorIcon(KodaIcon.play, size: 15, color: p.lime)),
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
                    SliverFillRemaining(child: Center(child: CircularProgressIndicator(color: p.lime)))
                  else if (d != null) ...[
                    if (!d.hideFavArtists && d.favoriteArtists.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 20, 10),
                          child: const KodaSectionHeader(title: 'Любимые исполнители'),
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
                            separatorBuilder: (_, __) => const SizedBox(width: 14),
                            itemBuilder: (_, idx) {
                              final a = d.favoriteArtists[idx];
                              return KodaTapScale(
                                onTap: () => widget.onOpenArtist?.call(a.name, a.picture),
                                child: SizedBox(
                                  width: 74,
                                  child: Column(
                                    children: [
                                      ClipOval(
                                        child: Container(
                                          width: 66,
                                          height: 66,
                                          color: p.surface2,
                                          child: a.picture.startsWith('http')
                                              ? CachedNetworkImage(imageUrl: kodaResolveImageUrl(a.picture), httpHeaders: kKodaImageHeaders, fit: BoxFit.cover, memCacheWidth: 160)
                                              : Center(child: Text(a.name.substring(0, 1).toUpperCase(), style: KodaType.title(p.text2))),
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
                    ],
                    if (!d.hidePlaylists && d.playlists.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
                          child: const KodaSectionHeader(title: 'Плейлисты'),
                        ),
                      ),
                      SliverToBoxAdapter(
                        child: SizedBox(
                          height: 178,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            itemCount: d.playlists.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 12),
                            itemBuilder: (_, idx) {
                              final pl = d.playlists[idx];
                              return KodaTapScale(
                                onTap: () => Navigator.of(context).push(
                                  MaterialPageRoute<void>(
                                    builder: (_) => KodaPlaylistScreen(
                                      title: pl.title,
                                      subtitle: friend.displayName,
                                      cover: pl.cover,
                                      initialTracks: pl.tracks,
                                      store: widget.store,
                                      onOpenArtist: widget.onOpenArtist,
                                    ),
                                  ),
                                ),
                                child: SizedBox(
                                  width: 130,
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      KodaCoverArt(url: pl.cover, size: 130, radius: 14),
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
                    if (!d.hideLikes && d.recentLikes.isNotEmpty) ...[
                      SliverToBoxAdapter(
                        child: Padding(
                          padding: const EdgeInsets.fromLTRB(20, 18, 20, 8),
                          child: KodaSectionHeader(title: 'Любимые треки · ${d.likesCount}'),
                        ),
                      ),
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(10, 0, 10, hasCur ? 116 : 42),
                        sliver: SliverList(
                          delegate: SliverChildBuilderDelegate(
                            (context, idx) {
                              final t = d.recentLikes[idx];
                              return KodaTrackRow(
                                track: t,
                                store: widget.store,
                                onTap: () => widget.store.playTracks(d.recentLikes, idx, contextLabel: 'Любимые · ${friend.displayName}'),
                                onMore: () => showKodaTrackActionsSheet(context, widget.store, t, onOpenArtist: widget.onOpenArtist),
                              );
                            },
                            childCount: d.recentLikes.length,
                          ),
                        ),
                      ),
                    ] else
                      SliverToBoxAdapter(child: SizedBox(height: hasCur ? 116 : 42)),
                  ],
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
