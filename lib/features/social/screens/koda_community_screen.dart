import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../core/ui/koda_wave_ribbon.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../../profile/screens/koda_friend_profile_screen.dart';

class _RoomItem {
  final String id;
  final String title;
  final String hostName;
  final String hostAvatar;
  final int hostTgId;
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
    this.hostAvatar = '',
    this.hostTgId = 0,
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
  final String avatarUrl;
  final String text;
  final String time;
  final bool isOfficial;
  final KodaTrack? sharedTrack;

  const _ChatMsg({
    required this.sender,
    this.avatarUrl = '',
    required this.text,
    required this.time,
    this.isOfficial = false,
    this.sharedTrack,
  });
}

class KodaCommunityScreen extends StatefulWidget {
  final KodaStore store;
  final void Function(String artistName, String picture)? onOpenArtist;

  const KodaCommunityScreen({
    super.key,
    required this.store,
    this.onOpenArtist,
  });

  @override
  State<KodaCommunityScreen> createState() => _KodaCommunityScreenState();
}

class _KodaCommunityScreenState extends State<KodaCommunityScreen> {
  int _tab = 0; // 0 = Комнаты, 1 = Чаты, 2 = Слушатели
  int _chatChannel = 0; // 0 = Общий, 1 = Новости KODA
  String? _joinedRoomId;
  final List<_RoomItem> _customRooms = [];
  final _msgCtrl = TextEditingController();

  bool _loadingUsers = false;
  List<KodaFriend> _directoryUsers = [];

  static const List<List<Color>> _monograms = [
    [Color(0xFFFFB74D), Color(0xFFF57C00)],
    [Color(0xFF9575CD), Color(0xFF5E35B1)],
    [Color(0xFF4DD0E1), Color(0xFF0097A7)],
    [Color(0xFFF06292), Color(0xFFC2185B)],
    [Color(0xFF81C784), Color(0xFF388E3C)],
  ];

  final List<_ChatMsg> _generalMessages = [
    const _ChatMsg(
      sender: 'KODA',
      text: 'Общий эфир KODA v5.6. Делитесь треками прямо из плеера кнопкой ноты слева.',
      time: 'KODA',
      isOfficial: true,
    ),
  ];

