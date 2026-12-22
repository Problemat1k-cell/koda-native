import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';

class KodaWaveStudioScreen extends StatefulWidget {
  final KodaStore store;
  const KodaWaveStudioScreen({super.key, required this.store});

  @override
  State<KodaWaveStudioScreen> createState() => _KodaWaveStudioScreenState();
}

class _KodaWaveStudioScreenState extends State<KodaWaveStudioScreen> {
  late KodaWaveConfig _draft;

  static const _genres = [
    'Хип-хоп',
    'Андерграунд',
    'R&B',
    'Трэп',
    'Фонк',
    'Альтернатива',
    'Электроника',
    'Поп',
    'Рок',
  ];

  static const _eras = [
    'Любая',
    'Свежее (24–26)',
    '2020-е',
    '2010-е',
    '2000-е',
    '90-е',
  ];

  @override
  void initState() {
    super.initState();
    _draft = widget.store.waveConfig;
  }

  String _langModeId() {
    if (_draft.languageRotation.isEmpty) return 'auto';
    if (_draft.languageRotation.length == 2) return 'mix';
    return _draft.languageRotation.first;
  }

  void _setLangMode(String id) {
    widget.store.hapticSelection();
    final next = switch (id) {
      'ru' => const <String>['ru'],
      'en' => const <String>['en'],
      'mix' => const <String>['ru', 'en'],
      _ => const <String>[],
    };
    setState(() => _draft = _draft.copyWith(languageRotation: next));
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.bg,
        foregroundColor: p.text,
        leading: KodaTapScale(
          scale: 0.86,
          onTap: () => Navigator.of(context).pop(),
          child: Center(child: KodaVectorIcon(KodaIcon.chevronLeft, size: 22, color: p.text)),
        ),
        title: Text('Настройка волны', style: KodaType.title(p.text, size: 18, weight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: GestureDetector(
                onTap: () {
                  widget.store.hapticSelection();
                  setState(() => _draft = const KodaWaveConfig());
                },
                child: Text('Сбросить', style: KodaType.caption(p.text2, size: 13, weight: FontWeight.w600)),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
              children: [
                // 1. Scenarios
                Text('Сценарий', style: KodaType.title(p.text, size: 16, weight: FontWeight.w700)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: KodaWaveScenario.values.map((sc) {
                    return KodaPill(
                      label: sc.label,
                      active: _draft.scenario == sc,
                      onTap: () {
                        widget.store.hapticSelection();
                        setState(() => _draft = _draft.copyWith(scenario: sc));
                      },
                    );
                  }).toList(),
                ),

                const SizedBox(height: 22),

                // 2. Balance Mode (Ravage + Noverplay Quotas)
                Text('Баланс потока', style: KodaType.title(p.text, size: 16, weight: FontWeight.w700)),
                const SizedBox(height: 10),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.border, width: 0.8),
                  ),
                  child: Row(
                    children: [
                      _modeBtn(p, KodaWaveMode.favorites),
                      _modeBtn(p, KodaWaveMode.balanced),
                      _modeBtn(p, KodaWaveMode.discovery),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Novelty slider
                KodaCard(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text('Доля новых открытий', style: KodaType.title(p.text, size: 14.5)),
                          Text('${(_draft.novelty * 100).round()}%', style: KodaType.tabular(p.liveAccent, size: 13, weight: FontWeight.w700)),
                        ],
                      ),
                      SliderTheme(
                        data: SliderTheme.of(context).copyWith(
                          activeTrackColor: p.accent,
                          inactiveTrackColor: p.surface3,
                          thumbColor: p.accent,
                          trackHeight: 3,
                        ),
                        child: Slider(
                          value: _draft.novelty,
                          min: 0.05,
                          max: 0.95,
                          onChanged: (v) => setState(() => _draft = _draft.copyWith(novelty: v)),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                // 3. Language Rotation (Noverplay)
                Text('Язык и чередование', style: KodaType.title(p.text, size: 16, weight: FontWeight.w700)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    KodaPill(label: 'Авто', active: _langModeId() == 'auto', onTap: () => _setLangMode('auto')),
                    KodaPill(label: 'RU + EN по очереди', active: _langModeId() == 'mix', onTap: () => _setLangMode('mix')),
                    KodaPill(label: 'Только русский', active: _langModeId() == 'ru', onTap: () => _setLangMode('ru')),
                    KodaPill(label: 'Иностранный', active: _langModeId() == 'en', onTap: () => _setLangMode('en')),
                  ],
                ),

                const SizedBox(height: 22),

                // 4. Genres
                Text('Жанры', style: KodaType.title(p.text, size: 16, weight: FontWeight.w700)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _genres.map((g) {
                    final on = _draft.genres.contains(g);
                    return KodaPill(
                      label: g,
                      active: on,
                      onTap: () {
                        widget.store.hapticSelection();
                        final list = List<String>.of(_draft.genres);
                        if (on) {
                          list.remove(g);
                        } else {
                          list.add(g);
                        }
                        setState(() => _draft = _draft.copyWith(genres: list));
                      },
                    );
                  }).toList(),
                ),

                const SizedBox(height: 22),

                // 5. Era
                Text('Эпоха', style: KodaType.title(p.text, size: 16, weight: FontWeight.w700)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _eras.map((e) {
                    return KodaPill(
                      label: e,
                      active: _draft.era == e,
                      onTap: () {
                        widget.store.hapticSelection();
                        setState(() => _draft = _draft.copyWith(era: e));
                      },
                    );
                  }).toList(),
                ),

                const SizedBox(height: 22),

                // 6. Algorithm Hygiene (Noverplay anti-repeat + streak + filters)
                KodaCard(
                  child: Column(
                    children: [
                      _toggleRow(
                        p,
                        'Антиповтор 24 часа',
                        'Не повторять недавно сыгранные треки',
                        _draft.antiRepeatHours >= 12,
                        (v) => setState(() => _draft = _draft.copyWith(antiRepeatHours: v ? 24 : 1)),
                      ),
                      Divider(height: 20, color: p.border),
                      _toggleRow(
                        p,
                        'Без ИИ-треков и ремиксов',
                        'Только оригинальные студийные записи',
                        _draft.noAiTracks,
                        (v) => setState(() => _draft = _draft.copyWith(noAiTracks: v)),
                      ),
                      Divider(height: 20, color: p.border),
                      _toggleRow(
                        p,
                        'Только с вокалом',
                        'Пропускать инструменталы и биты',
                        _draft.vocalOnly,
                        (v) => setState(() => _draft = _draft.copyWith(vocalOnly: v)),
                      ),
                      Divider(height: 20, color: p.border),
                      _toggleRow(
                        p,
                        'Учитывать любимое',
                        'Подстраивать волну по вашим лайкам',
                        _draft.useLikes,
                        (v) => setState(() => _draft = _draft.copyWith(useLikes: v)),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          // Sticky Apply CTA
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
              child: KodaTapScale(
                scale: 0.97,
                onTap: () {
                  Navigator.of(context).pop();
                  widget.store.updateWaveConfig(_draft, relaunch: true);
                },
                child: Container(
                  width: double.infinity,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: p.accent,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Text(
                    'Запустить волну',
                    style: KodaType.title(p.onAccent, size: 15.5, weight: FontWeight.w700),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeBtn(KodaPalette p, KodaWaveMode mode) {
    final active = _draft.mode == mode;
    return Expanded(
      child: KodaTapScale(
        scale: 0.95,
        onTap: () {
          widget.store.hapticSelection();
          final defaultNov = switch (mode) {
            KodaWaveMode.favorites => 0.15,
            KodaWaveMode.discovery => 0.78,
            _ => 0.35,
          };
          setState(() => _draft = _draft.copyWith(mode: mode, novelty: defaultNov));
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? p.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            mode.label,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontFamily: KodaType.display,
              fontSize: 13,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              color: active ? p.onAccent : p.text2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _toggleRow(KodaPalette p, String title, String sub, bool val, ValueChanged<bool> onChanged) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: KodaType.title(p.text, size: 14.5)),
              const SizedBox(height: 2),
              Text(sub, style: KodaType.caption(p.text2, size: 12)),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Transform.scale(
          scale: 0.85,
          alignment: Alignment.centerRight,
          child: CupertinoSwitch(
            value: val,
            activeTrackColor: p.liveAccent,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
