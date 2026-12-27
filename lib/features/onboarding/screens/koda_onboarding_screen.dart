import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_logo.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../core/ui/koda_wave_ribbon.dart';

class KodaOnboardingScreen extends StatefulWidget {
  final Future<String?> Function(String code) onLoginCode;
  final Future<void> Function()? onLoginGoogle;
  final Future<void> Function(List<String> selectedArtists) onComplete;

  const KodaOnboardingScreen({
    super.key,
    required this.onLoginCode,
    this.onLoginGoogle,
    required this.onComplete,
  });

  @override
  State<KodaOnboardingScreen> createState() => _KodaOnboardingScreenState();
}

class _KodaOnboardingScreenState extends State<KodaOnboardingScreen> {
  int _step = 0; // 0 = Welcome & KODA ID, 1 = Taste Calibration (pick 3+ artists)
  bool _showCodeInput = false;
  final _codeCtrl = TextEditingController();
  final _customArtistCtrl = TextEditingController();
  bool _busy = false;
  String? _error;

  final Set<String> _pickedArtists = {};

  static const List<({String name, String tag})> _starterArtists = [
    (name: 'Kai Angel', tag: 'Underground'),
    (name: '9mice', tag: 'Underground'),
    (name: 'madk1d', tag: 'New School'),
    (name: 'Скриптонит', tag: 'Hip-Hop'),
    (name: 'SALUKI', tag: 'Alternative'),
    (name: 'ANIKV', tag: 'R&B'),
    (name: 'Friendly Thug 52 NGG', tag: 'Trap'),
    (name: 'FORTUNA 812', tag: 'Underground'),
    (name: 'ARLEKIN 40 000', tag: 'Underground'),
    (name: 'CUPSIZE', tag: 'Indie Rock'),
    (name: 'тёмный принц', tag: 'Hyperpop'),
    (name: 'СЕРЕГА ПИРАТ', tag: 'Alt'),
    (name: 'Macan', tag: 'Hip-Hop'),
    (name: 'Овсянкин', tag: 'Underground'),
    (name: 'Playboi Carti', tag: 'Global Trap'),
    (name: 'The Weeknd', tag: 'R&B'),
    (name: 'Travis Scott', tag: 'Hip-Hop'),
    (name: 'Billie Eilish', tag: 'Alt Pop'),
    (name: 'Frank Ocean', tag: 'Soul'),
    (name: 'DVRST', tag: 'Phonk'),
  ];

  @override
  void dispose() {
    _codeCtrl.dispose();
    _customArtistCtrl.dispose();
    super.dispose();
  }

