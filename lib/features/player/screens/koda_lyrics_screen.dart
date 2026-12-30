import 'dart:async';
import 'dart:math' as math;
import 'dart:ui' as ui;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_marquee.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../widgets/koda_quote_card_sheet.dart';
import '../widgets/koda_track_sheets.dart';

/// KODA v5.2 Cinematic Lyrics Screen (built around user's reference video):
/// - Auto-hiding immersive chrome: top & bottom bars smoothly fade out after 3.5s of playback,
///   leaving ONLY pure full-screen lyrics; tap anywhere to reveal controls again.
/// - Smooth continuous progressive karaoke sweep across each line (zero jerky 2-word jumps!),
///   plus user-selectable `Плавное караоке / Подсветка строки / Чистый текст` styles.
/// - 3 breathing intro dots (`• • •`) before the first line / during long instrumental breaks.
/// - Soft depth blur on inactive lines, live `Aa` customization sheet & `±0.5с` timing corrector.
class KodaLyricsScreen extends StatefulWidget {
  final KodaStore store;
  const KodaLyricsScreen({super.key, required this.store});

  @override
  State<KodaLyricsScreen> createState() => _KodaLyricsScreenState();
}

class _KodaLyricsScreenState extends State<KodaLyricsScreen> with TickerProviderStateMixin {
  final ScrollController _scrollCtrl = ScrollController();
  late final AnimationController _introPulseCtrl;
  late final Ticker _smoothTicker;
  final ValueNotifier<Duration> _smoothPosNotifier = ValueNotifier(Duration.zero);
  Duration _anchorAudioPos = Duration.zero;
  DateTime _anchorWallTime = DateTime.now();

  List<GlobalKey> _lineKeys = [];
  KodaLyricsResult _result = const KodaLyricsResult();
  String _loadedKey = '';
  bool _loading = true;
  int _lastActiveIdx = -1;
  bool _userScrolled = false;
  bool _chromeVisible = true;
  bool _showTimingBar = false;
  bool _quoteMode = false;
  final Set<int> _selectedQuoteIndices = {};
  bool _showTranslation = false;
  bool _translating = false;
  List<String> _translatedLines = const [];
  Timer? _resumeAutoTimer;
  Timer? _autoHideTimer;
  double? _dragFrac;

  @override
  void initState() {
    super.initState();
    _introPulseCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();
    _anchorAudioPos = widget.store.positionNotifier.value;
    _smoothPosNotifier.value = _anchorAudioPos;
    _smoothTicker = createTicker(_onFrameTick);
    widget.store.positionNotifier.addListener(_onPositionTick);
    widget.store.addListener(_onStoreChanged);
    _loadLyrics();
    _scheduleAutoHide();
    _syncTickerState();
  }

