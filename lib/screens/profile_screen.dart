import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme.dart';
import '../state/app_state.dart';

class ProfileScreen extends StatefulWidget {
  final KodaAppState appState;
  const ProfileScreen({super.key, required this.appState});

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

  @override
  Widget build(BuildContext context) {
    final app = widget.appState;
    final prof = app.profile;

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 170),
      children: [
        const Text('Профиль', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, letterSpacing: -0.6)),
        const SizedBox(height: 16),

        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: KodaColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: KodaColors.border),
          ),
          child: app.isLoggedIn && prof != null
              ? Column(
                  children: [
                    Row(
                      children: [
                        ClipOval(
                          child: Container(
                            width: 62,
                            height: 62,
                            color: KodaColors.surface2,
                            child: prof.avatarUrl.startsWith('http')
                                ? CachedNetworkImage(imageUrl: prof.avatarUrl, fit: BoxFit.cover)
                                : const Icon(CupertinoIcons.person_fill, size: 30, color: KodaColors.text2),
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(prof.displayName, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w800)),
                              if (prof.username.isNotEmpty)
                                Text(prof.username, style: const TextStyle(fontSize: 13.5, color: KodaColors.lime)),
                              const SizedBox(height: 3),
                              const Text(
                                'Синхронизация с вебом и Telegram активна',
                                style: TextStyle(fontSize: 12, color: KodaColors.text2),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              side: const BorderSide(color: KodaColors.borderHi),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                              padding: const EdgeInsets.symmetric(vertical: 12),
                            ),
                            onPressed: app.syncCloudLibrary,
                            child: const Text('Синхронизировать', style: TextStyle(color: Colors.white)),
                          ),
                        ),
                        const SizedBox(width: 10),
                        OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(color: KodaColors.danger.withValues(alpha: 0.45)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                          ),
                          onPressed: app.logout,
                          child: const Text('Выйти', style: TextStyle(color: KodaColors.danger)),
                        ),
                      ],
                    ),
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Вход и синхронизация через Telegram',
                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      '1. Откройте бота @koda_music_app_bot\n2. Отправьте команду /login\n3. Введите полученный 6-значный код ниже — все лайки и плейлисты сразу загрузятся.',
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

        const SizedBox(height: 16),

        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: KodaColors.surface,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: KodaColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: const [
                  Text('АУДИО-ЯДРО', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.4, color: KodaColors.text2)),
                  Text('KODA NATIVE 1.0', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: KodaColors.lime)),
                ],
              ),
              const SizedBox(height: 14),
              const Text('Audio FX', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 10),
              Row(
                children: [
                  _fxChip('normal', 'Normal', app),
                  const SizedBox(width: 8),
                  _fxChip('slowed', 'Slowed', app),
                  const SizedBox(width: 8),
                  _fxChip('sped', 'Sped Up', app),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Офлайн-хранилище', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                      Text(
                        '${pluralTracksRu(app.offline.records.length)} • ${app.offline.formattedSize()}',
                        style: const TextStyle(fontSize: 12.5, color: KodaColors.text2),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: app.offline.records.isEmpty ? null : app.clearOfflineStorage,
                    child: const Text('Очистить', style: TextStyle(color: KodaColors.danger)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _fxChip(String mode, String label, KodaAppState app) {
    final active = app.fxMode == mode;
    return Expanded(
      child: GestureDetector(
        onTap: () => app.setFx(mode),
        child: Container(
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? Colors.white : KodaColors.surface2,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: active ? Colors.white : KodaColors.border),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: active ? Colors.black : KodaColors.text2,
            ),
          ),
        ),
      ),
    );
  }
}
