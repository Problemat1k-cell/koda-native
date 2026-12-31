import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_logo.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../data/services/koda_secure_storage.dart';
import '../../../state/koda_store.dart';

/// KODA v6.0 Editorial Quote Card Studio:
/// Exports 1–4 selected lyric lines (with optional Russian translation) as a crisp 3x PNG card
/// and opens the native iOS/Android Share Sheet (or copies text on desktop).
class KodaQuoteCardSheet extends StatefulWidget {
  final KodaStore store;
  final KodaTrack track;
  final List<String> lines;
  final List<String> translatedLines;
  final Color accentTint;

  const KodaQuoteCardSheet({
    super.key,
    required this.store,
    required this.track,
    required this.lines,
    this.translatedLines = const [],
    required this.accentTint,
  });

  @override
  State<KodaQuoteCardSheet> createState() => _KodaQuoteCardSheetState();
}

class _KodaQuoteCardSheetState extends State<KodaQuoteCardSheet> {
  final GlobalKey _captureKey = GlobalKey();
  int _styleIdx = 0; // 0: Glass, 1: Album Tint, 2: Light Editorial, 3: Deep Noir
  bool _includeTranslation = true;
  bool _exporting = false;

  static const _styleNames = ['Стекло', 'Обложка', 'Светлая', 'Нуар'];

