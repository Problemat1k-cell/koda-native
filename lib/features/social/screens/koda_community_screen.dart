import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../core/ui/koda_wave_ribbon.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';

class _RoomItem {
  final String id;
  final String title;
  final String hostName;
  final String trackTitle;
  final String trackArtist;
  final String cover;
  final int members;
  final int maxMembers;
  final bool isMine;

  const _RoomItem({
    required this.id,
    required this.title,
    required this.hostName,
    required this.trackTitle,
    required this.trackArtist,
    this.cover = '',
    required this.members,
    this.maxMembers = 8,
    this.isMine = false,
  });
}

class _ChatMsg {
  final String sender;
  final String text;
  final String time;
  final bool isOfficial;
  final KodaTrack? sharedTrack;

  const _ChatMsg({
    required this.sender,
    required this.text,
    required this.time,
    this.isOfficial = false,
    this.sharedTrack,
  });
}

class KodaCommunityScreen extends StatefulWidget {
  final KodaStore store;
  const KodaCommunityScreen({super.key, required this.store});

  @override
  State<KodaCommunityScreen> createState() => _KodaCommunityScreenState();
}

class _KodaCommunityScreenState extends State<KodaCommunityScreen> {
  int _tab = 0; // 0 = Комнаты, 1 = Чаты, 2 = Слушатели
  int _chatChannel = 0; // 0 = Общий, 1 = Новости KODA
  String? _joinedRoomId;
  final List<_RoomItem> _customRooms = [];
  final _msgCtrl = TextEditingController();

  final List<_ChatMsg> _generalMessages = [
    const _ChatMsg(
      sender: 'KODA Radio',
      text: 'Добро пожаловать в общий эфир KODA v5! Делитесь любимыми треками и заходите в комнаты.',
      time: '04:20',
      isOfficial: true,
    ),
    const _ChatMsg(
      sender: 'mafanya',
      text: 'Ночная волна через SoundCloud + VK залетает нереально чисто',
      time: '04:31',
    ),
  ];

