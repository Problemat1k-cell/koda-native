import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_logo.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../core/ui/koda_wave_ribbon.dart';
import '../../../data/models/koda_models.dart';
import '../../../data/services/koda_secure_storage.dart';
import '../../../state/koda_store.dart';

/// KODA v6.7 Editorial Cinema Recap v5:
/// Warm, soulful, cohesive Apple-Replay × Vinyl-Magazine aesthetic built directly from
/// your real album artwork, smooth typography, and a clean Collectible Summary Card (zero overlapping dots!).
class KodaRecapScreen extends StatefulWidget {
  final KodaStore store;
  final bool initialYearMode;

  const KodaRecapScreen({
    super.key,
    required this.store,
    this.initialYearMode = false,
  });

  @override
  State<KodaRecapScreen> createState() => _KodaRecapScreenState();
}

class _KodaRecapScreenState extends State<KodaRecapScreen> with TickerProviderStateMixin {
  static const int _slideCount = 5;
  final GlobalKey _summaryCardKey = GlobalKey();
  late final AnimationController _progCtrl;
  late final AnimationController _vinylSpinCtrl;
  int _slide = 0;
  bool _yearMode = false;
  bool _exporting = false;

  String _periodLabel = 'Декабрь';
  String _periodCaption = 'ИТОГИ МЕСЯЦА';
  int _totalMinutes = 0;
  int _avgMinPerDay = 0;
  int _tracksCount = 0;
  int _uniqueArtists = 0;
  List<int> _rhythmCounts = const [0, 0, 0, 0];
  String _peakWindowLabel = 'Вечерний поток';
  String _soulfulLine = 'Музыка шла с тобой в такт каждый день.';
  String _topArtistName = 'Твой фаворит';
  String _topArtistCover = '';
  int _topArtistMin = 0;
  int _topArtistPlays = 0;
  int _topArtistSharePct = 0;
  KodaTrack? _topArtistBestTrack;
  List<({KodaTrack track, int plays})> _topTracks = const [];
  List<({String name, int pct})> _topGenres = const [];
  String _personaTitle = 'Куратор атмосферы';
  String _personaSubtitle = '';

  // Refined Editorial Cinema Tints (deep velvet, warm amber, twilight indigo, burgundy rose, obsidian gold)
  static const _cinematicTints = [
    (Color(0xFF1F2B28), Color(0xFFD9F99D)), // 0: Deep Pine + Soft Warm Lime
    (Color(0xFF2B1C2E), Color(0xFFF9A8D4)), // 1: Velvet Plum + Rose Gold
    (Color(0xFF162238), Color(0xFF7DD3FC)), // 2: Midnight Indigo + Ice Silver
    (Color(0xFF2E1E19), Color(0xFFFDBA74)), // 3: Warm Espresso + Sunset Amber
    (Color(0xFF181A24), Color(0xFFE2E8F0)), // 4: Obsidian Slate + Platinum
  ];

