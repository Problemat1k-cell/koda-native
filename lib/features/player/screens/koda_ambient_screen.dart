import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_dot_matrix_cover.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_logo.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';

/// KODA v6.3 «Ночной кинотеатр» (OLED StandBy Ambient Mode)
class KodaAmbientScreen extends StatefulWidget {
  final KodaStore store;
  const KodaAmbientScreen({super.key, required this.store});

  @override
  State<KodaAmbientScreen> createState() => _KodaAmbientScreenState();
}

class _KodaAmbientScreenState extends State<KodaAmbientScreen> {
  Timer? _clockTimer;
  DateTime _now = DateTime.now();
  String _loadedKey = '';
  KodaLyricsResult _lyrics = const KodaLyricsResult();

  @override
  void initState() {
    super.initState();
    _clockTimer = Timer.periodic(const Duration(seconds: 15), (_) {
      if (mounted) setState(() => _now = DateTime.now());
    });
    _ensureLyrics();
    widget.store.addListener(_onStoreChange);
  }

  @override
  void dispose() {
    _clockTimer?.cancel();
    widget.store.removeListener(_onStoreChange);
    super.dispose();
  }

  void _onStoreChange() => _ensureLyrics();

  Future<void> _ensureLyrics() async {
    final tr = widget.store.currentTrack;
    if (tr == null || tr.trackKey == _loadedKey) return;
    _loadedKey = tr.trackKey;
    final res = await widget.store.api.fetchLyrics(tr);
    if (mounted && widget.store.currentTrack?.trackKey == tr.trackKey) {
      setState(() => _lyrics = res);
    }
  }

  String _activeLyricLine(Duration pos) {
    if (_lyrics.lines.isEmpty) return '';
    if (!_lyrics.synced) return _lyrics.lines.first.text;
    final offMs = widget.store.lyricOffsetMs(_loadedKey);
    final adjMs = pos.inMilliseconds + offMs;
    String cur = '';
    for (final line in _lyrics.lines) {
      if (line.time.inMilliseconds <= adjMs) {
        cur = line.text;
      } else {
        break;
      }
    }
    return cur;
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final tr = widget.store.currentTrack;
        final accent = widget.store.dynamicTrackTint.computeLuminance() < 0.16
            ? kKodaLime
            : widget.store.dynamicTrackTint;
        final hh = _now.hour.toString().padLeft(2, '0');
        final mm = _now.minute.toString().padLeft(2, '0');

        return Scaffold(
          backgroundColor: Colors.black,
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: widget.store.togglePlayPause,
            onHorizontalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (v < -220) widget.store.nextTrack(userInitiated: true);
              if (v > 220) widget.store.previousTrack();
            },
            onVerticalDragEnd: (d) {
              if ((d.primaryVelocity ?? 0) > 260) Navigator.of(context).pop();
            },
            child: Stack(
              fit: StackFit.expand,
              children: [
                Positioned(
                  top: 0,
                  left: 0,
                  right: 0,
                  child: KodaDotMatrixAura(color: accent, height: 220, step: 10.5),
                ),
                SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(26, 16, 26, 26),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            KodaLogoMark(size: 18, letterColor: Colors.white54, dotColor: accent),
                            const SizedBox(width: 8),
                            Text('AMBIENT MODE', style: KodaType.monoStyle(Colors.white38, size: 10.5, weight: FontWeight.w700, spacing: 2.2)),
                            const Spacer(),
                            KodaTapScale(
                              scale: 0.88,
                              onTap: () => Navigator.of(context).pop(),
                              child: Container(
                                width: 36,
                                height: 36,
                                decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.08), shape: BoxShape.circle),
                                child: const Center(child: KodaVectorIcon(KodaIcon.close, size: 16, color: Colors.white70)),
                              ),
                            ),
                          ],
                        ),
                        const Spacer(),
                        Text(
                          '$hh:$mm',
                          style: TextStyle(
                            fontFamily: KodaType.display,
                            fontSize: 72,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -3.0,
                            height: 0.95,
                            color: Colors.white.withValues(alpha: 0.92),
                          ),
                        ),
                        const SizedBox(height: 28),
                        if (tr != null)
                          SizedBox(
                            width: 228,
                            height: 228,
                            child: KodaDotMatrixCover(
                              imageUrl: tr.cover,
                              fallbackTint: accent,
                              dotStep: 6.4,
                              borderRadius: 30,
                            ),
                          ),
                        const SizedBox(height: 26),
                        if (tr != null) ...[
                          Text(tr.title, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.section(Colors.white).copyWith(fontSize: 22)),
                          const SizedBox(height: 4),
                          Text(tr.artistsDisplay, textAlign: TextAlign.center, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.body(Colors.white54, size: 14.5)),
                        ],
                        const SizedBox(height: 22),
                        SizedBox(
                          height: 54,
                          child: ValueListenableBuilder<Duration>(
                            valueListenable: widget.store.positionNotifier,
                            builder: (_, pos, __) {
                              final line = _activeLyricLine(pos);
                              return Center(
                                child: AnimatedSwitcher(
                                  duration: const Duration(milliseconds: 280),
                                  child: Text(
                                    line.isNotEmpty
                                        ? '«$line»'
                                        : (widget.store.isPlaying ? 'Тап — пауза · Свайп — следующий трек' : 'На паузе · Тап для старта'),
                                    key: ValueKey(line),
                                    textAlign: TextAlign.center,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: KodaType.body(
                                      line.isNotEmpty ? accent.withValues(alpha: 0.92) : Colors.white30,
                                      size: line.isNotEmpty ? 16 : 12.5,
                                      weight: line.isNotEmpty ? FontWeight.w600 : FontWeight.w400,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        const Spacer(),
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
}
