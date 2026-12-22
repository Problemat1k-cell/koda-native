import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';

Future<void> showKodaQueueSheet(BuildContext context, KodaStore store) {
  store.hapticLight();
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      final p = KodaPalette.of(ctx);
      return DraggableScrollableSheet(
        initialChildSize: 0.68,
        minChildSize: 0.40,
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
                            decoration: BoxDecoration(
                              color: p.surface2,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text('${q.length}', style: KodaType.tabular(p.text2, size: 11.5, weight: FontWeight.w600)),
                          ),
                          const Spacer(),
                          GestureDetector(
                            onTap: () => Navigator.pop(ctx),
                            child: Text('Готово', style: KodaType.caption(p.liveAccent, size: 14, weight: FontWeight.w700)),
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
                          return KodaTrackRow(
                            track: t,
                            store: store,
                            showReason: true,
                            onTap: () => store.playQueueAt(idx),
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

Future<void> showKodaAddToPlaylistSheet(BuildContext context, KodaStore store, KodaTrack track) {
  store.hapticLight();
  final newCtrl = TextEditingController();
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      final p = KodaPalette.of(ctx);
      return Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
        ),
        padding: EdgeInsets.fromLTRB(20, 10, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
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
            const SizedBox(height: 14),
            Text('Добавить в плейлист', style: KodaType.section(p.text)),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: newCtrl,
                    style: KodaType.body(p.text),
                    decoration: InputDecoration(
                      hintText: 'Новый плейлист...',
                      hintStyle: KodaType.body(p.text3),
                      filled: true,
                      fillColor: p.surface2,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                KodaTapScale(
                  onTap: () {
                    if (newCtrl.text.trim().isNotEmpty) {
                      store.createPlaylist(newCtrl.text, initialTrack: track);
                      Navigator.pop(ctx);
                    }
                  },
                  child: Container(
                    height: 46,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: p.accent,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Text('Создать', style: KodaType.caption(p.onAccent, size: 13.5, weight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
            if (store.playlists.isNotEmpty) ...[
              const SizedBox(height: 14),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 260),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: store.playlists.length,
                  itemBuilder: (_, idx) {
                    final pl = store.playlists[idx];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: KodaCoverArt(url: pl.cover, size: 44, radius: 10),
                      title: Text(pl.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
                      subtitle: Text(pluralTracksRu(pl.tracks.length), style: KodaType.caption(p.text2, size: 12)),
                      trailing: KodaVectorIcon(KodaIcon.plus, size: 18, color: p.text2),
                      onTap: () {
                        store.addTrackToPlaylist(pl.id, track);
                        Navigator.pop(ctx);
                      },
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}

/// Dotify-grade Track Action Sheet (3 quick buttons on top + «Вкус по треку» + Антиблюр + Sleep Timer!)
Future<void> showKodaTrackActionsSheet(
  BuildContext context,
  KodaStore store,
  KodaTrack track, {
  VoidCallback? onToggleFocus,
  void Function(String artistName, String picture)? onOpenArtist,
}) {
  store.hapticLight();
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      final p = KodaPalette.of(ctx);
      final liked = store.isLiked(track);
      final saved = store.isOfflineSaved(track);
      final isCur = store.currentTrack?.trackKey == track.trackKey;

      return Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
        ),
        padding: EdgeInsets.fromLTRB(20, 10, 20, 18 + MediaQuery.of(ctx).padding.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(color: p.text3.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(4)),
            ),
            const SizedBox(height: 16),

            // Track header
            Row(
              children: [
                KodaCoverArt(
                  url: track.cover,
                  size: 50,
                  radius: 12,
                  fallbackArtist: track.primaryArtist,
                  fallbackTitle: track.title,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(track.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 16)),
                      const SizedBox(height: 2),
                      Text(track.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 13)),
                    ],
                  ),
                ),
              ],
            ),

            const SizedBox(height: 16),

            // 3 Quick Top Action Cards (Dotify Signature!)
            Row(
              children: [
                Expanded(
                  child: _QuickSquareBtn(
                    icon: liked ? KodaIcon.heartFilled : KodaIcon.heart,
                    label: liked ? 'В любимом' : 'Нравится',
                    accent: liked,
                    onTap: () {
                      Navigator.pop(ctx);
                      store.toggleLike(track);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickSquareBtn(
                    icon: KodaIcon.plus,
                    label: 'Плейлист',
                    onTap: () {
                      Navigator.pop(ctx);
                      showKodaAddToPlaylistSheet(context, store, track);
                    },
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _QuickSquareBtn(
                    icon: KodaIcon.share,
                    label: 'Поделиться',
                    onTap: () {
                      Navigator.pop(ctx);
                      Clipboard.setData(ClipboardData(text: '${track.artistsDisplay} — ${track.title} · KODA Music'));
                      store.showToast('Трек скопирован');
                    },
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),
            Divider(height: 1, color: p.border),
            const SizedBox(height: 4),

            _ActionRow(
              icon: KodaIcon.wave,
              label: 'Вкус по треку',
              subtitle: 'Собрать бесконечную волну похожей музыки',
              highlight: true,
              onTap: () {
                Navigator.pop(ctx);
                store.startTrackTasteWave(track);
              },
            ),
            if (isCur)
              _ActionRow(
                icon: KodaIcon.shield,
                label: store.currentTrackUncensored ? 'Антиблюр: Оригинал' : 'Версия: Стандарт',
                subtitle: 'Переключить между оригиналом без цензуры и обычной дорожкой',
                onTap: () {
                  Navigator.pop(ctx);
                  store.toggleUncensoredCurrentTrack();
                },
              ),
            _ActionRow(
              icon: KodaIcon.queue,
              label: 'Играть следующим',
              onTap: () {
                Navigator.pop(ctx);
                store.addToQueueNext(track);
              },
            ),
            _ActionRow(
              icon: saved ? KodaIcon.downloaded : KodaIcon.download,
              label: saved ? 'Удалить из офлайна' : 'Скачать офлайн',
              onTap: () {
                Navigator.pop(ctx);
                store.toggleOfflineDownload(track);
              },
            ),
            if (onOpenArtist != null)
              _ActionRow(
                icon: KodaIcon.profile,
                label: 'Перейти к исполнителю',
                subtitle: track.primaryArtist,
                onTap: () {
                  Navigator.pop(ctx);
                  onOpenArtist(track.primaryArtist, store.cachedArtistPic(track.primaryArtist) ?? '');
                },
              ),
            if (onToggleFocus != null)
              _ActionRow(
                icon: KodaIcon.focus,
                label: 'Режим фокуса',
                subtitle: 'Скрыть лишний интерфейс плеера',
                onTap: () {
                  Navigator.pop(ctx);
                  onToggleFocus();
                },
              ),
            _ActionRow(
              icon: KodaIcon.clock,
              label: store.sleepMinutesLeft > 0
                  ? 'Таймер сна · ${store.sleepMinutesLeft} мин'
                  : 'Таймер сна',
              onTap: () {
                Navigator.pop(ctx);
                _showSleepPicker(context, store);
              },
            ),
            if (isCur)
              _ActionRow(
                icon: KodaIcon.dislike,
                label: 'Не интересно',
                danger: true,
                onTap: () {
                  Navigator.pop(ctx);
                  store.dislikeCurrentTrack();
                },
              ),
          ],
        ),
      );
    },
  );
}

void _showSleepPicker(BuildContext context, KodaStore store) {
  final p = KodaPalette.of(context);
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: p.surface,
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Таймер сна', style: KodaType.section(p.text)),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [0, 15, 30, 45, 60].map((m) {
                return KodaPill(
                  label: m == 0 ? 'Выкл' : '$m мин',
                  active: m == 0 ? store.sleepMinutesLeft == 0 : false,
                  onTap: () {
                    store.setSleepTimer(m);
                    Navigator.pop(ctx);
                  },
                );
              }).toList(),
            ),
          ],
        ),
      ),
    ),
  );
}

