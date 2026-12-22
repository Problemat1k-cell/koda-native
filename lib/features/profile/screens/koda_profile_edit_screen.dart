import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../state/koda_store.dart';

class KodaProfileEditScreen extends StatefulWidget {
  final KodaStore store;
  const KodaProfileEditScreen({super.key, required this.store});

  @override
  State<KodaProfileEditScreen> createState() => _KodaProfileEditScreenState();
}

class _KodaProfileEditScreenState extends State<KodaProfileEditScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _handleCtrl;
  late final TextEditingController _statusCtrl;
  late final TextEditingController _bioCtrl;
  late final TextEditingController _tgCtrl;
  late final TextEditingController _discordCtrl;
  late String _bannerTheme;
  late String _avatarUrl;
  late String _bannerUrl;
  late String _nickEffect;
  bool _saving = false;
  bool _picking = false;
  final ImagePicker _picker = ImagePicker();

  static const _effects = [
    ('none', 'Обычный'),
    ('lime', 'Лайм'),
    ('shimmer', 'Перелив'),
    ('neon', 'Неон'),
  ];

  @override
  void initState() {
    super.initState();
    final prof = widget.store.profile;
    _nameCtrl = TextEditingController(text: prof?.displayName ?? '');
    _handleCtrl = TextEditingController(text: prof?.username ?? '');
    _statusCtrl = TextEditingController(text: prof?.statusText ?? '');
    _bioCtrl = TextEditingController(text: prof?.bio ?? '');
    _tgCtrl = TextEditingController(text: prof?.tgLink ?? '');
    _discordCtrl = TextEditingController(text: prof?.discordHandle ?? '');
    _bannerTheme = prof?.bannerTheme ?? 'obsidian';
    _avatarUrl = prof?.avatarUrl ?? '';
    _bannerUrl = prof?.bannerUrl ?? '';
    _nickEffect = prof?.nickEffect ?? 'none';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _handleCtrl.dispose();
    _statusCtrl.dispose();
    _bioCtrl.dispose();
    _tgCtrl.dispose();
    _discordCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto({required bool isBanner}) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final xf = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: isBanner ? 1080 : 512,
        maxHeight: isBanner ? 540 : 512,
        imageQuality: isBanner ? 74 : 78,
      );
      if (xf != null && mounted) {
        final bytes = await xf.readAsBytes();
        final uri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        setState(() {
          if (isBanner) {
            _bannerUrl = uri;
          } else {
            _avatarUrl = uri;
          }
        });
      }
    } catch (_) {
      widget.store.showToast('Не удалось открыть галерею');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    if (_saving || _picking) return;
    setState(() => _saving = true);
    await widget.store.updateProfile(
      displayName: _nameCtrl.text,
      username: _handleCtrl.text,
      bio: _bioCtrl.text,
      statusText: _statusCtrl.text,
      bannerTheme: _bannerTheme,
      avatarUrl: _avatarUrl,
      bannerUrl: _bannerUrl,
      nickEffect: _nickEffect,
      tgLink: _tgCtrl.text,
      discordHandle: _discordCtrl.text,
    );
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final bt = bannerThemeById(_bannerTheme);

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.bg,
        foregroundColor: p.text,
        leadingWidth: 88,
        leading: Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Отмена', style: KodaType.caption(p.text2, size: 15, weight: FontWeight.w500)),
          ),
        ),
        centerTitle: true,
        title: Text('Профиль', style: KodaType.title(p.text, size: 17, weight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: KodaTapScale(
                scale: 0.92,
                onTap: _save,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                  decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(999)),
                  child: _saving
                      ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent))
                      : Text('Готово', style: KodaType.caption(p.onAccent, size: 13, weight: FontWeight.w700)),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 52),
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                onTap: () => _pickPhoto(isBanner: true),
                child: Container(
                  height: 156,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: bt.colors),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_bannerUrl.isNotEmpty) KodaSmartImage(source: _bannerUrl, fit: BoxFit.cover, memCacheWidth: 800),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.black.withValues(alpha: 0.12), Colors.black.withValues(alpha: 0.45)],
                          ),
                        ),
                      ),
                      Positioned(
                        right: 16,
                        bottom: 12,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_bannerUrl.isNotEmpty) ...[
                              KodaTapScale(
                                scale: 0.88,
                                onTap: () => setState(() => _bannerUrl = ''),
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.65), shape: BoxShape.circle, border: Border.all(color: Colors.white.withValues(alpha: 0.22))),
                                  child: const Center(child: KodaVectorIcon(KodaIcon.close, size: 15, color: Colors.white)),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.64), borderRadius: BorderRadius.circular(999), border: Border.all(color: Colors.white.withValues(alpha: 0.20))),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  KodaVectorIcon(KodaIcon.edit, size: 13, color: Colors.white),
                                  SizedBox(width: 6),
                                  Text('Обложка', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white)),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              Positioned(
                left: 20,
                bottom: -42,
                child: GestureDetector(
                  onTap: () => _pickPhoto(isBanner: false),
                  child: Stack(
                    children: [
                      Container(
                        width: 86,
                        height: 86,
                        decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: p.bg, width: 4), color: p.surface2),
                        child: ClipOval(
                          child: _avatarUrl.isNotEmpty
                              ? KodaSmartImage(source: _avatarUrl, fit: BoxFit.cover, memCacheWidth: 240)
                              : Center(child: KodaVectorIcon(KodaIcon.profile, size: 34, color: p.text2)),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle, border: Border.all(color: p.bg, width: 2.5)),
                          child: Center(child: KodaVectorIcon(KodaIcon.edit, size: 12.5, color: p.onAccent)),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 58),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: KodaCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _labeledField(p, 'Имя', _nameCtrl, 'Ваше имя'),
                  Divider(height: 1, indent: 16, color: p.border),
                  _labeledField(p, 'Никнейм', _handleCtrl, '@username'),
                  Divider(height: 1, indent: 16, color: p.border),
                  _labeledField(p, 'Статус', _statusCtrl, 'Что нового?'),
                  Divider(height: 1, indent: 16, color: p.border),
                  _labeledField(p, 'О себе', _bioCtrl, 'Любимые жанры, вайб...', maxLines: 3),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Nickname Visual Effects
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('Эффект имени', style: KodaType.caption(p.text2, size: 13, weight: FontWeight.w600)),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: _effects.map((e) {
                final (id, label) = e;
                return KodaPill(
                  label: label,
                  height: 34,
                  active: _nickEffect == id,
                  limeActive: id != 'none',
                  onTap: () => setState(() => _nickEffect = id),
                );
              }).toList(),
            ),
          ),

          const SizedBox(height: 20),

          // Social Links
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: KodaCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  _labeledField(p, 'Telegram', _tgCtrl, 'https://t.me/username'),
                  Divider(height: 1, indent: 16, color: p.border),
                  _labeledField(p, 'Discord', _discordCtrl, 'username'),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text('Градиент обложки', style: KodaType.caption(p.text2, size: 13, weight: FontWeight.w600)),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 66,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 20),
              itemCount: kBannerThemes.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, idx) {
                final item = kBannerThemes[idx];
                final active = _bannerTheme == item.id && _bannerUrl.isEmpty;
                return KodaTapScale(
                  scale: 0.94,
                  onTap: () => setState(() {
                    _bannerTheme = item.id;
                    _bannerUrl = '';
                  }),
                  child: Container(
                    width: 112,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: item.colors),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: active ? p.lime : Colors.white.withValues(alpha: 0.16), width: active ? 2.0 : 0.8),
                    ),
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: active ? p.lime : Colors.white),
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _labeledField(KodaPalette p, String label, TextEditingController ctrl, String hint, {int maxLines = 1}) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: KodaType.caption(p.text3, size: 11.5, weight: FontWeight.w600)),
          const SizedBox(height: 4),
          TextField(
            controller: ctrl,
            maxLines: maxLines,
            style: KodaType.body(p.text, size: 15.5, weight: FontWeight.w500),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: KodaType.body(p.text3),
              border: InputBorder.none,
              isDense: true,
              contentPadding: EdgeInsets.zero,
            ),
          ),
        ],
      ),
    );
  }
}
