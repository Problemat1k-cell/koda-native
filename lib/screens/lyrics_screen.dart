import 'dart:async';
import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import '../widgets/koda_icons.dart';
import '../widgets/track_tile.dart';

class LyricsScreen extends StatefulWidget {
  final KodaAppState appState;
  const LyricsScreen({super.key, required this.appState});

  @override
  State<LyricsScreen> createState() => _LyricsScreenState();
}

class _LyricsScreenState extends State<LyricsScreen> {
  final ScrollController _scrollCtrl = ScrollController();
  List<GlobalKey> _lineKeys = [];
  KodaLyricsResult _result = const KodaLyricsResult();
  String _loadedTrackKey = '';
  bool _loading = true;
  int _lastActiveIdx = -1;
  bool _userScrolled = false;
  Timer? _resumeAutoTimer;
  double? _seekDrag;

  @override
  void initState() {
    super.initState();
    widget.appState.positionNotifier.addListener(_onPositionTick);
    widget.appState.addListener(_onTrackChanged);
    _loadCurrentTrackLyrics();
  }

  @override
  void dispose() {
    _resumeAutoTimer?.cancel();
    widget.appState.positionNotifier.removeListener(_onPositionTick);
    widget.appState.removeListener(_onTrackChanged);
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onTrackChanged() {
    final cur = widget.appState.currentTrack;
    if (cur != null && cur.trackKey != _loadedTrackKey) {
      _loadCurrentTrackLyrics();
    }
  }

  Future<void> _loadCurrentTrackLyrics() async {
    final cur = widget.appState.currentTrack;
    if (cur == null) return;
    _loadedTrackKey = cur.trackKey;
    if (mounted) {
      setState(() {
        _loading = true;
        _result = const KodaLyricsResult();
        _lineKeys = [];
        _lastActiveIdx = -1;
        _userScrolled = false;
      });
    }
    final res = await widget.appState.api.fetchLyrics(cur);
    if (!mounted || cur.trackKey != _loadedTrackKey) return;
    setState(() {
      _loading = false;
      _result = res;
      _lineKeys = List.generate(res.lines.length, (_) => GlobalKey());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _onPositionTick());
  }

  int _computeActiveIndex(Duration pos) {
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
    final activeIdx = _computeActiveIndex(widget.appState.positionNotifier.value);
    if (activeIdx != _lastActiveIdx) {
      _lastActiveIdx = activeIdx;
      if (!_userScrolled && activeIdx >= 0 && activeIdx < _lineKeys.length) {
        _scrollToLine(activeIdx);
      }
    }
  }

  void _scrollToLine(int idx) {
    if (idx < 0 || idx >= _lineKeys.length) return;
    final ctx = _lineKeys[idx].currentContext;
    if (ctx != null) {
      Scrollable.ensureVisible(
        ctx,
        alignment: 0.36,
        duration: const Duration(milliseconds: 420),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void _onUserScrollStart() {
    if (!_result.synced) return;
    _resumeAutoTimer?.cancel();
    if (!_userScrolled) setState(() => _userScrolled = true);
    _resumeAutoTimer = Timer(const Duration(seconds: 4), () {
      if (mounted) setState(() => _userScrolled = false);
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final track = widget.appState.currentTrack;
        if (track == null) return const Scaffold(backgroundColor: KodaColors.bg);

        return Scaffold(
          backgroundColor: const Color(0xFF0A0B0F),
          body: Stack(
            fit: StackFit.expand,
            children: [
              // Rich blurred album artwork atmosphere
              if (track.cover.startsWith('http'))
                Opacity(
                  opacity: 0.34,
                  child: ImageFiltered(
                    imageFilter: ImageFilter.blur(sigmaX: 55, sigmaY: 55),
                    child: CachedNetworkImage(
                      imageUrl: track.cover,
                      fit: BoxFit.cover,
                      memCacheWidth: 160,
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
                      Colors.black.withValues(alpha: 0.45),
                      Colors.black.withValues(alpha: 0.62),
                      const Color(0xEE08090C),
                    ],
                  ),
                ),
              ),

              SafeArea(
                child: Column(
                  children: [
                    // Top Bar
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 16, 10),
                      child: Row(
                        children: [
                          TrackCoverArt(url: track.cover, size: 42, radius: 10),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  track.title,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 15.5, fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 1),
                                Text(
                                  track.artistsDisplay,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 12.5, color: KodaColors.text2),
                                ),
                              ],
                            ),
                          ),
                          KodaTapScale(
                            onTap: () => Navigator.of(context).pop(),
                            child: Container(
                              width: 36,
                              height: 36,
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.12),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                              ),
                              child: const Icon(CupertinoIcons.chevron_down, size: 18, color: Colors.white),
                            ),
                          ),
                        ],
                      ),
                    ),

                    // Lyrics body with top/bottom fade mask
                    Expanded(
                      child: Stack(
                        children: [
                          if (_loading)
                            const Center(child: CircularProgressIndicator(color: KodaColors.lime))
                          else if (_result.lines.isEmpty)
                            Center(
                              child: Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 32),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: const [
                                    KodaVectorIcon(KodaIconType.lyrics, size: 42, color: KodaColors.text3),
                                    SizedBox(height: 14),
                                    Text(
                                      'Текст пока недоступен',
                                      style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                                    ),
                                    SizedBox(height: 6),
                                    Text(
                                      'Для этого трека ещё нет текста в базе LRCLIB',
                                      textAlign: TextAlign.center,
                                      style: TextStyle(fontSize: 13.5, color: KodaColors.text2),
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
                                  _onUserScrollStart();
                                  return false;
                                },
                                child: ValueListenableBuilder<Duration>(
                                  valueListenable: widget.appState.positionNotifier,
                                  builder: (_, pos, __) {
                                    final activeIdx = _computeActiveIndex(pos);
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
                                                    widget.appState.hapticSelection();
                                                    setState(() => _userScrolled = false);
                                                    widget.appState.seekTo(line.time);
                                                    if (!widget.appState.isPlaying) {
                                                      widget.appState.togglePlayPause();
                                                    }
                                                  }
                                                : null,
                                            child: Padding(
                                              padding: const EdgeInsets.symmetric(vertical: 11),
                                              child: AnimatedScale(
                                                scale: isAct ? 1.0 : 0.94,
                                                alignment: Alignment.centerLeft,
                                                duration: const Duration(milliseconds: 280),
                                                curve: Curves.easeOutCubic,
                                                child: AnimatedDefaultTextStyle(
                                                  duration: const Duration(milliseconds: 260),
                                                  style: TextStyle(
                                                    fontSize: 25,
                                                    fontWeight: FontWeight.w800,
                                                    height: 1.28,
                                                    letterSpacing: -0.4,
                                                    color: isAct
                                                        ? Colors.white
                                                        : (isPast
                                                            ? Colors.white.withValues(alpha: 0.42)
                                                            : Colors.white.withValues(alpha: 0.28)),
                                                    shadows: isAct && _result.synced
                                                        ? [
                                                            Shadow(
                                                              color: Colors.white.withValues(alpha: 0.28),
                                                              blurRadius: 16,
                                                            ),
                                                          ]
                                                        : null,
                                                  ),
                                                  child: Text(line.text),
                                                ),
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
                                      color: Colors.black.withValues(alpha: 0.72),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: KodaColors.lime.withValues(alpha: 0.45)),
                                    ),
                                    child: const Text(
                                      'К текущей строке',
                                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: KodaColors.lime),
                                    ),
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),

                    // Frosted playback controls footer
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                      child: Column(
                        children: [
                          ValueListenableBuilder<Duration>(
                            valueListenable: widget.appState.positionNotifier,
                            builder: (_, pos, __) {
                              final durSec = widget.appState.durationNotifier.value.inSeconds > 0
                                  ? widget.appState.durationNotifier.value.inSeconds
                                  : (track.duration > 0 ? track.duration : 1);
                              final posSec = pos.inSeconds.clamp(0, durSec);
                              final val = _seekDrag ?? (posSec / durSec).clamp(0.0, 1.0);
                              return Column(
                                children: [
                                  Slider(
                                    value: val,
                                    onChanged: (v) => setState(() => _seekDrag = v),
                                    onChangeEnd: (v) {
                                      setState(() => _seekDrag = null);
                                      widget.appState.seekTo(Duration(seconds: (v * durSec).round()));
                                    },
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.symmetric(horizontal: 6),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Text(formatDurationSec((val * durSec).round()), style: const TextStyle(fontSize: 11, color: KodaColors.text2)),
                                        Text(formatDurationSec(durSec), style: const TextStyle(fontSize: 11, color: KodaColors.text2)),
                                      ],
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              IconButton(
                                onPressed: widget.appState.previousTrack,
                                icon: const KodaVectorIcon(KodaIconType.prev, size: 26, color: Colors.white),
                              ),
                              const SizedBox(width: 24),
                              KodaTapScale(
                                scale: 0.90,
                                onTap: widget.appState.togglePlayPause,
                                child: Container(
                                  width: 56,
                                  height: 56,
                                  decoration: const BoxDecoration(color: Colors.white, shape: BoxShape.circle),
                                  child: Center(
                                    child: KodaVectorIcon(
                                      widget.appState.isPlaying ? KodaIconType.pause : KodaIconType.play,
                                      size: 24,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 24),
                              IconButton(
                                onPressed: widget.appState.nextTrack,
                                icon: const KodaVectorIcon(KodaIconType.next, size: 26, color: Colors.white),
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
