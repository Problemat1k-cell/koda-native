import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';

class FullPlayerScreen extends StatefulWidget {
  final KodaAppState appState;
  const FullPlayerScreen({super.key, required this.appState});

  @override
  State<FullPlayerScreen> createState() => _FullPlayerScreenState();
}

class _FullPlayerScreenState extends State<FullPlayerScreen> with SingleTickerProviderStateMixin {
  double? _sliderDragValue;
  double _dragOffsetY = 0.0;
  bool _isDraggingSheet = false;
  late final AnimationController _snapCtrl;
  Animation<double>? _snapAnim;

  @override
  void initState() {
    super.initState();
    _snapCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 240));
  }

  @override
  void dispose() {
    _snapCtrl.dispose();
    super.dispose();
  }

  void _onDragStart(DragStartDetails details) {
    _snapCtrl.stop();
    setState(() => _isDraggingSheet = true);
  }

  void _onDragUpdate(DragUpdateDetails details) {
    final next = (_dragOffsetY + details.delta.dy).clamp(0.0, 600.0);
    setState(() => _dragOffsetY = next);
  }

  void _onDragEnd(DragEndDetails details) {
    setState(() => _isDraggingSheet = false);
    final velocity = details.primaryVelocity ?? 0.0;
    final screenH = MediaQuery.of(context).size.height;
    if (_dragOffsetY > 130 || velocity > 520) {
      Navigator.of(context).pop();
      return;
    }
    _snapAnim = Tween<double>(begin: _dragOffsetY, end: 0.0).animate(
      CurvedAnimation(parent: _snapCtrl, curve: Curves.easeOutCubic),
    )..addListener(() {
        if (mounted) setState(() => _dragOffsetY = _snapAnim?.value ?? 0.0);
      });
    _snapCtrl.forward(from: 0.0);
    if (screenH <= 0) setState(() => _dragOffsetY = 0.0);
  }

  void _openQueueSheet(BuildContext context) {
    widget.appState.hapticLight();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF141418),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(26)),
      ),
      builder: (_) {
        return DraggableScrollableSheet(
          initialChildSize: 0.65,
          maxChildSize: 0.9,
          minChildSize: 0.35,
          expand: false,
          builder: (_, scrollCtrl) {
            return AnimatedBuilder(
              animation: widget.appState,
              builder: (_, __) {
                final q = widget.appState.queue;
                return Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.28),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 14, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            'Очередь (${q.length})',
                            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                          ),
                          TextButton(
                            onPressed: () => Navigator.pop(context),
                            child: const Text('Готово', style: TextStyle(color: KodaColors.lime)),
                          ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: ListView.builder(
                        controller: scrollCtrl,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                        itemCount: q.length,
                        itemBuilder: (_, idx) => KodaTrackTile(
                          track: q[idx],
                          appState: widget.appState,
                          onTap: () => widget.appState.playQueueAt(idx),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  void _openLyricsSheet(BuildContext context, KodaTrack track) {
    widget.appState.hapticLight();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF11131A),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _LyricsSheetContent(track: track, appState: widget.appState),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenH = MediaQuery.of(context).size.height;
    final dragRatio = (_dragOffsetY / (screenH * 0.55)).clamp(0.0, 1.0);
    final cornerRadius = dragRatio * 34.0;
    final sheetScale = 1.0 - dragRatio * 0.04;

    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final track = widget.appState.currentTrack;
        if (track == null) return const SizedBox.shrink();

        final liked = widget.appState.isLiked(track);
        final saved = widget.appState.isOfflineSaved(track);
        final downloading = widget.appState.isDownloading(track);
        final fx = widget.appState.fxMode;
        final fxLabel = fx == 'normal' ? 'FX' : (fx == 'slowed' ? 'Slowed' : 'Sped');
        final ambientOn = widget.appState.settings.ambient;

        return Material(
          color: Colors.transparent,
          child: Transform.translate(
            offset: Offset(0, _dragOffsetY),
            child: Transform.scale(
              scale: sheetScale,
              alignment: Alignment.topCenter,
              child: ClipRRect(
                borderRadius: BorderRadius.vertical(top: Radius.circular(cornerRadius)),
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onVerticalDragStart: _onDragStart,
                  onVerticalDragUpdate: _onDragUpdate,
                  onVerticalDragEnd: _onDragEnd,
                  child: Container(
                    color: const Color(0xFF08080B),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (ambientOn && track.cover.startsWith('http'))
                          Opacity(
                            opacity: 0.28,
                            child: ImageFiltered(
                              imageFilter: ImageFilter.blur(sigmaX: 46, sigmaY: 46),
                              child: CachedNetworkImage(
                                imageUrl: track.cover,
                                fit: BoxFit.cover,
                                memCacheWidth: 200,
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
                                Colors.black.withValues(alpha: 0.25),
                                Colors.black.withValues(alpha: 0.78),
                                const Color(0xFF07070A),
                              ],
                            ),
                          ),
                        ),
                        SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            child: Column(
                              children: [
                                const SizedBox(height: 8),
                                Container(
                                  width: 40,
                                  height: 4.5,
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: _isDraggingSheet ? 0.55 : 0.28),
                                    borderRadius: BorderRadius.circular(4),
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    _circleBtn(
                                      icon: CupertinoIcons.chevron_down,
                                      onTap: () => Navigator.of(context).pop(),
                                    ),
                                    Expanded(
                                      child: Text(
                                        widget.appState.playContext,
                                        textAlign: TextAlign.center,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: const TextStyle(
                                          fontSize: 13,
                                          fontWeight: FontWeight.w600,
                                          color: KodaColors.text2,
                                        ),
                                      ),
                                    ),
                                    _circleBtn(
                                      icon: saved
                                          ? CupertinoIcons.checkmark_alt_circle_fill
                                          : CupertinoIcons.arrow_down_to_line,
                                      color: saved ? KodaColors.lime : Colors.white,
                                      loading: downloading,
                                      onTap: () => widget.appState.toggleOfflineDownload(track),
                                    ),
                                  ],
                                ),
                                const Spacer(),
                                AnimatedScale(
                                  scale: widget.appState.isPlaying ? 1.0 : 0.90,
                                  duration: const Duration(milliseconds: 280),
                                  curve: Curves.easeOutCubic,
                                  child: ConstrainedBox(
                                    constraints: const BoxConstraints(maxWidth: 320, maxHeight: 320),
                                    child: AspectRatio(
                                      aspectRatio: 1,
                                      child: Container(
                                        decoration: BoxDecoration(
                                          borderRadius: BorderRadius.circular(24),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black.withValues(alpha: widget.appState.isPlaying ? 0.72 : 0.45),
                                              blurRadius: widget.appState.isPlaying ? 46 : 24,
                                              offset: const Offset(0, 20),
                                            ),
                                          ],
                                        ),
                                        child: TrackCoverArt(url: track.cover, size: 320, radius: 24),
                                      ),
                                    ),
                                  ),
                                ),
                                const Spacer(),
                                Row(
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(
                                            track.title,
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: const TextStyle(
                                              fontSize: 22,
                                              fontWeight: FontWeight.w800,
                                              letterSpacing: -0.4,
                                            ),
                                          ),
                                          const SizedBox(height: 4),
                                          GestureDetector(
                                            onTap: () {
                                              Navigator.of(context).push(
                                                MaterialPageRoute<void>(
                                                  builder: (_) => ArtistScreen(
                                                    artistName: track.primaryArtist,
                                                    appState: widget.appState,
                                                  ),
                                                ),
                                              );
                                            },
                                            child: Text(
                                              track.artistsDisplay,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: const TextStyle(
                                                fontSize: 15,
                                                fontWeight: FontWeight.w500,
                                                color: KodaColors.text2,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: () => widget.appState.toggleLike(track),
                                      icon: Icon(
                                        liked ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                                        size: 26,
                                        color: liked ? KodaColors.lime : KodaColors.text2,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),

                                // Isolated high-frequency seek slider & timestamps
                                ValueListenableBuilder<Duration>(
                                  valueListenable: widget.appState.positionNotifier,
                                  builder: (_, pos, __) {
                                    final durSec = widget.appState.durationNotifier.value.inSeconds > 0
                                        ? widget.appState.durationNotifier.value.inSeconds
                                        : (track.duration > 0 ? track.duration : 1);
                                    final posSec = pos.inSeconds.clamp(0, durSec);
                                    final sliderVal = _sliderDragValue ?? (posSec / durSec).clamp(0.0, 1.0);
                                    return Column(
                                      children: [
                                        Slider(
                                          value: sliderVal,
                                          onChanged: (v) => setState(() => _sliderDragValue = v),
                                          onChangeEnd: (v) {
                                            setState(() => _sliderDragValue = null);
                                            widget.appState.seekTo(Duration(seconds: (v * durSec).round()));
                                          },
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 4),
                                          child: Row(
                                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                            children: [
                                              Text(
                                                formatDurationSec((sliderVal * durSec).round()),
                                                style: const TextStyle(fontSize: 11.5, color: KodaColors.text3),
                                              ),
                                              Text(
                                                formatDurationSec(durSec),
                                                style: const TextStyle(fontSize: 11.5, color: KodaColors.text3),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    );
                                  },
                                ),

                                const SizedBox(height: 12),
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    IconButton(
                                      onPressed: widget.appState.toggleShuffle,
                                      icon: Icon(
                                        CupertinoIcons.shuffle,
                                        size: 22,
                                        color: widget.appState.shuffle ? KodaColors.lime : KodaColors.text2,
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: widget.appState.previousTrack,
                                      icon: const Icon(CupertinoIcons.backward_end_fill, size: 28, color: Colors.white),
                                    ),
                                    GestureDetector(
                                      onTap: widget.appState.togglePlayPause,
                                      child: Container(
                                        width: 68,
                                        height: 68,
                                        decoration: const BoxDecoration(
                                          color: Colors.white,
                                          shape: BoxShape.circle,
                                        ),
                                        child: Center(
                                          child: widget.appState.loadingTrack
                                              ? const SizedBox(
                                                  width: 24,
                                                  height: 24,
                                                  child: CircularProgressIndicator(strokeWidth: 2.6, color: Colors.black),
                                                )
                                              : Icon(
                                                  widget.appState.isPlaying
                                                      ? CupertinoIcons.pause_fill
                                                      : CupertinoIcons.play_fill,
                                                  size: 30,
                                                  color: Colors.black,
                                                ),
                                        ),
                                      ),
                                    ),
                                    IconButton(
                                      onPressed: widget.appState.nextTrack,
                                      icon: const Icon(CupertinoIcons.forward_end_fill, size: 28, color: Colors.white),
                                    ),
                                    IconButton(
                                      onPressed: widget.appState.toggleRepeat,
                                      icon: Icon(
                                        CupertinoIcons.repeat,
                                        size: 22,
                                        color: widget.appState.repeat ? KodaColors.lime : KodaColors.text2,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 18),
                                Row(
                                  children: [
                                    Expanded(
                                      child: _actionPill(
                                        icon: Icons.lyrics_rounded,
                                        label: 'Текст',
                                        active: false,
                                        onTap: () => _openLyricsSheet(context, track),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _actionPill(
                                        icon: CupertinoIcons.list_bullet,
                                        label: 'Очередь',
                                        active: false,
                                        onTap: () => _openQueueSheet(context),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _actionPill(
                                        icon: CupertinoIcons.waveform,
                                        label: fxLabel,
                                        active: fx != 'normal',
                                        onTap: widget.appState.cycleFx,
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: _actionPill(
                                        icon: saved
                                            ? CupertinoIcons.checkmark_alt_circle_fill
                                            : CupertinoIcons.arrow_down_circle,
                                        label: saved ? 'Офлайн' : 'Скачать',
                                        active: saved,
                                        onTap: () => widget.appState.toggleOfflineDownload(track),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _circleBtn({
    required IconData icon,
    required VoidCallback onTap,
    Color color = Colors.white,
    bool loading = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          color: KodaColors.surface2.withValues(alpha: 0.85),
          shape: BoxShape.circle,
          border: Border.all(color: KodaColors.border),
        ),
        child: Center(
          child: loading
              ? const SizedBox(
                  width: 16,
                  height: 16,
                  child: CircularProgressIndicator(strokeWidth: 2, color: KodaColors.lime),
                )
              : Icon(icon, size: 18, color: color),
        ),
      ),
    );
  }

  Widget _actionPill({
    required IconData icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 54,
        decoration: BoxDecoration(
          color: active ? KodaColors.lime.withValues(alpha: 0.14) : Colors.white.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: active ? KodaColors.lime.withValues(alpha: 0.35) : KodaColors.border),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: active ? KodaColors.lime : KodaColors.text2),
            const SizedBox(height: 4),
            Text(
              label,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: active ? KodaColors.lime : KodaColors.text2,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LyricsSheetContent extends StatefulWidget {
  final KodaTrack track;
  final KodaAppState appState;
  const _LyricsSheetContent({required this.track, required this.appState});

  @override
  State<_LyricsSheetContent> createState() => _LyricsSheetContentState();
}

class _LyricsSheetContentState extends State<_LyricsSheetContent> {
  bool _loading = true;
  KodaLyricsResult _result = const KodaLyricsResult();

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final res = await widget.appState.api.fetchLyrics(widget.track);
    if (!mounted) return;
    setState(() {
      _loading = false;
      _result = res;
    });
  }

  @override
  Widget build(BuildContext context) {
    return DraggableScrollableSheet(
      initialChildSize: 0.82,
      maxChildSize: 0.94,
      minChildSize: 0.45,
      expand: false,
      builder: (_, scrollCtrl) {
        return Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.28),
                borderRadius: BorderRadius.circular(4),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 14, 14, 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.track.title,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
                        ),
                        Text(
                          widget.track.artistsDisplay,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 12.5, color: KodaColors.text2),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded, color: Colors.white),
                  ),
                ],
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator(color: KodaColors.lime))
                  : _result.lines.isEmpty
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(28),
                            child: Text(
                              'Текст для этого трека пока недоступен в базе LRCLIB',
                              textAlign: TextAlign.center,
                              style: TextStyle(fontSize: 15, color: KodaColors.text2),
                            ),
                          ),
                        )
                      : ValueListenableBuilder<Duration>(
                          valueListenable: widget.appState.positionNotifier,
                          builder: (_, pos, __) {
                            int activeIdx = -1;
                            if (_result.synced) {
                              for (int i = 0; i < _result.lines.length; i++) {
                                if (pos >= _result.lines[i].time) activeIdx = i;
                              }
                            }
                            return ListView.builder(
                              controller: scrollCtrl,
                              physics: const BouncingScrollPhysics(),
                              padding: const EdgeInsets.fromLTRB(24, 12, 24, 60),
                              itemCount: _result.lines.length,
                              itemBuilder: (_, idx) {
                                final line = _result.lines[idx];
                                final isAct = !_result.synced || idx == activeIdx;
                                final isPast = _result.synced && idx < activeIdx;
                                return GestureDetector(
                                  onTap: _result.synced
                                      ? () => widget.appState.seekTo(line.time)
                                      : null,
                                  child: Padding(
                                    padding: const EdgeInsets.only(bottom: 18),
                                    child: AnimatedDefaultTextStyle(
                                      duration: const Duration(milliseconds: 220),
                                      style: TextStyle(
                                        fontSize: isAct ? 23 : 21,
                                        fontWeight: FontWeight.w800,
                                        height: 1.32,
                                        color: isAct
                                            ? Colors.white
                                            : (isPast
                                                ? Colors.white.withValues(alpha: 0.45)
                                                : Colors.white.withValues(alpha: 0.28)),
                                      ),
                                      child: Text(line.text),
                                    ),
                                  ),
                                );
                              },
                            );
                          },
                        ),
            ),
          ],
        );
      },
    );
  }
}
