import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_dot_matrix_cover.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';

/// KODA v6.3 «Слепой тест вкуса» (5-Round Mystery Audio Quiz)
class KodaBlindQuizScreen extends StatefulWidget {
  final KodaStore store;
  final List<KodaTrack> pool;
  final String title;

  const KodaBlindQuizScreen({
    super.key,
    required this.store,
    required this.pool,
    this.title = 'Слепой тест вкуса',
  });

  @override
  State<KodaBlindQuizScreen> createState() => _KodaBlindQuizScreenState();
}

class _KodaBlindQuizScreenState extends State<KodaBlindQuizScreen> {
  final Random _rng = Random();
  late final List<KodaTrack> _rounds;
  int _roundIdx = 0;
  int _score = 0;
  int? _pickedIdx;
  bool _finished = false;
  late List<KodaTrack> _options;

  @override
  void initState() {
    super.initState();
    final unique = <KodaTrack>[];
    final seen = <String>{};
    for (final t in [...widget.pool, ...widget.store.likes, ...widget.store.waveTracks]) {
      if (t.title.isNotEmpty && seen.add(t.trackKey)) unique.add(t);
    }
    unique.shuffle(_rng);
    _rounds = unique.take(5).toList();
    _prepareRound(0);
  }

  void _prepareRound(int idx) {
    if (idx >= _rounds.length) {
      setState(() => _finished = true);
      return;
    }
    final answer = _rounds[idx];
    final distractors = <KodaTrack>[];
    final poolAll = [...widget.pool, ...widget.store.likes, ...widget.store.waveTracks]..shuffle(_rng);
    for (final cand in poolAll) {
      if (cand.trackKey != answer.trackKey && !distractors.any((d) => d.trackKey == cand.trackKey)) {
        distractors.add(cand);
        if (distractors.length == 3) break;
      }
    }
    final opts = [answer, ...distractors]..shuffle(_rng);
    setState(() {
      _roundIdx = idx;
      _pickedIdx = null;
      _options = opts;
    });
    final startSec = answer.duration > 55 ? 25 : 8;
    widget.store.playTracks(
      [answer],
      0,
      contextLabel: 'Слепой тест · Раунд ${idx + 1}',
      startAt: Duration(seconds: startSec),
    );
  }

