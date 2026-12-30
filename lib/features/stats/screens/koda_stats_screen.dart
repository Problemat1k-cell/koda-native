import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import 'koda_recap_screen.dart';

class KodaStatsScreen extends StatefulWidget {
  final KodaStore store;
  final void Function(String artistName, String picture)? onOpenArtist;

  const KodaStatsScreen({
    super.key,
    required this.store,
    this.onOpenArtist,
  });

  @override
  State<KodaStatsScreen> createState() => _KodaStatsScreenState();
}

class _KodaStatsScreenState extends State<KodaStatsScreen> {
  String _period = 'week'; // 'week' | 'month' | 'year' | 'all'
  bool _byTime = true;

  static const _periods = [
    ('week', 'Неделя'),
    ('month', 'Месяц'),
    ('year', 'Год'),
    ('all', 'Всё'),
  ];

  static const _weekDaysRu = ['Пн', 'Вт', 'Ср', 'Чт', 'Пт', 'Сб', 'Вс'];

  /// Strictly filters to genuine listens (>= 25s, never skipped, never fake 3-minute fallbacks!)
  List<KodaHistoryEntry> _filteredGenuineEntries(List<KodaHistoryEntry> all) {
    final genuine = all.where((e) {
      if (e.skipped) return false;
      if (e.listenedSec >= 25) return true;
      return e.completed && e.listenedSec >= 10;
    });
    if (_period == 'all') return genuine.toList();
    final now = DateTime.now().millisecondsSinceEpoch;
    final days = _period == 'week' ? 7 : (_period == 'month' ? 30 : 365);
    final cutoff = now - days * 86400000;
    return genuine.where((e) => e.playedAtMs >= cutoff).toList();
  }

  String _formatTotalTime(int totalSec) {
    if (totalSec <= 0) return '0 мин';
    if (totalSec < 60) return '$totalSec сек';
    final hrs = totalSec ~/ 3600;
    final mins = (totalSec % 3600) ~/ 60;
    if (hrs > 0) return '$hrs ч $mins мин';
    return '$mins мин';
  }

