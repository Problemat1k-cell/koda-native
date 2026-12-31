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
    final targetMs = (dur.inMilliseconds * frac.clamp(0.0, 1.0).toDouble()).round();
    await player.seek(Duration(milliseconds: targetMs));
  }
}

/// Telegram-style Voice Bubble with 22-bar interactive waveform + `→A` Speech-to-Text transcription!
class KodaVoiceBubble extends StatefulWidget {
  static Future<void> stopAll() => _KodaVoicePlayerHub.stopAll();

  final KodaStore store;
  final String voiceUrl;
  final int durationSec;
  final String initialTranscript;
  final Color accent;
  final bool isMine;
  final int? friendTgId;
  final String? msgId;
  final bool isCommunity;
  final ValueChanged<String>? onTranscriptReady;

  const KodaVoiceBubble({
    super.key,
    required this.store,
    required this.voiceUrl,
    required this.durationSec,
    this.initialTranscript = '',
    required this.accent,
    required this.isMine,
    this.friendTgId,
    this.msgId,
    this.isCommunity = false,
    this.onTranscriptReady,
  });

  @override
  State<KodaVoiceBubble> createState() => _KodaVoiceBubbleState();
}

class _KodaVoiceBubbleState extends State<KodaVoiceBubble> {
  String _transcript = '';
  bool _transcribing = false;
  bool _expanded = false;

  @override
  void initState() {
    super.initState();
    _transcript = widget.initialTranscript;
    if (_transcript.isNotEmpty) _expanded = true;
  }

  @override
  void didUpdateWidget(covariant KodaVoiceBubble oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTranscript.isNotEmpty && _transcript.isEmpty) {
      _transcript = widget.initialTranscript;
      _expanded = true;
    }
  }

  Future<void> _onTranscribeTap() async {
    if (_transcript.isNotEmpty) {
      widget.store.hapticSelection();
      setState(() => _expanded = !_expanded);
      return;
    }
    if (_transcribing) return;
    widget.store.hapticLight();
    setState(() => _transcribing = true);
    final res = await widget.store.transcribeVoiceMessage(
      widget.voiceUrl,
      friendTgId: widget.friendTgId,
      msgId: widget.msgId,
      isCommunity: widget.isCommunity,
    );
    if (!mounted) return;
    setState(() {
      _transcribing = false;
      if (res.text != null && res.text!.isNotEmpty) {
        _transcript = res.text!;
        _expanded = true;
      }
    });
    if (res.text != null && res.text!.isNotEmpty) {
      widget.onTranscriptReady?.call(res.text!);
    } else if (res.error != null) {
      widget.store.showToast(res.error!);
    }
  }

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
    final bars = _barsForSeed(widget.voiceUrl);
    final onAcc = widget.accent.computeLuminance() > 0.45 ? Colors.black : Colors.white;

    return ValueListenableBuilder<int>(
      valueListenable: _KodaVoicePlayerHub.tick,
      builder: (_, __, ___) {
        final isActive = _KodaVoicePlayerHub.activeUrl == widget.voiceUrl;
        final isPlaying = isActive && _KodaVoicePlayerHub.player.playing;
        final pos = isActive ? _KodaVoicePlayerHub.player.position : Duration.zero;
        final dur = isActive ? (_KodaVoicePlayerHub.player.duration ?? Duration(seconds: widget.durationSec)) : Duration(seconds: widget.durationSec);
        final totalMs = dur.inMilliseconds > 0 ? dur.inMilliseconds : (widget.durationSec > 0 ? widget.durationSec * 1000 : 1000);
        final progress = isActive ? (pos.inMilliseconds / totalMs).clamp(0.0, 1.0).toDouble() : 0.0;
        final shownSec = isActive && pos.inSeconds > 0 ? pos.inSeconds : (widget.durationSec > 0 ? widget.durationSec : 1);

        return SizedBox(
          width: 244,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  KodaTapScale(
                    scale: 0.88,
                    onTap: () => _KodaVoicePlayerHub.toggle(widget.voiceUrl, widget.store),
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(color: widget.accent, shape: BoxShape.circle),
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
                                _KodaVoicePlayerHub.toggle(widget.voiceUrl, widget.store);
                              } else if (box.maxWidth > 0) {
                                _KodaVoicePlayerHub.seekFrac(widget.voiceUrl, d.localPosition.dx / box.maxWidth);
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
                                      padding: const EdgeInsets.symmetric(horizontal: 1.1),
                                      child: Container(
                                        height: (24 * bars[i]).clamp(4.0, 24.0).toDouble(),
                                        decoration: BoxDecoration(
                                          color: filled ? widget.accent : p.text3.withValues(alpha: 0.42),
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
                            Text(formatDurationSec(shownSec), style: KodaType.monoStyle(isActive ? widget.accent : p.text2, size: 10.5, weight: FontWeight.w700)),
                            const SizedBox(width: 6),
                            Text('Голосовое', style: KodaType.caption(p.text3, size: 10.5)),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  // Telegram-style `→A` Speech-to-Text Transcription Badge!
                  KodaTapScale(
                    scale: 0.88,
                    onTap: _onTranscribeTap,
                    child: Container(
                      height: 28,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: (_expanded && _transcript.isNotEmpty)
                            ? widget.accent.withValues(alpha: 0.22)
                            : p.surface2.withValues(alpha: 0.90),
                        borderRadius: BorderRadius.circular(9),
                        border: Border.all(
                          color: (_expanded && _transcript.isNotEmpty)
                              ? widget.accent.withValues(alpha: 0.65)
                              : p.borderHi,
                          width: 0.8,
                        ),
                      ),
                      child: _transcribing
                          ? SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.7, color: widget.accent))
                          : Text(
                              '→A',
                              style: KodaType.monoStyle(
                                (_expanded && _transcript.isNotEmpty) ? widget.accent : p.text2,
                                size: 10.5,
                                weight: FontWeight.w800,
                              ),
                            ),
                    ),
                  ),
                ],
              ),
              if (_expanded && _transcript.isNotEmpty) ...[
                const SizedBox(height: 8),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
                  decoration: BoxDecoration(
                    color: p.bg.withValues(alpha: p.isLight ? 0.55 : 0.45),
                    borderRadius: BorderRadius.circular(11),
                    border: Border(left: BorderSide(color: widget.accent, width: 2.2)),
                  ),
                  child: Text(
                    _transcript,
                    style: KodaType.body(p.text, size: 13).copyWith(height: 1.35),
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}
