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

/// KODA v6.4 Magazine Poster Recap (5 Visually Distinct Slides):
/// 0: Kinetic Wave Rings + Animated Minute Counter + Smooth Curved Rhythm Spline
/// 1: Editorial Artist #1 Magazine Cover with oversized watermark typography & glow halo
/// 2: Hit Single #1 Showcase — tilted glossy artwork + live rotating OLED vinyl record!
/// 3: Top-5 Poster Chart + Musical Archetype & Taste Hue Chips
/// 4: Perforated KODA FESTIVAL PASS Concert Ticket (3x PNG Share)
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

  static const _slidePalettes = [
    [Color(0xFFC5FB06), Color(0xFF00E5A0), Color(0xFF080D0B)], // Slide 0: Acid Lime + Emerald
    [Color(0xFFFF3D8B), Color(0xFF7B2FFF), Color(0xFF0E0614)], // Slide 1: Magenta + Electric Violet
    [Color(0xFF38BDF8), Color(0xFF2563EB), Color(0xFF050B16)], // Slide 2: Ice Cyan + Cobalt Vinyl
    [Color(0xFFFF7A2F), Color(0xFFF43F5E), Color(0xFF14080A)], // Slide 3: Solar Orange + Crimson
    [Color(0xFFC5FB06), Color(0xFF818CF8), Color(0xFF07090F)], // Slide 4: Festival Ticket
  ];

  @override
  void initState() {
    super.initState();
    _yearMode = widget.initialYearMode;
    _computeStats();
    _startRecapSoundtrack();
    _vinylSpinCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 9))..repeat();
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
    _vinylSpinCtrl.dispose();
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
      _periodTitle = _isEndOfMonthReady ? 'ИТОГИ · ${period.monthLabel.toUpperCase()}' : 'ПРЕВЬЮ · ${period.monthLabel.toUpperCase()}';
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
      _peakWindowLabel = 'Ночной эфир';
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
      _personaSubtitle = 'Твой пик — после заката. Атмосфера и глубина звука важнее простого фона.';
    } else if (diversityRatio >= 0.62) {
      _personaTitle = 'Охотник за звуком';
      _personaSubtitle = 'Постоянный поиск новых артистов и редких треков вместо заезженных хитов.';
    } else if (_topArtistSharePct >= 25) {
      _personaTitle = 'Верный фанат';
      _personaSubtitle = 'Когда находишь свой звук — слушаешь его на репите до последней секунды.';
    } else {
      _personaTitle = 'Куратор вайба';
      _personaSubtitle = 'Точный баланс любимой классики и свежих открытий.';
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
    final pal = _slidePalettes[_slide.clamp(0, _slidePalettes.length - 1).toInt()];
    final accent = pal[0];
    final accent2 = pal[1];
    final bgDark = pal[2];
    final bgCover = _backdropCoverForSlide(_slide);

    return Scaffold(
      backgroundColor: bgDark,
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
            // 1. Vibrant Kinetic Poster Gradient + Blurred Cover + Animated Sonic Rings
            AnimatedContainer(
              duration: const Duration(milliseconds: 560),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: _slide.isEven ? Alignment.topLeft : Alignment.topRight,
                  end: Alignment.bottomCenter,
                  colors: [
                    accent2.withValues(alpha: 0.56),
                    bgDark,
                    const Color(0xFF040507),
                  ],
                  stops: const [0.0, 0.58, 1.0],
                ),
              ),
            ),
            if (bgCover.startsWith('http'))
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 540),
                child: SizedBox.expand(
                  key: ValueKey('bg_$bgCover'),
                  child: Opacity(
                    opacity: 0.22,
                    child: ImageFiltered(
                      imageFilter: ui.ImageFilter.blur(sigmaX: 42, sigmaY: 42),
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
            Positioned.fill(
              child: IgnorePointer(
                child: CustomPaint(
                  painter: _SonicPosterRingsPainter(accent: accent, accent2: accent2, slideIndex: _slide),
                ),
              ),
            ),

            // 2. Story Header + Active Slide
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
                            color: Colors.black.withValues(alpha: 0.34),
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
                            if (cur == null) return const SizedBox.shrink();
                            return KodaTapScale(
                              scale: 0.92,
                              onTap: widget.store.togglePlayPause,
                              child: Container(
                                height: 30,
                                constraints: const BoxConstraints(maxWidth: 112),
                                padding: const EdgeInsets.symmetric(horizontal: 9),
                                decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.34), borderRadius: BorderRadius.circular(999)),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    KodaMiniWaveBars(playing: widget.store.isPlaying, color: accent, height: 10),
                                    const SizedBox(width: 5),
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
                            decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.34), shape: BoxShape.circle),
                            child: const Center(child: KodaVectorIcon(KodaIcon.close, size: 15, color: Colors.white)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 360),
                        switchInCurve: Curves.easeOutQuart,
                        transitionBuilder: (child, anim) => FadeTransition(
                          opacity: anim,
                          child: ScaleTransition(
                            scale: Tween<double>(begin: 0.96, end: 1.0).animate(anim),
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
          style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, color: active ? (accent.computeLuminance() > 0.45 ? Colors.black : Colors.white) : Colors.white70),
        ),
      ),
    );
  }

  Widget _buildSlide(int idx, Color accent, Color accent2) {
    switch (idx) {
      case 0:
        return _buildSlide0Soundwave(accent, accent2);
      case 1:
        return _buildSlide1ArtistMagazine(accent, accent2);
      case 2:
        return _buildSlide2HitVinyl(accent, accent2);
      case 3:
        return _buildSlide3Top5AndPersona(accent, accent2);
      default:
        return _buildSlide4ConcertTicket(accent, accent2);
    }
  }

  /// SLIDE 0: Giant Acid Counter + Curved Spline Rhythm Wave!
  Widget _buildSlide0Soundwave(Color accent, Color accent2) {
    const labels = ['Утро', 'День', 'Вечер', 'Ночь'];
    return Column(
      key: ValueKey('s0_$_yearMode'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
          decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(999)),
          child: Text(
            _yearMode ? _periodTitle : (_isEndOfMonthReady ? _periodTitle : 'ПРЕВЬЮ · ЕЩЁ $_daysUntilReady ДН.'),
            style: KodaType.monoStyle(Colors.black, size: 10.5, weight: FontWeight.w800, spacing: 1.6),
          ),
        ),
        const SizedBox(height: 16),
        Text('ТВОЙ ПУЛЬС\nВ ЭФИРЕ', style: TextStyle(fontFamily: KodaType.display, fontSize: 22, fontWeight: FontWeight.w800, height: 1.05, color: Colors.white.withValues(alpha: 0.72))),
        const SizedBox(height: 10),
        TweenAnimationBuilder<double>(
          key: ValueKey('m0_${_yearMode}_$_totalMinutes'),
          tween: Tween(begin: 0, end: _totalMinutes.toDouble()),
          duration: const Duration(milliseconds: 950),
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
                  style: TextStyle(fontFamily: KodaType.display, fontSize: 104, fontWeight: FontWeight.w800, height: 0.88, letterSpacing: -4.5, color: Colors.white),
                ),
                const SizedBox(width: 10),
                Text('МИН', style: KodaType.monoStyle(accent, size: 22, weight: FontWeight.w800, spacing: 2.0)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _statPill('$_tracksCount прослушиваний', accent),
            _statPill('$_uniqueArtists артистов', Colors.white),
            _statPill('~$_avgMinPerDay мин/день', accent2),
          ],
        ),
        const SizedBox(height: 26),
        // Smooth Glowing Spline Wave Chart (instead of boring gray bars!)
        Container(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 14),
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.36),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 0.8),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text('ВОЛНА ДНЯ', style: KodaType.monoStyle(Colors.white54, size: 10, weight: FontWeight.w700, spacing: 1.5)),
                  const Spacer(),
                  Text(_peakWindowLabel, style: KodaType.caption(accent, size: 12.5, weight: FontWeight.w800)),
                ],
              ),
              const SizedBox(height: 14),
              SizedBox(
                height: 76,
                width: double.infinity,
                child: CustomPaint(
                  painter: _RhythmSplinePainter(counts: _rhythmCounts, accent: accent, accent2: accent2),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: labels.map((l) => Text(l, style: KodaType.caption(Colors.white60, size: 11, weight: FontWeight.w600))).toList(),
              ),
            ],
          ),
        ),
        const Spacer(),
      ],
    );
  }

  /// SLIDE 1: Magazine Artist #1 Cover Poster with Giant Faded Watermark!
  Widget _buildSlide1ArtistMagazine(Color accent, Color accent2) {
    final bestTr = _topArtistBestTrack;
    return Stack(
      key: ValueKey('s1_$_yearMode'),
      children: [
        // Giant editorial watermark behind portrait
        Positioned(
          top: 30,
          left: -10,
          right: -10,
          child: IgnorePointer(
            child: Text(
              _topArtistName.toUpperCase(),
              maxLines: 2,
              textAlign: TextAlign.center,
              overflow: TextOverflow.clip,
              style: TextStyle(
                fontFamily: KodaType.display,
                fontSize: 66,
                fontWeight: FontWeight.w800,
                height: 0.92,
                letterSpacing: -2.0,
                color: Colors.white.withValues(alpha: 0.06),
              ),
            ),
          ),
        ),
        Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(_yearMode ? 'ЗВУК ТВОЕГО ГОДА' : 'ГЛАВНЫЙ АРТИСТ МЕСЯЦА', style: KodaType.monoStyle(accent, size: 11, weight: FontWeight.w800, spacing: 2.2)),
            const SizedBox(height: 22),
            Stack(
              alignment: Alignment.center,
              clipBehavior: Clip.none,
              children: [
                Transform.rotate(
                  angle: -0.09,
                  child: SizedBox(
                    width: 224,
                    height: 224,
                    child: KodaDotMatrixCover(imageUrl: _topArtistCover, fallbackTint: accent, dotStep: 6.8, borderRadius: 36),
                  ),
                ),
                Container(
                  width: 178,
                  height: 178,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: accent, width: 3.0),
                    boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.48), blurRadius: 36)],
                  ),
                  child: ClipOval(
                    child: _topArtistCover.startsWith('http')
                        ? KodaSmartImage(source: _topArtistCover, memCacheWidth: 420)
                        : Container(
                            color: const Color(0xFF161822),
                            child: Center(child: Text(_topArtistName.isNotEmpty ? _topArtistName[0].toUpperCase() : 'K', style: const TextStyle(fontSize: 60, fontWeight: FontWeight.w800, color: Colors.white))),
                          ),
                  ),
                ),
                Positioned(
                  right: -6,
                  bottom: 6,
                  child: Transform.rotate(
                    angle: 0.08,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                      decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(999)),
                      child: Text('#1 · $_topArtistSharePct% ЭФИРА', style: KodaType.monoStyle(Colors.black, size: 11, weight: FontWeight.w800)),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 24),
            Text(
              _topArtistName,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontFamily: KodaType.display, fontSize: 38, fontWeight: FontWeight.w800, height: 1.02, letterSpacing: -1.2, color: Colors.white),
            ),
            const SizedBox(height: 8),
            Text('$_topArtistPlays прослушиваний · $_topArtistMin мин вместе', style: KodaType.body(Colors.white70, size: 14)),
            if (bestTr != null) ...[
              const SizedBox(height: 22),
              KodaTapScale(
                scale: 0.97,
                onTap: () => widget.store.playTracks([bestTr], 0, contextLabel: 'KODA Recap'),
                child: Container(
                  padding: const EdgeInsets.all(11),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [accent.withValues(alpha: 0.22), accent2.withValues(alpha: 0.20)]),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: 0.9),
                  ),
                  child: Row(
                    children: [
                      KodaCoverArt(url: bestTr.cover, size: 46, radius: 11),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('ЧАЩЕ ВСЕГО У АРТИСТА', style: KodaType.monoStyle(accent, size: 9.5, weight: FontWeight.w800, spacing: 1.3)),
                            const SizedBox(height: 2),
                            Text(bestTr.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(Colors.white, size: 15, weight: FontWeight.w700)),
                          ],
                        ),
                      ),
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                        child: const Center(child: KodaVectorIcon(KodaIcon.play, size: 15, color: Colors.black)),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  /// SLIDE 2: Hit Single #1 — Tilted Glossy Cover + Live Rotating OLED Vinyl Disc!
  Widget _buildSlide2HitVinyl(Color accent, Color accent2) {
    final top = _topTracks.isNotEmpty ? _topTracks.first : null;
    if (top == null) {
      return Center(child: Text('Послушай ещё пару треков — здесь появится твой хит #1', textAlign: TextAlign.center, style: KodaType.body(Colors.white70, size: 16)));
    }
    return Column(
      key: ValueKey('s2_$_yearMode'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('ГЛАВНЫЙ ТРЕК · НА РЕПИТЕ', style: KodaType.monoStyle(accent, size: 11, weight: FontWeight.w800, spacing: 2.2)),
        const SizedBox(height: 26),
        KodaTapScale(
          scale: 0.96,
          onTap: () => widget.store.playTracks([top.track], 0, contextLabel: 'Хит #1'),
          child: SizedBox(
            width: 280,
            height: 204,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                // Spinning OLED Vinyl peeking from right side of cover sleeve!
                Positioned(
                  right: 4,
                  child: RotationTransition(
                    turns: _vinylSpinCtrl,
                    child: Container(
                      width: 186,
                      height: 186,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: RadialGradient(
                          colors: [
                            accent.withValues(alpha: 0.90),
                            const Color(0xFF0B0D12),
                            const Color(0xFF171A24),
                            const Color(0xFF08090D),
                          ],
                          stops: const [0.18, 0.22, 0.65, 1.0],
                        ),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.16), width: 1.0),
                        boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.28), blurRadius: 30)],
                      ),
                      child: Center(
                        child: Container(
                          width: 20,
                          height: 20,
                          decoration: const BoxDecoration(color: Color(0xFF050608), shape: BoxShape.circle),
                        ),
                      ),
                    ),
                  ),
                ),
                // Glossy Tilted Album Sleeve
                Transform.rotate(
                  angle: -0.04,
                  child: Container(
                    width: 194,
                    height: 194,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(22),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.65), blurRadius: 30, offset: const Offset(10, 14))],
                    ),
                    child: KodaCoverArt(url: top.track.cover, size: 194, radius: 22),
                  ),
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
          style: TextStyle(fontFamily: KodaType.display, fontSize: 32, fontWeight: FontWeight.w800, height: 1.08, letterSpacing: -0.9, color: Colors.white),
        ),
        const SizedBox(height: 6),
        Text(top.track.artistsDisplay, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.body(Colors.white70, size: 15.5)),
        const SizedBox(height: 18),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [accent.withValues(alpha: 0.22), accent2.withValues(alpha: 0.22)]),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: accent.withValues(alpha: 0.55)),
          ),
          child: Text('Включён ${top.plays} раз · Тапни на обложку для старта', style: KodaType.caption(Colors.white, size: 12.5, weight: FontWeight.w700)),
        ),
      ],
    );
  }

  /// SLIDE 3: Top-5 Magazine Chart + Musical Archetype!
  Widget _buildSlide3Top5AndPersona(Color accent, Color accent2) {
    return Column(
      key: ValueKey('s3_$_yearMode'),
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 4.5),
              decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(999)),
              child: Text(_personaTitle.toUpperCase(), style: KodaType.monoStyle(Colors.black, size: 10, weight: FontWeight.w800, spacing: 1.3)),
            ),
            const Spacer(),
            Text('ТОП-5 ТРЕКОВ', style: KodaType.monoStyle(Colors.white60, size: 10.5, weight: FontWeight.w700, spacing: 1.5)),
          ],
        ),
        const SizedBox(height: 8),
        Text(_personaSubtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: KodaType.body(Colors.white70, size: 13)),
        const SizedBox(height: 14),
        ...List.generate(_topTracks.length, (i) {
          final item = _topTracks[i];
          final isFirst = i == 0;
          return Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: KodaTapScale(
              scale: 0.97,
              onTap: () => widget.store.playTracks(_topTracks.map((e) => e.track).toList(), i, contextLabel: 'Топ-5 Recap'),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                decoration: BoxDecoration(
                  color: isFirst ? accent.withValues(alpha: 0.18) : Colors.black.withValues(alpha: 0.34),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isFirst ? accent.withValues(alpha: 0.55) : Colors.white.withValues(alpha: 0.10), width: 0.8),
                ),
                child: Row(
                  children: [
                    SizedBox(width: 26, child: Text('0${i + 1}', style: KodaType.monoStyle(isFirst ? accent : Colors.white38, size: 14, weight: FontWeight.w800))),
                    KodaCoverArt(url: item.track.cover, size: 40, radius: 9),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(item.track.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(Colors.white, size: 14, weight: FontWeight.w700)),
                          Text(item.track.primaryArtist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(Colors.white60, size: 11.5)),
                        ],
                      ),
                    ),
                    Text('${item.plays}×', style: KodaType.monoStyle(isFirst ? accent : Colors.white70, size: 11.5, weight: FontWeight.w700)),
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
            children: _topGenres.map((g) => _statPill('${g.name} · ${g.pct}%', accent2)).toList(),
          ),
        ],
      ],
    );
  }

  /// SLIDE 4: Perforated Concert-Ticket KODA PASS (3x PNG Share!)
  Widget _buildSlide4ConcertTicket(Color accent, Color accent2) {
    final prof = widget.store.profile;
    return Column(
      key: ValueKey('s4_$_yearMode'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        RepaintBoundary(
          key: _summaryCardKey,
          child: ClipPath(
            clipper: _TicketClipper(notchRadius: 14, notchPosRatio: 0.62),
            child: Container(
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Color.lerp(const Color(0xFF141724), accent2, 0.28)!,
                    const Color(0xFF0A0C12),
                  ],
                ),
                borderRadius: BorderRadius.circular(26),
                border: Border.all(color: Colors.white.withValues(alpha: 0.18), width: 1.0),
              ),
              child: Stack(
                children: [
                  Positioned(top: 0, left: 0, right: 0, child: KodaDotMatrixAura(color: accent, height: 105, step: 8.5)),
                  Padding(
                    padding: const EdgeInsets.all(22),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            KodaLogoMark(size: 18, letterColor: Colors.white, dotColor: accent),
                            const SizedBox(width: 8),
                            Text('KODA PASS · $_periodTitle', style: KodaType.monoStyle(Colors.white70, size: 10, weight: FontWeight.w800, spacing: 1.7)),
                            const Spacer(),
                            Text(prof?.displayName ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(accent, size: 11, weight: FontWeight.w700)),
                          ],
                        ),
                        const SizedBox(height: 18),
                        Row(
                          children: [
                            SizedBox(width: 76, height: 76, child: KodaDotMatrixCover(imageUrl: _topArtistCover, fallbackTint: accent, dotStep: 5.5, borderRadius: 18)),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text('АРТИСТ #1', style: KodaType.monoStyle(accent, size: 9.5, weight: FontWeight.w800, spacing: 1.4)),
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
                            _ticketStat('$_totalMinutes мин', 'в эфире', accent),
                            const SizedBox(width: 8),
                            _ticketStat('$_tracksCount', 'треков', Colors.white),
                            const SizedBox(width: 8),
                            _ticketStat('$_uniqueArtists', 'артистов', Colors.white),
                          ],
                        ),
                        const SizedBox(height: 22),
                        // Perforated dashed ticket tear line
                        Row(
                          children: List.generate(26, (_) => Expanded(
                            child: Container(height: 1.2, margin: const EdgeInsets.symmetric(horizontal: 2), color: Colors.white.withValues(alpha: 0.22)),
                          )),
                        ),
                        const SizedBox(height: 18),
                        if (_topTracks.isNotEmpty) ...[
                          Text('САУНДТРЕК ПЕРИОДА', style: KodaType.monoStyle(Colors.white54, size: 9.5, weight: FontWeight.w700, spacing: 1.5)),
                          const SizedBox(height: 8),
                          ...List.generate(_topTracks.take(3).length, (i) {
                            final t = _topTracks[i].track;
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 5),
                              child: Row(
                                children: [
                                  Text('0${i + 1} ', style: KodaType.monoStyle(i == 0 ? accent : Colors.white54, size: 12, weight: FontWeight.w800)),
                                  Expanded(child: Text('${t.title} — ${t.primaryArtist}', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.body(Colors.white.withValues(alpha: 0.92), size: 13.5, weight: FontWeight.w600))),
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
                      Text('Поделиться билетом PNG', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w800, color: Colors.black)),
                    ],
                  ),
          ),
        ),
      ],
    );
  }

  Widget _statPill(String text, Color accent) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.34),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: accent.withValues(alpha: 0.38), width: 0.8),
      ),
      child: Text(text, style: KodaType.caption(Colors.white, size: 12, weight: FontWeight.w700)),
    );
  }

  Widget _ticketStat(String val, String label, Color col) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(12)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(val, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(col, size: 14.5, weight: FontWeight.w800)),
            Text(label, style: KodaType.caption(Colors.white54, size: 10.5)),
          ],
        ),
      ),
    );
  }
}