class _QuickSquareBtn extends StatelessWidget {
  final KodaIcon icon;
  final String label;
  final bool accent;
  final VoidCallback onTap;

  const _QuickSquareBtn({
    required this.icon,
    required this.label,
    this.accent = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return KodaTapScale(
      scale: 0.94,
      onTap: onTap,
      child: Container(
        height: 66,
        decoration: BoxDecoration(
          color: p.surface2,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: p.border, width: 0.7),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            KodaVectorIcon(icon, size: 20, color: accent ? p.liveAccent : p.text),
            const SizedBox(height: 5),
            Text(label, maxLines: 1, style: KodaType.caption(p.text2, size: 11.5, weight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class _ActionRow extends StatelessWidget {
  final KodaIcon icon;
  final String label;
  final String? subtitle;
  final bool highlight;
  final bool danger;
  final VoidCallback onTap;

  const _ActionRow({
    required this.icon,
    required this.label,
    this.subtitle,
    this.highlight = false,
    this.danger = false,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final col = danger ? p.danger : (highlight ? p.liveAccent : p.text);
    return KodaTapScale(
      scale: 0.985,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11),
        child: Row(
          children: [
            KodaVectorIcon(icon, size: 20, color: col),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: KodaType.title(col, size: 15, weight: FontWeight.w600)),
                  if (subtitle != null && subtitle!.isNotEmpty)
                    Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text3, size: 12)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
