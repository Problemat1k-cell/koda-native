import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/track_tile.dart';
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
      padding: const EdgeInsets.only(bottom: 170),
      children: [
        // Full-bleed Profile Banner + Overlapping Avatar
        if (app.isLoggedIn && prof != null) ...[
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                height: 148,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: banner.colors,
                  ),
                ),
                child: prof.bannerUrl.startsWith('http')
                    ? CachedNetworkImage(imageUrl: prof.bannerUrl, fit: BoxFit.cover)
                    : null,
              ),
              Positioned(
                top: 12,
                right: 16,
                child: GestureDetector(
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => SettingsScreen(appState: app)),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.45),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.settings_rounded, size: 15, color: Colors.white),
                        SizedBox(width: 5),
                        Text('Настройки', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                      ],
                    ),
                  ),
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
                        ? CachedNetworkImage(imageUrl: prof.avatarUrl, fit: BoxFit.cover)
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
                            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800, letterSpacing: -0.4),
                          ),
                          if (prof.username.isNotEmpty)
                            Text(prof.username, style: const TextStyle(fontSize: 14, color: KodaColors.lime, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                    OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: KodaColors.borderHi),
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                      ),
                      onPressed: _openEditProfileSheet,
                      icon: const Icon(Icons.edit_rounded, size: 15, color: Colors.white),
                      label: const Text('Изменить', style: TextStyle(color: Colors.white, fontSize: 13)),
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
                _statTile('${app.history.length}', 'История', () => widget.onJumpToTab(2)),
              ],
            ),
          ),

          const SizedBox(height: 14),

          // Now Playing Live Card
          if (cur != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [KodaColors.lime.withValues(alpha: 0.14), KodaColors.surface],
                  ),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: KodaColors.lime.withValues(alpha: 0.25)),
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

          const SizedBox(height: 14),

          // Quick actions card
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: KodaColors.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: KodaColors.border),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: KodaColors.borderHi),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () {
                        app.syncCloudLibrary();
                        app.showStatus('Синхронизация с облаком...');
                      },
                      child: const Text('Синхронизировать', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                  const SizedBox(width: 10),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      side: BorderSide(color: KodaColors.danger.withValues(alpha: 0.45)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
                    ),
                    onPressed: app.logout,
                    child: const Text('Выйти', style: TextStyle(color: KodaColors.danger)),
                  ),
                ],
              ),
            ),
          ),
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
                  icon: const Icon(Icons.settings_rounded, color: Colors.white),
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
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 6),
          decoration: BoxDecoration(
            color: KodaColors.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: KodaColors.border),
          ),
          child: Column(
            children: [
              Text(value, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.w600, color: KodaColors.text2),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