  static const List<_ChatMsg> _newsMessages = [
    _ChatMsg(
      sender: 'KODA Updates',
      text: 'KODA v5.1: Волна 4.0 с мульти-сид цепочками по 5 площадкам (SoundCloud, VK, YouTube, Яндекс, Deezer), настоящий нативный Audio DSP (Реверб, 6-полосный EQ, 8D/16D) и честная статистика без скипов.',
      time: 'v5.1',
      isOfficial: true,
    ),
    _ChatMsg(
      sender: 'KODA Updates',
      text: 'Добавлены цветные векторные иконки площадок в поиске и реальный список слушателей KODA с настоящими аватарками.',
      time: 'v5.1',
      isOfficial: true,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _loadRealListeners();
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadRealListeners() async {
    if (!widget.store.isLoggedIn) return;
    setState(() => _loadingUsers = true);
    final res = await widget.store.searchUsers('');
    if (!mounted) return;
    setState(() {
      _loadingUsers = false;
      _directoryUsers = res.users;
    });
  }

  String _initials(String name) {
    final parts = name.trim().split(RegExp(r'\s+')).where((s) => s.isNotEmpty).toList();
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    if (parts.isNotEmpty) return parts.first.substring(0, parts.first.length >= 2 ? 2 : 1).toUpperCase();
    return 'K';
  }

  Widget _userAvatar(String avatarUrl, String name, int seedId, double size, {bool isLive = false, required KodaPalette p}) {
    final grad = _monograms[seedId.abs() % _monograms.length];
    return Stack(
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(
              color: isLive ? p.lime : p.borderHi,
              width: isLive ? 1.8 : 0.8,
            ),
          ),
          child: ClipOval(
            child: avatarUrl.isNotEmpty
                ? KodaSmartImage(
                    source: avatarUrl,
                    fit: BoxFit.cover,
                    memCacheWidth: (size * 2.5).round(),
                    placeholder: _monogramFill(grad, name, size),
                  )
                : _monogramFill(grad, name, size),
          ),
        ),
        if (isLive)
          Positioned(
            right: 0,
            bottom: 0,
            child: Container(
              width: 11,
              height: 11,
              decoration: BoxDecoration(
                color: p.lime,
                shape: BoxShape.circle,
                border: Border.all(color: p.surface, width: 2),
              ),
            ),
          ),
      ],
    );
  }

  Widget _monogramFill(List<Color> grad, String name, double size) {
    return Container(
      decoration: BoxDecoration(
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: grad),
      ),
      child: Center(
        child: Text(
          _initials(name),
          style: TextStyle(fontSize: size * 0.34, fontWeight: FontWeight.w800, color: Colors.white),
        ),
      ),
    );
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
                keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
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
                  return KodaPill(label: '$n мест', height: 34, active: maxSlots == n, onTap: () => setSheet(() => maxSlots = n));
                }).toList(),
              ),
              const SizedBox(height: 18),
              KodaTapScale(
                scale: 0.97,
                onTap: () {
                  final cur = widget.store.currentTrack;
                  final prof = widget.store.profile;
                  final id = 'room_${DateTime.now().millisecondsSinceEpoch}';
                  setState(() {
                    _customRooms.insert(
                      0,
                      _RoomItem(
                        id: id,
                        title: titleCtrl.text.trim().isEmpty ? 'Моя комната' : titleCtrl.text.trim(),
                        hostName: prof?.displayName ?? 'Вы',
                        hostAvatar: prof?.avatarUrl ?? '',
                        hostTgId: prof?.id ?? 0,
                        trackTitle: cur?.title ?? 'Моя волна',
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
    final prof = widget.store.profile;
    setState(() {
      _generalMessages.add(_ChatMsg(
        sender: prof?.displayName ?? 'Вы',
        avatarUrl: prof?.avatarUrl ?? '',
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

        // ONLY real rooms: user's own rooms + real friends currently playing music!
        final rooms = <_RoomItem>[
          ..._customRooms,
          ...store.friends
              .where((f) => f.nowPlaying != null && f.nowPlaying!.isFresh)
              .map((f) => _RoomItem(
                    id: 'fr_${f.tgId}',
                    title: 'Эфир ${f.displayName}',
                    hostName: f.displayName,
                    hostAvatar: f.avatarUrl,
                    hostTgId: f.tgId,
                    trackTitle: f.nowPlaying!.title,
                    trackArtist: f.nowPlaying!.artist,
                    cover: f.nowPlaying!.cover,
                    members: 1,
                    maxMembers: 8,
                  )),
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
                )
              else if (_tab == 2)
                IconButton(
                  onPressed: _loadRealListeners,
                  icon: KodaVectorIcon(KodaIcon.refresh, size: 18, color: p.text2),
                ),
            ],
          ),
          body: Column(
            children: [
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
                  child: rooms.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 28),
                            child: KodaCard(
                              padding: const EdgeInsets.all(22),
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 52,
                                    height: 52,
                                    decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle),
                                    child: Center(child: KodaVectorIcon(KodaIcon.rooms, size: 24, color: p.lime)),
                                  ),
                                  const SizedBox(height: 14),
                                  Text('Активных комнат пока нет', style: KodaType.title(p.text, size: 16.5, weight: FontWeight.w700)),
                                  const SizedBox(height: 6),
                                  Text(
                                    'Здесь появляются живые эфиры ваших друзей и созданные вами комнаты совместного прослушивания.',
                                    textAlign: TextAlign.center,
                                    style: KodaType.body(p.text2, size: 13),
                                  ),
                                  const SizedBox(height: 18),
                                  KodaTapScale(
                                    scale: 0.96,
                                    onTap: _openCreateRoomSheet,
                                    child: Container(
                                      width: double.infinity,
                                      height: 46,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(14)),
                                      child: Text('Создать свою комнату', style: KodaType.title(p.onAccent, size: 14.5, weight: FontWeight.w700)),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                      : ListView.separated(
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
                                  Stack(
                                    clipBehavior: Clip.none,
                                    children: [
                                      KodaCoverArt(
                                        url: r.cover,
                                        size: 54,
                                        radius: 14,
                                        fallbackArtist: r.trackArtist,
                                        fallbackTitle: r.trackTitle,
                                      ),
                                      Positioned(
                                        right: -4,
                                        bottom: -4,
                                        child: _userAvatar(r.hostAvatar, r.hostName, r.hostTgId, 22, p: p),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(width: 14),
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
                                        Text('${r.trackArtist} — ${r.trackTitle}', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12.5)),
                                        const SizedBox(height: 4),
                                        Text(
                                          '${r.members + (joined && !r.isMine ? 1 : 0)} из ${r.maxMembers} мест · ${r.hostName}',
                                          style: KodaType.monoStyle(joined ? p.lime : p.text3, size: 10.5, weight: FontWeight.w600),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  KodaPill(label: joined ? 'В эфире' : 'Войти', height: 32, active: joined, limeActive: true, onTap: null),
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
                                    children: [
                                      if (!msg.isOfficial) ...[
                                        _userAvatar(msg.avatarUrl, msg.sender, msg.sender.hashCode, 24, p: p),
                                        const SizedBox(width: 8),
                                      ],
                                      Expanded(
                                        child: Text(
                                          msg.sender,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: KodaType.caption(msg.isOfficial ? p.lime : p.text, size: 12.5, weight: FontWeight.w700),
                                        ),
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
                                      keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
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
                Expanded(child: _buildRealListenersList(p, store)),
            ],
          ),
        );
      },
    );
  }

  /// 100% REAL KODA Listeners — current user + real friends + real registered KODA users with REAL avatars!
  Widget _buildRealListenersList(KodaPalette p, KodaStore store) {
    final prof = store.profile;
    final genuine = store.genuineHistoryEntries;
    final mySec = genuine.fold<int>(0, (s, e) => s + e.listenedSec);
    final myTimeStr = mySec >= 3600
        ? '${(mySec / 3600.0).toStringAsFixed(1)} ч'
        : '${(mySec / 60.0).round()} мин';

    // Deduplicate real users by tgId (excluding current user since we show "Вы" card cleanly on top)
    final realOthers = <int, KodaFriend>{};
    for (final f in store.friends) {
      if (f.tgId != 0 && f.tgId != prof?.id) realOthers[f.tgId] = f;
    }
    for (final u in _directoryUsers) {
      if (u.tgId != 0 && u.tgId != prof?.id) realOthers.putIfAbsent(u.tgId, () => u);
    }

    final sortedOthers = realOthers.values.toList()
      ..sort((a, b) {
        final aLive = (a.nowPlaying != null && a.nowPlaying!.isPlaying && a.nowPlaying!.isFresh) ? 1 : 0;
        final bLive = (b.nowPlaying != null && b.nowPlaying!.isPlaying && b.nowPlaying!.isFresh) ? 1 : 0;
        if (bLive != aLive) return bLive.compareTo(aLive);
        final aFr = store.isFriend(a.tgId) ? 1 : 0;
        final bFr = store.isFriend(b.tgId) ? 1 : 0;
        if (bFr != aFr) return bFr.compareTo(aFr);
        return a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
      });

    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 48),
      children: [
        // Current User Card with REAL avatar & REAL honest listening time
        KodaCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          color: p.surface2,
          child: Row(
            children: [
              _userAvatar(
                prof?.avatarUrl ?? '',
                prof?.displayName ?? 'Вы',
                prof?.id ?? 1,
                44,
                isLive: store.isPlaying,
                p: p,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            prof?.displayName ?? 'Вы',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KodaType.title(p.text, size: 15, weight: FontWeight.w700),
                          ),
                        ),
                        const SizedBox(width: 6),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                          decoration: BoxDecoration(color: p.lime.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(999)),
                          child: Text('Вы', style: KodaType.monoStyle(p.lime, size: 9.5, weight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${pluralTracksRu(genuine.length)} · ${store.likes.length} в любимом',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KodaType.caption(p.text2, size: 12),
                    ),
                  ],
                ),
              ),
              Text(myTimeStr, style: KodaType.monoStyle(p.lime, size: 13, weight: FontWeight.w700)),
            ],
          ),
        ),

        const SizedBox(height: 18),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Участники KODA', style: KodaType.caption(p.text2, size: 13, weight: FontWeight.w600)),
            if (_loadingUsers)
              SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 1.8, color: p.lime))
            else
              Text('${sortedOthers.length}', style: KodaType.monoStyle(p.text3, size: 12)),
          ],
        ),
        const SizedBox(height: 10),

        if (!store.isLoggedIn)
          KodaCard(
            child: Text(
              'Войдите через KODA ID (Telegram), чтобы видеть реальных слушателей KODA и статус друзей.',
              style: KodaType.body(p.text2, size: 13.5),
            ),
          )
        else if (sortedOthers.isEmpty && !_loadingUsers)
          KodaCard(
            child: Text(
              'Других слушателей пока не найдено. Добавьте друзей в Профиле — они сразу появятся здесь.',
              style: KodaType.body(p.text2, size: 13.5),
            ),
          )
        else
          ...sortedOthers.map((u) {
            final np = u.nowPlaying;
            final isLive = np != null && np.isPlaying && np.isFresh;
            final isFr = store.isFriend(u.tgId);
            return Padding(
              padding: const EdgeInsets.only(bottom: 9),
              child: KodaCard(
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => KodaFriendProfileScreen(
                      initialFriend: u,
                      store: store,
                      onOpenArtist: widget.onOpenArtist,
                    ),
                  ),
                ),
                child: Row(
                  children: [
                    _userAvatar(u.avatarUrl, u.displayName, u.tgId, 44, isLive: isLive, p: p),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(u.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
                              ),
                              if (isFr) ...[
                                const SizedBox(width: 6),
                                Text('· друг', style: KodaType.caption(p.text3, size: 11.5)),
                              ],
                            ],
                          ),
                          const SizedBox(height: 2),
                          Text(
                            (np != null && np.isFresh)
                                ? '${isLive ? 'Слушает' : 'Слушал'}: ${np.artist} — ${np.title}'
                                : (u.username.isNotEmpty ? u.username : 'Слушатель KODA'),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KodaType.caption(isLive ? p.lime : p.text2, size: 12),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (isLive)
                      KodaMiniWaveBars(playing: true, color: p.lime, height: 13)
                    else
                      KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
                  ],
                ),
              ),
            );
          }),
      ],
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
