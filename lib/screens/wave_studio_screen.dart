import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';

class WaveStudioScreen extends StatefulWidget {
  final KodaAppState appState;
  const WaveStudioScreen({super.key, required this.appState});

  @override
  State<WaveStudioScreen> createState() => _WaveStudioScreenState();
}

class _WaveStudioScreenState extends State<WaveStudioScreen> {
  late KodaWaveFilters _draft;

  static const _activities = ['Ночь', 'Дорога', 'Фокус', 'Спорт', 'Чилл', 'Прогулка', 'Вечеринка'];
  static const _scenes = ['Всё', 'RU', 'Global'];
  static const _langs = ['Любой', 'Русский', 'Иностранный'];
  static const _characters = ['Атмосферный', 'Тёмный', 'Мелодичный', 'Качовый', 'Лиричный', 'Агрессивный'];
  static const _eras = ['Любая', 'Свежее (24–26)', '2020-е', '2010-е', '2000-е', '90-е', '80-е'];
  static const _genres = ['Хип-хоп', 'R&B', 'Андерграунд', 'Трэп', 'Альтернатива', 'Поп', 'Рок', 'Фонк'];

  @override
  void initState() {
    super.initState();
    _draft = widget.appState.waveFilters;
  }

  String _recipeTitle() {
    final moodObj = KodaAppState.moods.firstWhere((m) => m.id == _draft.mood, orElse: () => KodaAppState.moods.first);
    final parts = <String>[
      if (_draft.mood.isNotEmpty) moodObj.label else 'Свободная волна',
      if (_draft.activity.isNotEmpty) _draft.activity,
      if (_draft.character.isNotEmpty) _draft.character,
      if (_draft.genres.isNotEmpty) _draft.genres.take(2).join(', '),
    ];
    return parts.join(' • ');
  }

