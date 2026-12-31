import 'dart:async';
import 'package:flutter/material.dart';
import 'package:just_audio/just_audio.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../state/koda_store.dart';

class _KodaVoicePlayerHub {
  static final AudioPlayer player = AudioPlayer();
  static String? activeUrl;
  static final ValueNotifier<int> tick = ValueNotifier<int>(0);
  static bool _wired = false;

  static void ensureWired() {
    if (_wired) return;
    _wired = true;
    player.positionStream.listen((_) => tick.value++);
    player.playerStateStream.listen((st) {
      if (st.processingState == ProcessingState.completed) {
        activeUrl = null;
        unawaited(player.stop());
      }
      tick.value++;
    });
  }

  static Future<void> toggle(String url, KodaStore store) async {
    ensureWired();
    if (activeUrl == url && player.playing) {
      await player.pause();
      tick.value++;
      return;
    }
    if (activeUrl == url && !player.playing && player.processingState != ProcessingState.idle) {
      if (store.isPlaying) unawaited(store.togglePlayPause());
      await player.play();
      tick.value++;
      return;
    }
    if (store.isPlaying) {
      await store.togglePlayPause();
    }
    try {
      activeUrl = url;
      tick.value++;
      await player.setUrl(url);
      await player.play();
    } catch (_) {
      activeUrl = null;
      store.showToast('Не удалось воспроизвести голосовое');
    }
    tick.value++;
  }

  static Future<void> stopAll() async {
    if (activeUrl == null && !player.playing) return;
    activeUrl = null;
    try {
      await player.stop();
    } catch (_) {}
    tick.value++;
  }

  static Future<void> seekFrac(String url, double frac) async {
    if (activeUrl != url) return;
    final dur = player.duration;
    if (dur == null || dur.inMilliseconds <= 0) return;
    final targetMs = (dur.inMilliseconds * frac.clamp(0.0, 1.0)).round();
    await player.seek(Duration(milliseconds: targetMs));
  }
}

class KodaVoiceBubble extends StatelessWidget {
  static Future<void> stopAll() => _KodaVoicePlayerHub.stopAll();

  final KodaStore store;
  final String voiceUrl;
  final int durationSec;
  final Color accent;
  final bool isMine;

  const KodaVoiceBubble({
    super.key,
    required this.store,
    required this.voiceUrl,
    required this.durationSec,
    required this.accent,
    required this.isMine,
  });

  List<double> _barsForSeed(String s) {
    int h = 0x811c9dc5;
    for (int i = 0; i < s.length; i++) {
      h ^= s.codeUnitAt(i);
      h = (h * 0x01000193) & 0x7fffffff;
    }
    return List<double>.generate(22, (i) {
      h = (h * 1103515245 + 12345) & 0x7fffffff;
      final norm = (h % 100) / 100.0;
      return (0.24 + norm * 0.76).clamp(0.22, 1.0).toDouble();
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final bars = _barsForSeed(voiceUrl);
    final onAcc = accent.computeLuminance() > 0.45 ? Colors.black : Colors.white;

    return ValueListenableBuilder<int>(
      valueListenable: _KodaVoicePlayerHub.tick,
      builder: (_, __, ___) {
        final isActive = _KodaVoicePlayerHub.activeUrl == voiceUrl;
        final isPlaying = isActive && _KodaVoicePlayerHub.player.playing;
        final pos = isActive ? _KodaVoicePlayerHub.player.position : Duration.zero;
        final dur = isActive ? (_KodaVoicePlayerHub.player.duration ?? Duration(seconds: durationSec)) : Duration(seconds: durationSec);
        final totalMs = dur.inMilliseconds > 0 ? dur.inMilliseconds : (durationSec > 0 ? durationSec * 1000 : 1000);
        final progress = isActive ? (pos.inMilliseconds / totalMs).clamp(0.0, 1.0).toDouble() : 0.0;
        final shownSec = isActive && pos.inSeconds > 0 ? pos.inSeconds : (durationSec > 0 ? durationSec : 1);

        return SizedBox(
          width: 224,
          child: Row(
            children: [
              KodaTapScale(
                scale: 0.88,
                onTap: () => _KodaVoicePlayerHub.toggle(voiceUrl, store),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
                  child: Center(child: KodaVectorIcon(isPlaying ? KodaIcon.pause : KodaIcon.play, size: 16, color: onAcc)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    LayoutBuilder(
                      builder: (ctx, box) => GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTapDown: (d) {
                          if (!isActive) {
                            _KodaVoicePlayerHub.toggle(voiceUrl, store);
                          } else if (box.maxWidth > 0) {
                            _KodaVoicePlayerHub.seekFrac(voiceUrl, d.localPosition.dx / box.maxWidth);
                          }
                        },
                        child: SizedBox(
                          height: 26,
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.center,
                            children: List.generate(bars.length, (i) {
                              final filled = (i / bars.length) <= progress;
                              return Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 1.2),
                                  child: Container(
                                    height: (24 * bars[i]).clamp(4.0, 24.0).toDouble(),
                                    decoration: BoxDecoration(
                                      color: filled ? accent : p.text3.withValues(alpha: 0.42),
                                      borderRadius: BorderRadius.circular(999),
                                    ),
                                  ),
                                ),
                              );
                            }),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 3),
                    Row(
                      children: [
                        Text(formatDurationSec(shownSec), style: KodaType.monoStyle(isActive ? accent : p.text2, size: 10.5, weight: FontWeight.w700)),
                        const SizedBox(width: 6),
                        Text('Голосовое', style: KodaType.caption(p.text3, size: 10.5)),
                      ],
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
