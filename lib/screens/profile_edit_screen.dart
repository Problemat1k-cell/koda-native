import 'dart:convert';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/koda_icons.dart';
import '../widgets/track_tile.dart';

class ProfileEditScreen extends StatefulWidget {
  final KodaAppState appState;
  const ProfileEditScreen({super.key, required this.appState});

  @override
  State<ProfileEditScreen> createState() => _ProfileEditScreenState();
}

class _ProfileEditScreenState extends State<ProfileEditScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _handleCtrl;
  late final TextEditingController _bioCtrl;
  late String _bannerTheme;
  late String _avatarUrl;
  late String _bannerUrl;
  bool _saving = false;
  bool _picking = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final prof = widget.appState.profile;
    _nameCtrl = TextEditingController(text: prof?.displayName ?? '');
    _handleCtrl = TextEditingController(text: prof?.username ?? '');
    _bioCtrl = TextEditingController(text: prof?.bio ?? '');
    _bannerTheme = prof?.bannerTheme ?? 'obsidian';
    _avatarUrl = prof?.avatarUrl ?? '';
    _bannerUrl = prof?.bannerUrl ?? '';
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _handleCtrl.dispose();
    _bioCtrl.dispose();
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
      widget.appState.showStatus('Не удалось открыть галерею');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  Future<void> _save() async {
    if (_saving || _picking) return;
    setState(() => _saving = true);
    await widget.appState.updateProfile(
      displayName: _nameCtrl.text,
      username: _handleCtrl.text,
      bio: _bioCtrl.text,
      bannerTheme: _bannerTheme,
      avatarUrl: _avatarUrl,
      bannerUrl: _bannerUrl,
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
        elevation: 0,
        leadingWidth: 88,
        leading: Align(
          alignment: Alignment.centerLeft,
          child: TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text('Отмена', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w500, color: p.text2)),
          ),
        ),
        centerTitle: true,
        title: Text('Профиль', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.text)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: KodaTapScale(
                onTap: _save,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 7),
                  decoration: BoxDecoration(
                    color: p.lime,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: _saving
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                      : const Text('Готово', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w800, color: Colors.black)),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.only(bottom: 48),
        children: [
          // Interactive Full-Bleed Banner + Overlapping Avatar with Direct Camera Badges!
          Stack(
            clipBehavior: Clip.none,
            children: [
              GestureDetector(
                onTap: () => _pickPhoto(isBanner: true),
                child: Container(
                  height: 152,
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: bt.colors,
                    ),
                  ),
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      if (_bannerUrl.isNotEmpty)
                        KodaSmartImage(source: _bannerUrl, fit: BoxFit.cover, memCacheWidth: 800),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [Colors.black.withValues(alpha: 0.15), Colors.black.withValues(alpha: 0.45)],
                          ),
                        ),
                      ),
                      Positioned(
                        right: 14,
                        bottom: 12,
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_bannerUrl.isNotEmpty) ...[
                              KodaTapScale(
                                onTap: () => setState(() => _bannerUrl = ''),
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.65),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                                  ),
                                  child: const Icon(Icons.close_rounded, size: 16, color: Colors.white),
                                ),
                              ),
                              const SizedBox(width: 8),
                            ],
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.62),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(CupertinoIcons.camera_fill, size: 13, color: Colors.white),
                                  SizedBox(width: 6),
                                  Text('Обложка', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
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
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: p.bg, width: 4),
                          color: p.surface2,
                        ),
                        child: ClipOval(
                          child: _avatarUrl.isNotEmpty
                              ? KodaSmartImage(source: _avatarUrl, fit: BoxFit.cover, memCacheWidth: 240)
                              : Icon(CupertinoIcons.person_fill, size: 36, color: p.text2),
                        ),
                      ),
                      Positioned(
                        right: 0,
                        bottom: 0,
                        child: Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: p.lime,
                            shape: BoxShape.circle,
                            border: Border.all(color: p.bg, width: 2.5),
                          ),
                          child: const Icon(CupertinoIcons.camera_fill, size: 13, color: Colors.black),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 58),

          // Clean Apple-style Grouped Profile Form
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Container(
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: p.border),
              ),
              child: Column(
                children: [
                  _labeledField(p, 'ИМЯ', _nameCtrl, 'Ваше имя'),
                  Divider(height: 1, indent: 16, color: p.border),
                  _labeledField(p, 'НИКНЕЙМ', _handleCtrl, '@username'),
                  Divider(height: 1, indent: 16, color: p.border),
                  _labeledField(p, 'О СЕБЕ', _bioCtrl, 'Любимые жанры, настроение...', maxLines: 3),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          // Visual Banner Gradient Swatches
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Text(
              'ТЕМА ОБЛОЖКИ',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: p.text2),
            ),
          ),
          const SizedBox(height: 10),
          SizedBox(
            height: 66,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 18),
              itemCount: kBannerThemes.length,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, idx) {
                final item = kBannerThemes[idx];
                final active = _bannerTheme == item.id && _bannerUrl.isEmpty;
                return KodaTapScale(
                  onTap: () => setState(() {
                    _bannerTheme = item.id;
                    _bannerUrl = '';
                  }),
                  child: Container(
                    width: 108,
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: item.colors),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: active ? KodaColors.lime : Colors.white.withValues(alpha: 0.16),
                        width: active ? 2.0 : 1.0,
                      ),
                    ),
                    child: Align(
                      alignment: Alignment.bottomLeft,
                      child: Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                          color: active ? KodaColors.lime : Colors.white,
                        ),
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
          Text(label, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w700, letterSpacing: 1.1, color: p.text3)),
          const SizedBox(height: 4),
          TextField(
            controller: ctrl,
            maxLines: maxLines,
            style: TextStyle(fontSize: 15.5, fontWeight: FontWeight.w500, color: p.text),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: TextStyle(color: p.text3),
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
