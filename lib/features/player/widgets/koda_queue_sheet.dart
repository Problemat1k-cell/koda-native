import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../core/ui/koda_wave_ribbon.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import 'koda_track_sheets.dart';

Future<void> showKodaQueueSheet(
  BuildContext context,
  KodaStore store, {
  void Function(String artistName, String picture)? onOpenArtist,
}) {
  store.hapticLight();

  Widget queueSwipeBg(KodaPalette p, String action, bool leftSide) {
    final isRemove = action == 'remove';
    final col = isRemove ? p.danger : p.lime;
    final label = isRemove ? 'Убрать' : 'Нравится';
    final icon = isRemove ? KodaIcon.trash : KodaIcon.heartFilled;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 2),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      alignment: leftSide ? Alignment.centerLeft : Alignment.centerRight,
      decoration: BoxDecoration(
        color: col.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!leftSide) ...[
            Text(label, style: KodaType.caption(col, size: 12, weight: FontWeight.w700)),
            const SizedBox(width: 8),
          ],
          KodaVectorIcon(icon, size: 17, color: col),
          if (leftSide) ...[
            const SizedBox(width: 8),
            Text(label, style: KodaType.caption(col, size: 12, weight: FontWeight.w700)),
          ],
        ],
      ),
    );
  }

  Widget compactRow(BuildContext ctx, KodaPalette p, KodaTrack t, int idx, bool isCur) {
    final liked = store.isLiked(t);
    return KodaTapScale(
      scale: 0.985,
      onTap: () => store.playQueueAt(idx),
      onLongPress: () => showKodaTrackActionsSheet(ctx, store, t, onOpenArtist: onOpenArtist),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isCur ? p.surface2.withValues(alpha: 0.85) : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                KodaCoverArt(url: t.cover, size: 36, radius: 8, fallbackArtist: t.primaryArtist, fallbackTitle: t.title),
                if (isCur)
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.56), borderRadius: BorderRadius.circular(8)),
                    child: Center(child: KodaMiniWaveBars(playing: store.isPlaying, color: p.lime, height: 12)),
                  ),
              ],
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '${t.title} · ${t.primaryArtist}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: KodaType.title(isCur ? p.lime : p.text, size: 13.5, weight: isCur ? FontWeight.w700 : FontWeight.w500),
              ),
            ),
            if (t.duration > 0) ...[
              const SizedBox(width: 8),
              Text(formatDurationSec(t.duration), style: KodaType.monoStyle(p.text3, size: 11)),
            ],
            const SizedBox(width: 6),
            KodaTapScale(
              scale: 0.85,
              onTap: () => store.toggleLike(t),
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: KodaVectorIcon(liked ? KodaIcon.heartFilled : KodaIcon.heart, size: 16, color: liked ? p.lime : p.text3),
              ),
            ),
            if (!isCur)
              KodaTapScale(
                scale: 0.85,
                onTap: () => store.removeFromQueue(idx),
                child: Padding(
                  padding: const EdgeInsets.all(5),
                  child: KodaVectorIcon(KodaIcon.close, size: 14, color: p.text3),
                ),
              ),
          ],
        ),
      ),
    );
  }

  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      final p = KodaPalette.of(ctx);
      return DraggableScrollableSheet(
        initialChildSize: 0.72,
        minChildSize: 0.42,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, scrollCtrl) {
          return AnimatedBuilder(
            animation: store,
            builder: (_, __) {
              final q = store.queue;
              final s = store.settings;
              final isCompact = s.queueStyle == 'compact';
              final leftAct = s.swipeQueueLeft;
              final rightAct = s.swipeQueueRight;

              return Container(
                decoration: BoxDecoration(
                  color: p.surface,
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                  border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
                ),
                child: Column(
                  children: [
                    const SizedBox(height: 10),
                    Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: p.text3.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                      child: Row(
                        children: [
                          Text('Очередь', style: KodaType.section(p.text)),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(999)),
                            child: Text('${q.length}', style: KodaType.monoStyle(p.lime, size: 11.5, weight: FontWeight.w700)),
                          ),
                          if (store.extendingWave) ...[
                            const SizedBox(width: 10),
                            SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.6, color: p.lime)),
                          ],
                          const Spacer(),
                          GestureDetector(
                            onTap: () => store.updateSettings(s.copyWith(queueStyle: isCompact ? 'list' : 'compact')),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              margin: const EdgeInsets.only(right: 12),
                              decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(999)),
                              child: Text(isCompact ? 'Компакт' : 'Список', style: KodaType.caption(p.text2, size: 11.5, weight: FontWeight.w600)),
                            ),
                          ),
                          GestureDetector(
                            onTap: () => Navigator.pop(ctx),
                            child: Text('Готово', style: KodaType.caption(p.lime, size: 14, weight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: p.border),
                    Expanded(
                      child: ListView.builder(
                        controller: scrollCtrl,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(10, 8, 10, 28),
                        itemCount: q.length,
                        itemBuilder: (_, idx) {
                          final t = q[idx];
                          final isCur = idx == store.queueIndex;
                          final row = isCompact
                              ? compactRow(ctx, p, t, idx, isCur)
                              : Row(
                                  children: [
                                    Expanded(
                                      child: KodaTrackRow(
                                        track: t,
                                        store: store,
                                        showReason: true,
                                        showProvider: true,
                                        enableSwipe: false,
                                        onTap: () => store.playQueueAt(idx),
                                        onMore: () => showKodaTrackActionsSheet(
                                          ctx,
                                          store,
                                          t,
                                          onOpenArtist: onOpenArtist,
                                        ),
                                      ),
                                    ),
                                    if (!isCur)
                                      KodaTapScale(
                                        scale: 0.85,
                                        onTap: () => store.removeFromQueue(idx),
                                        child: Padding(
                                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 8),
                                          child: KodaVectorIcon(KodaIcon.close, size: 15, color: p.text3),
                                        ),
                                      ),
                                  ],
                                );

                          final canLeft = leftAct != 'none' && !(leftAct == 'remove' && isCur);
                          final canRight = rightAct != 'none' && !(rightAct == 'remove' && isCur);
                          if (!canLeft && !canRight) return row;

                          final dir = (canLeft && canRight)
                              ? DismissDirection.horizontal
                              : (canRight ? DismissDirection.startToEnd : DismissDirection.endToStart);

                          return Dismissible(
                            key: ValueKey<String>('q_${idx}_${t.trackKey}'),
                            direction: dir,
                            dismissThresholds: const {
                              DismissDirection.startToEnd: 0.25,
                              DismissDirection.endToStart: 0.25,
                            },
                            background: canRight ? queueSwipeBg(p, rightAct, true) : const SizedBox.shrink(),
                            secondaryBackground: canLeft ? queueSwipeBg(p, leftAct, false) : const SizedBox.shrink(),
                            confirmDismiss: (d) async {
                              final act = d == DismissDirection.startToEnd ? rightAct : leftAct;
                              if (act == 'like') {
                                store.toggleLike(t);
                              } else if (act == 'remove' && !isCur) {
                                store.removeFromQueue(idx);
                              }
                              return false;
                            },
                            child: row,
                          );
                        },
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      );
    },
  );
}
