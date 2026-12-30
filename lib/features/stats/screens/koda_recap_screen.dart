import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_logo.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../data/services/koda_secure_storage.dart';
import '../../../state/koda_store.dart';

/// KODA v6.0 Monthly Recap Stories:
/// 5 interactive full-screen editorial slides computed from genuine cloud-synced listening history.
class KodaRecapScreen extends StatefulWidget {
  final KodaStore store;
  const KodaRecapScreen({super.key, required this.store});

  @override
  State<KodaRecapScreen> createState() => _KodaRecapScreenState();
}

class _KodaRecapScreenState extends State<KodaRecapScreen> with SingleTickerProviderStateMixin {
  static const int _slideCount = 5;
  final GlobalKey _summaryCardKey = GlobalKey();
  late final AnimationController _progCtrl;
  int _slide = 0;
  bool _exporting = false;

  late final String _periodTitle;
  late final int _totalMinutes;
  late final int _tracksCount;
  late final int _uniqueArtists;
  late final String _vibeLabel;
  late final String _peakWindowLabel;
  late final String _topArtistName;
  late final String _topArtistCover;
  late final int _topArtistMin;
  late final int _topArtistPlays;
  late final List<({KodaTrack track, int plays})> _topTracks;
  late final List<String> _topGenres;

  static const _monthsRu = [
    'Январь', 'Февраль', 'Март', 'Апрель', 'Май', 'Июнь',
    'Июль', 'Август', 'Сентябрь', 'Октябрь', 'Ноябрь', 'Декабрь',
  ];

