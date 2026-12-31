import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../../social/widgets/koda_share_sheet.dart';

Future<void> showKodaMomentsSheet(BuildContext context, KodaStore store, KodaTrack track) {
  store.hapticLight();
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _KodaMomentsSheet(store: store, track: track, parentContext: context),
  );
}

class _KodaMomentsSheet extends StatefulWidget {
  final KodaStore store;
  final KodaTrack track;
  final BuildContext parentContext;
  const _KodaMomentsSheet({required this.store, required this.track, required this.parentContext});

  @override
  State<_KodaMomentsSheet> createState() => _KodaMomentsSheetState();
}

class _KodaMomentsSheetState extends State<_KodaMomentsSheet> {
  final TextEditingController _labelCtrl = TextEditingController();
  String _selectedPreset = 'Дроп';
  static const _presets = ['Дроп', 'Припев', 'Вайб', 'Куплет', 'Бит', 'Финал'];

  @override
  void dispose() {
    _labelCtrl.dispose();
    super.dispose();
  }

  Future<void> _saveCurrentMoment() async {
    final posSec = widget.store.positionNotifier.value.inSeconds;
    final custom = _labelCtrl.text.trim();
    final label = custom.isNotEmpty ? custom : _selectedPreset;
    await widget.store.addMomentBookmark(widget.track, posSec, label: label);
    if (mounted) {
      _labelCtrl.clear();
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom + MediaQuery.of(context).padding.bottom;

    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final moments = widget.store.momentsForTrack(widget.track.trackKey);
        return Container(
          padding: EdgeInsets.fromLTRB(20, 12, 20, 20 + bottomInset),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: p.borderHi, width: 0.85)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(color: p.borderHi, borderRadius: BorderRadius.circular(999)),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(color: p.lime.withValues(alpha: 0.16), shape: BoxShape.circle),
                      child: Center(child: KodaVectorIcon(KodaIcon.bookmark, size: 17, color: p.lime, filled: true)),
                    ),
                    const SizedBox(width: 11),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('Моменты трека', style: KodaType.title(p.text, size: 17, weight: FontWeight.w700)),
                          Text('Закрепите любимый дроп или припев, чтобы возвращаться и делиться', style: KodaType.caption(p.text2, size: 12)),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: _presets.map((tag) {
                    final active = _selectedPreset == tag && _labelCtrl.text.trim().isEmpty;
                    return KodaPill(
                      label: tag,
                      height: 32,
                      active: active,
                      limeActive: true,
                      onTap: () {
                        widget.store.hapticSelection();
                        setState(() {
                          _selectedPreset = tag;
                          _labelCtrl.clear();
                        });
                      },
                    );
                  }).toList(),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _labelCtrl,
                        keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                        style: KodaType.body(p.text, size: 14),
                        onChanged: (_) => setState(() {}),
                        decoration: InputDecoration(
                          hintText: 'Или подпишите момент сами...',
                          hintStyle: KodaType.caption(p.text3, size: 13),
                          filled: true,
                          fillColor: p.surface2,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    ValueListenableBuilder<Duration>(
                      valueListenable: widget.store.positionNotifier,
                      builder: (_, pos, __) => KodaTapScale(
                        scale: 0.94,
                        onTap: _saveCurrentMoment,
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 14),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(13)),
                          child: Text('+ ${formatDurationSec(pos.inSeconds)}', style: KodaType.monoStyle(p.onAccent, size: 12.5, weight: FontWeight.w800)),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                Text(
                  moments.isEmpty ? 'СОХРАНЁННЫХ МОМЕНТОВ ПОКА НЕТ' : 'СОХРАНЁННЫЕ МОМЕНТЫ (${moments.length})',
                  style: KodaType.monoStyle(p.text3, size: 10, weight: FontWeight.w700, spacing: 1.4),
                ),
                const SizedBox(height: 10),
                if (moments.isEmpty)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(16), border: Border.all(color: p.border, width: 0.7)),
                    child: Text(
                      'Нажмите кнопку «+» выше в нужный момент песни — метка появится здесь и под полосой перемотки. Ей можно поделиться с другом, и у него трек включится с этой секунды.',
                      style: KodaType.caption(p.text2, size: 12.5),
                    ),
                  )
                else
                  ...moments.map((bm) {
                    final timeStr = formatDurationSec(bm.positionSec);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.fromLTRB(12, 9, 8, 9),
                      decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(16), border: Border.all(color: p.borderHi, width: 0.7)),
                      child: Row(
                        children: [
                          KodaTapScale(
                            scale: 0.90,
                            onTap: () {
                              widget.store.seekTo(Duration(seconds: bm.positionSec));
                              if (!widget.store.isPlaying) widget.store.togglePlayPause();
                              Navigator.of(context).pop();
                            },
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                              decoration: BoxDecoration(color: p.lime, borderRadius: BorderRadius.circular(999)),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  KodaVectorIcon(KodaIcon.play, size: 11, color: p.onLime),
                                  const SizedBox(width: 5),
                                  Text(timeStr, style: KodaType.monoStyle(p.onLime, size: 11.5, weight: FontWeight.w800)),
                                ],
                              ),
                            ),
                          ),
                          const SizedBox(width: 11),
                          Expanded(child: Text(bm.label, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14, weight: FontWeight.w600))),
                          IconButton(
                            onPressed: () {
                              final parentCtx = widget.parentContext;
                              Navigator.of(context).pop();
                              if (!parentCtx.mounted) return;
                              showKodaShareSheet(
                                parentCtx,
                                widget.store,
                                title: '${widget.track.title} · $timeStr',
                                subtitle: '${widget.track.artistsDisplay} · ${bm.label}',
                                coverUrl: widget.track.cover,
                                shareUrl: KodaShareLinks.trackUrl(widget.track, momentSec: bm.positionSec),
                                shareText: 'Слушай этот момент ($timeStr — ${bm.label}) в «${widget.track.artistsDisplay} — ${widget.track.title}»',
                                trackAttachment: widget.track,
                                dmDraftText: '${bm.label} @$timeStr',
                              );
                            },
                            icon: KodaVectorIcon(KodaIcon.share, size: 16, color: p.lime),
                          ),
                          IconButton(
                            onPressed: () => widget.store.removeMomentBookmark(widget.track.trackKey, bm.positionSec),
                            icon: KodaVectorIcon(KodaIcon.trash, size: 16, color: p.text3),
                          ),
                        ],
                      ),
                    );
                  }),
              ],
            ),
          ),
        );
      },
    );
  }
}
