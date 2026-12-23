import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../state/koda_store.dart';
import 'koda_track_sheets.dart';

Future<void> showKodaQueueSheet(
  BuildContext context,
  KodaStore store, {
  void Function(String artistName, String picture)? onOpenArtist,
}) {
  store.hapticLight();
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      final p = KodaPalette.of(ctx);
      return DraggableScrollableSheet(
        initialChildSize: 0.70,
        minChildSize: 0.42,
        maxChildSize: 0.92,
        expand: false,
        builder: (_, scrollCtrl) {
          return AnimatedBuilder(
            animation: store,
            builder: (_, __) {
              final q = store.queue;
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
                          return Row(
                            children: [
                              Expanded(
                                child: KodaTrackRow(
                                  track: t,
                                  store: store,
                                  showReason: true,
                                  showProvider: true,
                                  onTap: () => store.playQueueAt(idx),
                                  onMore: () => showKodaTrackActionsSheet(
                                    context,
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