  Future<void> _exportAndShare() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    widget.store.hapticMedium();
    try {
      final boundary = _captureKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('No boundary');
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw StateError('PNG encode failed');
      final bytes = byteData.buffer.asUint8List();

      final dir = await getTemporaryDirectory();
      final outFile = File('${dir.path}/koda_quote_${DateTime.now().millisecondsSinceEpoch}.png');
      await outFile.writeAsBytes(bytes, flush: true);

      final caption = '«${widget.lines.join('\n')}» — ${widget.track.artistsDisplay} · ${widget.track.title} (KODA Music)';
      final shared = await KodaSecureStorage.shareImageFile(outFile.path, text: caption);
      if (!shared) {
        await Clipboard.setData(ClipboardData(text: caption));
        widget.store.showToast('Карточка сохранена, цитата скопирована');
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      widget.store.showToast('Не удалось экспортировать карточку');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final hasTranslation = widget.translatedLines.any((s) => s.trim().isNotEmpty);
    final isLightCard = _styleIdx == 2;
    final fg = isLightCard ? const Color(0xFF0A0B0E) : Colors.white;
    final fg2 = isLightCard ? Colors.black.withValues(alpha: 0.62) : Colors.white.withValues(alpha: 0.66);

    final List<Color> cardGradient;
    if (_styleIdx == 0) {
      cardGradient = [
        Color.lerp(const Color(0xFF14161D), widget.accentTint, 0.28)!,
        const Color(0xFF090A0E),
      ];
    } else if (_styleIdx == 1) {
      cardGradient = [
        Color.lerp(const Color(0xFF1C1E26), widget.accentTint, 0.62)!,
        Color.lerp(const Color(0xFF0B0C10), widget.accentTint, 0.24)!,
      ];
    } else if (_styleIdx == 2) {
      cardGradient = const [Color(0xFFF6F6F8), Color(0xFFE7E8EE)];
    } else {
      cardGradient = const [Color(0xFF0C0C0F), Color(0xFF030305)];
    }

    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + MediaQuery.of(context).padding.bottom),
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
            Row(
              children: [
                Text('Карточка с цитатой', style: KodaType.title(p.text, size: 17, weight: FontWeight.w700)),
                const Spacer(),
                if (hasTranslation)
                  KodaPill(
                    label: 'Перевод',
                    height: 30,
                    active: _includeTranslation,
                    limeActive: true,
                    onTap: () => setState(() => _includeTranslation = !_includeTranslation),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            RepaintBoundary(
              key: _captureKey,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: cardGradient,
                  ),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(
                    color: isLightCard ? Colors.black.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.14),
                    width: 1.0,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        KodaCoverArt(
                          url: widget.track.cover,
                          size: 46,
                          radius: 10,
                          fallbackArtist: widget.track.primaryArtist,
                          fallbackTitle: widget.track.title,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                widget.track.title,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: KodaType.title(fg, size: 14.5, weight: FontWeight.w700),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                widget.track.artistsDisplay,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: KodaType.caption(fg2, size: 12.5, weight: FontWeight.w500),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    ...List.generate(widget.lines.length, (i) {
                      final orig = widget.lines[i];
                      final tr = (i < widget.translatedLines.length) ? widget.translatedLines[i].trim() : '';
                      return Padding(
                        padding: EdgeInsets.only(bottom: i == widget.lines.length - 1 ? 0 : 10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              orig,
                              style: TextStyle(
                                fontFamily: KodaType.display,
                                fontSize: widget.lines.length <= 2 ? 22 : 19,
                                fontWeight: FontWeight.w800,
                                height: 1.24,
                                letterSpacing: -0.4,
                                color: fg,
                              ),
                            ),
                            if (_includeTranslation && tr.isNotEmpty && tr.toLowerCase() != orig.toLowerCase())
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(
                                  tr,
                                  style: KodaType.body(fg2, size: 13.5, weight: FontWeight.w500),
                                ),
                              ),
                          ],
                        ),
                      );
                    }),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        KodaLogoMark(size: 16, letterColor: fg.withValues(alpha: 0.72)),
                        const SizedBox(width: 7),
                        Text(
                          'KODA MUSIC',
                          style: KodaType.monoStyle(fg.withValues(alpha: 0.65), size: 10.5, weight: FontWeight.w700, spacing: 2.2),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),
            Row(
              children: List.generate(_styleNames.length, (i) {
                final sel = _styleIdx == i;
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: i == _styleNames.length - 1 ? 0 : 7),
                    child: KodaTapScale(
                      scale: 0.94,
                      onTap: () {
                        widget.store.hapticSelection();
                        setState(() => _styleIdx = i);
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 6),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: sel ? p.lime.withValues(alpha: 0.16) : p.surface2,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(
                            color: sel ? p.lime.withValues(alpha: 0.50) : p.border,
                            width: 0.9,
                          ),
                        ),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            _styleNames[i],
                            maxLines: 1,
                            textAlign: TextAlign.center,
                            style: KodaType.caption(sel ? p.lime : p.text2, size: 12.5, weight: sel ? FontWeight.w700 : FontWeight.w500),
                          ),
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 14),
            KodaTapScale(
              scale: 0.97,
              onTap: () async {
                widget.store.hapticMedium();
                await widget.store.pinQuoteToProfile(widget.track, widget.lines);
                if (mounted) Navigator.of(context).pop();
              },
              child: Container(
                width: double.infinity,
                height: 46,
                margin: const EdgeInsets.only(bottom: 10),
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.lime.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.lime.withValues(alpha: 0.48), width: 0.9),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    KodaVectorIcon(KodaIcon.bookmark, size: 16, color: p.lime, filled: true),
                    const SizedBox(width: 8),
                    Text('Закрепить цитату в своём профиле', style: KodaType.title(p.lime, size: 13.5, weight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
            Row(
              children: [
                Expanded(
                  child: KodaTapScale(
                    scale: 0.96,
                    onTap: () {
                      final txt = '«${widget.lines.join('\n')}»\n— ${widget.track.artistsDisplay} · ${widget.track.title}';
                      Clipboard.setData(ClipboardData(text: txt));
                      widget.store.hapticLight();
                      widget.store.showToast('Цитата скопирована');
                    },
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.surface2,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.border),
                      ),
                      child: Text('Копировать текст', style: KodaType.caption(p.text, size: 13.5, weight: FontWeight.w600)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: KodaTapScale(
                    scale: 0.96,
                    onTap: _exporting ? null : _exportAndShare,
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.accent,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: _exporting
                          ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent))
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                KodaVectorIcon(KodaIcon.share, size: 16, color: p.onAccent),
                                const SizedBox(width: 7),
                                Text('Поделиться PNG', style: KodaType.title(p.onAccent, size: 13.5, weight: FontWeight.w700)),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
