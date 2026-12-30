import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../core/ui/koda_wave_ribbon.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../widgets/koda_jam_sheet.dart';
import '../widgets/koda_track_picker_sheet.dart';
import 'koda_dm_chat_screen.dart';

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
  int _tab = 0; // 0 = Эфиры, 1 = Чаты
  int _chatChannel = 0; // 0 = Общий, 1 = Новости KODA, 2 = Личные
  final TextEditingController _msgCtrl = TextEditingController();
  Timer? _pollTimer;

  bool _loadingFeed = true;
  bool _sendingMsg = false;
  List<KodaJamRoom> _publicJams = const [];
  List<KodaNewsPost> _news = const [];
  List<KodaChatMessage> _generalMessages = const [];
  List<KodaDmThread> _dmThreads = const [];
  KodaTrack? _attachedTrack;

  @override
  void initState() {
    super.initState();
    _loadAll();
    _pollTimer = Timer.periodic(const Duration(seconds: 6), (_) => _loadAll(silent: true));
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadAll({bool silent = false}) async {
    if (!silent) setState(() => _loadingFeed = true);
    final res = await widget.store.fetchCommunityFeed();
    final dms = widget.store.isLoggedIn ? await widget.store.fetchDmThreads() : const <KodaDmThread>[];
    if (!mounted) return;
    setState(() {
      _loadingFeed = false;
      _publicJams = res.publicJams;
      _news = res.news;
      _generalMessages = res.chat;
      _dmThreads = dms;
    });
  }

  Future<void> _sendGeneralMessage() async {
    if (_sendingMsg) return;
    if (!widget.store.isLoggedIn) {
      widget.store.showToast('Войдите в KODA ID, чтобы писать в чат');
      return;
    }
    final text = _msgCtrl.text.trim();
    final tr = _attachedTrack;
    if (text.isEmpty && tr == null) return;
    setState(() => _sendingMsg = true);
    final updated = await widget.store.sendCommunityChat(text: text, track: tr);
    if (!mounted) return;
    setState(() {
      _sendingMsg = false;
      if (updated != null) {
        _generalMessages = updated;
        _msgCtrl.clear();
        _attachedTrack = null;
      }
    });
  }

  Future<void> _deleteGeneralMessage(String id) async {
    final updated = await widget.store.deleteCommunityChat(id);
    if (updated != null && mounted) {
      setState(() => _generalMessages = updated);
      widget.store.showToast('Сообщение удалено');
    }
  }

  Future<void> _openAdminNewsComposer() async {
    final p = KodaPalette.of(context);
    final titleCtrl = TextEditingController();
    final tagCtrl = TextEditingController(text: 'v${KodaStore.appVersion}');
    final textCtrl = TextEditingController();
    KodaTrack? pickedTrack;
    bool posting = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) => Container(
          padding: EdgeInsets.fromLTRB(20, 14, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: p.borderHi, borderRadius: BorderRadius.circular(999)))),
                const SizedBox(height: 14),
                Text('Опубликовать новость KODA', style: KodaType.section(p.text)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      flex: 3,
                      child: TextField(
                        controller: titleCtrl,
                        keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                        style: KodaType.body(p.text, size: 14.5),
                        decoration: InputDecoration(
                          hintText: 'Заголовок новости...',
                          hintStyle: KodaType.caption(p.text3, size: 13.5),
                          filled: true,
                          fillColor: p.surface2,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      flex: 1,
                      child: TextField(
                        controller: tagCtrl,
                        keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                        style: KodaType.monoStyle(p.lime, size: 12.5, weight: FontWeight.w700),
                        decoration: InputDecoration(
                          hintText: 'Тег',
                          filled: true,
                          fillColor: p.surface2,
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: textCtrl,
                  maxLines: 5,
                  keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                  style: KodaType.body(p.text, size: 14),
                  decoration: InputDecoration(
                    hintText: 'Что нового в KODA Music?...',
                    hintStyle: KodaType.caption(p.text3, size: 13.5),
                    filled: true,
                    fillColor: p.surface2,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Flexible(
                      child: KodaPill(
                        label: pickedTrack != null ? 'Трек: ${pickedTrack!.title}' : 'Прикрепить трек',
                        icon: KodaIcon.musicNote,
                        height: 34,
                        active: pickedTrack != null,
                        limeActive: true,
                        onTap: () async {
                          final chosen = await showKodaTrackPickerSheet(ctx, widget.store);
                          if (chosen != null) setSheet(() => pickedTrack = chosen);
                        },
                      ),
                    ),
                    if (pickedTrack != null)
                      IconButton(
                        onPressed: () => setSheet(() => pickedTrack = null),
                        icon: KodaVectorIcon(KodaIcon.close, size: 15, color: p.text2),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                KodaTapScale(
                  scale: 0.97,
                  onTap: posting
                      ? null
                      : () async {
                          final t = titleCtrl.text.trim();
                          final b = textCtrl.text.trim();
                          if (t.isEmpty && b.isEmpty) return;
                          setSheet(() => posting = true);
                          final updated = await widget.store.adminPostNews(
                            title: t.isEmpty ? 'Новости KODA' : t,
                            text: b,
                            tag: tagCtrl.text.trim().isEmpty ? 'KODA' : tagCtrl.text.trim(),
                            track: pickedTrack,
                          );
                          if (!ctx.mounted) return;
                          if (updated != null && mounted) {
                            setState(() => _news = updated);
                            widget.store.showToast('Новость опубликована');
                            Navigator.of(ctx).pop();
                          } else {
                            setSheet(() => posting = false);
                            widget.store.showToast('Не удалось опубликовать новость');
                          }
                        },
                  child: Container(
                    width: double.infinity,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(14)),
                    child: posting
                        ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent))
                        : Text('Опубликовать', style: KodaType.title(p.onAccent, size: 15, weight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
    Future<void>.delayed(const Duration(milliseconds: 450), () {
      titleCtrl.dispose();
      tagCtrl.dispose();
      textCtrl.dispose();
    });
  }

  Future<void> _deleteNews(String id) async {
    final updated = await widget.store.adminDeleteNews(id);
    if (updated != null && mounted) {
      setState(() => _news = updated);
      widget.store.showToast('Новость удалена');
    }
  }

  String _fmtTime(int ms) {
    if (ms <= 0) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')} · ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final p = KodaPalette.of(context);
        final store = widget.store;
        final activeJam = store.activeJam;

        final rooms = <KodaJamRoom>[
          if (activeJam != null) activeJam,
          ..._publicJams.where((r) => activeJam == null || r.code != activeJam.code),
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
              IconButton(
                onPressed: _loadAll,
                icon: KodaVectorIcon(KodaIcon.refresh, size: 18, color: p.text2),
              ),
              if (_tab == 0)
                Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: KodaTapScale(
                    scale: 0.88,
                    onTap: () => showModalBottomSheet<void>(
                      context: context,
                      isScrollControlled: true,
                      backgroundColor: Colors.transparent,
                      builder: (_) => KodaJamSheet(store: store),
                    ).whenComplete(() => _loadAll(silent: true)),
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
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(999), border: Border.all(color: p.border, width: 0.8)),
                  child: Row(
                    children: [
                      _seg(p, 'Эфиры', _tab == 0, () => setState(() => _tab = 0)),
                      _seg(p, 'Чаты', _tab == 1, () => setState(() => _tab = 1)),
                    ],
                  ),
                ),
              ),
              if (_tab == 0)
                Expanded(child: _buildRoomsTab(p, store, rooms))
              else
                Expanded(child: _buildChatsTab(p, store)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildRoomsTab(KodaPalette p, KodaStore store, List<KodaJamRoom> rooms) {
    if (_loadingFeed && rooms.isEmpty) {
      return Center(child: CircularProgressIndicator(color: p.lime));
    }
    if (rooms.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: KodaCard(
            padding: const EdgeInsets.all(22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle),
                  child: Center(child: KodaVectorIcon(KodaIcon.rooms, size: 25, color: p.lime)),
                ),
                const SizedBox(height: 14),
                Text('Публичных эфиров сейчас нет', style: KodaType.title(p.text, size: 16.5, weight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  'Здесь видны только открытые совместные эфиры Jam. Запустите свой (приватный по коду или публичный) или войдите по коду друга.',
                  textAlign: TextAlign.center,
                  style: KodaType.body(p.text2, size: 13),
                ),
                const SizedBox(height: 18),
                KodaTapScale(
                  scale: 0.96,
                  onTap: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => KodaJamSheet(store: store),
                  ).whenComplete(() => _loadAll(silent: true)),
                  child: Container(
                    width: double.infinity,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(14)),
                    child: Text('Создать или войти в Jam', style: KodaType.title(p.onAccent, size: 14.5, weight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 48),
      itemCount: rooms.length,
      separatorBuilder: (_, __) => const SizedBox(height: 10),
      itemBuilder: (_, idx) {
        final r = rooms[idx];
        final isMineActive = store.activeJam?.code == r.code;
        final tr = r.track;
        return KodaCard(
          padding: const EdgeInsets.all(14),
          onTap: () async {
            if (isMineActive) {
              await showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                backgroundColor: Colors.transparent,
                builder: (_) => KodaJamSheet(store: store),
              );
              _loadAll(silent: true);
            } else {
              final res = await store.joinJam(code: r.code);
              if (res.error != null) store.showToast(res.error!);
            }
          },
          child: Row(
            children: [
              KodaCoverArt(
                url: tr?.cover ?? '',
                size: 54,
                radius: 14,
                fallbackArtist: tr?.primaryArtist ?? r.hostName,
                fallbackTitle: tr?.title ?? r.title,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (isMineActive) ...[
                          KodaMiniWaveBars(playing: store.isPlaying, color: p.lime, height: 10),
                          const SizedBox(width: 6),
                        ],
                        Flexible(
                          child: Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15, weight: FontWeight.w700)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      tr != null ? '${tr.primaryArtist} — ${tr.title}' : 'Готовится к запуску',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KodaType.caption(p.text2, size: 12.5),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${r.members.length}/${r.maxMembers} · ${r.hostName} · ${r.isPublic ? 'Публичный' : 'Приватный (${r.code})'}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KodaType.monoStyle(isMineActive ? p.lime : p.text3, size: 10, weight: FontWeight.w600),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              KodaPill(label: isMineActive ? 'В эфире' : 'Войти', height: 32, active: isMineActive, limeActive: true),
            ],
          ),
        );
      },
    );
  }

  Widget _buildChatsTab(KodaPalette p, KodaStore store) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          child: Row(
            children: [
              KodaPill(label: 'Общий', height: 32, active: _chatChannel == 0, limeActive: true, onTap: () => setState(() => _chatChannel = 0)),
              const SizedBox(width: 8),
              KodaPill(label: 'Новости KODA', height: 32, active: _chatChannel == 1, limeActive: true, onTap: () => setState(() => _chatChannel = 1)),
              const SizedBox(width: 8),
              KodaPill(label: 'Личные', height: 32, active: _chatChannel == 2, limeActive: true, onTap: () => setState(() => _chatChannel = 2)),
            ],
          ),
        ),
        if (_chatChannel == 0)
          Expanded(child: _buildGeneralChat(p, store))
        else if (_chatChannel == 1)
          Expanded(child: _buildNewsChannel(p, store))
        else
          Expanded(child: _buildDmsList(p, store)),
      ],
    );
  }

  Widget _buildGeneralChat(KodaPalette p, KodaStore store) {
    final myId = store.profile?.id ?? 0;
    return Column(
      children: [
        Expanded(
          child: _generalMessages.isEmpty
              ? Center(
                  child: Text(
                    'Чат пока пуст — отправьте сообщение или поделитесь треком!',
                    style: KodaType.caption(p.text3, size: 13),
                  ),
                )
              : ListView.builder(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                  itemCount: _generalMessages.length,
                  itemBuilder: (_, idx) {
                    final m = _generalMessages[idx];
                    final canDelete = store.isAdmin || (myId > 0 && m.senderTgId == myId);
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: m.isAdmin ? p.lime.withValues(alpha: 0.35) : p.border, width: 0.8),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                width: 26,
                                height: 26,
                                decoration: BoxDecoration(shape: BoxShape.circle, color: p.surface2),
                                child: ClipOval(
                                  child: m.avatarUrl.isNotEmpty
                                      ? KodaSmartImage(source: m.avatarUrl, memCacheWidth: 72)
                                      : Center(child: KodaVectorIcon(KodaIcon.profile, size: 13, color: p.text2)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  m.isAdmin ? '${m.senderName} · ADMIN' : m.senderName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: KodaType.caption(m.isAdmin ? p.lime : p.text, size: 12.5, weight: FontWeight.w700),
                                ),
                              ),
                              Text(_fmtTime(m.createdAtMs), style: KodaType.monoStyle(p.text3, size: 9.5)),
                              if (canDelete) ...[
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: () => _deleteGeneralMessage(m.id),
                                  child: KodaVectorIcon(KodaIcon.trash, size: 14, color: p.text3),
                                ),
                              ],
                            ],
                          ),
                          if (m.text.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(m.text, style: KodaType.body(p.text, size: 14)),
                          ],
                          if (m.track != null) ...[
                            const SizedBox(height: 8),
                            KodaTapScale(
                              scale: 0.98,
                              onTap: () => store.playTracks([m.track!], 0, contextLabel: 'Чат сообщества'),
                              child: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: p.surface2,
                                  borderRadius: BorderRadius.circular(13),
                                  border: Border.all(color: p.borderHi, width: 0.7),
                                ),
                                child: Row(
                                  children: [
                                    KodaCoverArt(url: m.track!.cover, size: 40, radius: 9),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(m.track!.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5)),
                                          Text(m.track!.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5)),
                                        ],
                                      ),
                                    ),
                                    Container(
                                      width: 30,
                                      height: 30,
                                      decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle),
                                      child: Center(child: KodaVectorIcon(KodaIcon.play, size: 13, color: p.onLime)),
                                    ),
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
        if (_attachedTrack != null)
          Container(
            margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
            padding: const EdgeInsets.fromLTRB(10, 7, 8, 7),
            decoration: BoxDecoration(
              color: p.surface2,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: p.lime.withValues(alpha: 0.45), width: 0.8),
            ),
            child: Row(
              children: [
                KodaCoverArt(url: _attachedTrack!.cover, size: 34, radius: 8),
                const SizedBox(width: 9),
                Expanded(
                  child: Text('${_attachedTrack!.primaryArtist} — ${_attachedTrack!.title}', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text, size: 12.5, weight: FontWeight.w600)),
                ),
                GestureDetector(
                  onTap: () => setState(() => _attachedTrack = null),
                  child: Padding(padding: const EdgeInsets.all(4), child: KodaVectorIcon(KodaIcon.close, size: 15, color: p.text2)),
                ),
              ],
            ),
          ),
        Container(
          padding: EdgeInsets.fromLTRB(14, 8, 14, MediaQuery.of(context).padding.bottom + 12),
          decoration: BoxDecoration(color: p.surface, border: Border(top: BorderSide(color: p.border, width: 0.7))),
          child: Row(
            children: [
              KodaTapScale(
                scale: 0.88,
                onTap: () async {
                  final chosen = await showKodaTrackPickerSheet(context, store);
                  if (chosen != null && mounted) setState(() => _attachedTrack = chosen);
                },
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle),
                  child: Center(child: KodaVectorIcon(KodaIcon.musicNote, size: 18, color: p.lime)),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(999)),
                  child: TextField(
                    controller: _msgCtrl,
                    keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                    onSubmitted: (_) => _sendGeneralMessage(),
                    style: KodaType.body(p.text, size: 14),
                    decoration: InputDecoration(
                      hintText: 'Написать в чат или выбрать трек...',
                      hintStyle: KodaType.caption(p.text3, size: 13.5),
                      border: InputBorder.none,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              KodaTapScale(
                scale: 0.88,
                onTap: _sendingMsg ? null : _sendGeneralMessage,
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle),
                  child: Center(
                    child: _sendingMsg
                        ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: p.onLime))
                        : KodaVectorIcon(KodaIcon.play, size: 16, color: p.onLime),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildNewsChannel(KodaPalette p, KodaStore store) {
    return Column(
      children: [
        if (store.isAdmin)
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
            child: KodaTapScale(
              scale: 0.97,
              onTap: _openAdminNewsComposer,
              child: Container(
                width: double.infinity,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: p.lime.withValues(alpha: 0.16),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: p.lime.withValues(alpha: 0.45), width: 0.9),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    KodaVectorIcon(KodaIcon.plus, size: 16, color: p.lime),
                    const SizedBox(width: 7),
                    Text('Опубликовать новость KODA', style: KodaType.title(p.lime, size: 13.5, weight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
          ),
        Expanded(
          child: _news.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Text(
                      store.isAdmin
                          ? 'Официальных новостей пока нет — нажмите кнопку выше, чтобы опубликовать первую запись.'
                          : 'Здесь будут появляться официальные новости и обновления KODA Music.',
                      textAlign: TextAlign.center,
                      style: KodaType.caption(p.text3, size: 13.5),
                    ),
                  ),
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(20, 2, 20, 36),
                  itemCount: _news.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 12),
                  itemBuilder: (_, idx) {
                    final post = _news[idx];
                    return KodaCard(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                                decoration: BoxDecoration(color: p.lime.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(999)),
                                child: Text(post.tag, style: KodaType.monoStyle(p.lime, size: 10, weight: FontWeight.w800)),
                              ),
                              const SizedBox(width: 8),
                              Text(_fmtTime(post.createdAtMs), style: KodaType.monoStyle(p.text3, size: 10)),
                              const Spacer(),
                              if (store.isAdmin)
                                GestureDetector(
                                  onTap: () => _deleteNews(post.id),
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: KodaVectorIcon(KodaIcon.trash, size: 16, color: p.danger),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(post.title, style: KodaType.title(p.text, size: 16, weight: FontWeight.w700)),
                          if (post.text.isNotEmpty) ...[
                            const SizedBox(height: 6),
                            Text(post.text, style: KodaType.body(p.text2, size: 13.5)),
                          ],
                          if (post.track != null) ...[
                            const SizedBox(height: 10),
                            KodaTapScale(
                              scale: 0.98,
                              onTap: () => store.playTracks([post.track!], 0, contextLabel: 'Новости KODA'),
                              child: Container(
                                padding: const EdgeInsets.all(9),
                                decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(13)),
                                child: Row(
                                  children: [
                                    KodaCoverArt(url: post.track!.cover, size: 42, radius: 9),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        children: [
                                          Text(post.track!.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5)),
                                          Text(post.track!.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5)),
                                        ],
                                      ),
                                    ),
                                    KodaVectorIcon(KodaIcon.play, size: 16, color: p.lime),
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
      ],
    );
  }

  Widget _buildDmsList(KodaPalette p, KodaStore store) {
    final friends = store.friends;
    final threadByPeer = {for (final t in _dmThreads) t.peerTgId: t};

    if (!store.isLoggedIn) {
      return Center(child: Text('Войдите в KODA ID для личных сообщений', style: KodaType.caption(p.text3, size: 13.5)));
    }
    if (_dmThreads.isEmpty && friends.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text('Добавьте друзей в Профиле, чтобы общаться и обмениваться треками лично.', textAlign: TextAlign.center, style: KodaType.caption(p.text3, size: 13.5)),
        ),
      );
    }

    final entries = <({int tgId, String name, String avatar, String subtitle})>[];
    final seen = <int>{};
    for (final t in _dmThreads) {
      if (seen.add(t.peerTgId)) {
        entries.add((tgId: t.peerTgId, name: t.peerName, avatar: t.peerAvatar, subtitle: t.lastText));
      }
    }
    for (final f in friends) {
      if (seen.add(f.tgId)) {
        final th = threadByPeer[f.tgId];
        entries.add((tgId: f.tgId, name: f.displayName, avatar: f.avatarUrl, subtitle: th?.lastText ?? 'Написать другу'));
      }
    }

    return ListView.separated(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(20, 2, 20, 36),
      itemCount: entries.length,
      separatorBuilder: (_, __) => const SizedBox(height: 9),
      itemBuilder: (_, idx) {
        final item = entries[idx];
        return KodaCard(
          radius: 18,
          padding: const EdgeInsets.all(12),
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => KodaDmChatScreen(
                store: store,
                friendTgId: item.tgId,
                friendName: item.name,
                friendAvatar: item.avatar,
              ),
            ),
          ).whenComplete(() => _loadAll(silent: true)),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(shape: BoxShape.circle, color: p.surface2, border: Border.all(color: p.borderHi, width: 0.8)),
                child: ClipOval(
                  child: item.avatar.isNotEmpty
                      ? KodaSmartImage(source: item.avatar, memCacheWidth: 120)
                      : Center(child: KodaVectorIcon(KodaIcon.profile, size: 20, color: p.text2)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15)),
                    const SizedBox(height: 2),
                    Text(item.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12.5)),
                  ],
                ),
              ),
              KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
            ],
          ),
        );
      },
    );
  }

  Widget _seg(KodaPalette p, String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: active ? p.surface2 : Colors.transparent, borderRadius: BorderRadius.circular(999)),
          child: Text(label, style: KodaType.caption(active ? p.text : p.text2, size: 13.5, weight: active ? FontWeight.w700 : FontWeight.w500)),
        ),
      ),
    );
  }
}
