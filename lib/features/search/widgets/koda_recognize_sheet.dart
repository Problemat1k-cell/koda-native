import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../data/services/koda_secure_storage.dart';
import '../../../state/koda_store.dart';

/// KODA v6.0 Ambient Music Recognition Sheet:
/// Listens via native iOS/Android microphone (5.5s AAC snippet -> KODA backend AudD)
/// + built-in lyric-snippet fallback for noisy rooms / desktop, with 1-tap Play & Like.
class KodaRecognizeSheet extends StatefulWidget {
  final KodaStore store;
  const KodaRecognizeSheet({super.key, required this.store});

  @override
  State<KodaRecognizeSheet> createState() => _KodaRecognizeSheetState();
}

class _KodaRecognizeSheetState extends State<KodaRecognizeSheet> with SingleTickerProviderStateMixin {
  late final AnimationController _pulseCtrl;
  final TextEditingController _lyricCtrl = TextEditingController();
  bool _listening = false;
  bool _analyzing = false;
  bool _searchingLyrics = false;
  String _statusText = 'Нажмите на микрофон, чтобы определить трек вокруг';
  KodaTrack? _matchedTrack;
  List<({String title, String artist})> _lyricMatches = const [];

  @override
  void initState() {
    super.initState();
    _pulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1400));
    if (KodaSecureStorage.isSupported) {
      Future<void>.delayed(const Duration(milliseconds: 220), () {
        if (mounted) _startListening();
      });
    }
  }

  @override
  void dispose() {
    if (_listening) {
      unawaited(KodaSecureStorage.cancelAudioRecording());
    }
    _pulseCtrl.dispose();
    _lyricCtrl.dispose();
    super.dispose();
  }

  Future<void> _stopListening() async {
    if (!_listening) return;
    widget.store.hapticLight();
    _pulseCtrl.stop();
    setState(() {
      _listening = false;
      _statusText = 'Запись остановлена. Нажмите на микрофон снова или введите строчку.';
    });
    await KodaSecureStorage.cancelAudioRecording();
  }

  Future<void> _startListening() async {
    if (_listening || _analyzing) return;
    widget.store.hapticMedium();
    final wasPlaying = widget.store.isPlaying;
    if (wasPlaying) {
      unawaited(widget.store.audio.pause());
    }
    setState(() {
      _listening = true;
      _analyzing = false;
      _matchedTrack = null;
      _lyricMatches = const [];
      _statusText = 'Слушаем музыку вокруг (6.5 сек)... Нажмите на стоп, чтобы отменить';
    });
    _pulseCtrl.repeat();

    final rec = await KodaSecureStorage.recordAudioSnippet(durationMs: 6500);
    if (!mounted || rec.cancelled) return;
    if (rec.audioBase64 == null) {
      _pulseCtrl.stop();
      setState(() {
        _listening = false;
        _statusText = rec.error ?? 'Не удалось записать звук. Попробуйте поиск по строчке ниже.';
      });
      return;
    }

    setState(() {
      _listening = false;
      _analyzing = true;
      _statusText = 'Определяем трек...';
    });

    final ans = await widget.store.api.recognizeAudioBase64(rec.audioBase64!);
    if (!mounted) return;
    _pulseCtrl.stop();

    if (ans.found && ans.title != null && ans.title!.isNotEmpty) {
      final query = '${ans.artist ?? ''} ${ans.title}'.trim();
      final sr = await widget.store.api.search(query);
      if (!mounted) return;
      final track = sr.tracks.isNotEmpty
          ? sr.tracks.first
          : KodaTrack(
              id: 'rec_${DateTime.now().millisecondsSinceEpoch}',
              title: ans.title!,
              artist: ans.artist ?? 'Неизвестный артист',
              artists: KodaTrack.splitArtists(ans.artist ?? ''),
              cover: ans.cover ?? '',
              provider: 'itunes',
            );
      setState(() {
        _analyzing = false;
        _matchedTrack = track;
        _statusText = 'Трек найден';
      });
      widget.store.hapticLight();
    } else {
      setState(() {
        _analyzing = false;
        _statusText = ans.error ?? 'Трек не распознан. Попробуйте поднести телефон ближе или введите строчку из песни.';
      });
    }
  }

  Future<void> _searchByLyric() async {
    final q = _lyricCtrl.text.trim();
    if (q.length < 3 || _searchingLyrics) return;
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _searchingLyrics = true;
      _matchedTrack = null;
      _lyricMatches = const [];
      _statusText = 'Ищем песню по словам...';
    });
    final res = await widget.store.api.searchByLyricSnippet(q);
    if (!mounted) return;
    setState(() {
      _searchingLyrics = false;
      _lyricMatches = res;
      _statusText = res.isEmpty ? 'По этим словам ничего не нашлось' : 'Возможные совпадения:';
    });
  }

  Future<void> _openLyricCandidate(String artist, String title) async {
    setState(() {
      _analyzing = true;
      _statusText = 'Открываем $artist — $title...';
    });
    final sr = await widget.store.api.search('$artist $title');
    if (!mounted) return;
    final tr = sr.tracks.isNotEmpty
        ? sr.tracks.first
        : KodaTrack(
            id: 'lrc_${DateTime.now().millisecondsSinceEpoch}',
            title: title,
            artist: artist,
            artists: KodaTrack.splitArtists(artist),
            provider: 'itunes',
          );
    setState(() {
      _analyzing = false;
      _matchedTrack = tr;
      _lyricMatches = const [];
      _statusText = 'Трек найден';
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom + MediaQuery.of(context).padding.bottom;

    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final tr = _matchedTrack;
        return Container(
          padding: EdgeInsets.fromLTRB(20, 14, 20, 22 + bottomInset),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 38,
                  height: 4,
                  margin: const EdgeInsets.only(bottom: 14),
                  decoration: BoxDecoration(color: p.borderHi, borderRadius: BorderRadius.circular(999)),
                ),
                Text('Распознать музыку', style: KodaType.title(p.text, size: 17.5, weight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(_statusText, textAlign: TextAlign.center, style: KodaType.body(p.text2, size: 13)),
                const SizedBox(height: 20),
                SizedBox(
                  width: 136,
                  height: 136,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      if (_listening || _analyzing)
                        AnimatedBuilder(
                          animation: _pulseCtrl,
                          builder: (_, __) {
                            final v = _pulseCtrl.value;
                            return Container(
                              width: 76 + v * 60,
                              height: 76 + v * 60,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: p.lime.withValues(alpha: (1.0 - v) * 0.65),
                                  width: 2.2,
                                ),
                              ),
                            );
                          },
                        ),
                      KodaTapScale(
                        scale: 0.92,
                        onTap: _analyzing ? null : (_listening ? _stopListening : _startListening),
                        child: Container(
                          width: 76,
                          height: 76,
                          decoration: BoxDecoration(
                            color: _listening ? p.danger : (_analyzing ? p.lime : p.surface2),
                            shape: BoxShape.circle,
                            border: Border.all(
                              color: _listening ? p.danger : (_analyzing ? p.lime : p.borderHi),
                              width: 1.4,
                            ),
                          ),
                          child: Center(
                            child: _analyzing
                                ? SizedBox(width: 24, height: 24, child: CircularProgressIndicator(strokeWidth: 2.4, color: p.onLime))
                                : (_listening
                                    ? Container(
                                        width: 22,
                                        height: 22,
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                      )
                                    : KodaVectorIcon(KodaIcon.mic, size: 30, color: p.lime)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (tr != null) ...[
                  const SizedBox(height: 16),
                  KodaCard(
                    radius: 18,
                    padding: const EdgeInsets.all(12),
                    child: Row(
                      children: [
                        KodaCoverArt(url: tr.cover, size: 54, radius: 11, fallbackArtist: tr.primaryArtist, fallbackTitle: tr.title),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(tr.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15, weight: FontWeight.w700)),
                              const SizedBox(height: 2),
                              Text(tr.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12.5)),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        KodaTapScale(
                          scale: 0.88,
                          onTap: () => widget.store.toggleLike(tr),
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle),
                            child: Center(
                              child: KodaVectorIcon(
                                widget.store.isLiked(tr) ? KodaIcon.heartFilled : KodaIcon.heart,
                                size: 17,
                                color: widget.store.isLiked(tr) ? p.lime : p.text2,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        KodaTapScale(
                          scale: 0.88,
                          onTap: () {
                            widget.store.playTracks([tr], 0, contextLabel: 'Распознано');
                            Navigator.of(context).pop();
                          },
                          child: Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle),
                            child: Center(child: KodaVectorIcon(KodaIcon.play, size: 16, color: p.onLime)),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
                if (_lyricMatches.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  ..._lyricMatches.map((m) => Padding(
                        padding: const EdgeInsets.only(bottom: 7),
                        child: KodaCard(
                          radius: 14,
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                          onTap: () => _openLyricCandidate(m.artist, m.title),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(m.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14)),
                                    Text(m.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
                                  ],
                                ),
                              ),
                              KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
                            ],
                          ),
                        ),
                      )),
                ],
                const SizedBox(height: 16),
                Divider(height: 1, color: p.border),
                const SizedBox(height: 14),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _lyricCtrl,
                        onSubmitted: (_) => _searchByLyric(),
                        keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                        style: KodaType.body(p.text, size: 14),
                        decoration: InputDecoration(
                          hintText: 'Или введите строчку из песни...',
                          hintStyle: KodaType.caption(p.text3, size: 13),
                          filled: true,
                          fillColor: p.surface2,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    KodaTapScale(
                      scale: 0.94,
                      onTap: _searchingLyrics ? null : _searchByLyric,
                      child: Container(
                        height: 44,
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(13), border: Border.all(color: p.borderHi)),
                        child: _searchingLyrics
                            ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: p.lime))
                            : KodaVectorIcon(KodaIcon.search, size: 17, color: p.text),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