  @override
  void dispose() {
    _resumeAutoTimer?.cancel();
    _autoHideTimer?.cancel();
    _smoothTicker.dispose();
    _smoothPosNotifier.dispose();
    _introPulseCtrl.dispose();
    widget.store.positionNotifier.removeListener(_onPositionTick);
    widget.store.removeListener(_onStoreChanged);
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _syncTickerState() {
    final shouldRun = widget.store.isPlaying && _result.synced && _result.lines.isNotEmpty;
    if (shouldRun && !_smoothTicker.isActive) {
      _anchorAudioPos = widget.store.positionNotifier.value;
      _anchorWallTime = DateTime.now();
      _smoothTicker.start();
    } else if (!shouldRun && _smoothTicker.isActive) {
      _smoothTicker.stop();
      _smoothPosNotifier.value = widget.store.positionNotifier.value;
    }
  }

  void _onFrameTick(Duration _) {
    if (!mounted || !widget.store.isPlaying || !_result.synced) return;
    final rate = widget.store.fx.effectiveRate.clamp(0.5, 2.0);
    final elapsedMs = (DateTime.now().difference(_anchorWallTime).inMilliseconds * rate).round();
    // Smooth interpolation up to 420ms between just_audio position stream ticks (silky 120fps!)
    final clampedDelta = elapsedMs.clamp(0, 420);
    final interp = Duration(milliseconds: _anchorAudioPos.inMilliseconds + clampedDelta);
    if (interp != _smoothPosNotifier.value) {
      _smoothPosNotifier.value = interp;
      final cur = widget.store.currentTrack;
      if (cur != null && _result.lines.isNotEmpty) {
        final idx = _activeIndexAt(_effectivePosition(interp, cur.trackKey));
        if (idx != _lastActiveIdx) {
          _lastActiveIdx = idx;
          if (!_userScrolled && idx >= 0 && idx < _lineKeys.length) {
            _scrollToLine(idx);
          }
        }
      }
    }
  }

  void _scheduleAutoHide() {
    _autoHideTimer?.cancel();
    if (!widget.store.settings.lyricAutoHide) {
      if (!_chromeVisible && mounted) setState(() => _chromeVisible = true);
      return;
    }
    if (!widget.store.isPlaying || _showTimingBar || _quoteMode || _result.lines.isEmpty) return;
    _autoHideTimer = Timer(const Duration(milliseconds: 3600), () {
      if (!mounted) return;
      if (widget.store.isPlaying && widget.store.settings.lyricAutoHide && !_showTimingBar && !_quoteMode) {
        setState(() => _chromeVisible = false);
      }
    });
  }

  void _revealChrome({bool resetTimer = true}) {
    if (!_chromeVisible) {
      setState(() => _chromeVisible = true);
    }
    if (resetTimer) _scheduleAutoHide();
  }

  void _onStoreChanged() {
    final cur = widget.store.currentTrack;
    if (cur != null && cur.trackKey != _loadedKey) {
      _loadLyrics();
    }
    _syncTickerState();
    if (!widget.store.isPlaying && !_chromeVisible) {
      setState(() => _chromeVisible = true);
      _autoHideTimer?.cancel();
    } else if (widget.store.isPlaying && _chromeVisible && (_autoHideTimer == null || !_autoHideTimer!.isActive)) {
      _scheduleAutoHide();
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
        _chromeVisible = true;
        _quoteMode = false;
        _selectedQuoteIndices.clear();
        _showTranslation = false;
        _translating = false;
        _translatedLines = const [];
      });
    }
    final actualDurSec = widget.store.durationNotifier.value.inSeconds > 20
        ? widget.store.durationNotifier.value.inSeconds
        : cur.duration;
    final res = await widget.store.api.fetchLyrics(cur, actualDurationSec: actualDurSec);
    if (!mounted || cur.trackKey != _loadedKey) return;
    setState(() {
      _loading = false;
      _result = res;
      _lineKeys = List.generate(res.lines.length, (_) => GlobalKey());
    });
    _syncTickerState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _onPositionTick();
      _scheduleAutoHide();
    });
  }

  Duration _effectivePosition(Duration rawPos, String trackKey) {
    final offMs = widget.store.lyricOffsetMs(trackKey);
    final shifted = rawPos.inMilliseconds + offMs;
    return Duration(milliseconds: shifted < 0 ? 0 : shifted);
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
    final rawPos = widget.store.positionNotifier.value;
    final prevSmooth = _smoothPosNotifier.value;
    final diffMs = rawPos.inMilliseconds - prevSmooth.inMilliseconds;

    _anchorAudioPos = rawPos;
    _anchorWallTime = DateTime.now();

    // Prevent micro backward jitter when just_audio tick arrives slightly behind wall-clock interpolation;
    // immediately snap on real user seeks or track resets (|diff| > 320ms) or when paused.
    if (!widget.store.isPlaying || diffMs > 0 || diffMs < -320) {
      _smoothPosNotifier.value = rawPos;
    } else {
      // Keep anchor aligned with current smooth visual position so next frame continues seamlessly forward
      _anchorAudioPos = prevSmooth;
    }

    final cur = widget.store.currentTrack;
    if (!mounted || cur == null || !_result.synced || _result.lines.isEmpty) return;
    final idx = _activeIndexAt(_effectivePosition(rawPos, cur.trackKey));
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
        alignment: 0.25,
        duration: const Duration(milliseconds: 460),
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

  FontWeight _resolveWeight(String w) => switch (w) {
        'regular' => FontWeight.w400,
        'medium' => FontWeight.w500,
        'bold' => FontWeight.w800,
        _ => FontWeight.w600,
      };

  /// Quick live lyrics customization bottom sheet right from the Lyrics header (`Aa`)!
  Future<void> _toggleTranslation() async {
    final track = widget.store.currentTrack;
    if (track == null || _result.lines.isEmpty || _translating) return;
    widget.store.hapticSelection();
    if (_showTranslation) {
      setState(() => _showTranslation = false);
      return;
    }
    if (_translatedLines.length == _result.lines.length) {
      setState(() => _showTranslation = true);
      return;
    }
    setState(() => _translating = true);
    final texts = _result.lines.map((l) => l.text).toList();
    final res = await widget.store.api.translateLyricsToRu(track.trackKey, texts);
    if (!mounted) return;
    if (res != null && res.isNotEmpty) {
      setState(() {
        _translatedLines = res;
        _showTranslation = true;
        _translating = false;
      });
    } else {
      setState(() => _translating = false);
      widget.store.showToast('Не удалось перевести текст');
    }
  }

  void _toggleQuoteMode() {
    if (_result.lines.isEmpty) return;
    widget.store.hapticSelection();
    setState(() {
      _quoteMode = !_quoteMode;
      _selectedQuoteIndices.clear();
      if (_quoteMode) {
        _chromeVisible = true;
        _autoHideTimer?.cancel();
      } else {
        _scheduleAutoHide();
      }
    });
  }

  void _openQuoteCardBuilder(KodaTrack track, Color tint) {
    if (_selectedQuoteIndices.isEmpty) return;
    final sorted = _selectedQuoteIndices.toList()..sort();
    final chosenLines = sorted.map((i) => _result.lines[i].text).toList();
    final chosenTr = _showTranslation
        ? sorted.map((i) => i < _translatedLines.length ? _translatedLines[i] : '').toList()
        : const <String>[];
    _autoHideTimer?.cancel();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => KodaQuoteCardSheet(
        store: widget.store,
        track: track,
        lines: chosenLines,
        translatedLines: chosenTr,
        accentTint: tint,
      ),
    ).whenComplete(() {
      if (mounted) {
        setState(() {
          _quoteMode = false;
          _selectedQuoteIndices.clear();
        });
        _scheduleAutoHide();
      }
    });
  }

  void _openLyricsStyleSheet() {
    widget.store.hapticLight();
    _autoHideTimer?.cancel();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return AnimatedBuilder(
          animation: widget.store,
          builder: (_, __) {
            final p = KodaPalette.of(ctx);
            final s = widget.store.settings;
            return Container(
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
              ),
              padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + MediaQuery.of(ctx).padding.bottom),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Center(
                      child: Container(
                        width: 38,
                        height: 4,
                        decoration: BoxDecoration(color: p.text3.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(4)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text('Оформление текста', style: KodaType.section(p.text)),
                    const SizedBox(height: 14),

                    // Highlight Style: Smooth continuous / Whole line / Plain
                    Text('Стиль подсветки', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(3.5),
                      decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(999)),
                      child: Row(
                        children: [
                          _sheetSeg(p, 'Плавная', s.lyricStyle == 'smooth', () => widget.store.updateSettings(s.copyWith(lyricStyle: 'smooth'))),
                          _sheetSeg(p, 'Строка', s.lyricStyle == 'line', () => widget.store.updateSettings(s.copyWith(lyricStyle: 'line'))),
                          _sheetSeg(p, 'Чистый', s.lyricStyle == 'plain', () => widget.store.updateSettings(s.copyWith(lyricStyle: 'plain'))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Alignment
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Выравнивание', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                        Row(
                          children: [
                            KodaPill(
                              label: 'Слева',
                              icon: KodaIcon.alignLeft,
                              height: 32,
                              active: s.lyricAlign == 'left',
                              onTap: () => widget.store.updateSettings(s.copyWith(lyricAlign: 'left')),
                            ),
                            const SizedBox(width: 8),
                            KodaPill(
                              label: 'По центру',
                              icon: KodaIcon.alignCenter,
                              height: 32,
                              active: s.lyricAlign == 'center',
                              onTap: () => widget.store.updateSettings(s.copyWith(lyricAlign: 'center')),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),

                    // Weight
                    Text('Толщина шрифта', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(3.5),
                      decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(999)),
                      child: Row(
                        children: [
                          _sheetSeg(p, 'Обычный', s.lyricWeight == 'regular', () => widget.store.updateSettings(s.copyWith(lyricWeight: 'regular'))),
                          _sheetSeg(p, 'Средний', s.lyricWeight == 'medium', () => widget.store.updateSettings(s.copyWith(lyricWeight: 'medium'))),
                          _sheetSeg(p, 'Плотный', s.lyricWeight == 'semibold', () => widget.store.updateSettings(s.copyWith(lyricWeight: 'semibold'))),
                          _sheetSeg(p, 'Жирный', s.lyricWeight == 'bold', () => widget.store.updateSettings(s.copyWith(lyricWeight: 'bold'))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),

                    // Font size slider
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Размер текста', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                        Text('${(22 * s.lyricFontScale).round()} px', style: KodaType.monoStyle(p.lime, size: 12, weight: FontWeight.w700)),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(ctx).copyWith(activeTrackColor: p.lime, inactiveTrackColor: p.surface3, thumbColor: p.accent, trackHeight: 3),
                      child: Slider(
                        value: s.lyricFontScale.clamp(0.78, 1.38),
                        min: 0.78,
                        max: 1.38,
                        onChanged: (v) => widget.store.updateSettings(s.copyWith(lyricFontScale: v)),
                      ),
                    ),

                    // Inactive line blur slider
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Размытие неактивных строк', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                        Text('${(s.lyricInactiveBlur * 100).round()}%', style: KodaType.monoStyle(p.lime, size: 12, weight: FontWeight.w700)),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(ctx).copyWith(activeTrackColor: p.lime, inactiveTrackColor: p.surface3, thumbColor: p.accent, trackHeight: 3),
                      child: Slider(
                        value: s.lyricInactiveBlur.clamp(0.0, 1.0),
                        min: 0.0,
                        max: 1.0,
                        onChanged: (v) => widget.store.updateSettings(s.copyWith(lyricInactiveBlur: v)),
                      ),
                    ),

                    // Auto-hide immersive chrome switch
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Скрывать кнопки при чтении', style: KodaType.title(p.text, size: 14)),
                              Text('Оставлять только чистый текст через 3.5 сек', style: KodaType.caption(p.text2, size: 11.5)),
                            ],
                          ),
                        ),
                        Transform.scale(
                          scale: 0.85,
                          child: CupertinoSwitch(
                            value: s.lyricAutoHide,
                            activeTrackColor: p.lime,
                            onChanged: (v) => widget.store.updateSettings(s.copyWith(lyricAutoHide: v)),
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
      },
    ).whenComplete(() => _scheduleAutoHide());
  }

  Widget _sheetSeg(KodaPalette p, String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: KodaTapScale(
        scale: 0.95,
        onTap: () {
          widget.store.hapticSelection();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: active ? p.accent : Colors.transparent, borderRadius: BorderRadius.circular(999)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 5),
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(fontFamily: KodaType.display, fontSize: 12, fontWeight: active ? FontWeight.w700 : FontWeight.w600, color: active ? p.onAccent : p.text2),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Renders a lyric line matching Video 1:
  /// - `smooth`: fluid continuous word/character progression with soft alpha gradient (zero clunky jump!)
  /// - `line`: crisp pure white active line, dimmed inactive lines (zero partial highlighting!)
  /// - `plain`: uniform clean readable typography
  Widget _buildLyricLineWidget(
    KodaLyricLine line,
    Duration pos,
    bool isActive,
    bool isPast,
    int distanceFromActive,
    KodaSettings s,
    double fontSize,
  ) {
    final align = s.lyricAlign == 'center' ? TextAlign.center : TextAlign.left;
    final baseStyle = TextStyle(
      fontFamily: s.appFontFamily == 'System' ? null : s.appFontFamily,
      fontSize: fontSize,
      fontWeight: _resolveWeight(s.lyricWeight),
      height: s.lyricLineHeight,
      letterSpacing: -0.45,
    );

    Widget textWidget;
    if (!_result.synced || s.lyricStyle == 'plain') {
      textWidget = Text(
        line.text,
        textAlign: align,
        style: baseStyle.copyWith(color: Colors.white.withValues(alpha: 0.92)),
      );
    } else if (!isActive) {
      // Exact Dotify contrast hierarchy: crisp readable inactive lines (34% -> 24% -> 16%)
      final alpha = isPast ? 0.30 : (distanceFromActive <= 1 ? 0.34 : (distanceFromActive == 2 ? 0.24 : 0.16));
      textWidget = Text(
        line.text,
        textAlign: align,
        style: baseStyle.copyWith(color: Colors.white.withValues(alpha: alpha)),
      );
    } else if (s.lyricStyle == 'line') {
      textWidget = Text(
        line.text,
        textAlign: align,
        style: baseStyle.copyWith(color: Colors.white),
      );
    } else {
      double progress = 0.0;
      if (line.hasWordTimings && line.words.isNotEmpty) {
        final totalChars = line.text.length.clamp(1, 500);
        double weightedPos = 0.0;
        int charCursor = 0;
        for (int wi = 0; wi < line.words.length; wi++) {
          final w = line.words[wi];
          final wLen = w.text.length + (wi < line.words.length - 1 ? 1 : 0);
          if (pos >= w.end) {
            charCursor += wLen;
            weightedPos = charCursor.toDouble();
          } else if (pos > w.start) {
            final wSpan = math.max(80, w.end.inMilliseconds - w.start.inMilliseconds);
            final wFrac = ((pos.inMilliseconds - w.start.inMilliseconds) / wSpan).clamp(0.0, 1.0);
            weightedPos = charCursor + wLen * wFrac;
            break;
          } else {
            weightedPos = charCursor.toDouble();
            break;
          }
        }
        progress = (weightedPos / totalChars).clamp(0.0, 1.0);
      } else {
        final spanMs = math.max(300, line.endTime.inMilliseconds - line.time.inMilliseconds);
        final elapsedMs = (pos.inMilliseconds - line.time.inMilliseconds).clamp(0, spanMs);
        progress = (elapsedMs / spanMs).clamp(0.0, 1.0);
      }

      textWidget = _DotifySmoothLyricLine(
        text: line.text,
        style: baseStyle,
        textAlign: align,
        progress: progress,
      );
    }

    if (_result.synced && !isActive && distanceFromActive >= 2 && s.lyricStyle != 'plain' && s.lyricInactiveBlur > 0.02) {
      final sigma = ((distanceFromActive - 1).clamp(1, 3) * 0.75 * s.lyricInactiveBlur).clamp(0.0, 2.4);
      if (sigma > 0.25) {
        textWidget = ImageFiltered(
          imageFilter: ui.ImageFilter.blur(sigmaX: sigma, sigmaY: sigma),
          child: textWidget,
        );
      }
    }

    return SizedBox(width: double.infinity, child: textWidget);
  }

  /// 3 breathing dots during instrumental intro (exact match to 00:00 of Video 1!)
  Widget _buildIntroDots(bool centered) {
    return AnimatedBuilder(
      animation: _introPulseCtrl,
      builder: (_, __) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 22),
          child: Row(
            mainAxisAlignment: centered ? MainAxisAlignment.center : MainAxisAlignment.start,
            children: List.generate(3, (i) {
              final phase = (_introPulseCtrl.value * 2 * math.pi) - i * 0.85;
              final wave = 0.5 + 0.5 * math.sin(phase);
              final alpha = 0.28 + 0.68 * wave;
              final sz = 9.0 + 2.5 * wave;
              return Container(
                width: sz,
                height: sz,
                margin: const EdgeInsets.only(right: 10),
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: alpha),
                  shape: BoxShape.circle,
                ),
              );
            }),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final track = widget.store.currentTrack;
        if (track == null) return const Scaffold(backgroundColor: Colors.black);

        final s = widget.store.settings;
        final tint = widget.store.dynamicTrackTint;
        final fontSize = 22.0 * s.lyricFontScale;
        final offMs = widget.store.lyricOffsetMs(track.trackKey);
        final offSecStr = '${offMs > 0 ? '+' : ''}${(offMs / 1000.0).toStringAsFixed(1)}с';
        final p = KodaPalette.of(context);
        final lyricAccent = p.isLight ? Colors.white : p.lime;
        final topPad = MediaQuery.of(context).padding.top;
        final bottomPad = MediaQuery.of(context).padding.bottom;
        final centered = s.lyricAlign == 'center';

        return Scaffold(
          backgroundColor: const Color(0xFF060608),
          body: Stack(
            fit: StackFit.expand,
            children: [
              // Rich warm album-tinted blurred backdrop (exact cinematic feel from Video 1!)
              AnimatedContainer(
                duration: const Duration(milliseconds: 520),
                decoration: BoxDecoration(
                  gradient: RadialGradient(
                    center: const Alignment(0, -0.25),
                    radius: 1.25,
                    colors: [
                      tint.withValues(alpha: 0.34),
                      tint.withValues(alpha: 0.14),
                      const Color(0xFF070709),
                    ],
                  ),
                ),
              ),
              if (track.cover.startsWith('http'))
                Opacity(
                  opacity: 0.24,
                  child: ImageFiltered(
                    imageFilter: ui.ImageFilter.blur(sigmaX: 28, sigmaY: 28),
                    child: CachedNetworkImage(
                      imageUrl: kodaResolveImageUrl(track.cover),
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
                      Colors.black.withValues(alpha: 0.36),
                      Colors.black.withValues(alpha: 0.56),
                      Colors.black.withValues(alpha: 0.82),
                    ],
                  ),
                ),
              ),

              // ==================== FULL-SCREEN LYRICS BODY (ALWAYS FILLS ENTIRE SCREEN!) ====================
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.translucent,
                  onTap: () {
                    if (_chromeVisible && s.lyricAutoHide && widget.store.isPlaying && !_showTimingBar) {
                      setState(() => _chromeVisible = false);
                    } else {
                      _revealChrome();
                    }
                  },
                  onLongPress: _openLyricsStyleSheet,
                  child: _loading
                      ? const Center(child: CircularProgressIndicator(color: Colors.white))
                      : _result.lines.isEmpty
                          ? Center(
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
                          : ShaderMask(
                              shaderCallback: (rect) {
                                final h = math.max(300.0, rect.height);
                                final double topZero;
                                final double topFull;
                                final double botFull;
                                final double botZero;
                                if (_chromeVisible) {
                                  final topPx = topPad + (_showTimingBar ? 114.0 : 66.0);
                                  final botPx = bottomPad + 148.0;
                                  topZero = (topPx / h).clamp(0.05, 0.24);
                                  topFull = (topZero + 0.055).clamp(topZero + 0.01, 0.34);
                                  botZero = (1.0 - (botPx / h)).clamp(0.60, 0.86);
                                  botFull = (botZero - 0.085).clamp(topFull + 0.05, botZero - 0.01);
                                } else {
                                  topZero = (topPad / h * 0.45).clamp(0.01, 0.05);
                                  topFull = (topZero + 0.08).clamp(topZero + 0.02, 0.16);
                                  botZero = 0.975;
                                  botFull = 0.86;
                                }
                                return LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: const [
                                    Colors.transparent,
                                    Colors.transparent,
                                    Colors.white,
                                    Colors.white,
                                    Colors.transparent,
                                    Colors.transparent,
                                  ],
                                  stops: [0.0, topZero, topFull, botFull, botZero, 1.0],
                                ).createShader(rect);
                              },
                              blendMode: BlendMode.dstIn,
                              child: NotificationListener<UserScrollNotification>(
                                onNotification: (_) {
                                  _onUserScroll();
                                  return false;
                                },
                                child: ValueListenableBuilder<Duration>(
                                  valueListenable: _smoothPosNotifier,
                                  builder: (_, rawPos, __) {
                                    final pos = _effectivePosition(rawPos, track.trackKey);
                                    final activeIdx = _activeIndexAt(pos);
                                    final inIntro = _result.synced && activeIdx == -1;
                                    final activeLine = (activeIdx >= 0 && activeIdx < _result.lines.length)
                                        ? _result.lines[activeIdx]
                                        : null;
                                    final inInstrumentalBreak = _result.synced &&
                                        activeLine != null &&
                                        activeLine.nextLineTime != null &&
                                        (activeLine.nextLineTime!.inMilliseconds - activeLine.endTime.inMilliseconds) >= 4200 &&
                                        pos.inMilliseconds > activeLine.endTime.inMilliseconds + 700 &&
                                        pos.inMilliseconds < activeLine.nextLineTime!.inMilliseconds - 350;

                                    return SingleChildScrollView(
                                      controller: _scrollCtrl,
                                      physics: const BouncingScrollPhysics(),
                                      padding: EdgeInsets.fromLTRB(
                                        26,
                                        topPad + (_chromeVisible ? (_showTimingBar ? 132 : 96) : 64),
                                        26,
                                        bottomPad + (_chromeVisible ? 220 : 140),
                                      ),
                                      child: Column(
                                        crossAxisAlignment: centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                                        children: [
                                          if (inIntro) _buildIntroDots(centered),
                                          ...List.generate(_result.lines.length, (idx) {
                                            final line = _result.lines[idx];
                                            final isAct = !_result.synced || idx == activeIdx;
                                            final isPast = _result.synced && idx < activeIdx;
                                            final dist = activeIdx < 0 ? idx + 1 : (idx - activeIdx).abs();
                                            final isQuoteSel = _quoteMode && _selectedQuoteIndices.contains(idx);
                                            final trLine = (_showTranslation && idx < _translatedLines.length)
                                                ? _translatedLines[idx].trim()
                                                : '';
                                            return GestureDetector(
                                              key: _lineKeys[idx],
                                              behavior: HitTestBehavior.opaque,
                                              onLongPress: (!_quoteMode && widget.store.inJam)
                                                  ? () {
                                                      widget.store.sendJamReaction(lyricLine: line.text);
                                                      widget.store.showToast('Импульс отправлен в Jam');
                                                    }
                                                  : null,
                                              onTap: _quoteMode
                                                  ? () {
                                                      widget.store.hapticSelection();
                                                      setState(() {
                                                        if (_selectedQuoteIndices.contains(idx)) {
                                                          _selectedQuoteIndices.remove(idx);
                                                        } else if (_selectedQuoteIndices.length < 4) {
                                                          _selectedQuoteIndices.add(idx);
                                                        } else {
                                                          widget.store.showToast('Максимум 4 строки на карточке');
                                                        }
                                                      });
                                                    }
                                                  : (_result.synced
                                                      ? () {
                                                          widget.store.hapticSelection();
                                                          setState(() => _userScrolled = false);
                                                          final seekMs = (line.time.inMilliseconds - offMs).clamp(0, 3600000);
                                                          widget.store.seekTo(Duration(milliseconds: seekMs));
                                                          if (!widget.store.isPlaying) widget.store.togglePlayPause();
                                                          _scheduleAutoHide();
                                                        }
                                                      : () => _revealChrome()),
                                              child: AnimatedContainer(
                                                duration: const Duration(milliseconds: 180),
                                                margin: _quoteMode ? const EdgeInsets.symmetric(vertical: 4) : EdgeInsets.zero,
                                                padding: _quoteMode
                                                    ? const EdgeInsets.symmetric(horizontal: 14, vertical: 10)
                                                    : const EdgeInsets.symmetric(vertical: 13),
                                                decoration: _quoteMode
                                                    ? BoxDecoration(
                                                        color: isQuoteSel
                                                            ? lyricAccent.withValues(alpha: 0.22)
                                                            : Colors.white.withValues(alpha: 0.05),
                                                        borderRadius: BorderRadius.circular(14),
                                                        border: Border.all(
                                                          color: isQuoteSel ? lyricAccent : Colors.white.withValues(alpha: 0.10),
                                                          width: isQuoteSel ? 1.4 : 0.8,
                                                        ),
                                                      )
                                                    : null,
                                                child: AnimatedScale(
                                                  scale: (isAct || _quoteMode) ? 1.0 : 0.965,
                                                  alignment: centered ? Alignment.center : Alignment.centerLeft,
                                                  duration: const Duration(milliseconds: 240),
                                                  curve: Curves.easeOutCubic,
                                                  child: Column(
                                                    crossAxisAlignment: centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                                                    children: [
                                                      _buildLyricLineWidget(line, pos, _quoteMode ? true : isAct, isPast, _quoteMode ? 0 : dist, s, fontSize),
                                                      if (trLine.isNotEmpty && trLine.toLowerCase() != line.text.trim().toLowerCase())
                                                        Padding(
                                                          padding: const EdgeInsets.only(top: 5),
                                                          child: Text(
                                                            trLine,
                                                            textAlign: centered ? TextAlign.center : TextAlign.left,
                                                            style: KodaType.body(
                                                              Colors.white.withValues(alpha: (isAct || _quoteMode) ? 0.76 : 0.40),
                                                              size: (fontSize * 0.62).clamp(12.5, 17.5),
                                                              weight: FontWeight.w500,
                                                            ),
                                                          ),
                                                        ),
                                                      if (!_quoteMode && isAct && inInstrumentalBreak) ...[
                                                        const SizedBox(height: 16),
                                                        _buildIntroDots(centered),
                                                      ],
                                                    ],
                                                  ),
                                                ),
                                              ),
                                            );
                                          }),
                                        ],
                                      ),
                                    );
                                  },
                                ),
                              ),
                            ),
                ),
              ),

              // ==================== AUTO-HIDING TOP BAR (CLEAN PILL — ZERO CLIPPED TEXT!) ====================
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  ignoring: !_chromeVisible,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 340),
                    curve: Curves.easeOutCubic,
                    opacity: _chromeVisible ? 1.0 : 0.0,
                    child: Container(
                      padding: EdgeInsets.fromLTRB(16, topPad + 8, 16, 10),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.black.withValues(alpha: 0.72), Colors.transparent],
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              KodaTapScale(
                                scale: 0.86,
                                onTap: () => Navigator.of(context).pop(),
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.10), shape: BoxShape.circle),
                                  child: const Center(child: KodaVectorIcon(KodaIcon.chevronDown, size: 19, color: Colors.white)),
                                ),
                              ),
                              const SizedBox(width: 10),
                              // Centered Track Pill (matches Video 1 header pill cleanly!)
                              Expanded(
                                child: Container(
                                  height: 44,
                                  padding: const EdgeInsets.fromLTRB(5, 5, 14, 5),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withValues(alpha: 0.10),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Row(
                                    children: [
                                      KodaCoverArt(
                                        url: track.cover,
                                        size: 34,
                                        radius: 17,
                                        fallbackArtist: track.primaryArtist,
                                        fallbackTitle: track.title,
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          mainAxisAlignment: MainAxisAlignment.center,
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            KodaMarqueeText(
                                              text: track.title,
                                              gap: 28,
                                              velocity: 26,
                                              style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: Colors.white),
                                            ),
                                            Text(
                                              track.artistsDisplay,
                                              maxLines: 1,
                                              overflow: TextOverflow.ellipsis,
                                              style: TextStyle(fontSize: 11.5, color: Colors.white.withValues(alpha: 0.60)),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (_result.synced) ...[
                                KodaTapScale(
                                  scale: 0.88,
                                  onTap: () {
                                    widget.store.hapticSelection();
                                    setState(() => _showTimingBar = !_showTimingBar);
                                    if (_showTimingBar) {
                                      _autoHideTimer?.cancel();
                                    } else {
                                      _scheduleAutoHide();
                                    }
                                  },
                                  child: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: (_showTimingBar || offMs != 0)
                                          ? lyricAccent.withValues(alpha: 0.22)
                                          : Colors.white.withValues(alpha: 0.10),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: KodaVectorIcon(
                                        KodaIcon.clock,
                                        size: 16.5,
                                        color: (_showTimingBar || offMs != 0) ? lyricAccent : Colors.white,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                              if (_result.lines.isNotEmpty) ...[
                                KodaTapScale(
                                  scale: 0.88,
                                  onTap: _translating ? null : _toggleTranslation,
                                  child: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: _showTranslation
                                          ? lyricAccent.withValues(alpha: 0.24)
                                          : Colors.white.withValues(alpha: 0.10),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: _translating
                                          ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 1.8, color: Colors.white))
                                          : KodaVectorIcon(KodaIcon.globe, size: 16.5, color: _showTranslation ? lyricAccent : Colors.white),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                                KodaTapScale(
                                  scale: 0.88,
                                  onTap: _toggleQuoteMode,
                                  child: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: _quoteMode
                                          ? lyricAccent.withValues(alpha: 0.24)
                                          : Colors.white.withValues(alpha: 0.10),
                                      shape: BoxShape.circle,
                                    ),
                                    child: Center(
                                      child: KodaVectorIcon(KodaIcon.share, size: 16, color: _quoteMode ? lyricAccent : Colors.white),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 6),
                              ],
                              KodaTapScale(
                                scale: 0.88,
                                onTap: _openLyricsStyleSheet,
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  alignment: Alignment.center,
                                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.10), shape: BoxShape.circle),
                                  child: const Text('Aa', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: Colors.white)),
                                ),
                              ),
                              const SizedBox(width: 6),
                              KodaTapScale(
                                scale: 0.88,
                                onTap: () {
                                  _autoHideTimer?.cancel();
                                  showKodaTrackActionsSheet(context, widget.store, track).whenComplete(_scheduleAutoHide);
                                },
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.10), shape: BoxShape.circle),
                                  child: const Center(child: KodaVectorIcon(KodaIcon.moreVertical, size: 17, color: Colors.white)),
                                ),
                              ),
                            ],
                          ),

                          if (_showTimingBar && _result.synced)
                            Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: Container(
                                height: 38,
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: Colors.black.withValues(alpha: 0.65),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.14), width: 0.8),
                                ),
                                child: Row(
                                  children: [
                                    Text('Сдвиг текста', style: KodaType.caption(Colors.white70, size: 12)),
                                    const Spacer(),
                                    _offsetStepBtn('-0.5с', () => widget.store.adjustLyricOffset(track.trackKey, -500)),
                                    const SizedBox(width: 6),
                                    GestureDetector(
                                      onTap: offMs == 0 ? null : () => widget.store.adjustLyricOffset(track.trackKey, -offMs),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(horizontal: 8),
                                        child: Text(offSecStr, style: KodaType.monoStyle(offMs != 0 ? lyricAccent : Colors.white, size: 12, weight: FontWeight.w700)),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    _offsetStepBtn('+0.5с', () => widget.store.adjustLyricOffset(track.trackKey, 500)),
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

              // Quote selection floating CTA bar
              if (_quoteMode)
                Positioned(
                  bottom: bottomPad + 136,
                  left: 20,
                  right: 20,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF14161D).withValues(alpha: 0.94),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            _selectedQuoteIndices.isEmpty
                                ? 'Выберите от 1 до 4 строк'
                                : 'Выбрано строк: ${_selectedQuoteIndices.length} / 4',
                            style: KodaType.caption(Colors.white, size: 13, weight: FontWeight.w600),
                          ),
                        ),
                        KodaTapScale(
                          scale: 0.94,
                          onTap: _toggleQuoteMode,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                            child: Text('Отмена', style: KodaType.caption(Colors.white60, size: 12.5)),
                          ),
                        ),
                        const SizedBox(width: 4),
                        KodaTapScale(
                          scale: 0.94,
                          onTap: _selectedQuoteIndices.isEmpty ? null : () => _openQuoteCardBuilder(track, tint),
                          child: Container(
                            height: 34,
                            padding: const EdgeInsets.symmetric(horizontal: 14),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: _selectedQuoteIndices.isEmpty ? Colors.white24 : Colors.white,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              'Карточка',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                                color: _selectedQuoteIndices.isEmpty ? Colors.white54 : Colors.black,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),

              // Return-to-active-line button when manually scrolled
              if (_userScrolled && _result.synced && _lastActiveIdx >= 0)
                Positioned(
                  bottom: bottomPad + (_chromeVisible ? 136 : 26),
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
                        child: const Text('К текущей строке', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: Colors.white)),
                      ),
                    ),
                  ),
                ),

              // ==================== AUTO-HIDING BOTTOM SCRUBBER + TRANSPORT ====================
              Positioned(
                bottom: 0,
                left: 0,
                right: 0,
                child: IgnorePointer(
                  ignoring: !_chromeVisible,
                  child: AnimatedOpacity(
                    duration: const Duration(milliseconds: 340),
                    curve: Curves.easeOutCubic,
                    opacity: _chromeVisible ? 1.0 : 0.0,
                    child: Container(
                      padding: EdgeInsets.fromLTRB(22, 18, 22, bottomPad + 14),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.92),
                            Colors.black.withValues(alpha: 0.68),
                            Colors.transparent,
                          ],
                          stops: const [0.0, 0.72, 1.0],
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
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
                                        onHorizontalDragStart: (_) => _autoHideTimer?.cancel(),
                                        onHorizontalDragUpdate: (d) => setState(() => _dragFrac = (d.localPosition.dx / w).clamp(0.0, 1.0)),
                                        onHorizontalDragEnd: (_) {
                                          final f = _dragFrac;
                                          setState(() => _dragFrac = null);
                                          if (f != null) widget.store.seekTo(Duration(seconds: (f * durSec).round()));
                                          _scheduleAutoHide();
                                        },
                                        onTapDown: (d) {
                                          final f = (d.localPosition.dx / w).clamp(0.0, 1.0);
                                          widget.store.seekTo(Duration(seconds: (f * durSec).round()));
                                          _scheduleAutoHide();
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
                                      Text(formatDurationSec((frac * durSec).round()), style: KodaType.monoStyle(Colors.white54, size: 11)),
                                      Text(formatDurationSec(durSec), style: KodaType.monoStyle(Colors.white54, size: 11)),
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 10),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              KodaTapScale(
                                scale: 0.86,
                                onTap: () {
                                  widget.store.cycleRepeatMode();
                                  _scheduleAutoHide();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: KodaVectorIcon(
                                    widget.store.repeatMode == KodaRepeatMode.one ? KodaIcon.repeatOne : KodaIcon.repeat,
                                    size: 19,
                                    color: widget.store.repeatMode != KodaRepeatMode.off ? Colors.white : Colors.white38,
                                  ),
                                ),
                              ),
                              KodaTapScale(
                                scale: 0.86,
                                onTap: () {
                                  widget.store.previousTrack();
                                  _scheduleAutoHide();
                                },
                                child: const Padding(
                                  padding: EdgeInsets.all(10),
                                  child: KodaVectorIcon(KodaIcon.prev, size: 24, color: Colors.white),
                                ),
                              ),
                              KodaTapScale(
                                scale: 0.90,
                                onTap: () {
                                  widget.store.togglePlayPause();
                                  _scheduleAutoHide();
                                },
                                child: Container(
                                  width: 52,
                                  height: 52,
                                  decoration: const BoxDecoration(
                                    color: Colors.white,
                                    shape: BoxShape.circle,
                                  ),
                                  child: Center(
                                    child: KodaVectorIcon(
                                      widget.store.isPlaying ? KodaIcon.pause : KodaIcon.play,
                                      size: 21,
                                      color: Colors.black,
                                    ),
                                  ),
                                ),
                              ),
                              KodaTapScale(
                                scale: 0.86,
                                onTap: () {
                                  widget.store.nextTrack(userInitiated: true);
                                  _scheduleAutoHide();
                                },
                                child: const Padding(
                                  padding: EdgeInsets.all(10),
                                  child: KodaVectorIcon(KodaIcon.next, size: 24, color: Colors.white),
                                ),
                              ),
                              KodaTapScale(
                                scale: 0.86,
                                onTap: () {
                                  widget.store.toggleShuffle();
                                  _scheduleAutoHide();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: KodaVectorIcon(
                                    KodaIcon.shuffle,
                                    size: 19,
                                    color: widget.store.shuffle ? Colors.white : Colors.white38,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _offsetStepBtn(String label, VoidCallback onTap) {
    return KodaTapScale(
      scale: 0.90,
      onTap: onTap,
      child: Container(
        height: 24,
        padding: const EdgeInsets.symmetric(horizontal: 9),
        alignment: Alignment.center,
        decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(999)),
        child: Text(label, style: KodaType.monoStyle(Colors.white, size: 11, weight: FontWeight.w700)),
      ),
    );
  }
}


class _DotifySmoothLyricLine extends StatelessWidget {
  final String text;
  final TextStyle style;
  final TextAlign textAlign;
  final double progress;

  const _DotifySmoothLyricLine({
    required this.text,
    required this.style,
    required this.textAlign,
    required this.progress,
  });

  @override
  Widget build(BuildContext context) {
    final textDirection = Directionality.of(context);
    final textScaler = MediaQuery.textScalerOf(context);

    return LayoutBuilder(
      builder: (context, constraints) {
        final maxW = constraints.maxWidth.isFinite && constraints.maxWidth > 10.0
            ? constraints.maxWidth
            : 320.0;
        final measurePainter = TextPainter(
          text: TextSpan(text: text, style: style.copyWith(color: Colors.white)),
          textAlign: textAlign,
          textDirection: textDirection,
          textScaler: textScaler,
        )..layout(minWidth: maxW, maxWidth: maxW);

        final h = math.max(1.0, measurePainter.height);
        measurePainter.dispose();
        return SizedBox(
          width: maxW,
          height: h,
          child: CustomPaint(
            size: Size(maxW, h),
            painter: _DotifySmoothLyricPainter(
              text: text,
              style: style,
              textAlign: textAlign,
              textDirection: textDirection,
              textScaler: textScaler,
              progress: progress.clamp(0.0, 1.0),
            ),
          ),
        );
      },
    );
  }
}

/// Zero-crash, zero-substring 120fps pixel-gradient horizontal sweep across every wrapped line.
/// Renders the full paragraph once in dimmed grey (36% white), then reveals pure white line-by-line
/// with a soft ~28px feathered `TileMode.clamp` alpha edge — exact match to Dotify!
class _DotifySmoothLyricPainter extends CustomPainter {
  final String text;
  final TextStyle style;
  final TextAlign textAlign;
  final TextDirection textDirection;
  final TextScaler textScaler;
  final double progress;

  const _DotifySmoothLyricPainter({
    required this.text,
    required this.style,
    required this.textAlign,
    required this.textDirection,
    required this.textScaler,
    required this.progress,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (text.isEmpty || size.width <= 0 || size.height <= 0) return;

    final Color dimColor = Colors.white.withValues(alpha: 0.36);

    if (progress <= 0.001) {
      final p = TextPainter(
        text: TextSpan(text: text, style: style.copyWith(color: dimColor)),
        textAlign: textAlign,
        textDirection: textDirection,
        textScaler: textScaler,
      )..layout(minWidth: size.width, maxWidth: size.width);
      p.paint(canvas, Offset.zero);
      p.dispose();
      return;
    }

    if (progress >= 0.999) {
      final p = TextPainter(
        text: TextSpan(text: text, style: style.copyWith(color: Colors.white)),
        textAlign: textAlign,
        textDirection: textDirection,
        textScaler: textScaler,
      )..layout(minWidth: size.width, maxWidth: size.width);
      p.paint(canvas, Offset.zero);
      p.dispose();
      return;
    }

    final dimPainter = TextPainter(
      text: TextSpan(text: text, style: style.copyWith(color: dimColor)),
      textAlign: textAlign,
      textDirection: textDirection,
      textScaler: textScaler,
    )..layout(minWidth: size.width, maxWidth: size.width);

    final metrics = dimPainter.computeLineMetrics();
    if (metrics.isEmpty) {
      dimPainter.paint(canvas, Offset.zero);
      dimPainter.dispose();
      return;
    }

    final brightPainter = TextPainter(
      text: TextSpan(text: text, style: style.copyWith(color: Colors.white)),
      textAlign: textAlign,
      textDirection: textDirection,
      textScaler: textScaler,
    )..layout(minWidth: size.width, maxWidth: size.width);

    try {
      double totalW = 0.0;
      for (final m in metrics) {
        totalW += math.max(1.0, m.width);
      }
      final targetPx = progress * totalW;
      const double featherPx = 28.0;

      double accW = 0.0;
      for (int i = 0; i < metrics.length; i++) {
        final m = metrics[i];
        final lw = math.max(1.0, m.width);
        final frac = ((targetPx - accW) / lw).clamp(0.0, 1.0);
        accW += lw;

        final double bandTop = i == 0
            ? 0.0
            : ((metrics[i - 1].baseline + metrics[i - 1].descent + m.baseline - m.ascent) * 0.5).clamp(0.0, size.height);
        final double bandBot = i == metrics.length - 1
            ? size.height
            : ((m.baseline + m.descent + metrics[i + 1].baseline - metrics[i + 1].ascent) * 0.5).clamp(bandTop, size.height);
        final bandRect = Rect.fromLTRB(0.0, bandTop, size.width, bandBot);

        canvas.save();
        canvas.clipRect(bandRect);
        if (frac >= 0.999) {
          brightPainter.paint(canvas, Offset.zero);
        } else if (frac <= 0.001) {
          dimPainter.paint(canvas, Offset.zero);
        } else {
          final edgeX = m.left + frac * lw;
          final fadeStart = edgeX - featherPx * 0.55;
          final fadeEnd = edgeX + featherPx * 0.45;
          final gradPaint = Paint()
            ..shader = ui.Gradient.linear(
              Offset(fadeStart, 0.0),
              Offset(fadeEnd, 0.0),
              [Colors.white, dimColor],
              const [0.0, 1.0],
              TileMode.clamp,
            );
          final sweepStyle = TextStyle(
            fontFamily: style.fontFamily,
            fontSize: style.fontSize,
            fontWeight: style.fontWeight,
            height: style.height,
            letterSpacing: style.letterSpacing,
            foreground: gradPaint,
          );
          final sweepPainter = TextPainter(
            text: TextSpan(text: text, style: sweepStyle),
            textAlign: textAlign,
            textDirection: textDirection,
            textScaler: textScaler,
          )..layout(minWidth: size.width, maxWidth: size.width);
          sweepPainter.paint(canvas, Offset.zero);
          sweepPainter.dispose();
        }
        canvas.restore();
      }
    } finally {
      dimPainter.dispose();
      brightPainter.dispose();
    }
  }

  @override
  bool shouldRepaint(covariant _DotifySmoothLyricPainter old) =>
      old.progress != progress || old.text != text || old.style != style || old.textAlign != textAlign;
}
