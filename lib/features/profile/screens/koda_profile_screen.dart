import 'dart:ui';
import 'dart:async';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_provider_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/services/koda_gateway.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../../library/screens/koda_playlist_screen.dart';
import '../../social/screens/koda_community_screen.dart';
import '../../social/screens/koda_dm_chat_screen.dart';
import '../../social/screens/koda_notifications_screen.dart';
import '../../social/screens/koda_blind_quiz_screen.dart';
import '../../social/widgets/koda_jam_sheet.dart';
import '../../stats/screens/koda_stats_screen.dart';
import '../../studio/screens/koda_artist_studio_screen.dart';
import '../../taste/screens/koda_taste_screen.dart';
import 'koda_friend_profile_screen.dart';
import '../widgets/koda_profile_card_sheet.dart';
import '../widgets/koda_profile_style.dart';
import 'koda_profile_edit_screen.dart';

class KodaProfileScreen extends StatefulWidget {
  final KodaStore store;
  final VoidCallback onOpenSettings;
  final ValueChanged<int> onJumpToTab;
  final void Function(String artistName, String picture)? onOpenArtist;

  const KodaProfileScreen({
    super.key,
    required this.store,
    required this.onOpenSettings,
    required this.onJumpToTab,
    this.onOpenArtist,
  });

  @override
  State<KodaProfileScreen> createState() => _KodaProfileScreenState();
}

class _KodaProfileScreenState extends State<KodaProfileScreen> {
  final _codeCtrl = TextEditingController();
  bool _submitting = false;
  String? _error;

  static const List<List<Color>> _monograms = [
    [Color(0xFFFFB74D), Color(0xFFF57C00)],
    [Color(0xFF9575CD), Color(0xFF5E35B1)],
    [Color(0xFF4DD0E1), Color(0xFF0097A7)],
    [Color(0xFFF06292), Color(0xFFC2185B)],
    [Color(0xFF81C784), Color(0xFF388E3C)],
  ];