class _SonicPosterRingsPainter extends CustomPainter {
  final Color accent;
  final Color accent2;
  final int slideIndex;
  const _SonicPosterRingsPainter({required this.accent, required this.accent2, required this.slideIndex});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(
      slideIndex.isEven ? size.width * 0.82 : size.width * 0.18,
      size.height * (0.24 + (slideIndex % 3) * 0.12),
    );
    for (int i = 1; i <= 5; i++) {
      final r = i * 68.0;
      canvas.drawCircle(
        center,
        r,
        Paint()
          ..color = (i.isEven ? accent : accent2).withValues(alpha: (0.12 - i * 0.018).clamp(0.02, 0.12).toDouble())
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _SonicPosterRingsPainter old) =>
      old.accent != accent || old.accent2 != accent2 || old.slideIndex != slideIndex;
}

class _RhythmSplinePainter extends CustomPainter {
  final List<int> counts;
  final Color accent;
  final Color accent2;
  const _RhythmSplinePainter({required this.counts, required this.accent, required this.accent2});

  @override
  void paint(Canvas canvas, Size size) {
    if (counts.length < 4) return;
    final maxV = counts.fold<int>(1, math.max);
    final pts = <Offset>[];
    for (int i = 0; i < 4; i++) {
      final x = (size.width / 3) * i;
      final norm = (counts[i] / maxV).clamp(0.10, 1.0).toDouble();
      final y = size.height - norm * (size.height - 16) - 6;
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
          colors: [accent.withValues(alpha: 0.34), accent2.withValues(alpha: 0.02)],
        ).createShader(Offset.zero & size),
    );
    canvas.drawPath(
      line,
      Paint()
        ..shader = LinearGradient(colors: [accent2, accent]).createShader(Offset.zero & size)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round,
    );

