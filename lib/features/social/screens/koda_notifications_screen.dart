import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../../profile/screens/koda_friend_profile_screen.dart';

class KodaNotificationsScreen extends StatefulWidget {
  final KodaStore store;
  final void Function(String artistName, String picture)? onOpenArtist;

  const KodaNotificationsScreen({
    super.key,
    required this.store,
    this.onOpenArtist,
  });

  @override
  State<KodaNotificationsScreen> createState() => _KodaNotificationsScreenState();
}

class _KodaNotificationsScreenState extends State<KodaNotificationsScreen> {
  @override
  void initState() {
    super.initState();
    unawaited(widget.store.syncCloudLibrary());
    unawaited(widget.store.markNotificationsRead());
  }

  String _fmtDate(int ms) {
    if (ms <= 0) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
    }
    return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final p = KodaPalette.of(context);
        final store = widget.store;
        final requests = store.incomingFriendRequests;
        final notifs = store.notifications.where((n) => n.type != 'friend_request').toList();

        return Scaffold(
          backgroundColor: p.bg,
          appBar: AppBar(
            backgroundColor: p.bg,
            foregroundColor: p.text,
            leading: KodaTapScale(
              scale: 0.86,
              onTap: () => Navigator.of(context).pop(),
              child: Center(child: KodaVectorIcon(KodaIcon.chevronLeft, size: 22, color: p.text)),
            ),
            title: Text('Уведомления', style: KodaType.title(p.text, size: 18, weight: FontWeight.w700)),
            actions: [
              IconButton(
                onPressed: () => store.syncCloudLibrary(),
                icon: KodaVectorIcon(KodaIcon.refresh, size: 18, color: p.text2),
              ),
            ],
          ),
          body: (requests.isEmpty && notifs.isEmpty)
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 28),
                    child: KodaCard(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 54,
                            height: 54,
                            decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle),
                            child: Center(child: KodaVectorIcon(KodaIcon.bell, size: 24, color: p.text2)),
                          ),
                          const SizedBox(height: 14),
                          Text('Пока всё тихо', style: KodaType.title(p.text, size: 16.5, weight: FontWeight.w700)),
                          const SizedBox(height: 6),
                          Text(
                            'Здесь появятся входящие заявки в друзья и важные события вашего профиля KODA.',
                            textAlign: TextAlign.center,
                            style: KodaType.caption(p.text2, size: 13),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
              : ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 48),
                  children: [
                    if (requests.isNotEmpty) ...[
                      Text(
                        'ЗАЯВКИ В ДРУЗЬЯ (${requests.length})',
                        style: KodaType.monoStyle(p.lime, size: 10.5, weight: FontWeight.w800, spacing: 1.5),
                      ),
                      const SizedBox(height: 10),
                      ...requests.map((req) {
                        final u = req.user;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: KodaCard(
                            padding: const EdgeInsets.all(14),
                            onTap: () => Navigator.of(context).push(
                              MaterialPageRoute<void>(
                                builder: (_) => KodaFriendProfileScreen(
                                  initialFriend: u,
                                  store: store,
                                  onOpenArtist: widget.onOpenArtist,
                                ),
                              ),
                            ),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    Container(
                                      width: 46,
                                      height: 46,
                                      decoration: BoxDecoration(shape: BoxShape.circle, color: p.surface2, border: Border.all(color: p.borderHi, width: 0.8)),
                                      child: ClipOval(
                                        child: u.avatarUrl.isNotEmpty
                                            ? KodaSmartImage(source: u.avatarUrl, memCacheWidth: 110)
                                            : Center(child: KodaVectorIcon(KodaIcon.profile, size: 20, color: p.text2)),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(u.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15, weight: FontWeight.w700)),
                                          const SizedBox(height: 2),
                                          Text(
                                            'Хочет добавить вас в друзья${u.username.isNotEmpty ? ' · ${u.username}' : ''}',
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: KodaType.caption(p.text2, size: 12.5),
                                          ),
                                        ],
                                      ),
                                    ),
                                    if (req.createdAtMs > 0)
                                      Text(_fmtDate(req.createdAtMs), style: KodaType.monoStyle(p.text3, size: 10)),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                Row(
                                  children: [
                                    Expanded(
                                      child: KodaTapScale(
                                        scale: 0.96,
                                        onTap: () => store.respondFriendRequest(u.tgId, accept: true),
                                        child: Container(
                                          height: 38,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(12)),
                                          child: Text('Принять', style: KodaType.title(p.onAccent, size: 13.5, weight: FontWeight.w700)),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: KodaTapScale(
                                        scale: 0.96,
                                        onTap: () => store.respondFriendRequest(u.tgId, accept: false),
                                        child: Container(
                                          height: 38,
                                          alignment: Alignment.center,
                                          decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.border, width: 0.8)),
                                          child: Text('Отклонить', style: KodaType.title(p.text2, size: 13.5, weight: FontWeight.w600)),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                      const SizedBox(height: 14),
                    ],
                    if (notifs.isNotEmpty) ...[
                      Text('СОБЫТИЯ', style: KodaType.monoStyle(p.text3, size: 10.5, weight: FontWeight.w800, spacing: 1.5)),
                      const SizedBox(height: 10),
                      ...notifs.map((n) => Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: KodaCard(
                              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                              onTap: n.fromTgId > 0
                                  ? () => Navigator.of(context).push(
                                        MaterialPageRoute<void>(
                                          builder: (_) => KodaFriendProfileScreen(
                                            initialFriend: KodaFriend(tgId: n.fromTgId, displayName: n.fromName.isNotEmpty ? n.fromName : 'Профиль KODA', avatarUrl: n.fromAvatar),
                                            store: store,
                                            onOpenArtist: widget.onOpenArtist,
                                          ),
                                        ),
                                      )
                                  : null,
                              child: Row(
                                children: [
                                  Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(shape: BoxShape.circle, color: p.surface2),
                                    child: ClipOval(
                                      child: n.fromAvatar.isNotEmpty
                                          ? KodaSmartImage(source: n.fromAvatar, memCacheWidth: 96)
                                          : Center(child: KodaVectorIcon(KodaIcon.bell, size: 17, color: p.lime)),
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(n.text, style: KodaType.body(p.text, size: 13.5, weight: FontWeight.w500)),
                                        if (n.createdAtMs > 0) ...[
                                          const SizedBox(height: 2),
                                          Text(_fmtDate(n.createdAtMs), style: KodaType.monoStyle(p.text3, size: 10)),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          )),
                    ],
                  ],
                ),
        );
      },
    );
  }
}