  @override
  void initState() {
    super.initState();
    _yearMode = widget.initialYearMode;
    _computeStats();
    _startRecapSoundtrack();
    _vinylSpinCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 12))..repeat();
    _progCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 7))
      ..addStatusListener((st) {
        if (st == AnimationStatus.completed && mounted && _slide < _slideCount - 1) {
          _goTo(_slide + 1);
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _progCtrl.dispose();
    _vinylSpinCtrl.dispose();
    super.dispose();
  }

  void _startRecapSoundtrack() {
    if (_topTracks.isEmpty) return;
    final soundtrack = _topTracks.map((e) => e.track).toList();
    final cur = widget.store.currentTrack;
    final already = widget.store.isPlaying && cur != null && soundtrack.any((t) => t.trackKey == cur.trackKey);
    if (!already) {
      Future<void>.microtask(() {
        if (mounted) widget.store.playTracks(soundtrack, 0, contextLabel: 'Итоги · $_periodLabel');
      });
    }
  }

  void _switchMode(bool toYear) {
    if (_yearMode == toYear) return;
    widget.store.hapticSelection();
    setState(() {
      _yearMode = toYear;
      _slide = 0;
      _computeStats();
    });
    _progCtrl.forward(from: 0.0);
  }

  void _computeStats() {
    final all = widget.store.historyEntries
        .where((e) => !e.skipped && (e.listenedSec >= 25 || (e.completed && e.listenedSec >= 10)))
        .toList();
    final now = DateTime.now();
    final period = widget.store.currentRecapPeriod;

    List<KodaHistoryEntry> used;
    if (_yearMode) {
      final yStart = DateTime(now.year, 1, 1).millisecondsSinceEpoch;
      final yearEntries = all.where((e) => e.playedAtMs >= yStart).toList();
      used = yearEntries.length >= 3 ? yearEntries : all;
      _periodLabel = '${now.year}';
      _periodCaption = 'ИТОГИ ГОДА ${now.year}';
    } else {
      final startMs = DateTime(period.year, period.month, 1).millisecondsSinceEpoch;
      final endMs = DateTime(period.year, period.month + 1, 1).millisecondsSinceEpoch;
      final monthEntries = all.where((e) => e.playedAtMs >= startMs && e.playedAtMs < endMs).toList();
      used = monthEntries.length >= 3 ? monthEntries : all;
      _periodLabel = period.monthLabel;
      _periodCaption = 'ИТОГИ · ${period.monthLabel.toUpperCase()}';
    }

    int totalSec = 0;
    final activeDays = <String>{};
    final artistSec = <String, int>{};
    final artistPlays = <String, int>{};
    final artistCover = <String, String>{};
    final artistTrackPlays = <String, Map<String, int>>{};
    final trackPlays = <String, int>{};
    final trackObj = <String, KodaTrack>{};
    final genreCounts = <String, int>{};
    int morning = 0, day = 0, evening = 0, night = 0;

    for (final e in used) {
      totalSec += e.listenedSec;
      final dt = DateTime.fromMillisecondsSinceEpoch(e.playedAtMs);
      activeDays.add('${dt.year}-${dt.month}-${dt.day}');
      if (dt.hour >= 23 || dt.hour < 5) {
        night++;
      } else if (dt.hour < 12) {
        morning++;
      } else if (dt.hour < 18) {
        day++;
      } else {
        evening++;
      }
      final art = e.track.primaryArtist.trim();
      final tk = e.track.trackKey;
      trackPlays[tk] = (trackPlays[tk] ?? 0) + 1;
      trackObj[tk] = e.track;
      if (art.isNotEmpty) {
        artistSec[art] = (artistSec[art] ?? 0) + e.listenedSec;
        artistPlays[art] = (artistPlays[art] ?? 0) + 1;
        if (e.track.cover.startsWith('http')) artistCover.putIfAbsent(art, () => e.track.cover);
        artistTrackPlays.putIfAbsent(art, () => <String, int>{});
        artistTrackPlays[art]![tk] = (artistTrackPlays[art]![tk] ?? 0) + 1;
      }
      final g = e.track.genre.trim();
      if (g.isNotEmpty) genreCounts[g] = (genreCounts[g] ?? 0) + 1;
    }

    _totalMinutes = (totalSec / 60).round();
    _avgMinPerDay = activeDays.isEmpty ? 0 : (_totalMinutes / activeDays.length).round().clamp(1, 1440).toInt();
    _tracksCount = used.length;
    _uniqueArtists = artistSec.length;
    _rhythmCounts = [morning, day, evening, night];

    if (night >= evening && night >= day && night >= morning) {
      _peakWindowLabel = 'После полуночи';
      _soulfulLine = 'Твоя музыка просыпалась, когда город уже засыпал.';
    } else if (evening >= day && evening >= morning) {
      _peakWindowLabel = 'Вечерний свет';
      _soulfulLine = 'Самые тёплые треки звучали на закате и под вечерние огни.';
    } else if (morning >= day) {
      _peakWindowLabel = 'Утренний старт';
      _soulfulLine = 'Каждый день начинался с правильного ритма в наушниках.';
    } else {
      _peakWindowLabel = 'Дневной поток';
      _soulfulLine = 'Музыка держала твой темп и настроение весь день напролёт.';
    }

    final sortedArts = artistSec.keys.toList()..sort((a, b) => (artistSec[b] ?? 0).compareTo(artistSec[a] ?? 0));
    if (sortedArts.isNotEmpty) {
      _topArtistName = sortedArts.first;
      _topArtistCover = widget.store.cachedArtistPic(_topArtistName) ?? artistCover[_topArtistName] ?? '';
      final topSec = artistSec[_topArtistName] ?? 0;
      _topArtistMin = (topSec / 60).round();
      _topArtistPlays = artistPlays[_topArtistName] ?? 0;
      _topArtistSharePct = totalSec > 0 ? ((topSec / totalSec) * 100).round().clamp(1, 100).toInt() : 0;
      final tMap = artistTrackPlays[_topArtistName];
      if (tMap != null && tMap.isNotEmpty) {
        final bestTk = tMap.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
        _topArtistBestTrack = trackObj[bestTk];
      } else {
        _topArtistBestTrack = null;
      }
    } else {
      _topArtistName = 'Твой фаворит';
      _topArtistCover = '';
      _topArtistMin = 0;
      _topArtistPlays = 0;
      _topArtistSharePct = 0;
      _topArtistBestTrack = null;
    }

    final sortedTracks = trackPlays.keys.toList()..sort((a, b) => (trackPlays[b] ?? 0).compareTo(trackPlays[a] ?? 0));
    _topTracks = sortedTracks.take(5).map((k) => (track: trackObj[k]!, plays: trackPlays[k] ?? 1)).toList();

    final genreTotal = genreCounts.values.fold<int>(0, (a, b) => a + b);
    final sortedGenres = genreCounts.keys.toList()..sort((a, b) => (genreCounts[b] ?? 0).compareTo(genreCounts[a] ?? 0));
    _topGenres = sortedGenres.take(4).map((g) {
      final pct = genreTotal > 0 ? (((genreCounts[g] ?? 0) / genreTotal) * 100).round().clamp(5, 100).toInt() : 25;
      return (name: g, pct: pct);
    }).toList();

    final diversity = _tracksCount > 0 ? (_uniqueArtists / _tracksCount) : 0.0;
    if (night >= evening && night > 0) {
      _personaTitle = 'Ночной архитектор';
      _personaSubtitle = 'Ты ищешь в треках глубину и послевкусие, а не просто фоновый шум.';
    } else if (diversity >= 0.62) {
      _personaTitle = 'Искатель редкого звука';
      _personaSubtitle = 'Десятки разных артистов — тебе важно открывать новое и ловить свежий вайб.';
    } else if (_topArtistSharePct >= 25) {
      _personaTitle = 'Верный слушатель';
      _personaSubtitle = 'Если артист попал в сердце — он остаётся на повторе до последнего аккорда.';
    } else {
      _personaTitle = 'Куратор атмосферы';
      _personaSubtitle = 'Тонкий баланс между проверенной классикой и неожиданными находками.';
    }
  }

  void _goTo(int next) {
    final target = next.clamp(0, _slideCount - 1).toInt();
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

      final text = 'Мои итоги KODA ($_periodLabel): $_totalMinutes мин · Артист #1: $_topArtistName';
      final shared = await KodaSecureStorage.shareImageFile(outFile.path, text: text);
      if (!shared) {
        await Clipboard.setData(ClipboardData(text: text));
        widget.store.showToast('Итоги скопированы в буфер');
      }
    } catch (_) {
      widget.store.showToast('Не удалось сохранить открытку');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  String _backdropCover(int s) {
    if (s == 1 && _topArtistCover.startsWith('http')) return _topArtistCover;
    if (_topTracks.isNotEmpty) {
      final idx = s.clamp(0, _topTracks.length - 1).toInt();
      if (_topTracks[idx].track.cover.startsWith('http')) return _topTracks[idx].track.cover;
      if (_topTracks.first.track.cover.startsWith('http')) return _topTracks.first.track.cover;
    }
    return _topArtistCover;
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final botPad = MediaQuery.of(context).padding.bottom;
    final (baseTone, highlight) = _cinematicTints[_slide.clamp(0, _cinematicTints.length - 1).toInt()];
    final bgImg = _backdropCover(_slide);

    return Scaffold(
      backgroundColor: const Color(0xFF07080B),
      body: GestureDetector(
        onLongPressStart: (_) => _progCtrl.stop(),
        onLongPressEnd: (_) => _progCtrl.forward(),
        onTapUp: (d) {
          final w = MediaQuery.of(context).size.width;
          if (d.localPosition.dx < w * 0.30) {
            if (_slide > 0) _goTo(_slide - 1);
          } else {
            if (_slide < _slideCount - 1) _goTo(_slide + 1);
          }
        },
        child: Stack(
          fit: StackFit.expand,
          children: [
            // 1. Deep Atmospheric Blurred Artwork Canvas (real emotion & color depth!)
            AnimatedContainer(
              duration: const Duration(milliseconds: 620),
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: _slide.isEven ? const Alignment(-0.4, -0.55) : const Alignment(0.45, -0.45),
                  radius: 1.35,
                  colors: [baseTone, const Color(0xFF090A0F), const Color(0xFF050608)],
                ),
              ),
            ),
            if (bgImg.startsWith('http'))
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 600),
                child: SizedBox.expand(
                  key: ValueKey('cinema_$bgImg'),
                  child: Opacity(
                    opacity: 0.38,
                    child: ImageFiltered(
                      imageFilter: ui.ImageFilter.blur(sigmaX: 54, sigmaY: 54),
                      child: CachedNetworkImage(
                        imageUrl: kodaResolveImageUrl(bgImg),
                        httpHeaders: kKodaImageHeaders,
                        fit: BoxFit.cover,
                        memCacheWidth: 160,
                        errorWidget: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              ),
            // Cinema Vignette Scrim
            IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.42),
                      Colors.black.withValues(alpha: 0.18),
                      Colors.black.withValues(alpha: 0.72),
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),

            // 2. Story Progress + Controls + Active Chapter
            SafeArea(
              top: false,
              bottom: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(22, topPad + 10, 22, botPad + 20),
                child: Column(
                  children: [
                    AnimatedBuilder(
                      animation: _progCtrl,
                      builder: (_, __) => Row(
                        children: List.generate(_slideCount, (i) {
                          final fill = i < _slide ? 1.0 : (i == _slide ? _progCtrl.value : 0.0);
                          return Expanded(
                            child: Container(
                              height: 2.6,
                              margin: EdgeInsets.only(right: i == _slideCount - 1 ? 0 : 5),
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(999)),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: fill.clamp(0.0, 1.0).toDouble(),
                                child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(999))),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      children: [
                        const KodaLogoMark(size: 17, letterColor: Colors.white, dotColor: Colors.white),
                        const SizedBox(width: 10),
                        Container(
                          padding: const EdgeInsets.all(2.5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.09),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 0.7),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _modeBtn('Месяц', !_yearMode, () => _switchMode(false)),
                              _modeBtn('${DateTime.now().year}', _yearMode, () => _switchMode(true)),
                            ],
                          ),
                        ),
                        const Spacer(),
                        AnimatedBuilder(
                          animation: widget.store,
                          builder: (_, __) {
                            final cur = widget.store.currentTrack;
                            if (cur == null) return const SizedBox.shrink();
                            return KodaTapScale(
                              scale: 0.92,
                              onTap: widget.store.togglePlayPause,
                              child: Container(
                                height: 30,
                                constraints: const BoxConstraints(maxWidth: 118),
                                padding: const EdgeInsets.symmetric(horizontal: 10),
                                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.10), borderRadius: BorderRadius.circular(999)),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    KodaMiniWaveBars(playing: widget.store.isPlaying, color: highlight, height: 10),
                                    const SizedBox(width: 6),
                                    Flexible(child: Text(cur.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(Colors.white, size: 10.5, weight: FontWeight.w600))),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
                        const SizedBox(width: 8),
                        KodaTapScale(
                          scale: 0.88,
                          onTap: () => Navigator.of(context).pop(),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.10), shape: BoxShape.circle),
                            child: const Center(child: KodaVectorIcon(KodaIcon.close, size: 15, color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 380),
                        switchInCurve: Curves.easeOutCubic,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(begin: const Offset(0, 0.03), end: Offset.zero).animate(anim),
                            child: child,
                          ),
                        ),
                        child: switch (_slide) {
                          0 => _buildChapter0Time(highlight),
                          1 => _buildChapter1Artist(highlight),
                          2 => _buildChapter2HitTrack(highlight),
                          3 => _buildChapter3TopFive(highlight),
                          _ => _buildChapter4Postcard(highlight, baseTone),
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeBtn(String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4),
        decoration: BoxDecoration(color: active ? Colors.white : Colors.transparent, borderRadius: BorderRadius.circular(999)),
        child: Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: active ? Colors.black : Colors.white70)),
      ),
    );
  }

  /// CHAPTER 0: Poetic Time & Daily Flow
  Widget _buildChapter0Time(Color hi) {
    const labels = ['Утро', 'День', 'Вечер', 'Ночь'];
    final hours = _totalMinutes ~/ 60;
    final remMin = _totalMinutes % 60;
    final subTime = hours >= 1 ? '$hours ч $remMin мин вместе с музыкой' : 'В ритме любимых треков';

    return Column(
      key: ValueKey('c0_$_yearMode'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Spacer(),
        Text(_periodCaption, style: KodaType.monoStyle(hi, size: 11, weight: FontWeight.w700, spacing: 2.2)),
        const SizedBox(height: 10),
        Text(
          _soulfulLine,
          style: TextStyle(fontFamily: KodaType.display, fontSize: 25, fontWeight: FontWeight.w700, height: 1.22, color: Colors.white),
        ),
        const SizedBox(height: 22),
        TweenAnimationBuilder<double>(
          key: ValueKey('min_${_yearMode}_$_totalMinutes'),
          tween: Tween(begin: 0, end: _totalMinutes.toDouble()),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (_, val, __) => FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  '${val.round()}',
                  style: TextStyle(fontFamily: KodaType.display, fontSize: 92, fontWeight: FontWeight.w800, height: 0.90, letterSpacing: -4.0, color: Colors.white),
                ),
                const SizedBox(width: 10),
                Text('минут', style: TextStyle(fontFamily: KodaType.display, fontSize: 24, fontWeight: FontWeight.w600, color: hi)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(subTime, style: KodaType.body(Colors.white60, size: 13.5)),
        const SizedBox(height: 20),
        Row(
          children: [
            _glassMetric('$_tracksCount', 'прослушиваний'),
            const SizedBox(width: 8),
            _glassMetric('$_uniqueArtists', 'артистов'),
            const SizedBox(width: 8),
            _glassMetric('~$_avgMinPerDayм', 'в день'),
          ],
        ),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 13),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.06),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.11), width: 0.8),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Text('КОГДА ТЫ СЛУШАЛ', style: KodaType.monoStyle(Colors.white54, size: 9.5, weight: FontWeight.w700, spacing: 1.5)),
                  const Spacer(),
                  Text(_peakWindowLabel, style: KodaType.caption(hi, size: 12, weight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 66,
                width: double.infinity,
                child: CustomPaint(painter: _EditorialWavePainter(counts: _rhythmCounts, color: hi)),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: labels.map((l) => Text(l, style: KodaType.caption(Colors.white54, size: 11))).toList(),
              ),
            ],
          ),
        ),
        const Spacer(),
      ],
    );
  }

  /// CHAPTER 1: Editorial Portrait of Artist #1
  Widget _buildChapter1Artist(Color hi) {
    final bestTr = _topArtistBestTrack;
    return Column(
      key: ValueKey('c1_$_yearMode'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('ГОЛОС ЭТОГО ПЕРИОДА', style: KodaType.monoStyle(hi, size: 11, weight: FontWeight.w700, spacing: 2.2)),
        const SizedBox(height: 22),
        Container(
          width: 212,
          height: 212,
          padding: const EdgeInsets.all(5),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 1.2),
            boxShadow: [BoxShadow(color: hi.withValues(alpha: 0.26), blurRadius: 54)],
          ),
          child: ClipOval(
            child: _topArtistCover.startsWith('http')
                ? KodaSmartImage(source: _topArtistCover, memCacheWidth: 440)
                : Container(
                    color: Colors.white.withValues(alpha: 0.08),
                    child: Center(
                      child: Text(
                        _topArtistName.isNotEmpty ? _topArtistName[0].toUpperCase() : 'K',
                        style: const TextStyle(fontSize: 64, fontWeight: FontWeight.w700, color: Colors.white),
                      ),
                    ),
                  ),
          ),
        ),
        const SizedBox(height: 24),
        Text(
          _topArtistName,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontFamily: KodaType.display, fontSize: 36, fontWeight: FontWeight.w800, height: 1.05, letterSpacing: -1.1, color: Colors.white),
        ),
        const SizedBox(height: 8),
        Text(
          '$_topArtistSharePct% твоего эфира · $_topArtistPlays включений · $_topArtistMin мин',
          textAlign: TextAlign.center,
          style: KodaType.body(Colors.white70, size: 13.5),
        ),
        if (bestTr != null) ...[
          const SizedBox(height: 24),
          KodaTapScale(
            scale: 0.97,
            onTap: () => widget.store.playTracks([bestTr], 0, contextLabel: 'Артист #1'),
            child: Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 0.8),
              ),
              child: Row(
                children: [
                  KodaCoverArt(url: bestTr.cover, size: 46, radius: 11),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ЛЮБИМЫЙ ТРЕК У АРТИСТА', style: KodaType.monoStyle(hi, size: 9.5, weight: FontWeight.w700, spacing: 1.3)),
                        const SizedBox(height: 2),
                        Text(bestTr.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(Colors.white, size: 15, weight: FontWeight.w700)),
                      ],
                    ),
                  ),
                  Container(
                    width: 36,
                    height: 36,
                    decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                    child: const Center(child: KodaVectorIcon(KodaIcon.play, size: 14, color: Colors.black)),
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }

  /// CHAPTER 2: Hit Single #1 — Vinyl Sleeve Edition
  Widget _buildChapter2HitTrack(Color hi) {
    final top = _topTracks.isNotEmpty ? _topTracks.first : null;
    if (top == null) {
      return Center(child: Text('Послушай ещё пару треков — здесь появится твоя главная песня', textAlign: TextAlign.center, style: KodaType.body(Colors.white70, size: 15.5)));
    }
    return Column(
      key: ValueKey('c2_$_yearMode'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('ТРЕК, КОТОРЫЙ НЕ ОТПУСКАЛ', style: KodaType.monoStyle(hi, size: 11, weight: FontWeight.w700, spacing: 2.0)),
        const SizedBox(height: 28),
        KodaTapScale(
          scale: 0.96,
          onTap: () => widget.store.playTracks([top.track], 0, contextLabel: 'Хит #1'),
          child: SizedBox(
            width: 286,
            height: 204,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Positioned(
                  right: 4,
                  child: RotationTransition(
                    turns: _vinylSpinCtrl,
                    child: Container(
                      width: 184,
                      height: 184,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [hi.withValues(alpha: 0.85), const Color(0xFF0E1015), const Color(0xFF1A1D26), const Color(0xFF090A0E)],
                          stops: const [0.16, 0.21, 0.68, 1.0],
                        ),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 0.9),
                      ),
                      child: Center(child: Container(width: 18, height: 18, decoration: const BoxDecoration(color: Color(0xFF07080B), shape: BoxShape.circle))),
                    ),
                  ),
                ),
                Container(
                  width: 196,
                  height: 196,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.60), blurRadius: 34, offset: const Offset(10, 14))],
                  ),
                  child: KodaCoverArt(url: top.track.cover, size: 196, radius: 20),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 28),
        Text(
          top.track.title,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontFamily: KodaType.display, fontSize: 30, fontWeight: FontWeight.w800, height: 1.10, letterSpacing: -0.8, color: Colors.white),
        ),
        const SizedBox(height: 6),
        Text(top.track.artistsDisplay, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.body(Colors.white70, size: 15.5)),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
          ),
          child: Text('Ты возвращался к нему ${top.plays} раз', style: KodaType.caption(hi, size: 12.5, weight: FontWeight.w700)),
        ),
      ],
    );
  }

  /// CHAPTER 3: Top-5 Chart + Musical Character
  Widget _buildChapter3TopFive(Color hi) {
    return Column(
      key: ValueKey('c3_$_yearMode'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('ТВОЙ ТОП-5', style: KodaType.monoStyle(hi, size: 11, weight: FontWeight.w700, spacing: 2.0)),
        const SizedBox(height: 6),
        Text(_personaTitle, style: TextStyle(fontFamily: KodaType.display, fontSize: 24, fontWeight: FontWeight.w800, color: Colors.white)),
        const SizedBox(height: 4),
        Text(_personaSubtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: KodaType.caption(Colors.white60, size: 12.5)),
        const SizedBox(height: 16),
        ...List.generate(_topTracks.length, (i) {
          final item = _topTracks[i];
          final first = i == 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: KodaTapScale(
              scale: 0.98,
              onTap: () => widget.store.playTracks(_topTracks.map((e) => e.track).toList(), i, contextLabel: 'Топ-5'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: first ? Colors.white.withValues(alpha: 0.12) : Colors.white.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: first ? hi.withValues(alpha: 0.45) : Colors.white.withValues(alpha: 0.08), width: 0.8),
                ),
                child: Row(
                  children: [
                    SizedBox(width: 24, child: Text('${i + 1}', style: KodaType.monoStyle(first ? hi : Colors.white38, size: 14, weight: FontWeight.w800))),
                    KodaCoverArt(url: item.track.cover, size: 42, radius: 9),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.track.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(Colors.white, size: 14, weight: FontWeight.w700)),
                          Text(item.track.primaryArtist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(Colors.white60, size: 11.5)),
                        ],
                      ),
                    ),
                    Text('${item.plays}×', style: KodaType.monoStyle(first ? hi : Colors.white60, size: 11.5, weight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
          );
        }),
        if (_topGenres.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 7,
            runSpacing: 7,
            children: _topGenres.map((g) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.07), borderRadius: BorderRadius.circular(999), border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 0.7)),
              child: Text('${g.name} · ${g.pct}%', style: KodaType.caption(Colors.white70, size: 11.5, weight: FontWeight.w600)),
            )).toList(),
          ),
        ],
      ],
    );
  }

  /// CHAPTER 4: Clean Collectible Postcard (ZERO overlapping dots on text!)
  Widget _buildChapter4Postcard(Color hi, Color baseTone) {
    final prof = widget.store.profile;
    final heroCover = _topTracks.isNotEmpty && _topTracks.first.track.cover.startsWith('http')
        ? _topTracks.first.track.cover
        : _topArtistCover;

    return Column(
      key: ValueKey('c4_$_yearMode'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        RepaintBoundary(
          key: _summaryCardKey,
          child: Container(
            width: double.infinity,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color.lerp(const Color(0xFF151822), baseTone, 0.70)!,
                  const Color(0xFF0A0B10),
                ],
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 1.0),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.55), blurRadius: 34, offset: const Offset(0, 14))],
            ),
            child: Padding(
              padding: const EdgeInsets.all(22),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Crisp header — zero dots colliding with text!
                  Row(
                    children: [
                      const KodaLogoMark(size: 16, letterColor: Colors.white, dotColor: Colors.white),
                      const SizedBox(width: 8),
                      Text(_periodCaption, style: KodaType.monoStyle(Colors.white60, size: 10, weight: FontWeight.w700, spacing: 1.8)),
                      const Spacer(),
                      if (prof != null && prof.displayName.isNotEmpty)
                        Flexible(
                          child: Text(
                            prof.username.isNotEmpty ? prof.username : prof.displayName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KodaType.caption(hi, size: 11.5, weight: FontWeight.w700),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Clean Hero Block: Real Artwork + Artist #1 + Archetype
                  Row(
                    children: [
                      KodaCoverArt(url: heroCover, size: 74, radius: 16, fallbackArtist: _topArtistName, fallbackTitle: _periodLabel),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('АРТИСТ #1', style: KodaType.monoStyle(hi, size: 9.5, weight: FontWeight.w700, spacing: 1.4)),
                            const SizedBox(height: 2),
                            Text(_topArtistName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontFamily: KodaType.display, fontSize: 22, fontWeight: FontWeight.w800, color: Colors.white)),
                            const SizedBox(height: 2),
                            Text(_personaTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(Colors.white60, size: 12.5)),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Clean 3-column Stats Strip
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 12),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.05),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.08), width: 0.7),
                    ),
                    child: Row(
                      children: [
                        _cardStat('$_totalMinutes мин', 'в эфире', hi),
                        Container(width: 1, height: 26, color: Colors.white.withValues(alpha: 0.10)),
                        _cardStat('$_tracksCount', 'треков', Colors.white),
                        Container(width: 1, height: 26, color: Colors.white.withValues(alpha: 0.10)),
                        _cardStat('$_uniqueArtists', 'артистов', Colors.white),
                      ],
                    ),
                  ),
                  const SizedBox(height: 18),

                  if (_topTracks.isNotEmpty) ...[
                    Text('САУНДТРЕК ПЕРИОДА', style: KodaType.monoStyle(Colors.white54, size: 9.5, weight: FontWeight.w700, spacing: 1.5)),
                    const SizedBox(height: 9),
                    ...List.generate(_topTracks.take(3).length, (i) {
                      final t = _topTracks[i].track;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: Row(
                          children: [
                            KodaCoverArt(url: t.cover, size: 30, radius: 7),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                '${t.title} — ${t.primaryArtist}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: KodaType.body(Colors.white.withValues(alpha: 0.92), size: 13, weight: FontWeight.w600),
                              ),
                            ),
                          ],
                        ),
                      );
                    }),
                  ],
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        KodaTapScale(
          scale: 0.97,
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
                      KodaVectorIcon(KodaIcon.share, size: 16, color: Colors.black),
                      SizedBox(width: 8),
                      Text('Поделиться итогами', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.black)),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _glassMetric(String val, String label) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: Colors.white.withValues(alpha: 0.10), width: 0.7),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(val, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(Colors.white, size: 15, weight: FontWeight.w700)),
            Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(Colors.white54, size: 10.5)),
          ],
        ),
      ),
    );
  }

  Widget _cardStat(String val, String label, Color col) {
    return Expanded(
      child: Column(
        children: [
          Text(val, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(col, size: 14.5, weight: FontWeight.w800)),
          const SizedBox(height: 1),
          Text(label, style: KodaType.caption(Colors.white54, size: 10.5)),
        ],
      ),
    );
  }
}

