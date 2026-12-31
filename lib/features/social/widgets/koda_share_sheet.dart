import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../data/services/koda_gateway.dart';
import '../../../data/services/koda_secure_storage.dart';
import '../../../state/koda_store.dart';
import '../screens/koda_dm_chat_screen.dart';

/// Builds rich-preview HTTPS share links that auto-open KODA Native via `koda://`!
class KodaShareLinks {
  static const String _base = '${KodaGateway.directVercelBase}/api/library';

  static String profileUrl(int tgId) => '$_base?open=profile&id=$tgId';

  static String trackUrl(KodaTrack t, {int? momentSec}) {
    final q = <String>[
      'open=track',
      'title=${Uri.encodeQueryComponent(t.title)}',
      'artist=${Uri.encodeQueryComponent(t.artistsDisplay)}',
      if (t.cover.startsWith('http')) 'cover=${Uri.encodeQueryComponent(t.cover)}',
      if (momentSec != null && momentSec > 0) 'sec=$momentSec',
    ];
    return '$_base?${q.join('&')}';
  }

  static String playlistUrl(String playlistId) => '$_base?open=playlist&id=${Uri.encodeQueryComponent(playlistId)}';

  static String likesUrl(int tgId) => '$_base?open=likes&id=$tgId';
}

Future<void> showKodaShareSheet(
  BuildContext context,
  KodaStore store, {
  required String title,
  required String subtitle,
  required String shareUrl,
  required String shareText,
  String coverUrl = '',
  KodaTrack? trackAttachment,
  String? dmDraftText,
}) {
  store.hapticLight();
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      final p = KodaPalette.of(ctx);
      final friends = store.friends;

      return Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: p.borderHi, width: 0.85)),
        ),
        padding: EdgeInsets.fromLTRB(20, 12, 20, 22 + MediaQuery.of(ctx).padding.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(color: p.borderHi, borderRadius: BorderRadius.circular(999)),
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: p.surface2,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(color: p.border, width: 0.8),
              ),
              child: Row(
                children: [
                  KodaCoverArt(url: coverUrl, size: 52, radius: 12, fallbackArtist: subtitle, fallbackTitle: title),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15.5, weight: FontWeight.w700)),
                        const SizedBox(height: 2),
                        Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12.5)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            if (friends.isNotEmpty) ...[
              const SizedBox(height: 16),
              Text('ОТПРАВИТЬ ДРУГУ В KODA', style: KodaType.monoStyle(p.text3, size: 10, weight: FontWeight.w700, spacing: 1.4)),
              const SizedBox(height: 10),
              SizedBox(
                height: 82,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  itemCount: friends.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, i) {
                    final f = friends[i];
                    return KodaTapScale(
                      scale: 0.92,
                      onTap: () {
                        Navigator.of(ctx).pop();
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => KodaDmChatScreen(
                              store: store,
                              friendTgId: f.tgId,
                              friendName: f.displayName,
                              friendAvatar: f.avatarUrl,
                              initialAttachedTrack: trackAttachment,
                              initialDraftText: dmDraftText ?? (trackAttachment != null ? '' : '$title — $shareUrl'),
                            ),
                          ),
                        );
                      },
                      child: SizedBox(
                        width: 64,
                        child: Column(
                          children: [
                            Container(
                              width: 52,
                              height: 52,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: p.surface2,
                                border: Border.all(color: p.lime.withValues(alpha: 0.45), width: 1.2),
                              ),
                              child: ClipOval(
                                child: f.avatarUrl.isNotEmpty
                                    ? KodaSmartImage(source: f.avatarUrl, memCacheWidth: 120)
                                    : Center(child: KodaVectorIcon(KodaIcon.profile, size: 22, color: p.text2)),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              f.displayName.split(' ').first,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              textAlign: TextAlign.center,
                              style: KodaType.caption(p.text, size: 11.5, weight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ],
            const SizedBox(height: 14),
            KodaTapScale(
              scale: 0.97,
              onTap: () async {
                Navigator.of(ctx).pop();
                await Future<void>.delayed(const Duration(milliseconds: 80));
                final payload = '$shareText\n$shareUrl';
                final ok = await KodaSecureStorage.shareText(payload, subject: title);
                if (!ok) {
                  await Clipboard.setData(ClipboardData(text: payload));
                  store.showToast('Ссылка скопирована в буфер');
                }
              },
              child: Container(
                width: double.infinity,
                height: 50,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(15)),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    KodaVectorIcon(KodaIcon.share, size: 17, color: p.onAccent),
                    const SizedBox(width: 8),
                    Text('Выбрать, куда отправить...', style: KodaType.title(p.onAccent, size: 14.5, weight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: KodaTapScale(
                    scale: 0.96,
                    onTap: () async {
                      await Clipboard.setData(ClipboardData(text: shareUrl));
                      store.hapticLight();
                      if (ctx.mounted) Navigator.of(ctx).pop();
                      store.showToast('Ссылка скопирована');
                    },
                    child: Container(
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.border, width: 0.8)),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          KodaVectorIcon(KodaIcon.externalLink, size: 15, color: p.text),
                          const SizedBox(width: 7),
                          Text('Копировать ссылку', style: KodaType.caption(p.text, size: 13, weight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  ),
                ),
                if (store.isLoggedIn) ...[
                  const SizedBox(width: 10),
                  Expanded(
                    child: KodaTapScale(
                      scale: 0.96,
                      onTap: () async {
                        Navigator.of(ctx).pop();
                        final res = await store.sendCommunityChat(
                          text: trackAttachment != null ? (dmDraftText ?? '') : '$shareText\n$shareUrl',
                          track: trackAttachment,
                        );
                        store.showToast(res != null ? 'Отправлено в общий чат KODA' : 'Не удалось отправить');
                      },
                      child: Container(
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.border, width: 0.8)),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            KodaVectorIcon(KodaIcon.chat, size: 15, color: p.lime),
                            const SizedBox(width: 7),
                            Text('В общий чат', style: KodaType.caption(p.text, size: 13, weight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      );
    },
  );
}
