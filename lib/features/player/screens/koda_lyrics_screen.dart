import 'dart:async';
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';

class KodaLyricsScreen extends StatefulWidget {
  final KodaStore store;
  const KodaLyricsScreen({super.key, required this.store});

  @override
  State<KodaLyricsScreen> createState() => _KodaLyricsScreenState();
}

class _KodaLyricsScreenState extends State<KodaLyricsScreen> {
  final ScrollController _scrollCtrl = ScrollController();
  List<GlobalKey> _lineKeys = [];
  KodaLyricsResult _result = const KodaLyricsResult();
  String _loadedKey = '';
  bool _loading = true;
  int _lastActiveIdx = -1;
  bool _userScrolled = false;
  Timer? _resumeAutoTimer;
  double? _dragFrac;

  @override
  void initState() {
    super.initState();
    widget.store.positionNotifier.addListener(_onPositionTick);
    widget.store.addListener(_onStoreChanged);
    _loadLyrics();
  }

  @override
  void dispose() {
    _resumeAutoTimer?.cancel();
    widget.store.positionNotifier.removeListener(_onPositionTick);
    widget.store.removeListener(_onStoreChanged);
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onStoreChanged() {
    final cur = widget.store.currentTrack;
    if (cur != null && cur.trackKey != _loadedKey) {
      _loadLyrics();
    }
  }

  Future<void> _loadLyrics() async {
    final cur = widget.store.currentTrack;
    if (cur == null) return;
    _loadedKey = cur.trackKey;
    if (mounted) {
      setState(() {
        _loading = true;
        _result = const KodaLyricsResult();
        _lineKeys = [];
        _lastActiveIdx = -1;
        _userScrolled = false;
      });
    }
    final res = await widget.store.api.fetchLyrics(cur);
    if (!mounted || cur.trackKey != _loadedKey) return;
    setState(() {
      _loading = false;
      _result = res;
      _lineKeys = List.generate(res.lines.length, (_) => GlobalKey());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _onPositionTick());
  }

  int _activeIndexAt(Duration pos) {
    if (!_result.synced || _result.lines.isEmpty) return -1;
    int idx = -1;
    for (int i = 0; i < _result.lines.length; i++) {
      if (pos >= _result.lines[i].time) {
        idx = i;
      } else {
        break;
      }
    }
    return idx;
  }

  void _onPositionTick() {
    if (!mounted || !_result.synced || _result.lines.isEmpty) return;
    final idx = _activeIndexAt(widget.store.positionNotifier.value);
    if (idx != _lastActiveIdx) {
      _lastActiveIdx = idx;
      if (!_userScrolled && idx >= 0 && idx < _lineKeys.length) {
        _scrollToLine(idx);
      }
    }
  }

  void _scrollToLine(int idx) {
    if (idx < 0 || idx >= _lineKeys.length) return;
    final ctx = _lineKeys[idx].currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.34,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _onUserScroll() {
    if (!_result.synced) return;
    _resumeAutoTimer?.cancel();
    if (!_userScrolled) setState(() => _userScrolled = true);
    _resumeAutoTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _userScrolled = false);
    });
  }

