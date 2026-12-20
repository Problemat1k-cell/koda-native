import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';

class FullPlayerScreen extends StatefulWidget {
  final KodaAppState appState;
  const FullPlayerScreen({super.key, required this.appState});

  @override
  State<FullPlayerScreen> createState() => _FullPlayerScreenState();
}

class _FullPlayerScreenState extends State<FullPlayerScreen> {
  double? _dragValue;

  void _openQueueSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: const Color(0xFF141418),
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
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
                        itemBuilder: (_, idx) {
                          return KodaTrackTile(
                            track: q[idx],
                            appState: widget.appState,
                            onTap: () {
                              widget.appState.playQueueAt(idx);
                            },
                          );
                        },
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

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.appState,
      builder: (context, _) {
        final track = widget.appState.currentTrack;
        if (track == null) {
          return const Scaffold(backgroundColor: KodaColors.bg);
        }

        final durSec = widget.appState.duration.inSeconds > 0
            ? widget.appState.duration.inSeconds
            : (track.duration > 0 ? track.duration : 1);
        final posSec = widget.appState.position.inSeconds.clamp(0, durSec);
        final sliderVal = _dragValue ?? (posSec / durSec).clamp(0.0, 1.0);
        final liked = widget.appState.isLiked(track);
        final saved = widget.appState.isOfflineSaved(track);
        final downloading = widget.appState.isDownloading(track);
        final fx = widget.appState.fxMode;
        final fxLabel = fx == 'normal' ? 'FX' : (fx == 'slowed' ? 'Slowed' : 'Sped');

        return Scaffold(
          backgroundColor: const Color(0xFF08080A),
          body: GestureDetector(
            onVerticalDragEnd: (details) {
              if ((details.primaryVelocity ?? 0) > 420) {
                Navigator.of(context).pop();
              }
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (track.cover.startsWith('http'))
                  Opacity(
                    opacity: 0.22,
                    child: ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                      child: CachedNetworkImage(
                        imageUrl: track.cover,
                        fit: BoxFit.cover,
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
                        Colors.black.withValues(alpha: 0.35),
                        Colors.black.withValues(alpha: 0.85),
                        const Color(0xFF08080A),
                      ],
                    ),
                  ),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        const SizedBox(height: 6),
                        Container(
                          width: 38,
                          height: 4,
                          decoration: BoxDecoration(
                            color: Colors.white.withValues(alpha: 0.28),
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                        const SizedBox(height: 10),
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
                        ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 320, maxHeight: 320),
                          child: AspectRatio(
                            aspectRatio: 1,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(24),
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.65),
                                    blurRadius: 42,
                                    offset: const Offset(0, 18),
                                  ),
                                ],
                              ),
                              child: TrackCoverArt(url: track.cover, size: 320, radius: 24),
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
                        const SizedBox(height: 12),
                        Slider(
                          value: sliderVal,
                          onChanged: (v) => setState(() => _dragValue = v),
                          onChangeEnd: (v) {
                            setState(() => _dragValue = null);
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
                        const SizedBox(height: 14),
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
                        const SizedBox(height: 20),
                        Row(
                          children: [
                            Expanded(
                              child: _actionPill(
                                icon: CupertinoIcons.list_bullet,
                                label: 'Очередь',
                                active: false,
                                onTap: () => _openQueueSheet(context),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _actionPill(
                                icon: CupertinoIcons.waveform,
                                label: fxLabel,
                                active: fx != 'normal',
                                onTap: widget.appState.cycleFx,
                              ),
                            ),
                            const SizedBox(width: 10),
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
                        const SizedBox(height: 18),
                      ],
                    ),
                  ),
                ),
              ],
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
                fontSize: 11.5,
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