  String _recipeSub() {
    final sc = _draft.scene != 'Всё' ? _draft.scene : (_draft.lang != 'Любой' ? _draft.lang : 'RU + Global');
    if (_draft.proEnabled) {
      return '${_draft.bpm} BPM • Открытия ${_draft.discovery}% • Бас ${_draft.bass}% • $sc';
    }
    return 'Умный баланс вкуса • $sc${_draft.era != 'Любая' ? ' • ${_draft.era}' : ''}';
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.bg,
        foregroundColor: p.text,
        elevation: 0,
        title: Text('Волна', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: p.text)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 14),
            child: Center(
              child: GestureDetector(
                onTap: () => setState(() => _draft = const KodaWaveFilters()),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: p.surface2,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.border),
                  ),
                  child: Text('Сбросить', style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.text2)),
                ),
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
              padding: const EdgeInsets.fromLTRB(18, 6, 18, 24),
              children: [
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [p.lime.withValues(alpha: 0.14), p.surface],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: p.lime.withValues(alpha: 0.28)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('ТЕКУЩИЙ ПОТОК', style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1.3, color: p.lime)),
                      const SizedBox(height: 5),
                      Text(_recipeTitle(), style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
                      const SizedBox(height: 3),
                      Text(_recipeSub(), style: TextStyle(fontSize: 12.5, color: p.text2)),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                _card(
                  p,
                  'НАСТРОЕНИЕ',
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: KodaAppState.moods.map((m) {
                      final on = _draft.mood == m.id;
                      return _chip(p, m.label, on, () => setState(() => _draft = _draft.copyWith(mood: m.id)));
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                _card(
                  p,
                  'ЗАНЯТИЕ',
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _activities.map((a) {
                      final on = _draft.activity == a;
                      return _chip(p, a, on, () => setState(() => _draft = _draft.copyWith(activity: on ? '' : a)));
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                _card(
                  p,
                  'СЦЕНА И ЯЗЫК',
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _scenes.map((s) => _chip(p, s, _draft.scene == s, () => setState(() => _draft = _draft.copyWith(scene: s)))).toList(),
                      ),
                      const SizedBox(height: 8),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: _langs.map((l) => _chip(p, l, _draft.lang == l, () => setState(() => _draft = _draft.copyWith(lang: l)))).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _card(
                  p,
                  'ХАРАКТЕР ЗВУЧАНИЯ',
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _characters.map((c) {
                      final on = _draft.character == c;
                      return _chip(p, c, on, () => setState(() => _draft = _draft.copyWith(character: on ? '' : c)));
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                _card(
                  p,
                  'ТОЧНАЯ НАСТРОЙКА (PRO)',
                  Column(
                    children: [
                      _toggleRow(
                        p,
                        'Включить PRO-параметры',
                        'Ручная регулировка темпа, открытий, баса и хитовости',
                        _draft.proEnabled,
                        (v) => setState(() => _draft = _draft.copyWith(proEnabled: v)),
                      ),
                      if (_draft.proEnabled) ...[
                        Divider(color: p.border, height: 18),
                        _slider(p, 'Энергия / BPM', '${_draft.bpm} BPM', _draft.bpm.toDouble(), 60, 170, (v) => setState(() => _draft = _draft.copyWith(bpm: v.round()))),
                        _slider(p, 'Открытия', '${_draft.discovery}%', _draft.discovery.toDouble(), 0, 100, (v) => setState(() => _draft = _draft.copyWith(discovery: v.round()))),
                        _slider(p, 'Бас и плотность', '${_draft.bass}%', _draft.bass.toDouble(), 0, 100, (v) => setState(() => _draft = _draft.copyWith(bass: v.round()))),
                        _slider(p, 'Популярность', '${_draft.popularity}%', _draft.popularity.toDouble(), 0, 100, (v) => setState(() => _draft = _draft.copyWith(popularity: v.round()))),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                _card(
                  p,
                  'ЭПОХА',
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _eras.map((e) => _chip(p, e, _draft.era == e, () => setState(() => _draft = _draft.copyWith(era: e)))).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                _card(
                  p,
                  'ЖАНРЫ',
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _genres.map((g) {
                      final on = _draft.genres.contains(g);
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            final next = List<String>.of(_draft.genres);
                            if (on) {
                              next.remove(g);
                            } else {
                              next.add(g);
                            }
                            _draft = _draft.copyWith(genres: next);
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                          decoration: BoxDecoration(
                            color: on ? p.lime : p.surface2,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: on ? p.lime : p.border),
                          ),
                          child: Text(
                            g,
                            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? Colors.black : p.text2),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
                const SizedBox(height: 12),
                _card(
                  p,
                  'АЛГОРИТМ ПОТОКА',
                  Column(
                    children: [
                      _toggleRow(p, 'Без ИИ-треков и ремиксов', 'Только оригинальные студийные версии', _draft.noAiTracks, (v) => setState(() => _draft = _draft.copyWith(noAiTracks: v))),
                      _toggleRow(p, 'Без повторов', 'Исключать недавно прослушанные треки', _draft.noRepeat, (v) => setState(() => _draft = _draft.copyWith(noRepeat: v))),
                      _toggleRow(p, 'Только с вокалом', 'Пропускать инструменталы', _draft.vocalOnly, (v) => setState(() => _draft = _draft.copyWith(vocalOnly: v))),
                      _toggleRow(p, 'Учитывать лайки', 'Опираться на вашу медиатеку «Мне нравится»', _draft.useLikes, (v) => setState(() => _draft = _draft.copyWith(useLikes: v))),
                    ],
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 8, 18, 12),
              child: SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p.text,
                    foregroundColor: p.bg,
                    minimumSize: const Size(double.infinity, 52),
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                  onPressed: () {
                    Navigator.of(context).pop();
                    widget.appState.updateWaveFilters(_draft, launchNow: true);
                  },
                  child: const Text('Применить и запустить волну', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _card(KodaPalette p, String label, Widget child) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.3, color: p.text2)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _chip(KodaPalette p, String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: active ? p.text : p.surface2,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? p.text : p.border),
        ),
        child: Text(
          label,
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: active ? p.bg : p.text2),
        ),
      ),
    );
  }

  Widget _slider(KodaPalette p, String label, String valStr, double val, double min, double max, ValueChanged<double> onChanged) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(label, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.text)),
            Text(valStr, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.lime)),
          ],
        ),
        Slider(value: val.clamp(min, max), min: min, max: max, onChanged: onChanged),
      ],
    );
  }

  Widget _toggleRow(KodaPalette p, String title, String sub, bool val, ValueChanged<bool> onCh) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text)),
                const SizedBox(height: 1),
                Text(sub, style: TextStyle(fontSize: 12, color: p.text2, height: 1.3)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Transform.scale(
            scale: 0.86,
            alignment: Alignment.centerRight,
            child: CupertinoSwitch(value: val, activeTrackColor: p.lime, onChanged: onCh),
          ),
        ],
      ),
    );
  }
}
