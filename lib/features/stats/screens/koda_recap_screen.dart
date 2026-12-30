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
import '../../../core/ui/koda_dot_matrix_cover.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_logo.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../core/ui/koda_wave_ribbon.dart';
import '../../../data/models/koda_models.dart';
import '../../../data/services/koda_secure_storage.dart';
import '../../../state/koda_store.dart';

/// KODA v6.3 Yandex-Music-Style Kinetic Recap (Month & Year Switcher + Auto Soundtrack + Glowing Gradient Orbs)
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

class _KodaRecapScreenState extends State<KodaRecapScreen> with SingleTickerProviderStateMixin {
  static const int _slideCount = 5;
  final GlobalKey _summaryCardKey = GlobalKey();
  late final AnimationController _progCtrl;
  int _slide = 0;
  bool _yearMode = false;
  bool _exporting = false;

  String _periodTitle = 'KODA RECAP';
  String _periodShort = 'Месяц';
  bool _isEndOfMonthReady = true;
  int _daysUntilReady = 0;
  int _totalMinutes = 0;
  int _avgMinPerDay = 0;
  int _tracksCount = 0;
  int _uniqueArtists = 0;
  List<int> _rhythmCounts = const [0, 0, 0, 0];
  String _peakWindowLabel = 'Вечерний поток';
  String _topArtistName = 'Твой фаворит';
  String _topArtistCover = '';
  int _topArtistMin = 0;
  int _topArtistPlays = 0;
  int _topArtistSharePct = 0;
  KodaTrack? _topArtistBestTrack;
  List<({KodaTrack track, int plays})> _topTracks = const [];
  List<({String name, int pct})> _topGenres = const [];
  String _personaTitle = 'Куратор вайба';
  String _personaSubtitle = '';

  static const _slideGradients = [
    [Color(0xFFC5FB06), Color(0xFF10B981), Color(0xFF0A0D0E)],
    [Color(0xFFFF4D94), Color(0xFF7C3AED), Color(0xFF0B0712)],
    [Color(0xFF38BDF8), Color(0xFF6366F1), Color(0xFF070A12)],
    [Color(0xFFFF7A2F), Color(0xFFEC4899), Color(0xFF110809)],
    [Color(0xFFC5FB06), Color(0xFF38BDF8), Color(0xFF07090D)],
  ];