  @override
  void dispose() {
    _codeCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitCode() async {
    setState(() {
      _submitting = true;
      _error = null;
    });
    final err = await widget.store.loginWithCode(_codeCtrl.text);
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _error = err;
    });
    if (err == null) _codeCtrl.clear();
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    if (parts.isNotEmpty) return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    return 'K';
  }

  Widget _friendAvatar(KodaFriend fr, double size) {
    if (fr.avatarUrl.isNotEmpty) {
      return ClipOval(
        child: SizedBox(
          width: size,
          height: size,
          child: KodaSmartImage(source: fr.avatarUrl, fit: BoxFit.cover, memCacheWidth: 140),
        ),
      );
    }
    final grad = _monograms[fr.tgId.abs() % _monograms.length];
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: grad),
      ),
      child: Center(
        child: Text(_initials(fr.displayName), style: TextStyle(fontSize: size * 0.34, fontWeight: FontWeight.w800, color: Colors.white)),
      ),
    );
  }

  Widget _styledName(
    KodaPalette p,
    KodaUserProfile prof, {
    double fontSize = 25,
    TextAlign textAlign = TextAlign.left,
    Color? baseColorOverride,
  }) {
    return KodaProfileStyle.buildStyledNick(
      p,
      displayName: prof.displayName,
      nickFont: prof.nickFont,
      nickEffect: prof.nickEffect,
      profileAccentHex: prof.profileAccentHex,
      fontSize: fontSize,
      textAlign: textAlign,
      baseColorOverride: baseColorOverride,
    );
  }

  void _openShowcaseItem(KodaShowcaseItem item) {
    final store = widget.store;
    store.hapticLight();
    if (item.type == 'artist') {
      widget.onOpenArtist?.call(item.title, item.cover);
      return;
    }
    if (item.type == 'playlist') {
      final matches = store.playlists.where((pl) => pl.id == item.id).toList();
      if (matches.isNotEmpty) {
        final pl = matches.first;
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => KodaPlaylistScreen(
              title: pl.title,
              subtitle: pl.source.isNotEmpty ? pl.source : 'Плейлист',
              cover: pl.cover,
              initialTracks: pl.tracks,
              store: store,
              ownPlaylistId: pl.id,
              onOpenArtist: widget.onOpenArtist,
            ),
          ),
        );
        return;
      }
    }
    // Album or fallback playlist -> open via album loader
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KodaPlaylistScreen(
          title: item.title,
          subtitle: item.subtitle,
          cover: item.cover,
          store: store,
          onOpenArtist: widget.onOpenArtist,
          loader: () => store.api.fetchAlbumTracks(
            KodaAlbum(dzId: item.id, title: item.title, artist: item.subtitle, cover: item.cover),
          ),
        ),
      ),
    );
  }

  void _openLikesCollection() {
    final store = widget.store;
    store.hapticLight();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KodaPlaylistScreen(
          title: 'Мне нравится',
          subtitle: pluralTracksRu(store.likes.length),
          cover: store.likes.isNotEmpty ? store.likes.first.cover : '',
          initialTracks: store.likes,
          store: store,
          isLikesCollection: true,
          onOpenArtist: widget.onOpenArtist,
        ),
      ),
    );
  }

  void _openMyPlaylistsSheet() {
    final p = KodaPalette.of(context);
    final store = widget.store;
    store.hapticLight();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.72),
        padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).padding.bottom + 20),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: p.borderHi, width: 0.85)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 38, height: 4, margin: const EdgeInsets.only(bottom: 14), decoration: BoxDecoration(color: p.borderHi, borderRadius: BorderRadius.circular(999)))),
            Text('Ваши плейлисты (${store.playlists.length})', style: KodaType.section(p.text)),
            const SizedBox(height: 12),
            if (store.playlists.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Center(child: Text('У вас пока нет созданных плейлистов', style: KodaType.caption(p.text3, size: 13.5))),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  itemCount: store.playlists.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, idx) {
                    final pl = store.playlists[idx];
                    final cov = pl.cover.isNotEmpty ? pl.cover : (pl.tracks.isNotEmpty ? pl.tracks.first.cover : '');
                    return KodaCard(
                      padding: const EdgeInsets.all(10),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => KodaPlaylistScreen(
                              title: pl.title,
                              subtitle: pluralTracksRu(pl.tracks.length),
                              cover: cov,
                              initialTracks: pl.tracks,
                              store: store,
                              ownPlaylistId: pl.id,
                              onOpenArtist: widget.onOpenArtist,
                            ),
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          KodaCoverArt(url: cov, size: 48, radius: 11, fallbackArtist: 'KODA', fallbackTitle: pl.title),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(pl.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15, weight: FontWeight.w700)),
                                Text(pluralTracksRu(pl.tracks.length), style: KodaType.caption(p.text2, size: 12)),
                              ],
                            ),
                          ),
                          KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openMyArtistsSheet() {
    final p = KodaPalette.of(context);
    final store = widget.store;
    store.hapticLight();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.72),
        padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).padding.bottom + 20),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: p.borderHi, width: 0.85)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 38, height: 4, margin: const EdgeInsets.only(bottom: 14), decoration: BoxDecoration(color: p.borderHi, borderRadius: BorderRadius.circular(999)))),
            Text('Любимые артисты (${store.favoriteArtists.length})', style: KodaType.section(p.text)),
            const SizedBox(height: 12),
            if (store.favoriteArtists.isEmpty)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 28),
                child: Center(child: Text('Добавляйте любимых артистов — они появятся здесь', style: KodaType.caption(p.text3, size: 13.5))),
              )
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  physics: const BouncingScrollPhysics(),
                  itemCount: store.favoriteArtists.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (_, idx) {
                    final art = store.favoriteArtists[idx];
                    final pic = art.picture.isNotEmpty ? art.picture : (store.cachedArtistPic(art.name) ?? '');
                    return KodaCard(
                      padding: const EdgeInsets.all(10),
                      onTap: () {
                        Navigator.of(ctx).pop();
                        widget.onOpenArtist?.call(art.name, pic);
                      },
                      child: Row(
                        children: [
                          ClipOval(
                            child: SizedBox(
                              width: 46,
                              height: 46,
                              child: pic.isNotEmpty
                                  ? KodaSmartImage(source: pic, fit: BoxFit.cover, memCacheWidth: 110)
                                  : Container(color: p.surface2, child: Center(child: KodaVectorIcon(KodaIcon.musicNote, size: 18, color: p.text2))),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(child: Text(art.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15, weight: FontWeight.w700))),
                          KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
                        ],
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _openMyFriendsSheet() {
    final p = KodaPalette.of(context);
    final store = widget.store;
    store.hapticLight();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => AnimatedBuilder(
        animation: store,
        builder: (ctx, _) {
          final friends = store.friends;
          final incoming = store.incomingFriendRequests;
          return Container(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.78),
            padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).padding.bottom + 20),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(top: BorderSide(color: p.borderHi, width: 0.85)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 38, height: 4, margin: const EdgeInsets.only(bottom: 14), decoration: BoxDecoration(color: p.borderHi, borderRadius: BorderRadius.circular(999)))),
                Row(
                  children: [
                    Expanded(child: Text('Друзья (${friends.length})', style: KodaType.section(p.text))),
                    KodaPill(
                      label: '+ Найти',
                      height: 32,
                      active: true,
                      limeActive: true,
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _openFindFriendsSheet();
                      },
                    ),
                  ],
                ),
                if (incoming.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  KodaCard(
                    padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 10),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => KodaNotificationsScreen(store: store, onOpenArtist: widget.onOpenArtist),
                        ),
                      );
                    },
                    child: Row(
                      children: [
                        KodaVectorIcon(KodaIcon.bell, size: 17, color: p.lime),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Входящие заявки в друзья: ${incoming.length}',
                            style: KodaType.title(p.text, size: 13.5, weight: FontWeight.w700),
                          ),
                        ),
                        KodaVectorIcon(KodaIcon.chevronRight, size: 15, color: p.lime),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                if (friends.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 28),
                    child: Center(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text('Список друзей пока пуст', style: KodaType.title(p.text, size: 15, weight: FontWeight.w600)),
                          const SizedBox(height: 6),
                          Text('Нажмите «+ Найти», чтобы отправить заявку другу по нику или ID', textAlign: TextAlign.center, style: KodaType.caption(p.text3, size: 12.5)),
                        ],
                      ),
                    ),
                  )
                else
                  Flexible(
                    child: ListView.separated(
                      shrinkWrap: true,
                      physics: const BouncingScrollPhysics(),
                      itemCount: friends.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, idx) {
                        final fr = friends[idx];
                        final np = fr.nowPlaying;
                        final isLive = np != null && np.isPlaying && np.isFresh;
                        return KodaCard(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          onTap: () {
                            Navigator.of(ctx).pop();
                            Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => KodaFriendProfileScreen(
                                  initialFriend: fr,
                                  store: store,
                                  onOpenArtist: widget.onOpenArtist,
                                ),
                              ),
                            );
                          },
                          child: Row(
                            children: [
                              _friendAvatar(fr, 44),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(fr.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15, weight: FontWeight.w700)),
                                    Text(
                                      isLive ? 'Слушает: ${np.artist} — ${np.title}' : (fr.username.isNotEmpty ? fr.username : 'Друг KODA'),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: KodaType.caption(isLive ? p.lime : p.text2, size: 12),
                                    ),
                                  ],
                                ),
                              ),
                              KodaTapScale(
                                scale: 0.88,
                                onTap: () {
                                  Navigator.of(ctx).pop();
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(
                                      builder: (_) => KodaDmChatScreen(
                                        store: store,
                                        friendTgId: fr.tgId,
                                        friendName: fr.displayName,
                                        friendAvatar: fr.avatarUrl,
                                      ),
                                    ),
                                  );
                                },
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle),
                                  child: Center(child: KodaVectorIcon(KodaIcon.chat, size: 16, color: p.lime)),
                                ),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _openFindFriendsSheet() {
    final p = KodaPalette.of(context);
    widget.store.hapticLight();
    final searchCtrl = TextEditingController();
    Timer? deb;
    bool loading = false;
    bool searched = false;
    List<KodaFriend> results = [];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            Future<void> runLookup(String q) async {
              final clean = q.trim();
              if (clean.length < 2) {
                if (ctx.mounted) {
                  setSheet(() {
                    loading = false;
                    searched = false;
                    results = [];
                  });
                }
                return;
              }
              if (ctx.mounted) {
                setSheet(() {
                  loading = true;
                  searched = true;
                });
              }
              final res = await widget.store.searchUsers(clean);
              if (ctx.mounted) {
                setSheet(() {
                  loading = false;
                  results = res.users;
                });
              }
            }

            return DraggableScrollableSheet(
              initialChildSize: 0.78,
              maxChildSize: 0.92,
              minChildSize: 0.45,
              expand: false,
              builder: (_, sc) {
                return AnimatedBuilder(
                  animation: widget.store,
                  builder: (_, __) {
                    return Container(
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                        border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
                      ),
                      child: Column(
                        children: [
                          const SizedBox(height: 10),
                          Container(width: 38, height: 4, decoration: BoxDecoration(color: p.text3.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(4))),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Text('Найти друзей', style: KodaType.section(p.text)),
                                GestureDetector(
                                  onTap: () => Navigator.pop(ctx),
                                  child: Text('Готово', style: KodaType.caption(p.lime, size: 14, weight: FontWeight.w700)),
                                ),
                              ],
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 20),
                            child: Container(
                              height: 44,
                              padding: const EdgeInsets.symmetric(horizontal: 13),
                              decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.border, width: 0.8)),
                              child: Row(
                                children: [
                                  KodaVectorIcon(KodaIcon.search, size: 16, color: p.text2),
                                  const SizedBox(width: 9),
                                  Expanded(
                                    child: TextField(
                                      keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                                      controller: searchCtrl,
                                      style: KodaType.body(p.text),
                                      onChanged: (v) {
                                        deb?.cancel();
                                        deb = Timer(const Duration(milliseconds: 280), () => runLookup(v));
                                      },
                                      decoration: InputDecoration(
                                        hintText: '@username или имя...',
                                        hintStyle: KodaType.body(p.text3),
                                        border: InputBorder.none,
                                        isDense: true,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          Expanded(
                            child: loading
                                ? Center(child: CircularProgressIndicator(color: p.lime))
                                : results.isEmpty
                                    ? Center(
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 28),
                                          child: Text(
                                            searched
                                                ? 'Пользователь не найден — проверьте @username или ID'
                                                : 'Введите @username, имя или цифровой ID друга (от 2 символов)',
                                            textAlign: TextAlign.center,
                                            style: KodaType.body(p.text2, size: 13.5),
                                          ),
                                        ),
                                      )
                                    : ListView.separated(
                                        controller: sc,
                                        physics: const BouncingScrollPhysics(),
                                        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                                        itemCount: results.length,
                                        separatorBuilder: (_, __) => Divider(height: 1, color: p.border),
                                        itemBuilder: (_, idx) {
                                          final u = results[idx];
                                          final isFr = widget.store.isFriend(u.tgId);
                                          final isInc = !isFr && widget.store.hasIncomingRequestFrom(u.tgId);
                                          final isOut = !isFr && !isInc && widget.store.isOutgoingRequestSent(u.tgId);
                                          final np = u.nowPlaying;
                                          final isLive = np != null && np.isPlaying && np.isFresh;
                                          return ListTile(
                                            contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                                            leading: _friendAvatar(u, 46),
                                            title: Text(u.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15)),
                                            subtitle: Text(
                                              isLive
                                                  ? 'Слушает: ${np.artist} — ${np.title}'
                                                  : (u.username.isNotEmpty ? u.username : 'Слушатель KODA'),
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: KodaType.caption(isLive ? p.lime : p.text2, size: 12),
                                            ),
                                            trailing: KodaPill(
                                              label: isFr ? 'В друзьях' : (isInc ? 'Принять' : (isOut ? 'Заявка' : 'Добавить')),
                                              height: 32,
                                              active: !isFr && !isOut,
                                              limeActive: isInc,
                                              onTap: () {
                                                if (isInc) {
                                                  widget.store.respondFriendRequest(u.tgId, accept: true);
                                                } else {
                                                  widget.store.toggleFriend(u.tgId, add: !(isFr || isOut));
                                                }
                                              },
                                            ),
                                            onTap: () {
                                              Navigator.pop(ctx);
                                              Navigator.of(context).push(
                                                MaterialPageRoute<void>(
                                                  builder: (_) => KodaFriendProfileScreen(
                                                    initialFriend: u,
                                                    store: widget.store,
                                                    onOpenArtist: widget.onOpenArtist,
                                                  ),
                                                ),
                                              );
                                            },
                                          );
                                        },
                                      ),
                          ),
                        ],
                      ),
                    );
                  },
                );
              },
            );
          },
        );
      },
    ).whenComplete(() {
      deb?.cancel();
      searchCtrl.dispose();
    });
  }

  Widget _buildPinnedQuoteCard(
    KodaPalette p,
    KodaPinnedQuote q, {
    required Color accentColor,
    bool removable = false,
  }) {
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 13, 12, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(p.surface, accentColor, p.isLight ? 0.08 : 0.10)!,
            p.surface.withValues(alpha: 0.92),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: accentColor.withValues(alpha: 0.30), width: 0.85),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 3,
                height: (q.lines.length * 20.0).clamp(24.0, 76.0).toDouble(),
                margin: const EdgeInsets.only(right: 11, top: 2),
                decoration: BoxDecoration(color: accentColor, borderRadius: BorderRadius.circular(999)),
              ),
              Expanded(
                child: Text(
                  '«${q.lines.join('\n')}»',
                  style: KodaType.body(p.text, size: 14, weight: FontWeight.w600).copyWith(fontStyle: FontStyle.italic, height: 1.38),
                ),
              ),
              if (removable)
                GestureDetector(
                  onTap: () => widget.store.clearPinnedQuote(),
                  child: Padding(
                    padding: const EdgeInsets.only(left: 6, top: 2),
                    child: KodaVectorIcon(KodaIcon.close, size: 14, color: p.text3),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 11),
          KodaTapScale(
            scale: 0.98,
            onTap: () async {
              final sr = await widget.store.api.search('${q.trackArtist} ${q.trackTitle}'.trim());
              if (sr.tracks.isNotEmpty) {
                unawaited(widget.store.playTracks([sr.tracks.first], 0, contextLabel: 'Цитата профиля'));
              }
            },
            child: Row(
              children: [
                KodaCoverArt(url: q.trackCover, size: 30, radius: 7, fallbackArtist: q.trackArtist, fallbackTitle: q.trackTitle),
                const SizedBox(width: 9),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(q.trackTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 12.5, weight: FontWeight.w700)),
                      Text(q.trackArtist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text3, size: 11)),
                    ],
                  ),
                ),
                Container(
                  width: 26,
                  height: 26,
                  decoration: BoxDecoration(color: accentColor.withValues(alpha: 0.16), shape: BoxShape.circle),
                  child: Center(child: KodaVectorIcon(KodaIcon.play, size: 11, color: accentColor)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _hubShortcutRow(KodaPalette p) {
    final store = widget.store;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Row(
        children: [
          Expanded(
            child: _HubTile(
              icon: KodaIcon.chartBar,
              iconColor: p.lime,
              title: 'Статистика',
              subtitle: '${store.genuineHistoryEntries.length} просл.',
              onTap: () {
                store.hapticLight();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => KodaStatsScreen(store: store, onOpenArtist: widget.onOpenArtist),
                  ),
                );
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _HubTile(
              icon: KodaIcon.sparkles,
              iconColor: const Color(0xFF7B9BFF),
              title: 'Вкус',
              subtitle: '${store.tasteShades.length} оттенков',
              onTap: () {
                store.hapticLight();
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KodaTasteScreen(store: store)));
              },
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: _HubTile(
              icon: KodaIcon.rooms,
              iconColor: const Color(0xFFFF6B9D),
              title: 'Чаты',
              subtitle: 'Личные и эфир',
              onTap: () {
                store.hapticLight();
                Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KodaCommunityScreen(store: store, onOpenArtist: widget.onOpenArtist, initialTab: 0)));
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final store = widget.store;
    final prof = store.profile;
    final banner = bannerThemeById(prof?.bannerTheme ?? 'obsidian');
    final av = store.artistVerification;

    if (!store.isLoggedIn || prof == null) {
      return ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 170),
        children: [
          SafeArea(
            bottom: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 18, 14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Профиль', style: KodaType.screenTitle(p.text)),
                  KodaTapScale(
                    scale: 0.88,
                    onTap: widget.onOpenSettings,
                    child: Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(color: p.surface, shape: BoxShape.circle, border: Border.all(color: p.border, width: 0.8)),
                      child: Center(child: KodaVectorIcon(KodaIcon.settings, size: 18, color: p.text)),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Even in Guest mode, give immediate access to Stats, Taste Shades & Community!
          _hubShortcutRow(p),
          const SizedBox(height: 16),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: KodaCard(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Вход в KODA ID', style: KodaType.section(p.text).copyWith(fontSize: 19)),
                  const SizedBox(height: 8),
                  Text(
                    'Войдите через Google или Telegram — лайки, импорт с Яндекс Музыки, статистика прослушиваний, плейлисты и друзья сохраняются в облаке и не пропадут после переустановки.',
                    style: KodaType.body(p.text2, size: 13.5),
                  ),
                  const SizedBox(height: 14),
                  KodaTapScale(
                    scale: 0.97,
                    onTap: () => widget.store.startGoogleLogin(),
                    child: Container(
                      width: double.infinity,
                      height: 48,
                      decoration: BoxDecoration(
                        color: p.accent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            width: 24,
                            height: 24,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              color: Colors.white,
                              shape: BoxShape.circle,
                            ),
                            child: const KodaProviderIcon('google', size: 16),
                          ),
                          const SizedBox(width: 9),
                          Text('Войти через Google', style: KodaType.title(p.onAccent, size: 14.5, weight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(child: Divider(color: p.border, height: 1)),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Text('или через Telegram', style: KodaType.caption(p.text3, size: 11.5)),
                      ),
                      Expanded(child: Divider(color: p.border, height: 1)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  KodaTapScale(
                    scale: 0.97,
                    onTap: () => launchUrl(Uri.parse('https://t.me/koda_music_app_bot'), mode: LaunchMode.externalApplication),
                    child: Container(
                      width: double.infinity,
                      height: 46,
                      decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.border, width: 0.8)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const KodaProviderIcon('telegram', size: 18),
                          const SizedBox(width: 8),
                          Text('Открыть @koda_music_app_bot', style: KodaType.title(p.text, size: 14)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  TextField(
                    keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                    controller: _codeCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: KodaType.monoStyle(p.text, size: 22, weight: FontWeight.w700, spacing: 6),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: '000000',
                      hintStyle: KodaType.monoStyle(p.text3, size: 22, spacing: 6),
                      filled: true,
                      fillColor: p.surface2,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, style: KodaType.caption(p.danger, size: 12.5)),
                  ],
                  const SizedBox(height: 14),
                  KodaTapScale(
                    scale: 0.97,
                    onTap: _submitting ? null : _submitCode,
                    child: Container(
                      width: double.infinity,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(14)),
                      child: _submitting
                          ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent))
                          : Text('Войти и синхронизировать', style: KodaType.title(p.onAccent, size: 14.5, weight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      );
    }

    final profAccent = KodaProfileStyle.resolveAccent(p, prof.profileAccentHex);
    final hasBg = prof.profileBgUrl.isNotEmpty;
    final headerStyle = prof.headerStyle;
    final centered = headerStyle == 'centered';
    final isOnBanner = headerStyle == 'banner';
    final isLarge = headerStyle == 'large';

    Widget buildAvatarBox(double sz, {Color? ringColor, double ringW = 4}) {
      return Container(
        width: sz,
        height: sz,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: ringColor ?? p.bg, width: ringW),
          color: p.surface2,
          boxShadow: isLarge
              ? [BoxShadow(color: profAccent.withValues(alpha: 0.28), blurRadius: 20, offset: const Offset(0, 6))]
              : null,
        ),
        child: ClipOval(
          child: prof.avatarUrl.isNotEmpty
              ? KodaSmartImage(
                  source: prof.avatarUrl,
                  fit: BoxFit.cover,
                  memCacheWidth: 260,
                  placeholder: Center(child: KodaVectorIcon(KodaIcon.profile, size: sz * 0.42, color: p.text2)),
                )
              : Center(child: KodaVectorIcon(KodaIcon.profile, size: sz * 0.42, color: p.text2)),
        ),
      );
    }

    return Stack(
      fit: StackFit.expand,
      children: [
        if (hasBg)
          IgnorePointer(
            child: Stack(
              fit: StackFit.expand,
              children: [
                ImageFiltered(
                  imageFilter: ImageFilter.blur(sigmaX: 6, sigmaY: 6),
                  child: KodaSmartImage(source: prof.profileBgUrl, fit: BoxFit.cover, memCacheWidth: 900),
                ),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        p.bg.withValues(alpha: p.isLight ? 0.60 : 0.48),
                        p.bg.withValues(alpha: p.isLight ? 0.88 : 0.84),
                        p.bg,
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),

        ListView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.only(bottom: 170),
          children: [
            // ==================== ADAPTIVE 4-STYLE PROFILE HEADER ====================
            Stack(
              clipBehavior: Clip.none,
              children: [
                Container(
                  height: isOnBanner ? 248 : 176,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: banner.colors),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (prof.bannerUrl.isNotEmpty) KodaSmartImage(source: prof.bannerUrl, fit: BoxFit.cover, memCacheWidth: 720),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: isOnBanner
                                ? [Colors.black.withValues(alpha: 0.16), Colors.black.withValues(alpha: 0.78), p.bg]
                                : [Colors.black.withValues(alpha: 0.16), hasBg ? p.bg.withValues(alpha: 0.65) : p.bg],
                            stops: isOnBanner ? const [0.0, 0.74, 1.0] : const [0.35, 1.0],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Positioned(
                  top: MediaQuery.of(context).padding.top + 8,
                  right: 18,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      KodaTapScale(
                        scale: 0.88,
                        onTap: () {
                          store.hapticLight();
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => KodaNotificationsScreen(store: store, onOpenArtist: widget.onOpenArtist),
                            ),
                          );
                        },
                        child: Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.48), shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: 0.16), width: 0.8)),
                              child: const Center(child: KodaVectorIcon(KodaIcon.bell, size: 16.5, color: Colors.white)),
                            ),
                            if (store.unreadNotificationsCount > 0)
                              Positioned(
                                right: -2,
                                top: -2,
                                child: Container(
                                  constraints: const BoxConstraints(minWidth: 16, minHeight: 16),
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(color: p.lime, borderRadius: BorderRadius.circular(999), border: Border.all(color: Colors.black, width: 1.5)),
                                  child: Text(
                                    store.unreadNotificationsCount > 9 ? '9+' : '${store.unreadNotificationsCount}',
                                    style: TextStyle(fontSize: 9.5, fontWeight: FontWeight.w800, color: p.onLime),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      KodaTapScale(
                        scale: 0.88,
                        onTap: widget.onOpenSettings,
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.48), shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: 0.16), width: 0.8)),
                          child: const Center(child: KodaVectorIcon(KodaIcon.settings, size: 17, color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                ),
                if (isOnBanner)
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 20,
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        buildAvatarBox(76, ringColor: profAccent, ringW: 2.6),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _styledName(p, prof, baseColorOverride: Colors.white),
                              if (prof.username.isNotEmpty)
                                Text(prof.username, style: KodaType.caption(Colors.white70, size: 13.5, weight: FontWeight.w600)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  )
                else if (centered)
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: -44,
                    child: Center(child: buildAvatarBox(92, ringColor: profAccent, ringW: 3.0)),
                  )
                else if (isLarge)
                  Positioned(
                    left: 20,
                    bottom: -48,
                    child: buildAvatarBox(102, ringColor: profAccent, ringW: 3.2),
                  )
                else
                  Positioned(
                    left: 20,
                    bottom: -38,
                    child: buildAvatarBox(82, ringColor: p.bg, ringW: 4.0),
                  ),
              ],
            ),

            SizedBox(height: isOnBanner ? 14 : (isLarge ? 58 : (centered ? 54 : 46))),

            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                crossAxisAlignment: centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                children: [
                  if (!isOnBanner) ...[
                    _styledName(p, prof, textAlign: centered ? TextAlign.center : TextAlign.left),
                    if (prof.username.isNotEmpty)
                      Text(prof.username, style: KodaType.caption(p.text2, size: 13.5, weight: FontWeight.w600)),
                  ],
                  if (prof.statusText.isNotEmpty) ...[
                    const SizedBox(height: 7),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4.5),
                      decoration: BoxDecoration(
                        color: p.surface.withValues(alpha: hasBg ? 0.82 : 1.0),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: profAccent.withValues(alpha: 0.35), width: 0.8),
                      ),
                      child: Text(prof.statusText, style: KodaType.caption(p.text2, size: 12)),
                    ),
                  ],
                  if (prof.bio.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Text(
                      prof.bio,
                      textAlign: centered ? TextAlign.center : TextAlign.left,
                      style: KodaType.body(p.text, size: 14),
                    ),
                  ],
                  if (prof.tgLink.isNotEmpty || prof.discordHandle.isNotEmpty || prof.customLink.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Wrap(
                      alignment: centered ? WrapAlignment.center : WrapAlignment.start,
                      spacing: 8,
                      runSpacing: 6,
                      children: [
                        if (prof.tgLink.isNotEmpty)
                          KodaPill(
                            label: 'Telegram',
                            icon: KodaIcon.externalLink,
                            height: 30,
                            onTap: () {
                              final raw = prof.tgLink.startsWith('http') ? prof.tgLink : 'https://t.me/${prof.tgLink.replaceFirst('@', '')}';
                              final uri = KodaGateway.safeExternalUri(raw);
                              if (uri != null) launchUrl(uri, mode: LaunchMode.externalApplication);
                            },
                          ),
                        if (prof.discordHandle.isNotEmpty)
                          KodaPill(
                            label: 'Discord · ${prof.discordHandle}',
                            height: 30,
                            onTap: () {
                              Clipboard.setData(ClipboardData(text: prof.discordHandle));
                              store.showToast('Discord скопирован');
                            },
                          ),
                        if (prof.customLink.isNotEmpty)
                          KodaPill(
                            label: prof.customLink.replaceFirst(RegExp(r'^https?://'), '').split('/').first,
                            icon: KodaIcon.globe,
                            height: 30,
                            onTap: () {
                              final uri = KodaGateway.safeExternalUri(prof.customLink);
                              if (uri != null) launchUrl(uri, mode: LaunchMode.externalApplication);
                            },
                          ),
                      ],
                    ),
                  ],
                ],
              ),
            ),

            // ==================== ВИТРИНА (PINNED PLAYLISTS / ALBUMS / ARTISTS) ====================
            if (prof.showcaseItems.isNotEmpty) ...[
              const SizedBox(height: 18),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: KodaSectionHeader(
                  title: 'Витрина',
                  actionLabel: 'Изменить',
                  onAction: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => KodaProfileEditScreen(store: store)),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 152,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: prof.showcaseItems.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, idx) {
                    final item = prof.showcaseItems[idx];
                    return KodaTapScale(
                      onTap: () => _openShowcaseItem(item),
                      child: Container(
                        width: 112,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: p.surface.withValues(alpha: hasBg ? 0.84 : 1.0),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: p.border, width: 0.8),
                        ),
                        child: Column(
                          crossAxisAlignment: item.type == 'artist' ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                          children: [
                            KodaCoverArt(
                              url: item.cover,
                              size: 94,
                              radius: item.type == 'artist' ? 47 : 11,
                              fallbackArtist: item.subtitle,
                              fallbackTitle: item.title,
                            ),
                            const SizedBox(height: 7),
                            Text(
                              item.title,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: item.type == 'artist' ? TextAlign.center : TextAlign.left,
                              style: KodaType.title(p.text, size: 12.5, weight: FontWeight.w700),
                            ),
                            Text(
                              KodaProfileStyle.showcaseTypeLabel(item.type),
                              maxLines: 1,
                              style: KodaType.caption(profAccent, size: 10.5, weight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],

        const SizedBox(height: 16),

        // Inline Compact Stats Bar
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              _inlineStat(p, '${store.likes.length}', 'Любимые', _openLikesCollection),
              _dotSep(p),
              _inlineStat(p, '${store.playlists.length}', 'Плейлисты', _openMyPlaylistsSheet),
              _dotSep(p),
              _inlineStat(p, '${store.favoriteArtists.length}', 'Артисты', _openMyArtistsSheet),
              _dotSep(p),
              _inlineStat(p, '${store.friends.length}', 'Друзья', _openMyFriendsSheet),
            ],
          ),
        ),

        const SizedBox(height: 18),

        // Edit Profile | Find Friends | Share
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              Expanded(
                child: KodaTapScale(
                  scale: 0.97,
                  onTap: () {
                    store.hapticLight();
                    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KodaProfileEditScreen(store: store)));
                  },
                  child: Container(
                    height: 44,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(999), border: Border.all(color: p.border, width: 0.8)),
                    child: Text('Изменить профиль', style: KodaType.title(p.text, size: 14, weight: FontWeight.w600)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              KodaTapScale(
                scale: 0.90,
                onTap: _openFindFriendsSheet,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: p.surface, shape: BoxShape.circle, border: Border.all(color: p.border, width: 0.8)),
                  child: Center(child: KodaVectorIcon(KodaIcon.userPlus, size: 18, color: p.text)),
                ),
              ),
              const SizedBox(width: 10),
              KodaTapScale(
                scale: 0.90,
                onTap: () {
                  store.hapticLight();
                  showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => KodaProfileCardSheet(store: store, profile: prof),
                  );
                },
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: p.lime.withValues(alpha: 0.14),
                    shape: BoxShape.circle,
                    border: Border.all(color: p.lime.withValues(alpha: 0.42), width: 0.8),
                  ),
                  child: Center(child: KodaVectorIcon(KodaIcon.qrCode, size: 19, color: p.lime)),
                ),
              ),
            ],
          ),
        ),

        if (prof.pinnedQuote != null && !prof.pinnedQuote!.isEmpty) ...[
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: _buildPinnedQuoteCard(p, prof.pinnedQuote!, accentColor: profAccent, removable: true),
          ),
        ],

        const SizedBox(height: 16),

        // 3 Hub Tiles: Статистика | Вкус | Чаты
        _hubShortcutRow(p),

        // Shared Listening (Jam) Quick Card
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: KodaCard(
            radius: 18,
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            onTap: () => showModalBottomSheet<void>(
              context: context,
              isScrollControlled: true,
              backgroundColor: Colors.transparent,
              builder: (_) => KodaJamSheet(store: store),
            ),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: store.inJam ? p.lime : p.surface2,
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: KodaVectorIcon(KodaIcon.rooms, size: 18, color: store.inJam ? p.onLime : p.lime),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        store.inJam ? 'Jam активен · ${store.activeJam!.code}' : 'Совместный эфир (Jam)',
                        style: KodaType.title(p.text, size: 14, weight: FontWeight.w700),
                      ),
                      Text(
                        store.inJam
                            ? '${store.activeJam!.members.length} в эфире · синхронное прослушивание'
                            : 'Создать комнату или подключиться по 6-значному коду',
                        style: KodaType.caption(p.text2, size: 12),
                      ),
                    ],
                  ),
                ),
                KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
              ],
            ),
          ),
        ),

        // Idea 5: Blind Taste Quiz
        if (store.likes.length >= 4)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
            child: KodaCard(
              radius: 18,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => KodaBlindQuizScreen(store: store, pool: store.likes, title: 'Слепой тест вкуса'),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle),
                    child: Center(child: KodaVectorIcon(KodaIcon.trophy, size: 18, color: p.lime)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Слепой тест вкуса', style: KodaType.title(p.text, size: 14, weight: FontWeight.w700)),
                        Text('Угадай 5 треков из своей библиотеки по отрывку', style: KodaType.caption(p.text2, size: 12)),
                      ],
                    ),
                  ),
                  KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
                ],
              ),
            ),
          ),

        // Idea 4: Daily Collectible Vinyl Discs Shelf
        if (store.dailyVinyls.isNotEmpty) ...[
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 20, 20, 10),
            child: KodaSectionHeader(title: 'Пластинки дня'),
          ),
          SizedBox(
            height: 126,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: store.dailyVinyls.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, idx) {
                final v = store.dailyVinyls[idx];
                final ringCol = Color(v.accentArgb);
                return KodaTapScale(
                  scale: 0.94,
                  onTap: () => store.playTracks([v.topTrack], 0, contextLabel: 'Пластинка · ${v.dayLabel}'),
                  child: SizedBox(
                    width: 82,
                    child: Column(
                      children: [
                        Container(
                          width: 74,
                          height: 74,
                          padding: const EdgeInsets.all(3),
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            gradient: SweepGradient(colors: [ringCol, const Color(0xFF14161D), ringCol.withValues(alpha: 0.55), ringCol]),
                          ),
                          child: Container(
                            decoration: const BoxDecoration(color: Color(0xFF0A0B0E), shape: BoxShape.circle),
                            padding: const EdgeInsets.all(9),
                            child: ClipOval(child: KodaCoverArt(url: v.topTrack.cover, size: 50, radius: 25)),
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(v.dayLabel, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 12, weight: FontWeight.w700)),
                        Text('${v.totalMinutes} мин', style: KodaType.monoStyle(ringCol, size: 10, weight: FontWeight.w700)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],

        // Friends & Live Activity
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
          child: KodaSectionHeader(title: 'Друзья', actionLabel: '+ Найти', onAction: _openFindFriendsSheet),
        ),
        if (store.friends.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: KodaCard(
              padding: const EdgeInsets.all(14),
              onTap: _openFindFriendsSheet,
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle),
                    child: Center(child: KodaVectorIcon(KodaIcon.users, size: 19, color: p.lime)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Добавьте друзей в KODA', style: KodaType.title(p.text, size: 14.5)),
                        Text('Смотрите, что они слушают прямо сейчас', style: KodaType.caption(p.text2, size: 12)),
                      ],
                    ),
                  ),
                  KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
                ],
              ),
            ),
          )
        else
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              children: store.friends.map((fr) {
                final np = fr.nowPlaying;
                final isLive = np != null && np.isPlaying && np.isFresh;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: KodaCard(
                    padding: const EdgeInsets.all(11),
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => KodaFriendProfileScreen(initialFriend: fr, store: store, onOpenArtist: widget.onOpenArtist),
                      ),
                    ),
                    child: Row(
                      children: [
                        Stack(
                          children: [
                            _friendAvatar(fr, 44),
                            if (isLive)
                              Positioned(
                                right: 0,
                                bottom: 0,
                                child: Container(
                                  width: 12,
                                  height: 12,
                                  decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle, border: Border.all(color: p.surface, width: 2)),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(fr.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
                              const SizedBox(height: 2),
                              Text(
                                (np != null && np.isFresh)
                                    ? '${isLive ? 'Слушает' : 'Слушал'}: ${np.artist} — ${np.title}'
                                    : (fr.username.isNotEmpty ? fr.username : 'В сети KODA'),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: KodaType.caption(isLive ? p.lime : p.text2, size: 12),
                              ),
                            ],
                          ),
                        ),
                        if (np != null && np.isFresh)
                          KodaTapScale(
                            scale: 0.86,
                            onTap: () => store.playTracks([np.toTrack()], 0, contextLabel: 'Слушает ${fr.displayName}'),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle),
                              child: Center(child: KodaVectorIcon(KodaIcon.play, size: 13, color: p.lime)),
                            ),
                          )
                        else
                          KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
                      ],
                    ),
                  ),
                );
              }).toList(),
            ),
          ),

        // KODA для артистов
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
          child: KodaCard(
            padding: const EdgeInsets.all(14),
            onTap: () {
              store.hapticLight();
              Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KodaArtistStudioScreen(store: store)));
            },
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(12)),
                  child: Center(child: KodaVectorIcon(KodaIcon.mic, size: 19, color: (av.isApproved || store.isAdmin) ? p.lime : p.text)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('KODA для артистов', style: KodaType.title(p.text, size: 15)),
                      const SizedBox(height: 2),
                      Text(
                        (av.isApproved || store.isAdmin)
                            ? 'Статус подтверждён · Загрузить релиз'
                            : (av.isPending ? 'Заявка на рассмотрении' : 'Верификация и публикация треков'),
                        style: KodaType.caption(p.text2, size: 12),
                      ),
                    ],
                  ),
                ),
                KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
              ],
            ),
          ),
        ),

        if (store.favoriteArtists.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
            child: const KodaSectionHeader(title: 'Любимые исполнители'),
          ),
          SizedBox(
            height: 104,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: store.favoriteArtists.length,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (_, idx) {
                final a = store.favoriteArtists[idx];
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
        ],

        if (store.playlists.isNotEmpty) ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
            child: const KodaSectionHeader(title: 'Мои плейлисты'),
          ),
          SizedBox(
            height: 180,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: store.playlists.length,
              separatorBuilder: (_, __) => const SizedBox(width: 12),
              itemBuilder: (_, idx) {
                final pl = store.playlists[idx];
                return KodaTapScale(
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => KodaPlaylistScreen(
                        title: pl.title,
                        subtitle: pl.source,
                        cover: pl.cover,
                        initialTracks: pl.tracks,
                        store: store,
                        ownPlaylistId: pl.id,
                        onOpenArtist: widget.onOpenArtist,
                      ),
                    ),
                  ),
                  child: SizedBox(
                    width: 132,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        KodaCoverArt(url: pl.cover, size: 132, radius: 14),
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
        ],
      ],
        ),
      ],
    );
  }

  Widget _inlineStat(KodaPalette p, String val, String label, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(val, style: KodaType.monoStyle(p.text, size: 17, weight: FontWeight.w700)),
            const SizedBox(height: 1),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(label, maxLines: 1, style: KodaType.caption(p.text2, size: 11.5)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dotSep(KodaPalette p) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Container(width: 1, height: 22, color: p.border),
    );
  }
}

class _HubTile extends StatelessWidget {
  final KodaIcon icon;
  final Color iconColor;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _HubTile({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return KodaCard(
      radius: 18,
      padding: const EdgeInsets.all(12),
      onTap: onTap,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          KodaVectorIcon(icon, size: 20, color: iconColor),
          const SizedBox(height: 12),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(title, maxLines: 1, style: KodaType.title(p.text, size: 14, weight: FontWeight.w700)),
          ),
          const SizedBox(height: 1),
          Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 10.5)),
        ],
      ),
    );
  }
}