class _EditorialWavePainter extends CustomPainter {
  final List<int> counts;
  final Color color;
  const _EditorialWavePainter({required this.counts, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    if (counts.length < 4) return;
    final maxV = counts.fold<int>(1, math.max);
    final pts = <Offset>[];
    for (int i = 0; i < 4; i++) {
      final x = (size.width / 3) * i;
      final norm = (counts[i] / maxV).clamp(0.12, 1.0).toDouble();
      final y = size.height - norm * (size.height - 14) - 5;
      pts.add(Offset(x, y));
    }
    final line = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (int i = 0; i < pts.length - 1; i++) {
      final midX = (pts[i].dx + pts[i + 1].dx) * 0.5;
      line.cubicTo(midX, pts[i].dy, midX, pts[i + 1].dy, pts[i + 1].dx, pts[i + 1].dy);
    }
    final fill = Path.from(line)
      ..lineTo(size.width, size.height)
      ..lineTo(0, size.height)
      ..close();
    canvas.drawPath(
      fill,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [color.withValues(alpha: 0.28), Colors.transparent],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..strokeCap = StrokeCap.round,
    );
    for (int i = 0; i < pts.length; i++) {
      final peak = counts[i] == maxV && counts[i] > 0;
      if (peak) canvas.drawCircle(pts[i], 8.5, Paint()..color = color.withValues(alpha: 0.24));
      canvas.drawCircle(pts[i], peak ? 4.5 : 3.0, Paint()..color = peak ? color : Colors.white70);
    }
  }

  @override
  bool shouldRepaint(covariant _EditorialWavePainter old) => old.counts != counts || old.color != color;
}
