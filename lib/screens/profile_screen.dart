import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/koda_icons.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';
import 'playlist_screen.dart';
import 'settings_screen.dart';

class ProfileScreen extends StatefulWidget {
  final KodaAppState appState;
  final ValueChanged<int> onJumpToTab;
  const ProfileScreen({super.key, required this.appState, required this.onJumpToTab});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final TextEditingController _codeCtrl = TextEditingController();
  bool _submitting = false;
  String? _error;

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
    final err = await widget.appState.loginWithCode(_codeCtrl.text);
    if (!mounted) return;
    setState(() {
      _submitting = false;
      _error = err;
    });
    if (err == null) _codeCtrl.clear();
  }

  void _openEditProfileSheet() {
    final prof = widget.appState.profile;
    final nameCtrl = TextEditingController(text: prof?.displayName ?? '');
    final handleCtrl = TextEditingController(text: prof?.username ?? '');
    final bioCtrl = TextEditingController(text: prof?.bio ?? '');
    String selectedBanner = prof?.bannerTheme ?? 'obsidian';

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF141418),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                12,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Редактор профиля', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                        TextButton(
                          onPressed: () async {
                            await widget.appState.updateProfile(
                              displayName: nameCtrl.text,
                              username: handleCtrl.text,
                              bio: bioCtrl.text,
                              bannerTheme: selectedBanner,
                            );
                            if (ctx.mounted) Navigator.pop(ctx);
                          },
                          child: const Text('Сохранить', style: TextStyle(color: KodaColors.lime, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    _field(nameCtrl, 'Отображаемое имя'),
                    const SizedBox(height: 10),
                    _field(handleCtrl, '@username'),
                    const SizedBox(height: 10),
                    _field(bioCtrl, 'О себе / любимые жанры', maxLines: 3),
                    const SizedBox(height: 14),
                    const Text('Тема обложки профиля', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: KodaColors.text2)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: kBannerThemes.map((bt) {
                        final active = selectedBanner == bt.id;
                        return GestureDetector(
                          onTap: () => setSheetState(() => selectedBanner = bt.id),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: bt.colors),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: active ? KodaColors.lime : KodaColors.borderHi,
                                width: active ? 1.8 : 1,
                              ),
                            ),
                            child: Text(
                              bt.name,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: active ? KodaColors.lime : Colors.white,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _field(TextEditingController c, String hint, {int maxLines = 1}) {
    return TextField(
      controller: c,
      maxLines: maxLines,
      style: const TextStyle(color: Colors.white, fontSize: 15),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: KodaColors.text3),
        filled: true,
        fillColor: KodaColors.surface2,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.appState;
    final prof = app.profile;
    final banner = bannerThemeById(prof?.bannerTheme ?? 'obsidian');
    final cur = app.currentTrack;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 175),
      children: [
        if (app.isLoggedIn && prof != null) ...[
          // Full-bleed Profile Banner + Overlapping Avatar
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                height: 152,
                width: double.infinity,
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
                    if (prof.bannerUrl.startsWith('http'))
                      CachedNetworkImage(imageUrl: prof.bannerUrl, httpHeaders: kImageHeaders, fit: BoxFit.cover, memCacheWidth: 700),
                    Container(
                      decoration: const BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Color(0x11000000), Color(0xCC000000)],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 20,
                bottom: -42,
                child: Container(
                  width: 88,
                  height: 88,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: KodaColors.bg, width: 4),
                    color: KodaColors.surface2,
                  ),
                  child: ClipOval(
                    child: prof.avatarUrl.startsWith('http')
                        ? CachedNetworkImage(imageUrl: prof.avatarUrl, httpHeaders: kImageHeaders, fit: BoxFit.cover, memCacheWidth: 240)
                        : const Icon(CupertinoIcons.person_fill, size: 36, color: KodaColors.text2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 50),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            prof.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(fontSize: 25, fontWeight: FontWeight.w800, letterSpacing: -0.4),
                          ),
                          if (prof.username.isNotEmpty)
                            Text(
                              prof.username,
                              style: const TextStyle(fontSize: 13.5, color: KodaColors.lime, fontWeight: FontWeight.w600),
                            ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    KodaTapScale(
                      onTap: _openEditProfileSheet,
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: KodaColors.surface2,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: KodaColors.borderHi),
                        ),
                        child: const Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.edit_rounded, size: 14, color: Colors.white),
                            SizedBox(width: 6),
                            Text('Изменить', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (prof.bio.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(prof.bio, style: const TextStyle(fontSize: 13.5, color: KodaColors.text2, height: 1.4)),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),

          // 4 Interactive Stat Tiles
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _statTile('${app.likes.length}', 'Лайки', () => widget.onJumpToTab(2)),
                const SizedBox(width: 8),
                _statTile('${app.playlists.length}', 'Плейлисты', () => widget.onJumpToTab(2)),
                const SizedBox(width: 8),
                _statTile('${app.offline.records.length}', 'Офлайн', () => widget.onJumpToTab(2)),
                const SizedBox(width: 8),
                _statTile('${app.favoriteArtists.length}', 'Артисты', () => widget.onJumpToTab(2)),
              ],
            ),
          ),

          if (cur != null) ...[
            const SizedBox(height: 16),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [KodaColors.lime.withValues(alpha: 0.14), KodaColors.surface],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: KodaColors.lime.withValues(alpha: 0.24)),
                ),
                child: Row(
                  children: [
                    TrackCoverArt(url: cur.cover, size: 46, radius: 11),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            app.isPlaying ? 'СЕЙЧАС СЛУШАЕТ' : 'НА ПАУЗЕ',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 1.2,
                              color: KodaColors.lime,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(cur.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700)),
                          Text(cur.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12, color: KodaColors.text2)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // Favorite Artists Carousel on Profile
          if (app.favoriteArtists.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 22, 20, 10),
              child: Text('Любимые исполнители', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            ),
            SizedBox(
              height: 106,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: app.favoriteArtists.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, idx) {
                  final a = app.favoriteArtists[idx];
                  return KodaTapScale(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ArtistScreen(artistName: a.name, initialPicture: a.picture, appState: app),
                        ),
                      );
                    },
                    child: SizedBox(
                      width: 78,
                      child: Column(
                        children: [
                          ClipOval(
                            child: Container(
                              width: 70,
                              height: 70,
                              color: KodaColors.surface2,
                              child: a.picture.startsWith('http')
                                  ? CachedNetworkImage(imageUrl: a.picture, httpHeaders: kImageHeaders, fit: BoxFit.cover, memCacheWidth: 180)
                                  : Center(
                                      child: Text(
                                        a.name.substring(0, a.name.length >= 2 ? 2 : 1).toUpperCase(),
                                        style: const TextStyle(fontWeight: FontWeight.w800, color: KodaColors.text2),
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],

          // Own Playlists Carousel on Profile
          if (app.playlists.isNotEmpty) ...[
            const Padding(
              padding: EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Text('Мои плейлисты', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
            ),
            SizedBox(
              height: 184,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: app.playlists.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, idx) {
                  final pl = app.playlists[idx];
                  return KodaTapScale(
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
                    child: SizedBox(
                      width: 134,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TrackCoverArt(url: pl.cover, size: 134, radius: 16),
                          const SizedBox(height: 6),
                          Text(pl.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                          Text(pluralTracksRu(pl.tracks.length), style: const TextStyle(fontSize: 11.5, color: KodaColors.text2)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ] else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Профиль', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
                IconButton(
                  onPressed: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => SettingsScreen(appState: app)),
                    );
                  },
                  icon: const KodaVectorIcon(KodaIconType.settings, size: 20, color: Colors.white),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: KodaColors.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: KodaColors.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Вход и синхронизация через Telegram',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    '1. Откройте бота @koda_music_app_bot\n2. Отправьте команду /login\n3. Введите полученный 6-значный код — лайки, плейлисты и профиль сразу синхронизируются с вебом.',
                    style: TextStyle(fontSize: 13, color: KodaColors.text2, height: 1.45),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: KodaColors.borderHi),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () {
                        launchUrl(
                          Uri.parse('https://t.me/koda_music_app_bot'),
                          mode: LaunchMode.externalApplication,
                        );
                      },
                      icon: const Icon(CupertinoIcons.paperplane_fill, size: 16, color: KodaColors.lime),
                      label: const Text('Открыть @koda_music_app_bot', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _codeCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 6),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: '000000',
                      hintStyle: const TextStyle(color: KodaColors.text3, letterSpacing: 6),
                      filled: true,
                      fillColor: KodaColors.surface2,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(_error!, style: const TextStyle(color: KodaColors.danger, fontSize: 12.5)),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.white,
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _submitting ? null : _submitCode,
                      child: _submitting
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black),
                            )
                          : const Text('Войти и синхронизировать', style: TextStyle(fontWeight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _statTile(String value, String label, VoidCallback onTap) {
    return Expanded(
      child: KodaTapScale(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 4),
          decoration: BoxDecoration(
            color: KodaColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: KodaColors.border),
          ),
          child: Column(
            children: [
              Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: KodaColors.text2),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