  @override
  void initState() {
    super.initState();
    _computeStats();
    _progCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 6))
      ..addStatusListener((st) {
        if (st == AnimationStatus.completed && mounted) {
          if (_slide < _slideCount - 1) {
            _goTo(_slide + 1);
          }
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _progCtrl.dispose();
    super.dispose();
  }

  void _computeStats() {
    final all = widget.store.historyEntries.where((e) => !e.skipped && (e.listenedSec >= 25 || (e.completed && e.listenedSec >= 10))).toList();
    final now = DateTime.now();
    final cutoff30 = now.millisecondsSinceEpoch - 30 * 86400000;
    final monthEntries = all.where((e) => e.playedAtMs >= cutoff30).toList();
    final used = monthEntries.length >= 3 ? monthEntries : all;
    _periodTitle = monthEntries.length >= 3 ? 'ИТОГИ · ${_monthsRu[(now.month - 1).clamp(0, 11)].toUpperCase()}' : 'ИТОГИ KODA';

    int totalSec = 0;
    final artistSec = <String, int>{};
    final artistPlays = <String, int>{};
    final artistCover = <String, String>{};
    final trackPlays = <String, int>{};
    final trackObj = <String, KodaTrack>{};
    final genreCounts = <String, int>{};
    int nightCount = 0;
    int morningCount = 0;
    int dayCount = 0;
    int eveningCount = 0;

    for (final e in used) {
      totalSec += e.listenedSec;
      final dt = DateTime.fromMillisecondsSinceEpoch(e.playedAtMs);
      if (dt.hour >= 23 || dt.hour < 5) {
        nightCount++;
      } else if (dt.hour < 12) {
        morningCount++;
      } else if (dt.hour < 18) {
        dayCount++;
      } else {
        eveningCount++;
      }
      final art = e.track.primaryArtist.trim();
      if (art.isNotEmpty) {
        artistSec[art] = (artistSec[art] ?? 0) + e.listenedSec;
        artistPlays[art] = (artistPlays[art] ?? 0) + 1;
        if (e.track.cover.startsWith('http')) artistCover.putIfAbsent(art, () => e.track.cover);
      }
      final tk = e.track.trackKey;
      trackPlays[tk] = (trackPlays[tk] ?? 0) + 1;
      trackObj[tk] = e.track;
      final g = e.track.genre.trim();
      if (g.isNotEmpty) genreCounts[g] = (genreCounts[g] ?? 0) + 1;
    }

    _totalMinutes = (totalSec / 60).round();
    _tracksCount = used.length;
    _uniqueArtists = artistSec.length;

    if (nightCount >= eveningCount && nightCount >= dayCount && nightCount >= morningCount) {
      _peakWindowLabel = 'Ночной слушатель';
    } else if (eveningCount >= dayCount && eveningCount >= morningCount) {
      _peakWindowLabel = 'Вечерний поток';
    } else if (morningCount >= dayCount) {
      _peakWindowLabel = 'Утренний старт';
    } else {
      _peakWindowLabel = 'Дневной ритм';
    }

    final sortedArts = artistSec.keys.toList()..sort((a, b) => (artistSec[b] ?? 0).compareTo(artistSec[a] ?? 0));
    if (sortedArts.isNotEmpty) {
      _topArtistName = sortedArts.first;
      _topArtistCover = widget.store.cachedArtistPic(_topArtistName) ?? artistCover[_topArtistName] ?? '';
      _topArtistMin = ((artistSec[_topArtistName] ?? 0) / 60).round();
      _topArtistPlays = artistPlays[_topArtistName] ?? 0;
    } else {
      _topArtistName = 'Твой фаворит';
      _topArtistCover = '';
      _topArtistMin = 0;
      _topArtistPlays = 0;
    }

    final sortedTracks = trackPlays.keys.toList()..sort((a, b) => (trackPlays[b] ?? 0).compareTo(trackPlays[a] ?? 0));
    _topTracks = sortedTracks.take(5).map((k) => (track: trackObj[k]!, plays: trackPlays[k] ?? 1)).toList();

    final sortedGenres = genreCounts.keys.toList()..sort((a, b) => (genreCounts[b] ?? 0).compareTo(genreCounts[a] ?? 0));
    _topGenres = sortedGenres.take(4).toList();
    _vibeLabel = _topGenres.isNotEmpty ? _topGenres.first : 'Свободный вкус';
  }

  void _goTo(int next) {
    final target = next.clamp(0, _slideCount - 1);
    widget.store.hapticSelection();
    setState(() => _slide = target);
    _progCtrl.forward(from: 0.0);
  }

  Future<void> _shareRecapCard() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    _progCtrl.stop();
    widget.store.hapticMedium();
    try {
      final boundary = _summaryCardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('No boundary');
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw StateError('PNG encode failed');
      final dir = await getTemporaryDirectory();
      final outFile = File('${dir.path}/koda_recap_${DateTime.now().millisecondsSinceEpoch}.png');
      await outFile.writeAsBytes(byteData.buffer.asUint8List(), flush: true);

      final text = 'Мой KODA Recap: $_totalMinutes мин · Главный артист: $_topArtistName · $_peakWindowLabel';
      final shared = await KodaSecureStorage.shareImageFile(outFile.path, text: text);
      if (!shared) {
        await Clipboard.setData(ClipboardData(text: text));
        widget.store.showToast('Итоги скопированы в буфер');
      }
    } catch (_) {
      widget.store.showToast('Не удалось сохранить карточку');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  List<Color> _bgForSlide(int s) {
    switch (s) {
      case 0:
        return const [Color(0xFF151926), Color(0xFF07080B)];
      case 1:
        return const [Color(0xFF231629), Color(0xFF09070D)];
      case 2:
        return const [Color(0xFF11211E), Color(0xFF06090A)];
      case 3:
        return const [Color(0xFF261D12), Color(0xFF090806)];
      default:
        return const [Color(0xFF14161D), Color(0xFF060608)];
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final topPad = MediaQuery.of(context).padding.top;
    final botPad = MediaQuery.of(context).padding.bottom;

    return Scaffold(
      backgroundColor: const Color(0xFF060608),
      body: GestureDetector(
        onLongPressStart: (_) => _progCtrl.stop(),
        onLongPressEnd: (_) => _progCtrl.forward(),
        onTapUp: (d) {
          final w = MediaQuery.of(context).size.width;
          if (d.localPosition.dx < w * 0.32) {
            if (_slide > 0) _goTo(_slide - 1);
          } else {
            if (_slide < _slideCount - 1) _goTo(_slide + 1);
          }
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 420),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: _bgForSlide(_slide),
            ),
          ),
          child: SafeArea(
            top: false,
            bottom: false,
            child: Padding(
              padding: EdgeInsets.fromLTRB(20, topPad + 12, 20, botPad + 20),
              child: Column(
                children: [
                  AnimatedBuilder(
                    animation: _progCtrl,
                    builder: (_, __) {
                      return Row(
                        children: List.generate(_slideCount, (i) {
                          final fill = i < _slide ? 1.0 : (i == _slide ? _progCtrl.value : 0.0);
                          return Expanded(
                            child: Container(
                              height: 3,
                              margin: EdgeInsets.only(right: i == _slideCount - 1 ? 0 : 5),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.20),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: fill.clamp(0.0, 1.0),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                ),
                              ),
                            ),
                          );
                        }),
                      );
                    },
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      const KodaLogoMark(size: 18, letterColor: Colors.white),
                      const SizedBox(width: 8),
                      Text(
                        _periodTitle,
                        style: KodaType.monoStyle(Colors.white70, size: 11, weight: FontWeight.w700, spacing: 1.8),
                      ),
                      const Spacer(),
                      KodaTapScale(
                        scale: 0.88,
                        onTap: () => Navigator.of(context).pop(),
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), shape: BoxShape.circle),
                          child: const Center(child: KodaVectorIcon(KodaIcon.close, size: 16, color: Colors.white)),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      child: _buildSlide(_slide, p),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSlide(int idx, KodaPalette p) {
    switch (idx) {
      case 0:
        return Column(
          key: const ValueKey(0),
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('ТВОЙ ЗВУК ЗА МЕСЯЦ', style: KodaType.monoStyle(p.lime, size: 11.5, weight: FontWeight.w700, spacing: 2.0)),
            const SizedBox(height: 14),
            Text(
              '$_totalMinutes',
              style: TextStyle(fontFamily: KodaType.display, fontSize: 72, fontWeight: FontWeight.w800, height: 1.0, color: Colors.white),
            ),
            Text(
              'минут музыки в KODA',
              style: KodaType.section(Colors.white.withValues(alpha: 0.78)).copyWith(fontSize: 22),
            ),
            const SizedBox(height: 28),
            Row(
              children: [
                _statPill('$_tracksCount', 'прослушиваний'),
                const SizedBox(width: 10),
                _statPill('$_uniqueArtists', 'артистов'),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
              ),
              child: Text('Твой ритм: $_peakWindowLabel', style: KodaType.title(Colors.white, size: 14.5)),
            ),
          ],
        );

      case 1:
        return Column(
          key: const ValueKey(1),
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('ГЛАВНЫЙ АРТИСТ', style: KodaType.monoStyle(p.lime, size: 11.5, weight: FontWeight.w700, spacing: 2.0)),
            const SizedBox(height: 22),
            Container(
              width: 184,
              height: 184,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white.withValues(alpha: 0.24), width: 2),
                boxShadow: [BoxShadow(color: p.lime.withValues(alpha: 0.24), blurRadius: 42)],
              ),
              child: ClipOval(
                child: _topArtistCover.startsWith('http')
                    ? KodaSmartImage(source: _topArtistCover, memCacheWidth: 420)
                    : Container(
                        color: Colors.white.withValues(alpha: 0.10),
                        child: Center(
                          child: Text(
                            _topArtistName.isNotEmpty ? _topArtistName[0].toUpperCase() : 'K',
                            style: const TextStyle(fontSize: 54, fontWeight: FontWeight.w800, color: Colors.white),
                          ),
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 24),
            Text(
              _topArtistName,
              textAlign: TextAlign.center,
              style: TextStyle(fontFamily: KodaType.display, fontSize: 32, fontWeight: FontWeight.w800, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text(
              '$_topArtistPlays прослушиваний · $_topArtistMin мин',
              style: KodaType.body(Colors.white70, size: 15),
            ),
          ],
        );

      case 2:
        return Column(
          key: const ValueKey(2),
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('ТОП-5 ТРЕКОВ', style: KodaType.monoStyle(p.lime, size: 11.5, weight: FontWeight.w700, spacing: 2.0)),
            const SizedBox(height: 16),
            if (_topTracks.isEmpty)
              Text('Послушай ещё пару треков — здесь появится твой хит-парад', style: KodaType.body(Colors.white70, size: 15))
            else
              ...List.generate(_topTracks.length, (i) {
                final item = _topTracks[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: KodaTapScale(
                    scale: 0.97,
                    onTap: () {
                      final list = _topTracks.map((e) => e.track).toList();
                      widget.store.playTracks(list, i, contextLabel: 'KODA Recap');
                    },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                      ),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 24,
                            child: Text('#${i + 1}', style: KodaType.monoStyle(i == 0 ? p.lime : Colors.white54, size: 13, weight: FontWeight.w700)),
                          ),
                          KodaCoverArt(url: item.track.cover, size: 42, radius: 9),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.track.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(Colors.white, size: 14)),
                                Text(item.track.primaryArtist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(Colors.white60, size: 12)),
                              ],
                            ),
                          ),
                          Text('${item.plays}×', style: KodaType.monoStyle(Colors.white70, size: 12, weight: FontWeight.w700)),
                        ],
                      ),
                    ),
                  ),
                );
              }),
          ],
        );

      case 3:
        return Column(
          key: const ValueKey(3),
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text('ОТТЕНОК ВКУСА', style: KodaType.monoStyle(p.lime, size: 11.5, weight: FontWeight.w700, spacing: 2.0)),
            const SizedBox(height: 16),
            Text(
              _vibeLabel,
              style: TextStyle(fontFamily: KodaType.display, fontSize: 40, fontWeight: FontWeight.w800, height: 1.08, color: Colors.white),
            ),
            const SizedBox(height: 10),
            Text(
              'Главное настроение твоей медиатеки в этом месяце.',
              style: KodaType.body(Colors.white70, size: 15),
            ),
            const SizedBox(height: 24),
            if (_topGenres.isNotEmpty)
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _topGenres.map((g) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                    ),
                    child: Text(g, style: KodaType.caption(Colors.white, size: 13, weight: FontWeight.w600)),
                  );
                }).toList(),
              ),
          ],
        );

      default:
        return Column(
          key: const ValueKey(4),
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            RepaintBoundary(
              key: _summaryCardKey,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF1A1E2B), Color(0xFF0A0B0F)],
                  ),
                  borderRadius: BorderRadius.circular(26),
                  border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        const KodaLogoMark(size: 18, letterColor: Colors.white),
                        const SizedBox(width: 8),
                        Text('KODA RECAP', style: KodaType.monoStyle(Colors.white70, size: 11, weight: FontWeight.w700, spacing: 2.2)),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Row(
                      children: [
                        if (_topArtistCover.startsWith('http'))
                          Padding(
                            padding: const EdgeInsets.only(right: 14),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(14),
                              child: SizedBox(
                                width: 64,
                                height: 64,
                                child: KodaSmartImage(source: _topArtistCover, memCacheWidth: 200),
                              ),
                            ),
                          ),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('АРТИСТ #1', style: KodaType.monoStyle(p.lime, size: 10, weight: FontWeight.w700, spacing: 1.4)),
                              const SizedBox(height: 2),
                              Text(_topArtistName, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.section(Colors.white).copyWith(fontSize: 22)),
                              Text('$_totalMinutes мин · $_peakWindowLabel', style: KodaType.caption(Colors.white60, size: 12.5)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (_topTracks.isNotEmpty) ...[
                      const SizedBox(height: 18),
                      Divider(height: 1, color: Colors.white.withValues(alpha: 0.12)),
                      const SizedBox(height: 14),
                      Text('ГЛАВНЫЕ ТРЕКИ', style: KodaType.monoStyle(Colors.white54, size: 10, weight: FontWeight.w700, spacing: 1.4)),
                      const SizedBox(height: 8),
                      ...List.generate(_topTracks.take(3).length, (i) {
                        final t = _topTracks[i].track;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text(
                            '${i + 1}. ${t.primaryArtist} — ${t.title}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KodaType.body(Colors.white.withValues(alpha: 0.90), size: 13.5, weight: FontWeight.w600),
                          ),
                        );
                      }),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            KodaTapScale(
              scale: 0.96,
              onTap: _exporting ? null : _shareRecapCard,
              child: Container(
                width: double.infinity,
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16)),
                child: _exporting
                    ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                    : const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          KodaVectorIcon(KodaIcon.share, size: 17, color: Colors.black),
                          SizedBox(width: 8),
                          Text('Поделиться итогами', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black)),
                        ],
                      ),
              ),
            ),
          ],
        );
    }
  }

  Widget _statPill(String value, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: KodaType.section(Colors.white).copyWith(fontSize: 24)),
            const SizedBox(height: 2),
            Text(label, style: KodaType.caption(Colors.white60, size: 12)),
          ],
        ),
      ),
    );
  }
}