  @override
  void initState() {
    super.initState();
    _yearMode = widget.initialYearMode;
    _computeStats();
    _startRecapSoundtrack();
    _progCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 7))
      ..addStatusListener((st) {
        if (st == AnimationStatus.completed && mounted) {
          if (_slide < _slideCount - 1) _goTo(_slide + 1);
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _progCtrl.dispose();
    super.dispose();
  }

  void _startRecapSoundtrack() {
    if (_topTracks.isEmpty) return;
    final soundtrack = _topTracks.map((e) => e.track).toList();
    final cur = widget.store.currentTrack;
    final alreadyPlayingTop = widget.store.isPlaying && cur != null && soundtrack.any((t) => t.trackKey == cur.trackKey);
    if (!alreadyPlayingTop) {
      Future<void>.microtask(() {
        if (mounted) {
          widget.store.playTracks(soundtrack, 0, contextLabel: 'KODA Recap · $_periodShort');
        }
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
    _isEndOfMonthReady = period.isEndOfMonthReady;
    _daysUntilReady = period.daysUntilReady;

    List<KodaHistoryEntry> used;
    if (_yearMode) {
      final yStart = DateTime(now.year, 1, 1).millisecondsSinceEpoch;
      final yearEntries = all.where((e) => e.playedAtMs >= yStart).toList();
      used = yearEntries.length >= 3 ? yearEntries : all;
      _periodShort = '${now.year}';
      _periodTitle = 'ИТОГИ ${now.year}';
    } else {
      final startMs = DateTime(period.year, period.month, 1).millisecondsSinceEpoch;
      final endMs = DateTime(period.year, period.month + 1, 1).millisecondsSinceEpoch;
      final monthEntries = all.where((e) => e.playedAtMs >= startMs && e.playedAtMs < endMs).toList();
      used = monthEntries.length >= 3 ? monthEntries : all;
      _periodShort = period.monthLabel;
      _periodTitle = _isEndOfMonthReady
          ? 'ИТОГИ · ${period.monthLabel.toUpperCase()}'
          : 'ПРЕВЬЮ · ${period.monthLabel.toUpperCase()}';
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
    int morningCount = 0;
    int dayCount = 0;
    int eveningCount = 0;
    int nightCount = 0;

    for (final e in used) {
      totalSec += e.listenedSec;
      final dt = DateTime.fromMillisecondsSinceEpoch(e.playedAtMs);
      activeDays.add('${dt.year}-${dt.month}-${dt.day}');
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
    _rhythmCounts = [morningCount, dayCount, eveningCount, nightCount];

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
      final int pct = genreTotal > 0 ? (((genreCounts[g] ?? 0) / genreTotal) * 100).round().clamp(5, 100).toInt() : 25;
      return (name: g, pct: pct);
    }).toList();

    final diversityRatio = _tracksCount > 0 ? (_uniqueArtists / _tracksCount) : 0.0;
    if (nightCount >= eveningCount && nightCount > 0) {
      _personaTitle = 'Ночной архитектор';
      _personaSubtitle = 'Твой главный пик — поздняя ночь. Атмосфера и глубина важнее простого фона.';
    } else if (diversityRatio >= 0.62) {
      _personaTitle = 'Охотник за звуком';
      _personaSubtitle = 'Ты постоянно открываешь новых артистов и редко застреваешь в одном плейлисте.';
    } else if (_topArtistSharePct >= 25) {
      _personaTitle = 'Верный фанат';
      _personaSubtitle = 'Когда находишь свой звук — слушаешь его на репите до последней секунды.';
    } else {
      _personaTitle = 'Куратор вайба';
      _personaSubtitle = 'Идеальный баланс любимых хитов и свежих релизов.';
    }
  }

  void _goTo(int next) {
    final int target = next.clamp(0, _slideCount - 1).toInt();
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

      final text = 'Мои итоги KODA ($_periodShort): $_totalMinutes мин · Артист #1: $_topArtistName · $_personaTitle';
      final shared = await KodaSecureStorage.shareImageFile(outFile.path, text: text);
      if (!shared) {
        await Clipboard.setData(ClipboardData(text: text));
        widget.store.showToast('Итоги скопированы в буфер');
      }
    } catch (_) {
      widget.store.showToast('Не удалось сохранить постер');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  String _backdropCoverForSlide(int s) {
    if (s == 1 && _topArtistCover.startsWith('http')) return _topArtistCover;
    if (_topTracks.isNotEmpty) {
      final int idx = s.clamp(0, _topTracks.length - 1).toInt();
      if (_topTracks[idx].track.cover.startsWith('http')) return _topTracks[idx].track.cover;
      if (_topTracks.first.track.cover.startsWith('http')) return _topTracks.first.track.cover;
    }
    return _topArtistCover;
  }

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final botPad = MediaQuery.of(context).padding.bottom;
    final grad = _slideGradients[_slide.clamp(0, _slideGradients.length - 1).toInt()];
    final accent = grad[0];
    final accent2 = grad[1];
    final bgCover = _backdropCoverForSlide(_slide);

    return Scaffold(
      backgroundColor: const Color(0xFF06070A),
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
            AnimatedContainer(
              duration: const Duration(milliseconds: 520),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [accent2.withValues(alpha: 0.44), grad[2], const Color(0xFF040507)],
                ),
              ),
            ),
            if (bgCover.startsWith('http'))
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 520),
                child: SizedBox.expand(
                  key: ValueKey('bg_$bgCover'),
                  child: Opacity(
                    opacity: 0.24,
                    child: ImageFiltered(
                      imageFilter: ui.ImageFilter.blur(sigmaX: 46, sigmaY: 46),
                      child: CachedNetworkImage(
                        imageUrl: kodaResolveImageUrl(bgCover),
                        httpHeaders: kKodaImageHeaders,
                        fit: BoxFit.cover,
                        memCacheWidth: 160,
                        errorWidget: (_, __, ___) => const SizedBox.shrink(),
                      ),
                    ),
                  ),
                ),
              ),
            Positioned(
              top: -80,
              right: -70,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 520),
                width: 280,
                height: 280,
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [accent.withValues(alpha: 0.34), Colors.transparent])),
              ),
            ),
            Positioned(
              bottom: -100,
              left: -80,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 520),
                width: 310,
                height: 310,
                decoration: BoxDecoration(shape: BoxShape.circle, gradient: RadialGradient(colors: [accent2.withValues(alpha: 0.36), Colors.transparent])),
              ),
            ),
            Positioned(top: 0, left: 0, right: 0, child: IgnorePointer(child: KodaDotMatrixAura(color: accent, height: 170, step: 9.5))),
            SafeArea(
              top: false,
              bottom: false,
              child: Padding(
                padding: EdgeInsets.fromLTRB(20, topPad + 10, 20, botPad + 20),
                child: Column(
                  children: [
                    AnimatedBuilder(
                      animation: _progCtrl,
                      builder: (_, __) => Row(
                        children: List.generate(_slideCount, (i) {
                          final fill = i < _slide ? 1.0 : (i == _slide ? _progCtrl.value : 0.0);
                          return Expanded(
                            child: Container(
                              height: 3.2,
                              margin: EdgeInsets.only(right: i == _slideCount - 1 ? 0 : 5),
                              decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.20), borderRadius: BorderRadius.circular(999)),
                              child: FractionallySizedBox(
                                alignment: Alignment.centerLeft,
                                widthFactor: fill.clamp(0.0, 1.0).toDouble(),
                                child: Container(
                                  decoration: BoxDecoration(color: i == _slide ? accent : Colors.white, borderRadius: BorderRadius.circular(999)),
                                ),
                              ),
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        KodaLogoMark(size: 18, letterColor: Colors.white, dotColor: accent),
                        const SizedBox(width: 8),
                        Container(
                          padding: const EdgeInsets.all(2.5),
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.10),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 0.7),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _modeChip('Месяц', !_yearMode, accent, () => _switchMode(false)),
                              _modeChip('Год ${DateTime.now().year}', _yearMode, accent, () => _switchMode(true)),
                            ],
                          ),
                        ),
                        const Spacer(),
                        AnimatedBuilder(
                          animation: widget.store,
                          builder: (_, __) {
                            final cur = widget.store.currentTrack;
                            final playing = widget.store.isPlaying;
                            if (cur == null) return const SizedBox.shrink();
                            return KodaTapScale(
                              scale: 0.92,
                              onTap: widget.store.togglePlayPause,
                              child: Container(
                                height: 30,
                                constraints: const BoxConstraints(maxWidth: 112),
                                padding: const EdgeInsets.symmetric(horizontal: 9),
                                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(999)),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    KodaMiniWaveBars(playing: playing, color: accent, height: 10),
                                    const SizedBox(width: 5),
                                    Flexible(
                                      child: Text(cur.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(Colors.white, size: 10.5, weight: FontWeight.w600)),
                                    ),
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
                            decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.12), shape: BoxShape.circle),
                            child: const Center(child: KodaVectorIcon(KodaIcon.close, size: 15, color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 340),
                        switchInCurve: Curves.easeOutQuart,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: SlideTransition(
                            position: Tween<Offset>(begin: const Offset(0, 0.05), end: Offset.zero).animate(anim),
                            child: child,
                          ),
                        ),
                        child: _buildSlide(_slide, accent, accent2),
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

  Widget _modeChip(String label, bool active, Color accent, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(color: active ? accent : Colors.transparent, borderRadius: BorderRadius.circular(999)),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w800,
            color: active ? (accent.computeLuminance() > 0.45 ? Colors.black : Colors.white) : Colors.white70,
          ),
        ),
      ),
    );
  }

  Widget _buildSlide(int idx, Color accent, Color accent2) {
    switch (idx) {
      case 0:
        return _buildOverviewSlide(accent, accent2);
      case 1:
        return _buildTopArtistSlide(accent, accent2);
      case 2:
        return _buildTopTracksSlide(accent);
      case 3:
        return _buildPersonaSlide(accent, accent2);
      default:
        return _buildPosterSlide(accent, accent2);
    }
  }

  Widget _buildOverviewSlide(Color accent, Color accent2) {
    final maxR = _rhythmCounts.fold<int>(1, math.max);
    const labels = ['Утро', 'День', 'Вечер', 'Ночь'];
    return Column(
      key: ValueKey('ov_$_yearMode'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Spacer(flex: 2),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5.5),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [accent.withValues(alpha: 0.24), accent2.withValues(alpha: 0.24)]),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: accent.withValues(alpha: 0.55), width: 0.9),
          ),
          child: Text(
            _yearMode ? _periodTitle : (_isEndOfMonthReady ? _periodTitle : 'ПРЕВЬЮ · ИТОГИ ЧЕРЕЗ $_daysUntilReady ДН.'),
            style: KodaType.monoStyle(accent, size: 10.5, weight: FontWeight.w800, spacing: 1.8),
          ),
        ),
        const SizedBox(height: 16),
        TweenAnimationBuilder<double>(
          key: ValueKey('cnt_${_yearMode}_$_totalMinutes'),
          tween: Tween(begin: 0, end: _totalMinutes.toDouble()),
          duration: const Duration(milliseconds: 900),
          curve: Curves.easeOutCubic,
          builder: (_, val, __) => Row(
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Text(
                '${val.round()}',
                style: TextStyle(fontFamily: KodaType.display, fontSize: 88, fontWeight: FontWeight.w800, height: 0.92, letterSpacing: -3.5, color: Colors.white),
              ),
              const SizedBox(width: 10),
              Text('мин', style: KodaType.section(accent).copyWith(fontSize: 28)),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text('в твоём эфире KODA · в среднем $_avgMinPerDay мин в активный день', style: KodaType.body(Colors.white.withValues(alpha: 0.74), size: 14.5)),
        const SizedBox(height: 24),
        Row(
          children: [
            _glassMetric('$_tracksCount', 'прослушиваний', accent),
            const SizedBox(width: 10),
            _glassMetric('$_uniqueArtists', 'артистов', Colors.white),
          ],
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 0.85),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('РИТМ ДНЯ', style: KodaType.monoStyle(Colors.white54, size: 10, weight: FontWeight.w700, spacing: 1.4)),
                  const Spacer(),
                  Text(_peakWindowLabel, style: KodaType.caption(accent, size: 12, weight: FontWeight.w700)),
                ],
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: List.generate(4, (i) {
                  final double frac = (_rhythmCounts[i] / maxR).clamp(0.14, 1.0).toDouble();
                  final isPeak = _rhythmCounts[i] == maxR && _rhythmCounts[i] > 0;
                  return Expanded(
                    child: Padding(
                      padding: EdgeInsets.only(right: i == 3 ? 0 : 8),
                      child: Column(
                        children: [
                          Container(
                            height: 52,
                            alignment: Alignment.bottomCenter,
                            child: FractionallySizedBox(
                              heightFactor: frac,
                              widthFactor: 1.0,
                              child: Container(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: isPeak
                                        ? [accent, accent2.withValues(alpha: 0.65)]
                                        : [Colors.white.withValues(alpha: 0.28), Colors.white.withValues(alpha: 0.10)],
                                  ),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(labels[i], style: KodaType.caption(isPeak ? Colors.white : Colors.white54, size: 11, weight: isPeak ? FontWeight.w700 : FontWeight.w500)),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ],
          ),
        ),
        const Spacer(flex: 1),
      ],
    );
  }

  Widget _buildTopArtistSlide(Color accent, Color accent2) {
    final bestTr = _topArtistBestTrack;
    return Column(
      key: ValueKey('art_$_yearMode'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [accent.withValues(alpha: 0.24), accent2.withValues(alpha: 0.24)]),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: accent.withValues(alpha: 0.50), width: 0.8),
          ),
          child: Text(_yearMode ? 'ГЛАВНЫЙ АРТИСТ ГОДА' : 'ГЛАВНЫЙ АРТИСТ МЕСЯЦА', style: KodaType.monoStyle(accent, size: 10.5, weight: FontWeight.w800, spacing: 1.8)),
        ),
        const SizedBox(height: 22),
        SizedBox(
          width: 222,
          height: 222,
          child: Stack(
            alignment: Alignment.center,
            children: [
              KodaDotMatrixCover(imageUrl: _topArtistCover, fallbackTint: accent, dotStep: 7.0, borderRadius: 36),
              Container(
                width: 152,
                height: 152,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white.withValues(alpha: 0.90), width: 2.4),
                  boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.42), blurRadius: 32)],
                ),
                child: ClipOval(
                  child: _topArtistCover.startsWith('http')
                      ? KodaSmartImage(source: _topArtistCover, memCacheWidth: 360)
                      : Container(
                          color: const Color(0xFF151822),
                          child: Center(
                            child: Text(_topArtistName.isNotEmpty ? _topArtistName[0].toUpperCase() : 'K', style: const TextStyle(fontSize: 52, fontWeight: FontWeight.w800, color: Colors.white)),
                          ),
                        ),
                ),
              ),
              Positioned(
                bottom: 8,
                right: 8,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4.5),
                  decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(999)),
                  child: Text('#1 · $_topArtistSharePct%', style: KodaType.monoStyle(Colors.black, size: 11, weight: FontWeight.w800)),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 22),
        Text(
          _topArtistName,
          textAlign: TextAlign.center,
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontFamily: KodaType.display, fontSize: 36, fontWeight: FontWeight.w800, height: 1.06, letterSpacing: -1.0, color: Colors.white),
        ),
        const SizedBox(height: 6),
        Text('$_topArtistPlays прослушиваний · $_topArtistMin мин · $_topArtistSharePct% эфира', textAlign: TextAlign.center, style: KodaType.body(Colors.white70, size: 13.5)),
        if (bestTr != null) ...[
          const SizedBox(height: 20),
          KodaTapScale(
            scale: 0.97,
            onTap: () => widget.store.playTracks([bestTr], 0, contextLabel: 'KODA Recap'),
            child: Container(
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.09),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: Colors.white.withValues(alpha: 0.16), width: 0.8),
              ),
              child: Row(
                children: [
                  KodaCoverArt(url: bestTr.cover, size: 44, radius: 10),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('ГЛАВНЫЙ ТРЕК АРТИСТА', style: KodaType.monoStyle(accent, size: 9.5, weight: FontWeight.w700, spacing: 1.2)),
                        const SizedBox(height: 2),
                        Text(bestTr.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(Colors.white, size: 14.5)),
                      ],
                    ),
                  ),
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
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

  Widget _buildTopTracksSlide(Color accent) {
    final maxPlays = _topTracks.isEmpty ? 1 : math.max(1, _topTracks.first.plays);
    return Column(
      key: ValueKey('top_$_yearMode'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: accent.withValues(alpha: 0.45), width: 0.8),
          ),
          child: Text('ТВОЙ ХИТ-ПАРАД · ТОП-5', style: KodaType.monoStyle(accent, size: 10.5, weight: FontWeight.w800, spacing: 1.8)),
        ),
        const SizedBox(height: 16),
        if (_topTracks.isEmpty)
          Text('Послушай ещё пару треков — здесь появится твой хит-парад', style: KodaType.body(Colors.white70, size: 15))
        else
          ...List.generate(_topTracks.length, (i) {
            final item = _topTracks[i];
            final double ratio = (item.plays / maxPlays).clamp(0.18, 1.0).toDouble();
            final isFirst = i == 0;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: KodaTapScale(
                scale: 0.97,
                onTap: () => widget.store.playTracks(_topTracks.map((e) => e.track).toList(), i, contextLabel: 'KODA Recap'),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(12, 10, 12, 10),
                  decoration: BoxDecoration(
                    color: isFirst ? accent.withValues(alpha: 0.16) : Colors.white.withValues(alpha: 0.07),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: isFirst ? accent.withValues(alpha: 0.50) : Colors.white.withValues(alpha: 0.12), width: 0.9),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          SizedBox(width: 28, child: Text('0${i + 1}', style: KodaType.monoStyle(isFirst ? accent : Colors.white54, size: 15, weight: FontWeight.w800))),
                          KodaCoverArt(url: item.track.cover, size: 44, radius: 10),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(item.track.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(Colors.white, size: 14.5, weight: FontWeight.w700)),
                                const SizedBox(height: 1),
                                Text(item.track.primaryArtist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(Colors.white60, size: 12)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                            decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.36), borderRadius: BorderRadius.circular(999)),
                            child: Text('${item.plays}×', style: KodaType.monoStyle(isFirst ? accent : Colors.white70, size: 11, weight: FontWeight.w700)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          height: 3.2,
                          width: double.infinity,
                          color: Colors.white.withValues(alpha: 0.10),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: ratio,
                            child: Container(color: isFirst ? accent : Colors.white.withValues(alpha: 0.56)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
      ],
    );
  }

  Widget _buildPersonaSlide(Color accent, Color accent2) {
    return Column(
      key: ValueKey('per_$_yearMode'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [accent.withValues(alpha: 0.22), accent2.withValues(alpha: 0.22)]),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: accent.withValues(alpha: 0.45), width: 0.8),
          ),
          child: Text('ТВОЙ АРХЕТИП ЗВУКА', style: KodaType.monoStyle(accent, size: 10.5, weight: FontWeight.w800, spacing: 1.8)),
        ),
        const SizedBox(height: 18),
        Text(_personaTitle, style: TextStyle(fontFamily: KodaType.display, fontSize: 44, fontWeight: FontWeight.w800, height: 1.02, letterSpacing: -1.3, color: Colors.white)),
        const SizedBox(height: 12),
        Text(_personaSubtitle, style: KodaType.body(Colors.white.withValues(alpha: 0.80), size: 15)),
        const SizedBox(height: 26),
        if (_topGenres.isNotEmpty) ...[
          Text('ОТТЕНКИ ВКУСА', style: KodaType.monoStyle(Colors.white54, size: 10.5, weight: FontWeight.w700, spacing: 1.6)),
          const SizedBox(height: 12),
          ..._topGenres.map((g) => Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 0.8),
                  ),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          Text(g.name, style: KodaType.title(Colors.white, size: 14)),
                          const Spacer(),
                          Text('${g.pct}%', style: KodaType.monoStyle(accent, size: 12, weight: FontWeight.w700)),
                        ],
                      ),
                      const SizedBox(height: 7),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: Container(
                          height: 4.2,
                          width: double.infinity,
                          color: Colors.white.withValues(alpha: 0.10),
                          child: FractionallySizedBox(
                            alignment: Alignment.centerLeft,
                            widthFactor: (g.pct / 100.0).clamp(0.08, 1.0).toDouble(),
                            child: Container(decoration: BoxDecoration(gradient: LinearGradient(colors: [accent, accent2]))),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              )),
        ],
      ],
    );
  }

  Widget _buildPosterSlide(Color accent, Color accent2) {
    return Column(
      key: ValueKey('pos_$_yearMode'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        RepaintBoundary(
          key: _summaryCardKey,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(28),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [Color.lerp(const Color(0xFF151822), accent2, 0.25)!, const Color(0xFF07080B)],
                ),
                borderRadius: BorderRadius.circular(28),
                border: Border.all(color: Colors.white.withValues(alpha: 0.18), width: 1.0),
              ),
              child: Stack(
                children: [
                  Positioned(top: 0, left: 0, right: 0, child: KodaDotMatrixAura(color: accent, height: 112, step: 8.5)),
                  Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            KodaLogoMark(size: 18, letterColor: Colors.white, dotColor: accent),
                            const SizedBox(width: 8),
                            Text('KODA · $_periodTitle', style: KodaType.monoStyle(Colors.white70, size: 10.5, weight: FontWeight.w800, spacing: 1.8)),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            SizedBox(width: 78, height: 78, child: KodaDotMatrixCover(imageUrl: _topArtistCover, fallbackTint: accent, dotStep: 5.8, borderRadius: 18)),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('АРТИСТ #1', style: KodaType.monoStyle(accent, size: 10, weight: FontWeight.w800, spacing: 1.5)),
                                  const SizedBox(height: 2),
                                  Text(_topArtistName, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.section(Colors.white).copyWith(fontSize: 22)),
                                  const SizedBox(height: 2),
                                  Text(_personaTitle, style: KodaType.caption(Colors.white60, size: 12.5, weight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            _posterMiniStat('$_totalMinutes мин', 'время', accent),
                            const SizedBox(width: 8),
                            _posterMiniStat('$_tracksCount', 'треков', Colors.white),
                            const SizedBox(width: 8),
                            _posterMiniStat('$_uniqueArtists', 'артистов', Colors.white),
                          ],
                        ),
                        if (_topTracks.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Divider(height: 1, color: Colors.white.withValues(alpha: 0.14)),
                          const SizedBox(height: 13),
                          Text('ГЛАВНЫЕ ТРЕКИ', style: KodaType.monoStyle(Colors.white54, size: 10, weight: FontWeight.w700, spacing: 1.5)),
                          const SizedBox(height: 8),
                          ...List.generate(_topTracks.take(3).length, (i) {
                            final t = _topTracks[i].track;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 6),
                              child: Row(
                                children: [
                                  Text('0${i + 1} ', style: KodaType.monoStyle(i == 0 ? accent : Colors.white54, size: 12, weight: FontWeight.w800)),
                                  Expanded(
                                    child: Text('${t.title} — ${t.primaryArtist}', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.body(Colors.white.withValues(alpha: 0.92), size: 13.5, weight: FontWeight.w600)),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(height: 18),
        KodaTapScale(
          scale: 0.96,
          onTap: _exporting ? null : _shareRecapCard,
          child: Container(
            width: double.infinity,
            height: 52,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(16)),
            child: _exporting
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                : const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      KodaVectorIcon(KodaIcon.share, size: 17, color: Colors.black),
                      SizedBox(width: 8),
                      Text('Поделиться постером PNG', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.black)),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _glassMetric(String value, String label, Color valueColor) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 0.8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(value, style: KodaType.section(valueColor).copyWith(fontSize: 26)),
            const SizedBox(height: 2),
            Text(label, style: KodaType.caption(Colors.white60, size: 12)),
          ],
        ),
      ),
    );
  }

  Widget _posterMiniStat(String val, String label, Color col) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: Colors.white.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: Colors.white.withValues(alpha: 0.12), width: 0.7),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(val, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(col, size: 14, weight: FontWeight.w800)),
            Text(label, style: KodaType.caption(Colors.white54, size: 10.5)),
          ],
        ),
      ),
    );
  }
}