  void _openFontScaleSheet() {
    widget.store.hapticLight();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return AnimatedBuilder(
          animation: widget.store,
          builder: (_, __) {
            final scale = widget.store.settings.lyricFontScale;
            return Container(
              decoration: const BoxDecoration(
                color: Color(0xFF141417),
                borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
              ),
              padding: EdgeInsets.fromLTRB(22, 14, 22, 20 + MediaQuery.of(ctx).padding.bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 36,
                      height: 4,
                      decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4)),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Размер текста', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white)),
                      Text('${(scale * 100).round()}%', style: KodaType.tabular(Colors.white70, size: 12.5, weight: FontWeight.w600)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      _sizePresetBtn('Мелкий', 0.85, scale),
                      const SizedBox(width: 8),
                      _sizePresetBtn('Обычный', 1.0, scale),
                      const SizedBox(width: 8),
                      _sizePresetBtn('Крупный', 1.18, scale),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    );
  }

  Widget _sizePresetBtn(String label, double val, double current) {
    final active = (current - val).abs() < 0.05;
    return Expanded(
      child: KodaTapScale(
        scale: 0.94,
        onTap: () {
          widget.store.hapticSelection();
          widget.store.updateSettings(widget.store.settings.copyWith(lyricFontScale: val));
        },
        child: Container(
          height: 38,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? Colors.white : const Color(0xFF222228),
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: active ? Colors.black : Colors.white70,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildKaraokeLine(KodaLyricLine line, Duration pos, bool isActive, bool isPast, double fontSize) {
    final baseStyle = TextStyle(
      fontFamily: KodaType.display,
      fontSize: fontSize,
      fontWeight: FontWeight.w800,
      height: 1.28,
      letterSpacing: -0.4,
    );

    if (!isActive || !_result.synced || line.words.isEmpty) {
      return Text(
        line.text,
        style: baseStyle.copyWith(
          color: isActive
              ? Colors.white
              : (isPast ? Colors.white.withValues(alpha: 0.36) : Colors.white.withValues(alpha: 0.24)),
        ),
      );
    }

    // Word-by-word progressive illumination (Dotify karaoke style — zero blurry outlines!)
    final spans = <InlineSpan>[];
    for (int i = 0; i < line.words.length; i++) {
      final w = line.words[i];
      final reached = pos >= w.start;
      final wordColor = reached ? Colors.white : Colors.white.withValues(alpha: 0.38);
      spans.add(
        TextSpan(
          text: i == line.words.length - 1 ? w.text : '${w.text} ',
          style: baseStyle.copyWith(color: wordColor),
        ),
      );
    }
    return RichText(text: TextSpan(children: spans));
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final track = widget.store.currentTrack;
        if (track == null) return const Scaffold(backgroundColor: Colors.black);
        final fontSize = 24.0 * widget.store.settings.lyricFontScale;

        return Scaffold(
          backgroundColor: const Color(0xFF070709),
          body: Stack(
            fit: StackFit.expand,
            children: [
              if (track.cover.startsWith('http'))
                Opacity(
                  opacity: 0.24,
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 65, sigmaY: 65),
                    child: CachedNetworkImage(
                      imageUrl: track.cover,
                      httpHeaders: kKodaImageHeaders,
                      fit: BoxFit.cover,
                      memCacheWidth: 140,
                      errorWidget: (_, __, ___) => const SizedBox.shrink(),
                    ),
                  ),
                ),
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.50),
                      Colors.black.withValues(alpha: 0.72),
                      const Color(0xF2060608),
                    ],
                  ),
                ),
              ),
              SafeArea(
                child: Column(
                  children: [
                    // Header
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 16, 10),
                      child: Row(
                        children: [
                          KodaCoverArt(
                            url: track.cover,
                            size: 40,
                            radius: 10,
                            fallbackArtist: track.primaryArtist,
                            fallbackTitle: track.title,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  track.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: Colors.white),
                                ),
                                Text(
                                  track.artistsDisplay,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 12.5, color: Colors.white.withValues(alpha: 0.58)),
                                ),
                              ],
                            ),
                          ),
                          KodaTapScale(
                            scale: 0.88,
                            onTap: _openFontScaleSheet,
                            child: Container(
                              height: 34,
                              padding: const EdgeInsets.symmetric(horizontal: 11),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: const Text('Аа', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
                            ),
                          ),
                          const SizedBox(width: 8),
                          KodaTapScale(
                            scale: 0.88,
                            onTap: () => Navigator.of(context).pop(),
                            child: Container(
                              width: 34,
                              height: 34,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.10),
                                shape: BoxShape.circle,
                              ),
                              child: const Center(
                                child: KodaVectorIcon(KodaIcon.chevronDown, size: 18, color: Colors.white),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Karaoke Lyrics Body (long-press anywhere to adjust text size!)
                    Expanded(
                      child: GestureDetector(
                        onLongPress: _openFontScaleSheet,
                        child: Stack(
                          children: [
                            if (_loading)
                              const Center(child: CircularProgressIndicator(color: Colors.white))
                            else if (_result.lines.isEmpty)
                              Center(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 32),
                                  child: Column(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      KodaVectorIcon(KodaIcon.lyrics, size: 38, color: Colors.white.withValues(alpha: 0.32)),
                                      const SizedBox(height: 14),
                                      const Text('Текст пока недоступен', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700, color: Colors.white)),
                                      const SizedBox(height: 6),
                                      Text(
                                        'Для этого трека ещё нет синхронизированных слов',
                                        textAlign: TextAlign.center,
                                        style: TextStyle(fontSize: 13, color: Colors.white.withValues(alpha: 0.55)),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                            else
                              ShaderMask(
                                shaderCallback: (rect) => const LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Colors.transparent, Colors.white, Colors.white, Colors.transparent],
                                  stops: [0.0, 0.08, 0.88, 1.0],
                                ).createShader(rect),
                                blendMode: BlendMode.dstIn,
                                child: NotificationListener<UserScrollNotification>(
                                  onNotification: (_) {
                                    _onUserScroll();
                                    return false;
                                  },
                                  child: ValueListenableBuilder<Duration>(
                                    valueListenable: widget.store.positionNotifier,
                                    builder: (_, pos, __) {
                                      final activeIdx = _activeIndexAt(pos);
                                      return SingleChildScrollView(
                                        controller: _scrollCtrl,
                                        physics: const BouncingScrollPhysics(),
                                        padding: const EdgeInsets.fromLTRB(26, 36, 26, 120),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: List.generate(_result.lines.length, (idx) {
                                            final line = _result.lines[idx];
                                            final isAct = !_result.synced || idx == activeIdx;
                                            final isPast = _result.synced && idx < activeIdx;
                                            return GestureDetector(
                                              key: _lineKeys[idx],
                                              behavior: HitTestBehavior.opaque,
                                              onTap: _result.synced
                                                  ? () {
                                                      widget.store.hapticSelection();
                                                      setState(() => _userScrolled = false);
                                                      widget.store.seekTo(line.time);
                                                      if (!widget.store.isPlaying) widget.store.togglePlayPause();
                                                    }
                                                  : null,
                                              child: Padding(
                                                padding: const EdgeInsets.symmetric(vertical: 10),
                                                child: AnimatedScale(
                                                  scale: isAct ? 1.0 : 0.96,
                                                  alignment: Alignment.centerLeft,
                                                  duration: const Duration(milliseconds: 220),
                                                  curve: Curves.easeOutCubic,
                                                  child: _buildKaraokeLine(line, pos, isAct, isPast, fontSize),
                                                ),
                                              ),
                                            );
                                          }),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                            if (_userScrolled && _result.synced && _lastActiveIdx >= 0)
                              Positioned(
                                bottom: 14,
                                left: 0,
                                right: 0,
                                child: Center(
                                  child: KodaTapScale(
                                    onTap: () {
                                      setState(() => _userScrolled = false);
                                      _scrollToLine(_lastActiveIdx);
                                    },
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                                      decoration: BoxDecoration(
                                        color: Colors.black.withValues(alpha: 0.78),
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(color: Colors.white.withValues(alpha: 0.22)),
                                      ),
                                      child: const Text(
                                        'К текущей строке',
                                        style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white),
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),

                    // Compact Bottom Scrubber + Transport
                    Padding(
                      padding: const EdgeInsets.fromLTRB(22, 6, 22, 16),
                      child: Column(
                        children: [
                          ValueListenableBuilder<Duration>(
                            valueListenable: widget.store.positionNotifier,
                            builder: (_, pos, __) {
                              final durSec = widget.store.durationNotifier.value.inSeconds > 0
                                  ? widget.store.durationNotifier.value.inSeconds
                                  : (track.duration > 0 ? track.duration : 1);
                              final frac = _dragFrac ?? (pos.inSeconds / durSec).clamp(0.0, 1.0);
                              return Column(
                                children: [
                                  LayoutBuilder(
                                    builder: (_, cons) {
                                      final w = cons.maxWidth;
                                      return GestureDetector(
                                        behavior: HitTestBehavior.opaque,
                                        onHorizontalDragUpdate: (d) => setState(() => _dragFrac = (d.localPosition.dx / w).clamp(0.0, 1.0)),
                                        onHorizontalDragEnd: (_) {
                                          final f = _dragFrac;
                                          setState(() => _dragFrac = null);
                                          if (f != null) widget.store.seekTo(Duration(seconds: (f * durSec).round()));
                                        },
                                        onTapDown: (d) {
                                          final f = (d.localPosition.dx / w).clamp(0.0, 1.0);
                                          widget.store.seekTo(Duration(seconds: (f * durSec).round()));
                                        },
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(vertical: 10),
                                          child: ClipRRect(
                                            borderRadius: BorderRadius.circular(999),
                                            child: LinearProgressIndicator(
                                              value: frac,
                                              minHeight: 3.5,
                                              backgroundColor: Colors.white.withValues(alpha: 0.16),
                                              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
                                            ),
                                          ),
                                        ),
                                      );
                                    },
                                  ),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(formatDurationSec((frac * durSec).round()), style: KodaType.tabular(Colors.white54, size: 11)),
                                      Text(formatDurationSec(durSec), style: KodaType.tabular(Colors.white54, size: 11)),
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              KodaTapScale(
                                scale: 0.86,
                                onTap: widget.store.previousTrack,
                                child: const Padding(
                                  padding: EdgeInsets.all(10),
                                  child: KodaVectorIcon(KodaIcon.prev, size: 24, color: Colors.white),
                                ),
                              ),
                              const SizedBox(width: 24),
                              KodaTapScale(
                                scale: 0.90,
                                onTap: widget.store.togglePlayPause,
                                child: Container(
                                  width: 54,
                                  height: 54,
                                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                  child: Center(
                                    child: KodaVectorIcon(
                                      widget.store.isPlaying ? KodaIcon.pause : KodaIcon.play,
                                      size: 22,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 24),
                              KodaTapScale(
                                scale: 0.86,
                                onTap: () => widget.store.nextTrack(userInitiated: true),
                                child: const Padding(
                                  padding: EdgeInsets.all(10),
                                  child: KodaVectorIcon(KodaIcon.next, size: 24, color: Colors.white),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