  Future<void> _submitCode() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final err = await widget.onLoginCode(_codeCtrl.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = err;
    });
    if (err == null) {
      await widget.onComplete(_pickedArtists.toList());
    }
  }

  void _addCustomArtist() {
    final name = _customArtistCtrl.text.trim();
    if (name.length < 2) return;
    setState(() {
      _pickedArtists.add(name);
      _customArtistCtrl.clear();
    });
  }

  Future<void> _finishTaste() async {
    setState(() => _busy = true);
    await widget.onComplete(_pickedArtists.toList());
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return Scaffold(
      backgroundColor: p.bg,
      body: SafeArea(
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 280),
          child: _step == 0 ? _buildWelcomeStep(p) : _buildTasteStep(p),
        ),
      ),
    );
  }

  Widget _buildWelcomeStep(KodaPalette p) {
    return ListView(
      key: const ValueKey('step_welcome'),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 32),
      children: [
        const SizedBox(height: 12),
        Row(
          children: [
            const KodaLogoMark(size: 38),
            const SizedBox(width: 12),
            Text(
              'KODA',
              style: TextStyle(
                fontFamily: KodaType.display,
                fontSize: 19,
                fontWeight: FontWeight.w800,
                letterSpacing: 4.0,
                color: p.text,
              ),
            ),
          ],
        ),
        const SizedBox(height: 28),
        const KodaWaveRibbon(playing: true, energy: 0.62, height: 146),
        const SizedBox(height: 24),
        Text(
          'Твоя музыка.\nБез цензуры и рамок.',
          style: KodaType.heroDisplay(p.text).copyWith(fontSize: 33),
        ),
        const SizedBox(height: 12),
        Text(
          'Умная бесконечная волна из нескольких источников, живой Антиблюр оригиналов, 6-полосный звук FX и синхронизация с друзьями.',
          style: KodaType.body(p.text2, size: 15),
        ),
        const SizedBox(height: 28),

        if (!_showCodeInput) ...[
          KodaTapScale(
            scale: 0.97,
            onTap: () => setState(() => _showCodeInput = true),
            child: Container(
              width: double.infinity,
              height: 54,
              decoration: BoxDecoration(
                color: p.accent,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  KodaVectorIcon(KodaIcon.bolt, size: 18, color: p.onAccent),
                  const SizedBox(width: 8),
                  Text(
                    'Войти через KODA ID (Telegram)',
                    style: KodaType.title(p.onAccent, size: 15, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
          if (widget.onLoginGoogle != null) ...[
            const SizedBox(height: 10),
            KodaTapScale(
              scale: 0.97,
              onTap: () => widget.onLoginGoogle!.call(),
              child: Container(
                width: double.infinity,
                height: 52,
                decoration: BoxDecoration(
                  color: p.surface2,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: p.borderHi, width: 0.9),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 22,
                      height: 22,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.text.withValues(alpha: 0.12),
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        'G',
                        style: TextStyle(
                          fontFamily: KodaType.display,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: p.text,
                        ),
                      ),
                    ),
                    const SizedBox(width: 9),
                    Text(
                      'Войти через Google',
                      style: KodaType.title(p.text, size: 15, weight: FontWeight.w700),
                    ),
                  ],
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          KodaTapScale(
            scale: 0.97,
            onTap: () => setState(() => _step = 1),
            child: Container(
              width: double.infinity,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.borderHi, width: 0.9),
              ),
              child: Text(
                'Настроить вкус и слушать сразу',
                style: KodaType.title(p.text, size: 14.5, weight: FontWeight.w600),
              ),
            ),
          ),
        ] else ...[
          KodaCard(
            padding: const EdgeInsets.all(18),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Вход по KODA ID', style: KodaType.title(p.text, size: 16, weight: FontWeight.w700)),
                    GestureDetector(
                      onTap: () => setState(() {
                        _showCodeInput = false;
                        _error = null;
                      }),
                      child: KodaVectorIcon(KodaIcon.close, size: 18, color: p.text2),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Откройте @koda_music_app_bot, отправьте /login и введите 6 цифр ниже:',
                  style: KodaType.body(p.text2, size: 13.5),
                ),
                const SizedBox(height: 12),
                KodaTapScale(
                  scale: 0.97,
                  onTap: () => launchUrl(Uri.parse('https://t.me/koda_music_app_bot'), mode: LaunchMode.externalApplication),
                  child: Container(
                    width: double.infinity,
                    height: 44,
                    decoration: BoxDecoration(
                      color: p.surface2,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        KodaVectorIcon(KodaIcon.externalLink, size: 15, color: p.lime),
                        const SizedBox(width: 8),
                        Text('Открыть бота в Telegram', style: KodaType.caption(p.text, size: 13.5, weight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                  controller: _codeCtrl,
                  keyboardType: TextInputType.number,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: KodaType.monoStyle(p.text, size: 24, weight: FontWeight.w700, spacing: 8),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '000000',
                    hintStyle: KodaType.monoStyle(p.text3, size: 24, spacing: 8),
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
                  onTap: _busy ? null : _submitCode,
                  child: Container(
                    width: double.infinity,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(14)),
                    child: _busy
                        ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent))
                        : Text('Подтвердить и войти', style: KodaType.title(p.onAccent, size: 14.5, weight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildTasteStep(KodaPalette p) {
    final count = _pickedArtists.length;
    return Column(
      key: const ValueKey('step_taste'),
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 8),
          child: Row(
            children: [
              KodaTapScale(
                scale: 0.86,
                onTap: () => setState(() => _step = 0),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(color: p.surface, shape: BoxShape.circle, border: Border.all(color: p.border)),
                  child: Center(child: KodaVectorIcon(KodaIcon.chevronLeft, size: 19, color: p.text)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Настрой свою волну', style: KodaType.section(p.text)),
                    Text('Выбери 3+ артистов — волна подхватит твой вайб с первой секунды', style: KodaType.caption(p.text2, size: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),

        // Custom artist quick add
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 10),
          child: Row(
            children: [
              Expanded(
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.border),
                  ),
                  child: TextField(
                    keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                    controller: _customArtistCtrl,
                    onSubmitted: (_) => _addCustomArtist(),
                    style: KodaType.body(p.text),
                    decoration: InputDecoration(
                      hintText: 'Добавить своего артиста...',
                      hintStyle: KodaType.body(p.text3),
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              KodaTapScale(
                scale: 0.92,
                onTap: _addCustomArtist,
                child: Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.borderHi)),
                  child: Center(child: KodaVectorIcon(KodaIcon.plus, size: 19, color: p.lime)),
                ),
              ),
            ],
          ),
        ),

        Expanded(
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
            child: Wrap(
              spacing: 9,
              runSpacing: 9,
              children: [
                ..._pickedArtists
                    .where((a) => !_starterArtists.any((s) => s.name == a))
                    .map((custom) => KodaPill(
                          label: custom,
                          active: true,
                          limeActive: true,
                          height: 40,
                          onTap: () => setState(() => _pickedArtists.remove(custom)),
                        )),
                ..._starterArtists.map((a) {
                  final on = _pickedArtists.contains(a.name);
                  return KodaPill(
                    label: a.name,
                    active: on,
                    limeActive: true,
                    height: 40,
                    onTap: () {
                      setState(() {
                        if (on) {
                          _pickedArtists.remove(a.name);
                        } else {
                          _pickedArtists.add(a.name);
                        }
                      });
                    },
                  );
                }),
              ],
            ),
          ),
        ),

        Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: KodaTapScale(
            scale: 0.97,
            onTap: _busy ? null : _finishTaste,
            child: Container(
              width: double.infinity,
              height: 52,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: count >= 3 ? p.accent : p.surface2,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: count >= 3 ? p.accent : p.borderHi),
              ),
              child: _busy
                  ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent))
                  : Text(
                      count >= 3 ? 'Запустить волну ($count)' : (count > 0 ? 'Продолжить ($count)' : 'Пропустить и слушать'),
                      style: KodaType.title(count >= 3 ? p.onAccent : p.text, size: 15, weight: FontWeight.w700),
                    ),
            ),
          ),
        ),
      ],
    );
  }
}