    for (int i = 0; i < pts.length; i++) {
      final isPeak = counts[i] == maxV && counts[i] > 0;
      if (isPeak) {
        canvas.drawCircle(pts[i], 10, Paint()..color = accent.withValues(alpha: 0.25));
      }
      canvas.drawCircle(pts[i], isPeak ? 5.0 : 3.5, Paint()..color = isPeak ? accent : Colors.white);
    }
  }

  @override
  bool shouldRepaint(covariant _RhythmSplinePainter old) => old.counts != counts || old.accent != accent;
}

class _TicketClipper extends CustomClipper<Path> {
  final double notchRadius;
  final double notchPosRatio;
  const _TicketClipper({this.notchRadius = 14, this.notchPosRatio = 0.62});

  @override
  Path getClip(Size size) {
    final ny = size.height * notchPosRatio;
    final p = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(26)))
      ..addOval(Rect.fromCircle(center: Offset(0, ny), radius: notchRadius))
      ..addOval(Rect.fromCircle(center: Offset(size.width, ny), radius: notchRadius))
      ..fillType = PathFillType.evenOdd;
    return p;
  }

  @override
  bool shouldReclip(covariant _TicketClipper old) =>
      old.notchRadius != notchRadius || old.notchPosRatio != notchPosRatio;
}