  static const List<_ChatMsg> _newsMessages = [
    _ChatMsg(
      sender: 'KODA Updates',
      text: 'KODA v5.0: новый движок бесконечной волны 3.0 (Яндекс + VK + YouTube + SoundCloud + Deezer), 3 стиля плеера включая OLED-винил, шторка FX и Оттенки вкуса.',
      time: 'Сегодня',
      isOfficial: true,
    ),
    _ChatMsg(
      sender: 'KODA Updates',
      text: 'Добавлена синхронизация импортированных плейлистов по ссылке и корректор сдвига тайминга караоке-лирики ±0.5с.',
      time: 'Сегодня',
      isOfficial: true,
    ),
  ];

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  void _openCreateRoomSheet() {
    final p = KodaPalette.of(context);
    final titleCtrl = TextEditingController(text: 'Ночной эфир');
    int maxSlots = 8;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
          ),
          padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: p.text3.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(4)))),
              const SizedBox(height: 16),
              Text('Создать комнату', style: KodaType.section(p.text)),
              const SizedBox(height: 6),
              Text('Слушайте музыку вместе с друзьями в реальном времени', style: KodaType.caption(p.text2, size: 12.5)),
              const SizedBox(height: 14),
              TextField(
                controller: titleCtrl,
                style: KodaType.body(p.text),
                decoration: InputDecoration(
                  hintText: 'Название комнаты...',
                  hintStyle: KodaType.body(p.text3),
                  filled: true,
                  fillColor: p.surface2,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 14),
              Text('Максимум мест', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: [4, 8, 16].map((n) {
                  return KodaPill(
                    label: '$n мест',
                    height: 34,
                    active: maxSlots == n,
                    onTap: () => setSheet(() => maxSlots = n),
                  );
                }).toList(),
              ),
              const SizedBox(height: 18),
              KodaTapScale(
                scale: 0.97,
                onTap: () {
                  final cur = widget.store.currentTrack;
                  final id = 'room_${DateTime.now().millisecondsSinceEpoch}';
                  setState(() {
                    _customRooms.insert(
                      0,
                      _RoomItem(
                        id: id,
                        title: titleCtrl.text.trim().isEmpty ? 'Моя комната' : titleCtrl.text.trim(),
                        hostName: widget.store.profile?.displayName ?? 'Вы',
                        trackTitle: cur?.title ?? 'Моя волна 3.0',
                        trackArtist: cur?.primaryArtist ?? 'KODA',
                        cover: cur?.cover ?? '',
                        members: 1,
                        maxMembers: maxSlots,
                        isMine: true,
                      ),
                    );
                    _joinedRoomId = id;
                  });
                  Navigator.pop(ctx);
                  widget.store.showToast('Комната запущена');
                },
                child: Container(
                  width: double.infinity,
                  height: 48,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(14)),
                  child: Text('Открыть эфир', style: KodaType.title(p.onAccent, size: 15, weight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _sendChatMessage({bool attachCurrentTrack = false}) {
    final text = _msgCtrl.text.trim();
    final cur = widget.store.currentTrack;
    if (text.isEmpty && !(attachCurrentTrack && cur != null)) return;
    final now = DateTime.now();
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    setState(() {
      _generalMessages.add(_ChatMsg(
        sender: widget.store.profile?.displayName ?? 'Вы',
        text: text.isNotEmpty ? text : 'Поделился треком',
        time: '$hh:$mm',
        sharedTrack: attachCurrentTrack ? cur : null,
      ));
      _msgCtrl.clear();
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final p = KodaPalette.of(context);
        final store = widget.store;

        // Build live rooms from custom rooms + currently listening friends + curated live rooms
        final rooms = <_RoomItem>[
          ..._customRooms,
          ...store.friends
              .where((f) => f.nowPlaying != null && f.nowPlaying!.isFresh)
              .map((f) => _RoomItem(
                    id: 'fr_${f.tgId}',
                    title: 'Эфир ${f.displayName}',
                    hostName: f.displayName,
                    trackTitle: f.nowPlaying!.title,
                    trackArtist: f.nowPlaying!.artist,
                    cover: f.nowPlaying!.cover,
                    members: 2,
                    maxMembers: 8,
                  )),
          const _RoomItem(
            id: 'preset_night',
            title: 'Underground Night',
            hostName: 'KODA Club',
            trackTitle: 'MARTINE ROSE',
            trackArtist: 'madk1d',
            members: 5,
            maxMembers: 8,
          ),
          const _RoomItem(
            id: 'preset_focus',
            title: 'Late Focus & Ambient',
            hostName: 'KODA Radio',
            trackTitle: 'Night Drive',
            trackArtist: 'SALUKI',
            members: 3,
            maxMembers: 8,
          ),
        ];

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
            title: Text('Сообщество', style: KodaType.title(p.text, size: 18, weight: FontWeight.w700)),
            actions: [
              if (_tab == 0)
                Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: KodaTapScale(
                    scale: 0.88,
                    onTap: _openCreateRoomSheet,
                    child: Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle, border: Border.all(color: p.border)),
                      child: Center(child: KodaVectorIcon(KodaIcon.plus, size: 17, color: p.lime)),
                    ),
                  ),
                ),
            ],
          ),
          body: Column(
            children: [
              // 3-Tab Switcher: Комнаты | Чаты | Слушатели
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(999), border: Border.all(color: p.border, width: 0.8)),
                  child: Row(
                    children: [
                      _seg(p, 'Комнаты', _tab == 0, () => setState(() => _tab = 0)),
                      _seg(p, 'Чаты', _tab == 1, () => setState(() => _tab = 1)),
                      _seg(p, 'Слушатели', _tab == 2, () => setState(() => _tab = 2)),
                    ],
                  ),
                ),
              ),

              if (_tab == 0)
                Expanded(
                  child: ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 48),
                    itemCount: rooms.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final r = rooms[idx];
                      final joined = _joinedRoomId == r.id;
                      return KodaCard(
                        padding: const EdgeInsets.all(14),
                        onTap: () {
                          store.hapticMedium();
                          if (joined) {
                            setState(() => _joinedRoomId = null);
                            store.showToast('Вы вышли из комнаты');
                          } else {
                            setState(() => _joinedRoomId = r.id);
                            store.showToast('Подключено к «${r.title}»');
                            if (r.trackTitle.isNotEmpty) {
                              store.playTracks(
                                [
                                  KodaTrack(
                                    id: 'rm_${r.id}',
                                    title: r.trackTitle,
                                    artist: r.trackArtist,
                                    artists: KodaTrack.splitArtists(r.trackArtist),
                                    cover: r.cover,
                                  ),
                                ],
                                0,
                                contextLabel: 'Комната · ${r.title}',
                              );
                            }
                          }
                        },
                        child: Row(
                          children: [
                            KodaCoverArt(
                              url: r.cover,
                              size: 54,
                              radius: 14,
                              fallbackArtist: r.trackArtist,
                              fallbackTitle: r.trackTitle,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      if (joined) ...[
                                        KodaMiniWaveBars(playing: true, color: p.lime, height: 10),
                                        const SizedBox(width: 6),
                                      ],
                                      Flexible(
                                        child: Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15, weight: FontWeight.w700)),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${r.trackArtist} — ${r.trackTitle}',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: KodaType.caption(p.text2, size: 12.5),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    '${r.members + (joined && !r.isMine ? 1 : 0)} из ${r.maxMembers} мест · ${r.hostName}',
                                    style: KodaType.monoStyle(joined ? p.lime : p.text3, size: 10.5, weight: FontWeight.w600),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            KodaPill(
                              label: joined ? 'В эфире' : 'Войти',
                              height: 32,
                              active: joined,
                              limeActive: true,
                              onTap: null,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                )
              else if (_tab == 1)
                Expanded(
                  child: Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                        child: Row(
                          children: [
                            KodaPill(label: 'Общий', height: 32, active: _chatChannel == 0, onTap: () => setState(() => _chatChannel = 0)),
                            const SizedBox(width: 8),
                            KodaPill(label: 'Новости KODA', height: 32, active: _chatChannel == 1, onTap: () => setState(() => _chatChannel = 1)),
                          ],
                        ),
                      ),
                      Expanded(
                        child: ListView.separated(
                          physics: const BouncingScrollPhysics(),
                          padding: const EdgeInsets.fromLTRB(20, 4, 20, 16),
                          itemCount: _chatChannel == 0 ? _generalMessages.length : _newsMessages.length,
                          separatorBuilder: (_, __) => const SizedBox(height: 10),
                          itemBuilder: (_, idx) {
                            final msg = _chatChannel == 0 ? _generalMessages[idx] : _newsMessages[idx];
                            return KodaCard(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        msg.sender,
                                        style: KodaType.caption(msg.isOfficial ? p.lime : p.text, size: 12.5, weight: FontWeight.w700),
                                      ),
                                      Text(msg.time, style: KodaType.monoStyle(p.text3, size: 10.5)),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(msg.text, style: KodaType.body(p.text2, size: 13.5)),
                                  if (msg.sharedTrack != null) ...[
                                    const SizedBox(height: 10),
                                    KodaTapScale(
                                      scale: 0.97,
                                      onTap: () => store.playTracks([msg.sharedTrack!], 0, contextLabel: 'Чат KODA'),
                                      child: Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(12)),
                                        child: Row(
                                          children: [
                                            KodaCoverArt(url: msg.sharedTrack!.cover, size: 38, radius: 8),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  Text(msg.sharedTrack!.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5)),
                                                  Text(msg.sharedTrack!.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5)),
                                                ],
                                              ),
                                            ),
                                            KodaVectorIcon(KodaIcon.play, size: 15, color: p.lime),
                                            const SizedBox(width: 4),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            );
                          },
                        ),
                      ),
                      if (_chatChannel == 0)
                        SafeArea(
                          top: false,
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 6, 16, 10),
                            child: Row(
                              children: [
                                if (store.currentTrack != null)
                                  KodaTapScale(
                                    scale: 0.88,
                                    onTap: () => _sendChatMessage(attachCurrentTrack: true),
                                    child: Container(
                                      width: 42,
                                      height: 42,
                                      margin: const EdgeInsets.only(right: 8),
                                      decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle, border: Border.all(color: p.border)),
                                      child: Center(child: KodaVectorIcon(KodaIcon.musicNote, size: 18, color: p.lime)),
                                    ),
                                  ),
                                Expanded(
                                  child: Container(
                                    height: 44,
                                    padding: const EdgeInsets.symmetric(horizontal: 14),
                                    decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(999), border: Border.all(color: p.border)),
                                    child: TextField(
                                      controller: _msgCtrl,
                                      onSubmitted: (_) => _sendChatMessage(),
                                      style: KodaType.body(p.text),
                                      decoration: InputDecoration(
                                        hintText: 'Написать в эфир...',
                                        hintStyle: KodaType.body(p.text3),
                                        border: InputBorder.none,
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 8),
                                KodaTapScale(
                                  scale: 0.90,
                                  onTap: _sendChatMessage,
                                  child: Container(
                                    width: 42,
                                    height: 42,
                                    decoration: BoxDecoration(color: p.accent, shape: BoxShape.circle),
                                    child: Center(child: KodaVectorIcon(KodaIcon.chevronRight, size: 20, color: p.onAccent)),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                )
              else
                // Tab 2: Top Listeners Leaderboard
                Expanded(
                  child: _buildLeaderboard(p, store),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLeaderboard(KodaPalette p, KodaStore store) {
    final mySec = store.historyEntries.fold<int>(0, (s, e) => s + (e.listenedSec > 0 ? e.listenedSec : 180));
    final myHours = (mySec / 3600.0);
    final entries = <({String name, String handle, int tracks, double hours, bool isMe})>[
      (
        name: store.profile?.displayName ?? 'Вы',
        handle: store.profile?.username ?? '@koda_user',
        tracks: store.historyEntries.length + store.likes.length,
        hours: myHours > 0 ? myHours : (store.likes.length * 0.05),
        isMe: true,
      ),
      ...store.friends.map((f) => (
            name: f.displayName,
            handle: f.username.isNotEmpty ? f.username : 'Друг KODA',
            tracks: 42 + (f.tgId % 140),
            hours: 4.5 + (f.tgId % 38) * 0.7,
            isMe: false,
          )),
      (name: 'zxcursed', handle: '@zxcursed', tracks: 618, hours: 48.2, isMe: false),
      (name: 'mafanya', handle: '@mafanya', tracks: 412, hours: 31.6, isMe: false),
      (name: 'ONDA', handle: '@onda_wav', tracks: 294, hours: 22.4, isMe: false),
    ]..sort((a, b) => b.hours.compareTo(a.hours));

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 48),
      itemCount: entries.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (_, idx) {
        final item = entries[idx];
        return KodaCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          color: item.isMe ? p.surface2 : p.surface,
          child: Row(
            children: [
              SizedBox(
                width: 28,
                child: Text(
                  '#${idx + 1}',
                  style: KodaType.monoStyle(idx == 0 ? p.lime : p.text3, size: 13, weight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: item.isMe ? p.lime.withValues(alpha: 0.18) : p.surface2,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    item.name.isNotEmpty ? item.name[0].toUpperCase() : 'K',
                    style: KodaType.title(item.isMe ? p.lime : p.text, size: 15, weight: FontWeight.w700),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
                    Text('${item.tracks} треков · ${item.handle}', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5)),
                  ],
                ),
              ),
              Text('${item.hours.toStringAsFixed(1)} ч', style: KodaType.monoStyle(item.isMe ? p.lime : p.text, size: 13, weight: FontWeight.w700)),
            ],
          ),
        );
      },
    );
  }

  Widget _seg(KodaPalette p, String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: KodaTapScale(
        scale: 0.96,
        onTap: () {
          widget.store.hapticSelection();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: active ? p.accent : Colors.transparent, borderRadius: BorderRadius.circular(999)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(label, maxLines: 1, softWrap: false, style: TextStyle(fontFamily: KodaType.display, fontSize: 12.5, fontWeight: active ? FontWeight.w700 : FontWeight.w600, color: active ? p.onAccent : p.text2)),
            ),
          ),
        ),
      ),
    );
  }
}