  void _confirmClearStats(KodaPalette p) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Сбросить статистику?', style: KodaType.title(p.text, size: 17, weight: FontWeight.w700)),
        content: Text(
          'История прослушиваний на этом устройстве будет очищена. Лайки и плейлисты останутся на месте.',
          style: KodaType.body(p.text2, size: 13.5),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Отмена', style: KodaType.caption(p.text2, size: 14)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              widget.store.clearListeningHistory();
            },
            child: Text('Очистить', style: KodaType.caption(p.danger, size: 14, weight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final p = KodaPalette.of(context);
        final store = widget.store;
        final entries = _filteredGenuineEntries(store.historyEntries);

        int totalSec = 0;
        final artistSec = <String, int>{};
        final artistCount = <String, int>{};
        final artistCover = <String, String>{};
        final trackCount = <String, int>{};
        final trackMap = <String, KodaTrack>{};

        for (final e in entries) {
          final dur = e.listenedSec; // Strictly actual listened seconds — NEVER fabricated!
          totalSec += dur;
          final art = e.track.primaryArtist;
          if (art.isNotEmpty) {
            artistSec[art] = (artistSec[art] ?? 0) + dur;
            artistCount[art] = (artistCount[art] ?? 0) + 1;
            if (e.track.cover.startsWith('http')) artistCover.putIfAbsent(art, () => e.track.cover);
          }
          final tk = e.track.trackKey;
          trackCount[tk] = (trackCount[tk] ?? 0) + 1;
          trackMap[tk] = e.track;
        }

        final rankedArtists = artistCount.keys.toList()
          ..sort((a, b) => _byTime
              ? (artistSec[b] ?? 0).compareTo(artistSec[a] ?? 0)
              : (artistCount[b] ?? 0).compareTo(artistCount[a] ?? 0));

        final rankedTracks = trackCount.keys.toList()
          ..sort((a, b) => (trackCount[b] ?? 0).compareTo(trackCount[a] ?? 0));

        final topArtist = rankedArtists.isNotEmpty ? rankedArtists.first : null;
        final topTrack = rankedTracks.isNotEmpty ? trackMap[rankedTracks.first] : null;

        final nowDt = DateTime.now();
        final todayStart = DateTime(nowDt.year, nowDt.month, nowDt.day);
        final barLabels = <String>[];
        final barValues = <double>[];

        if (_period == 'week') {
          for (int i = 6; i >= 0; i--) {
            final day = todayStart.subtract(Duration(days: i));
            final dayStartMs = day.millisecondsSinceEpoch;
            final dayEndMs = day.add(const Duration(days: 1)).millisecondsSinceEpoch;
            double val = 0;
            for (final e in entries) {
              if (e.playedAtMs >= dayStartMs && e.playedAtMs < dayEndMs) {
                val += _byTime ? (e.listenedSec / 60.0) : 1.0;
              }
            }
            barLabels.add(_weekDaysRu[(day.weekday - 1).clamp(0, 6)]);
            barValues.add(val);
          }
        } else {
          const bucketCount = 7;
          final spanDays = _period == 'month' ? 28 : (_period == 'year' ? 350 : 70);
          final stepDays = (spanDays / bucketCount).round();
          for (int i = bucketCount - 1; i >= 0; i--) {
            final endDt = todayStart.add(const Duration(days: 1)).subtract(Duration(days: i * stepDays));
            final startDt = endDt.subtract(Duration(days: stepDays));
            final sMs = startDt.millisecondsSinceEpoch;
            final eMs = endDt.millisecondsSinceEpoch;
            double val = 0;
            for (final e in entries) {
              if (e.playedAtMs >= sMs && e.playedAtMs < eMs) {
                val += _byTime ? (e.listenedSec / 60.0) : 1.0;
              }
            }
            barLabels.add('${startDt.day}.${startDt.month.toString().padLeft(2, '0')}');
            barValues.add(val);
          }
        }
        final maxBar = barValues.fold<double>(1.0, math.max);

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
            title: Text('Статистика', style: KodaType.title(p.text, size: 18, weight: FontWeight.w700)),
            actions: [
              if (store.historyEntries.isNotEmpty)
                IconButton(
                  onPressed: () => _confirmClearStats(p),
                  icon: KodaVectorIcon(KodaIcon.trash, size: 18, color: p.text2),
                ),
            ],
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 56),
            children: [
              // KODA Recap Monthly Stories Hero Banner
              if (store.historyEntries.isNotEmpty) ...[
                KodaTapScale(
                  scale: 0.97,
                  onTap: () {
                    store.hapticMedium();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => KodaRecapScreen(store: store)),
                    );
                  },
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          p.lime.withValues(alpha: 0.22),
                          p.surface2,
                        ],
                      ),
                      borderRadius: BorderRadius.circular(22),
                      border: Border.all(color: p.lime.withValues(alpha: 0.40), width: 0.9),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle),
                          child: Center(child: KodaVectorIcon(KodaIcon.sparkles, size: 20, color: p.onLime)),
                        ),
                        const SizedBox(width: 13),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'KODA Recap · ${store.currentRecapPeriod.monthLabel}',
                                style: KodaType.title(p.text, size: 15, weight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                store.currentRecapPeriod.isEndOfMonthReady
                                    ? 'Итоги месяца готовы · открыть с твоим саундтреком'
                                    : 'Итоги соберутся в конце месяца (через ${store.currentRecapPeriod.daysUntilReady} дн.) · превью',
                                style: KodaType.caption(p.text2, size: 12),
                              ),
                            ],
                          ),
                        ),
                        KodaVectorIcon(KodaIcon.chevronRight, size: 18, color: p.lime),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 14),
              ],

              // Balanced 4-Way Period Bar (Zero edge clipping!)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: p.border, width: 0.8),
                ),
                child: Row(
                  children: _periods.map((item) {
                    final (id, label) = item;
                    return _segBtn(p, label, _period == id, () => setState(() => _period = id));
                  }).toList(),
                ),
              ),
              const SizedBox(height: 10),

              // Metric Toggle (Время | Треки)
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: p.border, width: 0.8),
                ),
                child: Row(
                  children: [
                    _segBtn(p, 'Время', _byTime, () => setState(() => _byTime = true)),
                    _segBtn(p, 'Треки', !_byTime, () => setState(() => _byTime = false)),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Activity Bar Chart Card
              KodaCard(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _byTime ? 'Честное время (от 25 сек)' : 'Прослушано треков',
                              style: KodaType.caption(p.text2, size: 12),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              _byTime ? _formatTotalTime(totalSec) : pluralTracksRu(entries.length),
                              style: KodaType.heroDisplay(p.text).copyWith(fontSize: 26),
                            ),
                          ],
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                          decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(999)),
                          child: Text('${artistCount.length} арт.', style: KodaType.monoStyle(p.lime, size: 11, weight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      height: 124,
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: List.generate(barLabels.length, (i) {
                          final v = barValues[i];
                          final frac = (v / maxBar).clamp(0.0, 1.0);
                          final isPeak = v > 0 && v >= maxBar * 0.96;
                          return Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.end,
                              children: [
                                if (v > 0)
                                  Text(
                                    v >= 1 ? '${v.round()}' : '<1',
                                    style: KodaType.monoStyle(isPeak ? p.lime : p.text3, size: 9.5, weight: FontWeight.w600),
                                  ),
                                const SizedBox(height: 4),
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 240),
                                  curve: Curves.easeOutCubic,
                                  width: 22,
                                  height: (84 * frac).clamp(6.0, 84.0),
                                  decoration: BoxDecoration(
                                    color: isPeak ? p.lime : (v > 0 ? p.accent.withValues(alpha: 0.72) : p.surface2),
                                    borderRadius: BorderRadius.circular(7),
                                  ),
                                ),
                                const SizedBox(height: 7),
                                Text(barLabels[i], maxLines: 1, style: KodaType.monoStyle(p.text3, size: 9.5)),
                              ],
                            ),
                          );
                        }),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              if (entries.isEmpty)
                KodaCard(
                  padding: const EdgeInsets.all(18),
                  child: Row(
                    children: [
                      Container(
                        width: 40,
                        height: 40,
                        decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle),
                        child: Center(child: KodaVectorIcon(KodaIcon.chartBar, size: 19, color: p.lime)),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Пролистанные треки не засчитываются. Послушайте треки дольше 25 секунд — здесь соберётся честная статистика.',
                          style: KodaType.body(p.text2, size: 13),
                        ),
                      ),
                    ],
                  ),
                )
              else ...[
                // Highlight Cards
                Row(
                  children: [
                    Expanded(
                      child: KodaCard(
                        padding: const EdgeInsets.all(14),
                        onTap: topArtist == null
                            ? null
                            : () => widget.onOpenArtist?.call(
                                  topArtist,
                                  store.cachedArtistPic(topArtist) ?? artistCover[topArtist] ?? '',
                                ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Чаще всех', style: KodaType.caption(p.text2, size: 11.5)),
                            const SizedBox(height: 10),
                            if (topArtist != null) ...[
                              KodaCoverArt(
                                url: store.cachedArtistPic(topArtist) ?? artistCover[topArtist] ?? '',
                                size: 56,
                                radius: 28,
                                fallbackArtist: topArtist,
                              ),
                              const SizedBox(height: 10),
                              Text(topArtist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15, weight: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text(
                                _byTime
                                    ? _formatTotalTime(artistSec[topArtist] ?? 0)
                                    : pluralTracksRu(artistCount[topArtist] ?? 0),
                                style: KodaType.monoStyle(p.lime, size: 11, weight: FontWeight.w700),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: KodaCard(
                        padding: const EdgeInsets.all(14),
                        onTap: topTrack == null ? null : () => store.playTracks([topTrack], 0, contextLabel: 'Топ трек'),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Чаще всего', style: KodaType.caption(p.text2, size: 11.5)),
                            const SizedBox(height: 10),
                            if (topTrack != null) ...[
                              KodaCoverArt(
                                url: topTrack.cover,
                                size: 56,
                                radius: 12,
                                fallbackArtist: topTrack.primaryArtist,
                                fallbackTitle: topTrack.title,
                              ),
                              const SizedBox(height: 10),
                              Text(topTrack.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15, weight: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text(
                                '${trackCount[topTrack.trackKey] ?? 1} просл. · ${topTrack.primaryArtist}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: KodaType.caption(p.text2, size: 11.5),
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ],
                ),

                if (rankedArtists.isNotEmpty) ...[
                  const SizedBox(height: 24),
                  const KodaSectionHeader(title: 'Топ исполнителей'),
                  const SizedBox(height: 10),
                  KodaCard(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    child: Column(
                      children: List.generate(math.min(8, rankedArtists.length), (idx) {
                        final art = rankedArtists[idx];
                        final cov = store.cachedArtistPic(art) ?? artistCover[art] ?? '';
                        final sub = _byTime
                            ? _formatTotalTime(artistSec[art] ?? 0)
                            : pluralTracksRu(artistCount[art] ?? 0);
                        return Column(
                          children: [
                            KodaTapScale(
                              scale: 0.985,
                              onTap: () => widget.onOpenArtist?.call(art, cov),
                              child: Padding(
                                padding: const EdgeInsets.symmetric(vertical: 8),
                                child: Row(
                                  children: [
                                    SizedBox(
                                      width: 22,
                                      child: Text('${idx + 1}', style: KodaType.monoStyle(idx == 0 ? p.lime : p.text3, size: 12, weight: FontWeight.w700)),
                                    ),
                                    const SizedBox(width: 8),
                                    KodaCoverArt(url: cov, size: 42, radius: 21, fallbackArtist: art),
                                    const SizedBox(width: 12),
                                    Expanded(child: Text(art, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5))),
                                    Text(sub, style: KodaType.monoStyle(p.text2, size: 11.5)),
                                  ],
                                ),
                              ),
                            ),
                            if (idx < math.min(8, rankedArtists.length) - 1) Divider(height: 1, color: p.border),
                          ],
                        );
                      }),
                    ),
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _segBtn(KodaPalette p, String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: KodaTapScale(
        scale: 0.96,
        onTap: () {
          widget.store.hapticSelection();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? p.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontFamily: KodaType.display,
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                  color: active ? p.onAccent : p.text2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