  void _choose(int idx) {
    if (_pickedIdx != null) return;
    final correct = _options[idx].trackKey == _rounds[_roundIdx].trackKey;
    widget.store.hapticMedium();
    setState(() {
      _pickedIdx = idx;
      if (correct) _score++;
    });
    Future<void>.delayed(const Duration(milliseconds: 1400), () {
      if (!mounted) return;
      _prepareRound(_roundIdx + 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    if (_rounds.length < 2) {
      return Scaffold(
        backgroundColor: p.bg,
        appBar: AppBar(backgroundColor: p.bg, foregroundColor: p.text, title: Text(widget.title)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(28),
            child: Text('Добавьте хотя бы 4 трека в «Мне нравится», чтобы запустить слепой тест.', textAlign: TextAlign.center, style: KodaType.body(p.text2)),
          ),
        ),
      );
    }

    final currentAns = _finished ? _rounds.last : _rounds[_roundIdx];
    final revealed = _pickedIdx != null || _finished;

    return Scaffold(
      backgroundColor: const Color(0xFF06070A),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned(top: 0, left: 0, right: 0, child: KodaDotMatrixAura(color: p.lime, height: 180, step: 9.0)),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 10, 20, 24),
              child: Column(
                children: [
                  Row(
                    children: [
                      KodaTapScale(
                        scale: 0.88,
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 36,
                          height: 36,
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.10), shape: BoxShape.circle),
                          child: const Center(child: KodaVectorIcon(KodaIcon.close, size: 16, color: Colors.white)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(widget.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(Colors.white, size: 16.5, weight: FontWeight.w700)),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
                        decoration: BoxDecoration(
                          color: p.lime.withValues(alpha: 0.16),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: p.lime.withValues(alpha: 0.45)),
                        ),
                        child: Text('$_score / ${_rounds.length}', style: KodaType.monoStyle(p.lime, size: 12, weight: FontWeight.w800)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  if (_finished) ...[
                    const Spacer(),
                    Container(
                      width: 84,
                      height: 84,
                      decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle),
                      child: Center(child: KodaVectorIcon(KodaIcon.trophy, size: 38, color: p.onLime)),
                    ),
                    const SizedBox(height: 20),
                    Text('Результат: $_score из ${_rounds.length}', style: KodaType.section(Colors.white).copyWith(fontSize: 30)),
                    const SizedBox(height: 8),
                    Text(
                      _score >= 4 ? 'Абсолютный музыкальный слух!' : (_score >= 2 ? 'Отличная интуиция, попробуй побить рекорд.' : 'Отличный повод переслушать медиатеку!'),
                      textAlign: TextAlign.center,
                      style: KodaType.body(Colors.white70, size: 15),
                    ),
                    const Spacer(),
                    KodaTapScale(
                      scale: 0.96,
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: double.infinity,
                        height: 50,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: p.lime, borderRadius: BorderRadius.circular(16)),
                        child: Text('Готово', style: KodaType.title(p.onLime, size: 15, weight: FontWeight.w800)),
                      ),
                    ),
                  ] else ...[
                    Text('РАУНД ${_roundIdx + 1} ИЗ ${_rounds.length}', style: KodaType.monoStyle(p.lime, size: 11, weight: FontWeight.w700, spacing: 1.8)),
                    const SizedBox(height: 18),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: SizedBox(
                        width: 176,
                        height: 176,
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            ImageFiltered(
                              imageFilter: ui.ImageFilter.blur(sigmaX: revealed ? 0 : 18, sigmaY: revealed ? 0 : 18),
                              child: KodaCoverArt(url: currentAns.cover, size: 176, radius: 24),
                            ),
                            if (!revealed)
                              Container(
                                color: Colors.black.withValues(alpha: 0.32),
                                child: Center(
                                  child: KodaTapScale(
                                    scale: 0.90,
                                    onTap: widget.store.togglePlayPause,
                                    child: AnimatedBuilder(
                                      animation: widget.store,
                                      builder: (_, __) => Container(
                                        width: 58,
                                        height: 58,
                                        decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle),
                                        child: Center(
                                          child: KodaVectorIcon(
                                            widget.store.isPlaying ? KodaIcon.pause : KodaIcon.play,
                                            size: 24,
                                            color: p.onLime,
                                          ),
                                        ),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Text(
                      revealed ? '${currentAns.primaryArtist} — ${currentAns.title}' : 'Угадай трек на слух',
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: KodaType.title(Colors.white, size: 18, weight: FontWeight.w700),
                    ),
                    const SizedBox(height: 20),
                    Expanded(
                      child: ListView.separated(
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: _options.length,
                        separatorBuilder: (_, __) => const SizedBox(height: 10),
                        itemBuilder: (_, i) {
                          final opt = _options[i];
                          final isCorrect = opt.trackKey == currentAns.trackKey;
                          final isPicked = _pickedIdx == i;
                          Color bg = Colors.white.withValues(alpha: 0.07);
                          Color bd = Colors.white.withValues(alpha: 0.14);
                          if (revealed && isCorrect) {
                            bg = p.lime.withValues(alpha: 0.22);
                            bd = p.lime;
                          } else if (revealed && isPicked && !isCorrect) {
                            bg = p.danger.withValues(alpha: 0.22);
                            bd = p.danger;
                          }
                          return KodaTapScale(
                            scale: 0.97,
                            onTap: () => _choose(i),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 13),
                              decoration: BoxDecoration(
                                color: bg,
                                borderRadius: BorderRadius.circular(16),
                                border: Border.all(color: bd, width: 1.0),
                              ),
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(opt.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(Colors.white, size: 14.5)),
                                        Text(opt.primaryArtist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(Colors.white60, size: 12)),
                                      ],
                                    ),
                                  ),
                                  if (revealed && isCorrect) KodaVectorIcon(KodaIcon.check, size: 18, color: p.lime),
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
            ),
          ),
        ],
      ),
    );
  }
}
