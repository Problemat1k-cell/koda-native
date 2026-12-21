import 'dart:async';
import 'dart:convert';
import 'package:image_picker/image_picker.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import '../widgets/koda_icons.dart';
import '../widgets/pulse_ribbon.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';
import 'friend_profile_screen.dart';
import 'playlist_screen.dart';
import 'settings_screen.dart';
import 'taste_dna_screen.dart';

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

  void _openFindFriendsSheet() {
    final p = KodaPalette.of(context);
    widget.appState.hapticLight();
    final searchCtrl = TextEditingController();
    Timer? deb;
    bool loading = true;
    List<KodaFriend> results = [];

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
            Future<void> runLookup(String q) async {
              setSheet(() => loading = true);
              final res = await widget.appState.searchUsers(q);
              if (ctx.mounted) {
                setSheet(() {
                  loading = false;
                  results = res.users;
                });
              }
            }

            if (loading && results.isEmpty && searchCtrl.text.isEmpty && deb == null) {
              deb = Timer(Duration.zero, () => runLookup(''));
            }

            return DraggableScrollableSheet(
              initialChildSize: 0.78,
              maxChildSize: 0.92,
              minChildSize: 0.45,
              expand: false,
              builder: (_, sc) {
                return AnimatedBuilder(
                  animation: widget.appState,
                  builder: (_, __) {
                    return Column(
                      children: [
                        const SizedBox(height: 10),
                        Container(width: 38, height: 4, decoration: BoxDecoration(color: p.text3, borderRadius: BorderRadius.circular(4))),
                        Padding(
                          padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text('Найти друзей', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
                              TextButton(
                                onPressed: () => Navigator.pop(ctx),
                                child: Text('Готово', style: TextStyle(color: p.lime, fontWeight: FontWeight.w700)),
                              ),
                            ],
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          child: Container(
                            height: 44,
                            padding: const EdgeInsets.symmetric(horizontal: 13),
                            decoration: BoxDecoration(
                              color: p.surface2,
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(color: p.border),
                            ),
                            child: Row(
                              children: [
                                KodaVectorIcon(KodaIconType.search, size: 16, color: p.text2),
                                const SizedBox(width: 9),
                                Expanded(
                                  child: TextField(
                                    controller: searchCtrl,
                                    style: TextStyle(color: p.text, fontSize: 14.5),
                                    onChanged: (v) {
                                      deb?.cancel();
                                      deb = Timer(const Duration(milliseconds: 280), () => runLookup(v));
                                    },
                                    decoration: InputDecoration(
                                      hintText: '@username или имя...',
                                      hintStyle: TextStyle(color: p.text3),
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
                                      child: Text('Пользователи не найдены', style: TextStyle(color: p.text2, fontSize: 14)),
                                    )
                                  : ListView.separated(
                                      controller: sc,
                                      physics: const BouncingScrollPhysics(),
                                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                                      itemCount: results.length,
                                      separatorBuilder: (_, __) => Divider(height: 1, color: p.border),
                                      itemBuilder: (_, idx) {
                                        final u = results[idx];
                                        final isFr = widget.appState.isFriendById(u.tgId);
                                        final np = u.nowPlaying;
                                        return ListTile(
                                          contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                                          leading: ClipOval(
                                            child: Container(
                                              width: 46,
                                              height: 46,
                                              color: p.surface2,
                                              child: u.avatarUrl.startsWith('http')
                                                  ? CachedNetworkImage(imageUrl: u.avatarUrl, httpHeaders: kImageHeaders, fit: BoxFit.cover, memCacheWidth: 140)
                                                  : Icon(CupertinoIcons.person_fill, size: 22, color: p.text2),
                                            ),
                                          ),
                                          title: Text(u.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                                          subtitle: Text(
                                            (np != null && np.isPlaying && np.isFresh)
                                                ? 'Слушает: ${np.artist} — ${np.title}'
                                                : (u.username.isNotEmpty ? u.username : 'Слушатель KODA'),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: TextStyle(
                                              fontSize: 12,
                                              color: (np != null && np.isPlaying && np.isFresh) ? p.lime : p.text2,
                                            ),
                                          ),
                                          trailing: KodaTapScale(
                                            onTap: () => widget.appState.toggleFriend(u.tgId, add: !isFr),
                                            child: Container(
                                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                              decoration: BoxDecoration(
                                                color: isFr ? p.surface2 : p.text,
                                                borderRadius: BorderRadius.circular(999),
                                                border: isFr ? Border.all(color: p.borderHi) : null,
                                              ),
                                              child: Text(
                                                isFr ? 'В друзьях' : 'Добавить',
                                                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: isFr ? p.text : p.bg),
                                              ),
                                            ),
                                          ),
                                          onTap: () {
                                            Navigator.pop(ctx);
                                            Navigator.of(context).push(
                                              MaterialPageRoute<void>(
                                                builder: (_) => FriendProfileScreen(initialFriend: u, appState: widget.appState),
                                              ),
                                            );
                                          },
                                        );
                                      },
                                    ),
                        ),
                      ],
                    );
                  },
                );
              },
            );
          },
        );
      },
    );
  }

  void _openEditProfileSheet() {
    final p = KodaPalette.of(context);
    final prof = widget.appState.profile;
    final nameCtrl = TextEditingController(text: prof?.displayName ?? '');
    final handleCtrl = TextEditingController(text: prof?.username ?? '');
    final bioCtrl = TextEditingController(text: prof?.bio ?? '');
    String selectedBanner = prof?.bannerTheme ?? 'obsidian';
    String avatarDraft = prof?.avatarUrl ?? '';
    String bannerDraft = prof?.bannerUrl ?? '';
    bool pickingPhoto = false;
    final picker = ImagePicker();

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            Future<void> pickImage({required bool isBanner}) async {
              if (pickingPhoto) return;
              setSheetState(() => pickingPhoto = true);
              try {
                final xfile = await picker.pickImage(
                  source: ImageSource.gallery,
                  maxWidth: isBanner ? 1080 : 512,
                  maxHeight: isBanner ? 540 : 512,
                  imageQuality: isBanner ? 74 : 78,
                );
                if (xfile != null) {
                  final bytes = await xfile.readAsBytes();
                  final dataUri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
                  if (ctx.mounted) {
                    setSheetState(() {
                      if (isBanner) {
                        bannerDraft = dataUri;
                      } else {
                        avatarDraft = dataUri;
                      }
                    });
                  }
                }
              } catch (_) {
                widget.appState.showStatus('Не удалось открыть галерею');
              } finally {
                if (ctx.mounted) setSheetState(() => pickingPhoto = false);
              }
            }

            final btPreview = bannerThemeById(selectedBanner);
            return Padding(
              padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(width: 38, height: 4, decoration: BoxDecoration(color: p.text3, borderRadius: BorderRadius.circular(4))),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Редактор профиля', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: p.text)),
                        TextButton(
                          onPressed: pickingPhoto
                              ? null
                              : () async {
                                  await widget.appState.updateProfile(
                                    displayName: nameCtrl.text,
                                    username: handleCtrl.text,
                                    bio: bioCtrl.text,
                                    bannerTheme: selectedBanner,
                                    avatarUrl: avatarDraft,
                                    bannerUrl: bannerDraft,
                                  );
                                  if (ctx.mounted) Navigator.pop(ctx);
                                },
                          child: Text('Сохранить', style: TextStyle(color: p.lime, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),

                    // Live Profile Card Preview (Banner + Avatar)
                    ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: Container(
                        decoration: BoxDecoration(
                          color: p.surface2,
                          border: Border.all(color: p.border),
                          borderRadius: BorderRadius.circular(18),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Stack(
                              clipBehavior: Clip.none,
                              children: [
                                Container(
                                  height: 98,
                                  width: double.infinity,
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(colors: btPreview.colors),
                                  ),
                                  child: bannerDraft.isNotEmpty
                                      ? KodaSmartImage(source: bannerDraft, fit: BoxFit.cover, memCacheWidth: 700)
                                      : null,
                                ),
                                Positioned(
                                  left: 14,
                                  bottom: -26,
                                  child: Container(
                                    width: 58,
                                    height: 58,
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(color: p.surface2, width: 3),
                                      color: p.surface,
                                    ),
                                    child: ClipOval(
                                      child: avatarDraft.isNotEmpty
                                          ? KodaSmartImage(source: avatarDraft, fit: BoxFit.cover, memCacheWidth: 180)
                                          : Icon(CupertinoIcons.person_fill, size: 26, color: p.text2),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(14, 32, 14, 12),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: KodaTapScale(
                                      onTap: () => pickImage(isBanner: false),
                                      child: Container(
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: p.surface,
                                          borderRadius: BorderRadius.circular(11),
                                          border: Border.all(color: p.borderHi),
                                        ),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(CupertinoIcons.person_crop_circle, size: 15, color: p.lime),
                                            const SizedBox(width: 6),
                                            Text('Фото аватара', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.text)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: KodaTapScale(
                                      onTap: () => pickImage(isBanner: true),
                                      child: Container(
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: p.surface,
                                          borderRadius: BorderRadius.circular(11),
                                          border: Border.all(color: p.borderHi),
                                        ),
                                        child: Row(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          children: [
                                            Icon(CupertinoIcons.photo, size: 15, color: p.lime),
                                            const SizedBox(width: 6),
                                            Text('Обложка', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.text)),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (bannerDraft.isNotEmpty)
                              Padding(
                                padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                                child: GestureDetector(
                                  onTap: () => setSheetState(() => bannerDraft = ''),
                                  child: Text('Убрать фото обложки (оставить градиент)', style: TextStyle(fontSize: 11.5, color: p.danger, fontWeight: FontWeight.w600)),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    _field(p, nameCtrl, 'Отображаемое имя'),
                    const SizedBox(height: 10),
                    _field(p, handleCtrl, '@username'),
                    const SizedBox(height: 10),
                    _field(p, bioCtrl, 'О себе / любимые жанры', maxLines: 3),
                    const SizedBox(height: 14),
                    Text('Градиент обложки (если нет фото)', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.text2)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: kBannerThemes.map((bt) {
                        final active = selectedBanner == bt.id && bannerDraft.isEmpty;
                        return GestureDetector(
                          onTap: () => setSheetState(() {
                            selectedBanner = bt.id;
                            bannerDraft = '';
                          }),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(colors: bt.colors),
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(
                                color: active ? KodaColors.lime : Colors.white.withValues(alpha: 0.25),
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

  Widget _field(KodaPalette p, TextEditingController c, String hint, {int maxLines = 1}) {
    return TextField(
      controller: c,
      maxLines: maxLines,
      style: TextStyle(color: p.text, fontSize: 15),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: p.text3),
        filled: true,
        fillColor: p.surface2,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final app = widget.appState;
    final prof = app.profile;
    final banner = bannerThemeById(prof?.bannerTheme ?? 'obsidian');
    final cur = app.currentTrack;
    final dna = app.computeTasteDna();

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.only(bottom: 175),
      children: [
        if (app.isLoggedIn && prof != null) ...[
          // Editorial Full-Bleed Identity Banner + Overlapping Avatar
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                height: 146,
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
                    if (prof.bannerUrl.isNotEmpty)
                      KodaSmartImage(source: prof.bannerUrl, fit: BoxFit.cover, memCacheWidth: 700),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.black.withValues(alpha: 0.12), p.bg],
                          stops: const [0.3, 1.0],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Positioned(
                left: 20,
                bottom: -40,
                child: Container(
                  width: 84,
                  height: 84,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: p.bg, width: 4),
                    color: p.surface2,
                    boxShadow: [
                      BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 14),
                    ],
                  ),
                  child: ClipOval(
                    child: prof.avatarUrl.isNotEmpty
                        ? KodaSmartImage(
                            source: prof.avatarUrl,
                            fit: BoxFit.cover,
                            memCacheWidth: 240,
                            placeholder: Icon(CupertinoIcons.person_fill, size: 36, color: p.text2),
                          )
                        : Icon(CupertinoIcons.person_fill, size: 36, color: p.text2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 48),

          // Name, Handle, Bio & Theme-Aware Edit Pill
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
                            style: TextStyle(fontSize: 25, fontWeight: FontWeight.w800, letterSpacing: -0.4, color: p.text),
                          ),
                          if (prof.username.isNotEmpty)
                            Text(prof.username, style: TextStyle(fontSize: 13.5, color: p.lime, fontWeight: FontWeight.w700)),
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
                          color: p.surface2,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: p.borderHi),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(Icons.edit_rounded, size: 14, color: p.text),
                            const SizedBox(width: 6),
                            Text('Изменить', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.text)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
                if (prof.bio.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(prof.bio, style: TextStyle(fontSize: 13.5, color: p.text2, height: 1.4)),
                ],
              ],
            ),
          ),

          const SizedBox(height: 16),

          // SLEEK MINIMALIST METRIC BAR (Replaces old clunky 4 squares, 100% Light & Dark ready!)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.symmetric(vertical: 13),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: p.border),
              ),
              child: IntrinsicHeight(
                child: Row(
                  children: [
                    _metricCol(p, '${app.likes.length}', 'Лайки', () => widget.onJumpToTab(2)),
                    VerticalDivider(width: 1, thickness: 1, indent: 6, endIndent: 6, color: p.border),
                    _metricCol(p, '${app.playlists.length}', 'Плейлисты', () => widget.onJumpToTab(2)),
                    VerticalDivider(width: 1, thickness: 1, indent: 6, endIndent: 6, color: p.border),
                    _metricCol(p, '${app.favoriteArtists.length}', 'Артисты', () => widget.onJumpToTab(2)),
                    VerticalDivider(width: 1, thickness: 1, indent: 6, endIndent: 6, color: p.border),
                    _metricCol(p, '${app.friends.length}', 'Друзья', _openFindFriendsSheet),
                  ],
                ),
              ),
            ),
          ),

          // Sleek Live Status Strip (NO ugly olive gradient box!)
          if (cur != null) ...[
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: app.isPlaying ? p.lime.withValues(alpha: 0.35) : p.border),
                ),
                child: Row(
                  children: [
                    TrackCoverArt(
                      url: cur.cover,
                      size: 46,
                      radius: 11,
                      fallbackArtist: cur.primaryArtist,
                      fallbackTitle: cur.title,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              if (app.isPlaying) ...[
                                MiniAcousticBars(playing: true, color: p.lime, height: 10),
                                const SizedBox(width: 6),
                              ],
                              Text(
                                app.isPlaying ? 'СЕЙЧАС В ЭФИРЕ' : 'НА ПАУЗЕ',
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: p.lime),
                              ),
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(cur.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: p.text)),
                          Text(cur.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: p.text2)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],

          // UNIQUE KODA FEATURE: INTERACTIVE МУЗЫКАЛЬНЫЙ ДНК (Opens Full 5-Axis DNA Studio!)
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: KodaTapScale(
              scale: 0.98,
              onTap: () {
                app.hapticLight();
                Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => TasteDnaScreen(appState: app)),
                );
              },
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: p.border),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('МУЗЫКАЛЬНЫЙ ДНК', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: p.text2)),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text('Подробнее', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.lime)),
                            const SizedBox(width: 2),
                            Icon(CupertinoIcons.chevron_right, size: 13, color: p.lime),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      dna.vibeTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text),
                    ),
                    const SizedBox(height: 10),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: SizedBox(
                      height: 7,
                      child: Row(
                        children: [
                          Expanded(flex: dna.ruPercent, child: Container(color: p.lime)),
                          Expanded(flex: dna.globalPercent, child: Container(color: p.isLight ? const Color(0xFF3B82F6) : const Color(0xFF6E8BFF))),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 7),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('RU сцена • ${dna.ruPercent}%', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: p.text2)),
                      Text('Global • ${dna.globalPercent}%', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: p.text2)),
                    ],
                  ),
                  if (dna.topArtists.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    Text(
                      'В топе: ${dna.topArtists.join(' · ')}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.text),
                    ),
                  ],
                ],
              ),
            ),
            ),
          ),

          // ==================== FRIENDS & LIVE ACTIVITY SECTION ====================
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 22, 16, 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Друзья (${app.friends.length})', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: p.text)),
                KodaTapScale(
                  onTap: _openFindFriendsSheet,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: p.surface2,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(CupertinoIcons.person_add, size: 14, color: p.lime),
                        const SizedBox(width: 5),
                        Text('Найти', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.text)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (app.friends.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: KodaTapScale(
                onTap: _openFindFriendsSheet,
                child: Container(
                  padding: const EdgeInsets.all(15),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: p.border),
                  ),
                  child: Row(
                    children: [
                      Container(
                        width: 42,
                        height: 42,
                        decoration: BoxDecoration(color: p.lime.withValues(alpha: 0.14), shape: BoxShape.circle),
                        child: Icon(CupertinoIcons.person_2_fill, size: 20, color: p.lime),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Добавьте друзей в KODA', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: p.text)),
                            const SizedBox(height: 2),
                            Text('Смотрите, что они слушают прямо сейчас, и сравнивайте вкус', style: TextStyle(fontSize: 12, color: p.text2)),
                          ],
                        ),
                      ),
                      Icon(CupertinoIcons.chevron_right, size: 16, color: p.text3),
                    ],
                  ),
                ),
              ),
            )
          else
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Column(
                children: app.friends.map((fr) {
                  final np = fr.nowPlaying;
                  final isLive = np != null && np.isPlaying && np.isFresh;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: KodaTapScale(
                      scale: 0.98,
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => FriendProfileScreen(initialFriend: fr, appState: app),
                          ),
                        );
                      },
                      child: Container(
                        padding: const EdgeInsets.all(11),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(color: isLive ? p.lime.withValues(alpha: 0.35) : p.border),
                        ),
                        child: Row(
                          children: [
                            Stack(
                              children: [
                                ClipOval(
                                  child: Container(
                                    width: 46,
                                    height: 46,
                                    color: p.surface2,
                                    child: fr.avatarUrl.startsWith('http')
                                        ? CachedNetworkImage(imageUrl: fr.avatarUrl, httpHeaders: kImageHeaders, fit: BoxFit.cover, memCacheWidth: 140)
                                        : Icon(CupertinoIcons.person_fill, size: 22, color: p.text2),
                                  ),
                                ),
                                if (isLive)
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      width: 13,
                                      height: 13,
                                      decoration: BoxDecoration(
                                        color: p.lime,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: p.surface, width: 2),
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(fr.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: p.text)),
                                  const SizedBox(height: 2),
                                  Text(
                                    (np != null && np.isFresh)
                                        ? '${isLive ? 'Слушает' : 'Слушал'}: ${np.artist} — ${np.title}'
                                        : (fr.username.isNotEmpty ? fr.username : 'В сети KODA'),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(fontSize: 12, color: isLive ? p.lime : p.text2),
                                  ),
                                ],
                              ),
                            ),
                            if (np != null && np.isFresh)
                              KodaTapScale(
                                scale: 0.88,
                                onTap: () => app.playTracks([np.toTrack()], 0, contextLabel: 'Слушает ${fr.displayName}'),
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle, border: Border.all(color: p.border)),
                                  child: Center(child: KodaVectorIcon(KodaIconType.play, size: 14, color: p.text)),
                                ),
                              )
                            else
                              Icon(CupertinoIcons.chevron_right, size: 16, color: p.text3),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

          // Favorite Artists Carousel
          if (app.favoriteArtists.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
              child: Text('Любимые исполнители', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: p.text)),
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
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => ArtistScreen(artistName: a.name, initialPicture: a.picture, appState: app)),
                    ),
                    child: SizedBox(
                      width: 78,
                      child: Column(
                        children: [
                          ClipOval(
                            child: Container(
                              width: 70,
                              height: 70,
                              color: p.surface2,
                              child: a.picture.startsWith('http')
                                  ? CachedNetworkImage(imageUrl: a.picture, httpHeaders: kImageHeaders, fit: BoxFit.cover, memCacheWidth: 180)
                                  : Center(
                                      child: Text(
                                        a.name.substring(0, a.name.length >= 2 ? 2 : 1).toUpperCase(),
                                        style: TextStyle(fontWeight: FontWeight.w800, color: p.text2),
                                      ),
                                    ),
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
          ],

          // Own Playlists Carousel
          if (app.playlists.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 10),
              child: Text('Мои плейлисты', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: p.text)),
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
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(
                        builder: (_) => PlaylistScreen(title: pl.title, subtitle: pluralTracksRu(pl.tracks.length), cover: pl.cover, tracks: pl.tracks, appState: app),
                      ),
                    ),
                    child: SizedBox(
                      width: 134,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          TrackCoverArt(url: pl.cover, size: 134, radius: 16),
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
          ],
        ] else ...[
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 14, 20, 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Профиль', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.6, color: p.text)),
                IconButton(
                  onPressed: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => SettingsScreen(appState: app))),
                  icon: KodaVectorIcon(KodaIconType.settings, size: 20, color: p.text),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: p.border),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Вход и синхронизация через Telegram', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
                  const SizedBox(height: 6),
                  Text(
                    '1. Откройте бота @koda_music_app_bot\n2. Отправьте команду /login\n3. Введите полученный 6-значный код — лайки, плейлисты, друзья и профиль сразу синхронизируются.',
                    style: TextStyle(fontSize: 13, color: p.text2, height: 1.45),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(color: p.borderHi),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                      ),
                      onPressed: () => launchUrl(Uri.parse('https://t.me/koda_music_app_bot'), mode: LaunchMode.externalApplication),
                      icon: Icon(CupertinoIcons.paperplane_fill, size: 16, color: p.lime),
                      label: Text('Открыть @koda_music_app_bot', style: TextStyle(color: p.text)),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _codeCtrl,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 6, color: p.text),
                    decoration: InputDecoration(
                      counterText: '',
                      hintText: '000000',
                      hintStyle: TextStyle(color: p.text3, letterSpacing: 6),
                      filled: true,
                      fillColor: p.surface2,
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                  ),
                  if (_error != null)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(_error!, style: TextStyle(color: p.danger, fontSize: 12.5)),
                    ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: p.text,
                        foregroundColor: p.bg,
                        minimumSize: const Size(double.infinity, 48),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: _submitting ? null : _submitCode,
                      child: _submitting
                          ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: p.bg))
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

  Widget _metricCol(KodaPalette p, String val, String label, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(val, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
            const SizedBox(height: 2),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 3),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, maxLines: 1, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: p.text2)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
