import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../core/ui/koda_wave_ribbon.dart';
import '../../../data/models/koda_models.dart';
import '../../../data/services/koda_secure_storage.dart';
import '../../../state/koda_store.dart';
import '../widgets/koda_jam_sheet.dart';
import '../widgets/koda_photo_viewer.dart';
import '../widgets/koda_media_picker_panel.dart';
import '../widgets/koda_reactions.dart';
import '../widgets/koda_track_picker_sheet.dart';
import '../widgets/koda_voice_bubble.dart';
import 'koda_dm_chat_screen.dart';
import '../../profile/screens/koda_friend_profile_screen.dart';

class KodaCommunityScreen extends StatefulWidget {
  final KodaStore store;
  final void Function(String artistName, String picture)? onOpenArtist;
  final int initialTab; // 0 = Личные, 1 = Сообщество, 2 = Эфиры

  const KodaCommunityScreen({
    super.key,
    required this.store,
    this.onOpenArtist,
    this.initialTab = 0,
  });

  @override
  State<KodaCommunityScreen> createState() => _KodaCommunityScreenState();
}

class _KodaCommunityScreenState extends State<KodaCommunityScreen> {
  late int _tab;
  int _communitySub = 0; // 0 = Общий чат, 1 = Новости KODA
  final TextEditingController _msgCtrl = TextEditingController();
  final TextEditingController _dmSearchCtrl = TextEditingController();
  final ScrollController _generalScrollCtrl = ScrollController();
  final ImagePicker _picker = ImagePicker();
  Timer? _pollTimer;
  Timer? _voiceTimer;

  bool _loadingFeed = true;
  bool _showStickers = false;
  bool _recordingVoice = false;
  bool _voiceLocked = false;
  bool _voiceCancelArm = false;
  double _voiceDragDx = 0.0;
  int _recordingSec = 0;
  List<KodaJamRoom> _publicJams = const [];
  List<KodaNewsPost> _news = const [];
  List<KodaChatMessage> _generalMessages = const [];
  List<KodaDmThread> _dmThreads = const [];
  KodaTrack? _attachedTrack;
  String? _pendingPhotoDataUrl;
  String? _pendingPhotoBase64;
  KodaChatMessage? _replyingTo;
  int _tempSeq = 0;
  int _pollEpoch = 0;

  @override
  void initState() {
    super.initState();
    _tab = widget.initialTab.clamp(0, 3).toInt();
    _loadAll();
    _pollTimer = Timer.periodic(const Duration(seconds: 6), (_) => _loadAll(silent: true));
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _voiceTimer?.cancel();
    if (_recordingVoice) {
      unawaited(KodaSecureStorage.stopVoiceRecord(discard: true));
    }
    unawaited(KodaVoiceBubble.stopAll());
    _msgCtrl.dispose();
    _dmSearchCtrl.dispose();
    _generalScrollCtrl.dispose();
    super.dispose();
  }

  void _scrollGeneralToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_generalScrollCtrl.hasClients) {
        _generalScrollCtrl.animateTo(
          _generalScrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _loadAll({bool silent = false}) async {
    final epoch = _pollEpoch;
    if (!silent) setState(() => _loadingFeed = true);
    final res = await widget.store.fetchCommunityFeed();
    final dms = widget.store.isLoggedIn ? await widget.store.fetchDmThreads() : const <KodaDmThread>[];
    if (!mounted || (silent && epoch != _pollEpoch)) return;
    final pending = _generalMessages.where((m) => m.isPending).toList();
    setState(() {
      _loadingFeed = false;
      _publicJams = res.publicJams;
      _news = res.news;
      _generalMessages = [...res.chat, ...pending];
      _dmThreads = dms;
    });
  }

  String _generalSummary(KodaChatMessage m) {
    if (m.text.isNotEmpty) return m.text;
    if (m.stickerUrl.isNotEmpty) return 'Стикер';
    if (m.gifUrl.isNotEmpty) return 'GIF';
    if (m.voiceUrl.isNotEmpty) return 'Голосовое';
    if (m.imageUrl.isNotEmpty) return 'Фотография';
    if (m.track != null) return '${m.track!.primaryArtist} — ${m.track!.title}';
    return 'Сообщение';
  }

  void _toggleGeneralReaction(KodaChatMessage msg, String rxKey) {
    if (msg.isPending) return;
    final myId = widget.store.profile?.id ?? 0;
    if (myId <= 0) return;
    widget.store.hapticSelection();
    _pollEpoch++;
    setState(() {
      _generalMessages = _generalMessages.map((m) {
        if (m.id != msg.id) return m;
        final nextRx = {for (final e in m.reactions.entries) e.key: List<int>.of(e.value)};
        final list = nextRx[rxKey] ?? <int>[];
        if (list.contains(myId)) {
          list.remove(myId);
          if (list.isEmpty) {
            nextRx.remove(rxKey);
          } else {
            nextRx[rxKey] = list;
          }
        } else {
          list.add(myId);
          nextRx[rxKey] = list;
        }
        return m.copyWith(reactions: nextRx);
      }).toList();
    });
    unawaited(widget.store.toggleCommunityReaction(msg.id, rxKey).then((updated) {
      if (updated != null && mounted) {
        _pollEpoch++;
        final pending = _generalMessages.where((m) => m.isPending).toList();
        setState(() => _generalMessages = [...updated, ...pending]);
      }
    }));
  }

  void _sendGeneralOptimistic({
    String text = '',
    KodaTrack? track,
    String stickerUrl = '',
    String gifUrl = '',
    String optimisticImage = '',
    String? uploadPhotoBase64,
    String? uploadVoiceBase64,
    int voiceDuration = 0,
  }) {
    if (!widget.store.isLoggedIn) {
      widget.store.showToast('Войдите в KODA ID, чтобы писать в чат');
      return;
    }
    final prof = widget.store.profile;
    final rep = _replyingTo;
    final repSender = rep?.senderName ?? '';
    final repText = rep == null ? '' : _generalSummary(rep);
    final tempId = 'gcp_${DateTime.now().millisecondsSinceEpoch}_${++_tempSeq}';

    final opt = KodaChatMessage(
      id: tempId,
      senderTgId: prof?.id ?? 0,
      senderName: prof?.displayName ?? 'Я',
      avatarUrl: prof?.avatarUrl ?? '',
      isAdmin: widget.store.isAdmin,
      text: text,
      track: track,
      stickerUrl: stickerUrl,
      gifUrl: gifUrl,
      imageUrl: optimisticImage,
      voiceUrl: uploadVoiceBase64 != null ? 'pending_voice' : '',
      voiceDuration: voiceDuration,
      replyToSender: repSender,
      replyToText: repText,
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
      isPending: true,
    );

    _pollEpoch++;
    setState(() {
      _generalMessages = [..._generalMessages, opt];
      _msgCtrl.clear();
      _attachedTrack = null;
      _pendingPhotoDataUrl = null;
      _pendingPhotoBase64 = null;
      _replyingTo = null;
      _showStickers = false;
    });
    widget.store.hapticLight();
    _scrollGeneralToBottom();

    unawaited(_dispatchGeneralSend(
      tempId: tempId,
      text: text,
      track: track,
      stickerUrl: stickerUrl,
      gifUrl: gifUrl,
      uploadPhotoBase64: uploadPhotoBase64,
      uploadVoiceBase64: uploadVoiceBase64,
      voiceDuration: voiceDuration,
      replyToSender: repSender,
      replyToText: repText,
    ));
  }

  Future<void> _dispatchGeneralSend({
    required String tempId,
    required String text,
    KodaTrack? track,
    required String stickerUrl,
    required String gifUrl,
    String? uploadPhotoBase64,
    String? uploadVoiceBase64,
    required int voiceDuration,
    required String replyToSender,
    required String replyToText,
  }) async {
    String imgUrl = '';
    String vUrl = '';
    if (uploadPhotoBase64 != null && uploadPhotoBase64.isNotEmpty) {
      final up = await widget.store.uploadChatMedia(kind: 'photo', base64Data: uploadPhotoBase64, ext: 'jpg');
      if (up.url == null) {
        if (mounted) {
          setState(() => _generalMessages = _generalMessages.where((m) => m.id != tempId).toList());
          widget.store.showToast(up.error ?? 'Ошибка загрузки фото');
        }
        return;
      }
      imgUrl = up.url!;
    }
    if (uploadVoiceBase64 != null && uploadVoiceBase64.isNotEmpty) {
      final up = await widget.store.uploadChatMedia(kind: 'voice', base64Data: uploadVoiceBase64, ext: 'm4a');
      if (up.url == null) {
        if (mounted) {
          setState(() => _generalMessages = _generalMessages.where((m) => m.id != tempId).toList());
          widget.store.showToast(up.error ?? 'Ошибка загрузки голосового');
        }
        return;
      }
      vUrl = up.url!;
    }
    final updated = await widget.store.sendCommunityChat(
      text: text,
      track: track,
      stickerUrl: stickerUrl,
      gifUrl: gifUrl,
      imageUrl: imgUrl,
      voiceUrl: vUrl,
      voiceDuration: voiceDuration,
      replyToSender: replyToSender,
      replyToText: replyToText,
    );
    if (!mounted) return;
    if (updated != null) {
      _pollEpoch++;
      final stillPending = _generalMessages.where((m) => m.isPending && m.id != tempId).toList();
      setState(() => _generalMessages = [...updated, ...stillPending]);
      _scrollGeneralToBottom();
    } else {
      setState(() => _generalMessages = _generalMessages.where((m) => m.id != tempId).toList());
      widget.store.showToast('Не удалось отправить сообщение');
    }
  }

  void _sendGeneralMessage() {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty && _attachedTrack == null && _pendingPhotoBase64 == null) return;
    _sendGeneralOptimistic(
      text: text,
      track: _attachedTrack,
      optimisticImage: _pendingPhotoDataUrl ?? '',
      uploadPhotoBase64: _pendingPhotoBase64,
    );
  }

  Future<void> _pickGeneralPhoto() async {
    try {
      final x = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1280, maxHeight: 1280, imageQuality: 78);
      if (x == null || !mounted) return;
      final b64 = base64Encode(await x.readAsBytes());
      if (!mounted) return;
      setState(() {
        _pendingPhotoBase64 = b64;
        _pendingPhotoDataUrl = 'data:image/jpeg;base64,$b64';
      });
    } catch (_) {}
  }

  Future<void> _startGeneralVoice() async {
    if (_recordingVoice) return;
    if (widget.store.isPlaying) unawaited(widget.store.togglePlayPause());
    final res = await KodaSecureStorage.startVoiceRecord();
    if (!mounted) return;
    if (!res.ok) {
      widget.store.showToast(res.error ?? 'Нет доступа к микрофону');
      return;
    }
    widget.store.hapticMedium();
    setState(() {
      _recordingVoice = true;
      _voiceLocked = false;
      _voiceCancelArm = false;
      _voiceDragDx = 0.0;
      _recordingSec = 0;
      _showStickers = false;
    });
    _voiceTimer?.cancel();
    _voiceTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _recordingSec++);
      if (_recordingSec >= 120) unawaited(_stopGeneralVoice(discard: false));
    });
  }

  void _updateGeneralVoiceDrag(LongPressMoveUpdateDetails details) {
    if (!_recordingVoice || _voiceLocked) return;
    final dx = details.localOffsetFromOrigin.dx;
    final dy = details.localOffsetFromOrigin.dy;
    if (dy < -55) {
      widget.store.hapticMedium();
      setState(() {
        _voiceLocked = true;
        _voiceCancelArm = false;
        _voiceDragDx = 0.0;
      });
      return;
    }
    final cancelArm = dx < -85;
    if (cancelArm != _voiceCancelArm) widget.store.hapticLight();
    setState(() {
      _voiceDragDx = dx.clamp(-110.0, 0.0).toDouble();
      _voiceCancelArm = cancelArm;
    });
  }

  Future<void> _stopGeneralVoice({required bool discard}) async {
    if (!_recordingVoice) return;
    _voiceTimer?.cancel();
    _voiceTimer = null;
    final secs = _recordingSec;
    setState(() {
      _recordingVoice = false;
      _voiceLocked = false;
      _voiceCancelArm = false;
      _voiceDragDx = 0.0;
    });
    final res = await KodaSecureStorage.stopVoiceRecord(discard: discard);
    if (!mounted || discard || res.cancelled) {
      if (discard) widget.store.showToast('Запись отменена');
      return;
    }
    if (res.audioBase64 == null) {
      widget.store.showToast(res.error ?? 'Не удалось записать голосовое');
      return;
    }
    _sendGeneralOptimistic(uploadVoiceBase64: res.audioBase64, voiceDuration: res.durationSec > 0 ? res.durationSec : (secs > 0 ? secs : 1));
  }

  Future<void> _deleteGeneralMessage(String id) async {
    final updated = await widget.store.deleteCommunityChat(id);
    if (updated != null && mounted) {
      setState(() => _generalMessages = updated);
      widget.store.showToast('Сообщение удалено');
    }
  }

  void _showGeneralMsgMenu(KodaChatMessage m, bool canDelete) {
    if (m.isPending) return;
    final p = KodaPalette.of(context);
    final myId = widget.store.profile?.id ?? 0;
    final myKeys = m.reactions.entries.where((e) => e.value.contains(myId)).map((e) => e.key).toSet();
    widget.store.hapticLight();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(18, 12, 18, MediaQuery.of(ctx).padding.bottom + 18),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: p.borderHi, borderRadius: BorderRadius.circular(999))),
            KodaReactionBar(
              activeKeys: myKeys,
              onSelect: (rxKey) {
                Navigator.of(ctx).pop();
                _toggleGeneralReaction(m, rxKey);
              },
            ),
            const SizedBox(height: 8),
            ListTile(
              leading: KodaVectorIcon(KodaIcon.chat, size: 18, color: p.lime),
              title: Text('Ответить', style: KodaType.title(p.text, size: 15)),
              onTap: () {
                Navigator.of(ctx).pop();
                setState(() => _replyingTo = m);
              },
            ),
            if (m.text.isNotEmpty)
              ListTile(
                leading: KodaVectorIcon(KodaIcon.share, size: 18, color: p.text2),
                title: Text('Скопировать текст', style: KodaType.title(p.text, size: 15)),
                onTap: () {
                  Clipboard.setData(ClipboardData(text: m.text));
                  Navigator.of(ctx).pop();
                  widget.store.showToast('Скопировано');
                },
              ),
            if (canDelete)
              ListTile(
                leading: KodaVectorIcon(KodaIcon.trash, size: 18, color: p.danger),
                title: Text('Удалить сообщение', style: KodaType.title(p.danger, size: 15)),
                onTap: () {
                  Navigator.of(ctx).pop();
                  _deleteGeneralMessage(m.id);
                },
              ),
          ],
        ),
      ),
    );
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
                          if (chosen != null && ctx.mounted) setSheet(() => pickedTrack = chosen);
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

  String _fmtShortTime(int ms) {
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
        final activeJam = store.activeJam;
        final rooms = <KodaJamRoom>[
          if (activeJam != null) activeJam,
          ..._publicJams.where((r) => activeJam == null || r.code != activeJam.code),
        ];

        final appTitle = switch (_tab) {
          0 => 'Личные чаты',
          1 => 'Сообщество',
          2 => 'Эфиры Jam',
          _ => 'Уведомления',
        };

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
            title: Text(appTitle, style: KodaType.title(p.text, size: 18, weight: FontWeight.w700)),
            actions: [
              IconButton(onPressed: _loadAll, icon: KodaVectorIcon(KodaIcon.refresh, size: 18, color: p.text2)),
              if (_tab == 2)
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
                      _seg(p, 'Личные', _tab == 0, () => setState(() => _tab = 0)),
                      _seg(p, 'Чат', _tab == 1, () => setState(() => _tab = 1)),
                      _seg(p, 'Эфиры', _tab == 2, () => setState(() => _tab = 2)),
                      _seg(
                        p,
                        store.unreadNotificationsCount > 0 ? 'Заявки (${store.unreadNotificationsCount})' : 'События',
                        _tab == 3,
                        () {
                          setState(() => _tab = 3);
                          unawaited(store.syncCloudLibrary());
                          unawaited(store.markNotificationsRead());
                        },
                      ),
                    ],
                  ),
                ),
              ),
              if (_tab == 0)
                Expanded(child: _buildPersonalMessengerTab(p, store))
              else if (_tab == 1)
                Expanded(child: _buildCommunitySubTab(p, store))
              else if (_tab == 2)
                Expanded(child: _buildRoomsTab(p, store, rooms))
              else
                Expanded(child: _buildNotificationsTab(p, store)),
            ],
          ),
        );
      },
    );
  }

  Widget _buildPersonalMessengerTab(KodaPalette p, KodaStore store) {
    if (!store.isLoggedIn) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text('Войдите в KODA ID для личных сообщений с друзьями', textAlign: TextAlign.center, style: KodaType.caption(p.text3, size: 13.5)),
        ),
      );
    }

    final friendsById = {for (final f in store.friends) f.tgId: f};
    final threadByPeer = {for (final t in _dmThreads) t.peerTgId: t};
    final q = _dmSearchCtrl.text.trim().toLowerCase();

    final entries = <({int tgId, String name, String avatar, String subtitle, int updatedAtMs, bool isLive})>[];
    final seen = <int>{};
    for (final t in _dmThreads) {
      if (seen.add(t.peerTgId)) {
        final fr = friendsById[t.peerTgId];
        final np = fr?.nowPlaying;
        final isLive = np != null && np.isPlaying && np.isFresh;
        entries.add((
          tgId: t.peerTgId,
          name: t.peerName,
          avatar: t.peerAvatar.isNotEmpty ? t.peerAvatar : (fr?.avatarUrl ?? ''),
          subtitle: t.lastText,
          updatedAtMs: t.updatedAtMs,
          isLive: isLive,
        ));
      }
    }
    for (final f in store.friends) {
      if (seen.add(f.tgId)) {
        final th = threadByPeer[f.tgId];
        final np = f.nowPlaying;
        final isLive = np != null && np.isPlaying && np.isFresh;
        entries.add((
          tgId: f.tgId,
          name: f.displayName,
          avatar: f.avatarUrl,
          subtitle: th?.lastText ?? (isLive ? 'Слушает: ${np.artist} — ${np.title}' : 'Нажмите, чтобы написать'),
          updatedAtMs: th?.updatedAtMs ?? 0,
          isLive: isLive,
        ));
      }
    }

    final filtered = q.isEmpty
        ? entries
        : entries.where((e) => e.name.toLowerCase().contains(q) || e.subtitle.toLowerCase().contains(q)).toList();

    final liveFriends = store.friends.where((f) => f.nowPlaying != null && f.nowPlaying!.isFresh).toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 13),
            decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.border, width: 0.7)),
            child: Row(
              children: [
                KodaVectorIcon(KodaIcon.search, size: 15, color: p.text3),
                const SizedBox(width: 9),
                Expanded(
                  child: TextField(
                    controller: _dmSearchCtrl,
                    keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                    onChanged: (_) => setState(() {}),
                    style: KodaType.body(p.text, size: 13.5),
                    decoration: InputDecoration(
                      hintText: 'Поиск по диалогам и друзьям...',
                      hintStyle: KodaType.caption(p.text3, size: 13),
                      border: InputBorder.none,
                      isDense: true,
                    ),
                  ),
                ),
                if (_dmSearchCtrl.text.isNotEmpty)
                  GestureDetector(onTap: () => setState(() => _dmSearchCtrl.clear()), child: KodaVectorIcon(KodaIcon.close, size: 14, color: p.text3)),
              ],
            ),
          ),
        ),
        if (liveFriends.isNotEmpty)
          SizedBox(
            height: 86,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
              itemCount: liveFriends.length,
              separatorBuilder: (_, __) => const SizedBox(width: 14),
              itemBuilder: (_, idx) {
                final f = liveFriends[idx];
                return KodaTapScale(
                  scale: 0.92,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => KodaDmChatScreen(store: store, friendTgId: f.tgId, friendName: f.displayName, friendAvatar: f.avatarUrl),
                    ),
                  ).whenComplete(() => _loadAll(silent: true)),
                  child: SizedBox(
                    width: 60,
                    child: Column(
                      children: [
                        Container(
                          width: 52,
                          height: 52,
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(shape: BoxShape.circle, border: Border.all(color: p.lime, width: 2.0)),
                          child: ClipOval(
                            child: f.avatarUrl.isNotEmpty
                                ? KodaSmartImage(source: f.avatarUrl, memCacheWidth: 110)
                                : Container(color: p.surface2, child: Center(child: KodaVectorIcon(KodaIcon.profile, size: 22, color: p.text2))),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Text(f.displayName.split(' ').first, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text, size: 11, weight: FontWeight.w600)),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Text(
                      q.isNotEmpty ? 'Диалогов по запросу «$q» не найдено' : 'Добавьте друзей в Профиле, чтобы переписываться и отправлять треки в личку.',
                      textAlign: TextAlign.center,
                      style: KodaType.caption(p.text3, size: 13.5),
                    ),
                  ),
                )
              : ListView.separated(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 36),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => Divider(height: 1, indent: 72, color: p.border),
                  itemBuilder: (_, idx) {
                    final item = filtered[idx];
                    return KodaTapScale(
                      scale: 0.985,
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => KodaDmChatScreen(store: store, friendTgId: item.tgId, friendName: item.name, friendAvatar: item.avatar),
                        ),
                      ).whenComplete(() => _loadAll(silent: true)),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 10),
                        child: Row(
                          children: [
                            Stack(
                              children: [
                                Container(
                                  width: 54,
                                  height: 54,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: p.surface2,
                                    border: Border.all(color: item.isLive ? p.lime : p.borderHi, width: item.isLive ? 1.8 : 0.8),
                                  ),
                                  child: ClipOval(
                                    child: item.avatar.isNotEmpty
                                        ? KodaSmartImage(source: item.avatar, memCacheWidth: 120)
                                        : Center(child: KodaVectorIcon(KodaIcon.profile, size: 22, color: p.text2)),
                                  ),
                                ),
                                if (item.isLive)
                                  Positioned(
                                    right: 1,
                                    bottom: 1,
                                    child: Container(
                                      width: 13,
                                      height: 13,
                                      decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle, border: Border.all(color: p.bg, width: 2.2)),
                                    ),
                                  ),
                              ],
                            ),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(child: Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15.5, weight: FontWeight.w700))),
                                      if (item.updatedAtMs > 0)
                                        Text(_fmtShortTime(item.updatedAtMs), style: KodaType.monoStyle(p.text3, size: 10.5)),
                                    ],
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    item.subtitle,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: KodaType.caption(item.isLive && item.updatedAtMs == 0 ? p.lime : p.text2, size: 13),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildCommunitySubTab(KodaPalette p, KodaStore store) {
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
          child: Row(
            children: [
              KodaPill(label: 'Общий чат', height: 32, active: _communitySub == 0, limeActive: true, onTap: () => setState(() => _communitySub = 0)),
              const SizedBox(width: 8),
              KodaPill(label: 'Новости KODA', height: 32, active: _communitySub == 1, limeActive: true, onTap: () => setState(() => _communitySub = 1)),
            ],
          ),
        ),
        if (_communitySub == 0)
          Expanded(child: _buildGeneralChat(p, store))
        else
          Expanded(child: _buildNewsChannel(p, store)),
      ],
    );
  }

  Widget _buildGeneralChat(KodaPalette p, KodaStore store) {
    final myId = store.profile?.id ?? 0;
    return Column(
      children: [
        Expanded(
          child: _generalMessages.isEmpty
              ? Center(child: Text('Чат пока пуст — отправьте сообщение или поделитесь треком!', style: KodaType.caption(p.text3, size: 13)))
              : ListView.builder(
                  controller: _generalScrollCtrl,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
                  itemCount: _generalMessages.length,
                  itemBuilder: (_, idx) {
                    final m = _generalMessages[idx];
                    final isMine = myId > 0 && m.senderTgId == myId;
                    final canDelete = store.isAdmin || isMine;
                    return Align(
                      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
                      child: GestureDetector(
                        onLongPress: () => _showGeneralMsgMenu(m, canDelete),
                        onDoubleTap: () => _toggleGeneralReaction(m, 'heart'),
                        child: Container(
                          constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.84),
                          margin: const EdgeInsets.only(bottom: 9),
                          padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
                          decoration: BoxDecoration(
                            color: isMine ? Color.lerp(p.surface, p.lime, 0.14) : p.surface,
                            borderRadius: BorderRadius.only(
                              topLeft: const Radius.circular(19),
                              topRight: const Radius.circular(19),
                              bottomLeft: Radius.circular(isMine ? 19 : 6),
                              bottomRight: Radius.circular(isMine ? 6 : 19),
                            ),
                            border: Border.all(
                              color: m.isAdmin ? p.lime.withValues(alpha: 0.45) : (isMine ? p.lime.withValues(alpha: 0.30) : p.border),
                              width: 0.8,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 22,
                                    height: 22,
                                    decoration: BoxDecoration(shape: BoxShape.circle, color: p.surface2),
                                    child: ClipOval(
                                      child: m.avatarUrl.isNotEmpty
                                          ? KodaSmartImage(source: m.avatarUrl, memCacheWidth: 64)
                                          : Center(child: KodaVectorIcon(KodaIcon.profile, size: 12, color: p.text2)),
                                    ),
                                  ),
                                  const SizedBox(width: 7),
                                  Flexible(
                                    child: Text(
                                      m.isAdmin ? '${m.senderName} · ADMIN' : m.senderName,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: KodaType.caption(m.isAdmin ? p.lime : p.text, size: 12, weight: FontWeight.w700),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(_fmtShortTime(m.createdAtMs), style: KodaType.monoStyle(p.text3, size: 9.5)),
                                ],
                              ),
                              if (m.replyToText.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                Container(
                                  padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
                                  decoration: BoxDecoration(color: p.text.withValues(alpha: 0.06), borderRadius: BorderRadius.circular(9), border: Border(left: BorderSide(color: p.lime, width: 2.2))),
                                  child: Text('${m.replyToSender}: ${m.replyToText}', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5)),
                                ),
                              ],
                              if (m.stickerUrl.isNotEmpty) ...[
                                const SizedBox(height: 7),
                                SizedBox(
                                  width: 132,
                                  height: 132,
                                  child: ClipRRect(borderRadius: BorderRadius.circular(14), child: KodaSmartImage(source: m.stickerUrl, fit: BoxFit.contain)),
                                ),
                              ],
                              if (m.gifUrl.isNotEmpty) ...[
                                const SizedBox(height: 7),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(13),
                                  child: ConstrainedBox(constraints: const BoxConstraints(maxHeight: 200, minWidth: 160), child: KodaSmartImage(source: m.gifUrl, fit: BoxFit.cover)),
                                ),
                              ],
                              if (m.imageUrl.isNotEmpty) ...[
                                const SizedBox(height: 7),
                                GestureDetector(
                                  onTap: () => KodaPhotoViewerScreen.open(
                                    context,
                                    imageSource: m.imageUrl,
                                    senderName: m.senderName,
                                    timeLabel: _fmtShortTime(m.createdAtMs),
                                    heroTag: 'gc_photo_${m.id}',
                                  ),
                                  child: Hero(
                                    tag: 'gc_photo_${m.id}',
                                    child: ClipRRect(
                                      borderRadius: BorderRadius.circular(13),
                                      child: ConstrainedBox(
                                        constraints: const BoxConstraints(maxHeight: 220, minWidth: 150),
                                        child: KodaSmartImage(source: m.imageUrl, fit: BoxFit.cover, memCacheWidth: 720),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              if (m.voiceUrl.isNotEmpty) ...[
                                const SizedBox(height: 7),
                                m.voiceUrl == 'pending_voice'
                                    ? Text('Отправка голосового...', style: KodaType.caption(p.text2, size: 12))
                                    : KodaVoiceBubble(
                                        store: store,
                                        voiceUrl: m.voiceUrl,
                                        durationSec: m.voiceDuration,
                                        initialTranscript: m.voiceTranscript,
                                        accent: p.lime,
                                        isMine: isMine,
                                        msgId: m.id,
                                        isCommunity: true,
                                        onTranscriptReady: (txt) {
                                          setState(() {
                                            _generalMessages = _generalMessages.map((x) => x.id == m.id ? x.copyWith(voiceTranscript: txt) : x).toList();
                                          });
                                        },
                                      ),
                              ],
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
                                    decoration: BoxDecoration(color: p.bg.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(13), border: Border.all(color: p.borderHi, width: 0.7)),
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
                              KodaMessageReactionsRow(
                                reactions: m.reactions,
                                myTgId: myId,
                                onToggle: (k) => _toggleGeneralReaction(m, k),
                                alignRight: isMine,
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  },
                ),
        ),
        if (_replyingTo != null)
          Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
            padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
            decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(13), border: Border(left: BorderSide(color: p.lime, width: 2.5))),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    'Ответ ${_replyingTo!.senderName}: ${_generalSummary(_replyingTo!)}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KodaType.caption(p.text2, size: 12),
                  ),
                ),
                GestureDetector(onTap: () => setState(() => _replyingTo = null), child: Padding(padding: const EdgeInsets.all(4), child: KodaVectorIcon(KodaIcon.close, size: 14, color: p.text2))),
              ],
            ),
          ),
        if (_attachedTrack != null)
          Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
            padding: const EdgeInsets.fromLTRB(10, 7, 8, 7),
            decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.lime.withValues(alpha: 0.45), width: 0.8)),
            child: Row(
              children: [
                KodaCoverArt(url: _attachedTrack!.cover, size: 34, radius: 8),
                const SizedBox(width: 9),
                Expanded(child: Text('${_attachedTrack!.primaryArtist} — ${_attachedTrack!.title}', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text, size: 12.5, weight: FontWeight.w600))),
                GestureDetector(onTap: () => setState(() => _attachedTrack = null), child: Padding(padding: const EdgeInsets.all(4), child: KodaVectorIcon(KodaIcon.close, size: 15, color: p.text2))),
              ],
            ),
          ),
        if (_pendingPhotoDataUrl != null)
          Container(
            margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
            padding: const EdgeInsets.fromLTRB(10, 7, 8, 7),
            decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.lime.withValues(alpha: 0.45), width: 0.8)),
            child: Row(
              children: [
                ClipRRect(borderRadius: BorderRadius.circular(8), child: SizedBox(width: 36, height: 36, child: KodaSmartImage(source: _pendingPhotoDataUrl!, fit: BoxFit.cover))),
                const SizedBox(width: 9),
                Expanded(child: Text('Фотография готова к отправке', style: KodaType.caption(p.text, size: 12.5, weight: FontWeight.w600))),
                GestureDetector(onTap: () => setState(() { _pendingPhotoDataUrl = null; _pendingPhotoBase64 = null; }), child: Padding(padding: const EdgeInsets.all(4), child: KodaVectorIcon(KodaIcon.close, size: 15, color: p.text2))),
              ],
            ),
          ),
        Padding(
          padding: EdgeInsets.fromLTRB(14, 4, 14, (_showStickers ? 8 : MediaQuery.of(context).padding.bottom + 12)),
          child: (_recordingVoice && _voiceLocked)
              ? Container(
                  padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
                  decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(999), border: Border.all(color: p.danger.withValues(alpha: 0.60))),
                  child: Row(
                    children: [
                      Container(width: 10, height: 10, decoration: BoxDecoration(color: p.danger, shape: BoxShape.circle)),
                      const SizedBox(width: 9),
                      Text(formatDurationSec(_recordingSec), style: KodaType.monoStyle(p.text, size: 13.5, weight: FontWeight.w800)),
                      const SizedBox(width: 8),
                      Expanded(child: Text('Запись зафиксирована', style: KodaType.caption(p.text2, size: 12))),
                      GestureDetector(
                        onTap: () => _stopGeneralVoice(discard: true),
                        child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10), child: Text('Отмена', style: KodaType.caption(p.danger, size: 13, weight: FontWeight.w700))),
                      ),
                      KodaTapScale(
                        scale: 0.88,
                        onTap: () => _stopGeneralVoice(discard: false),
                        child: Container(width: 38, height: 38, decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle), child: Center(child: KodaVectorIcon(KodaIcon.play, size: 15, color: p.onLime))),
                      ),
                    ],
                  ),
                )
              : Container(
                  padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: _recordingVoice ? (_voiceCancelArm ? p.danger : p.lime) : p.borderHi, width: _recordingVoice ? 1.2 : 0.85),
                  ),
                  child: Row(
                    children: [
                      if (_recordingVoice) ...[
                        const SizedBox(width: 8),
                        Container(width: 10, height: 10, decoration: BoxDecoration(color: p.danger, shape: BoxShape.circle)),
                        const SizedBox(width: 8),
                        Text(formatDurationSec(_recordingSec), style: KodaType.monoStyle(p.text, size: 14, weight: FontWeight.w800)),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Transform.translate(
                            offset: Offset(_voiceDragDx * 0.35, 0),
                            child: Text(
                              _voiceCancelArm ? 'Отпустите для отмены' : '< Влево — отмена · ↑ — замок',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: KodaType.caption(_voiceCancelArm ? p.danger : p.text2, size: 12, weight: FontWeight.w600),
                            ),
                          ),
                        ),
                      ] else ...[
                        KodaTapScale(
                          scale: 0.88,
                          onTap: () {
                            showModalBottomSheet<void>(
                              context: context,
                              backgroundColor: Colors.transparent,
                              builder: (ctx) => Container(
                                padding: EdgeInsets.fromLTRB(18, 12, 18, MediaQuery.of(ctx).padding.bottom + 18),
                                decoration: BoxDecoration(color: p.surface, borderRadius: const BorderRadius.vertical(top: Radius.circular(24))),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    ListTile(
                                      leading: KodaVectorIcon(KodaIcon.palette, size: 18, color: p.lime),
                                      title: Text('Фото из галереи', style: KodaType.title(p.text, size: 15)),
                                      onTap: () { Navigator.of(ctx).pop(); _pickGeneralPhoto(); },
                                    ),
                                    ListTile(
                                      leading: KodaVectorIcon(KodaIcon.musicNote, size: 18, color: p.lime),
                                      title: Text('Прикрепить трек', style: KodaType.title(p.text, size: 15)),
                                      onTap: () async {
                                        Navigator.of(ctx).pop();
                                        final chosen = await showKodaTrackPickerSheet(context, store);
                                        if (chosen != null && mounted) setState(() => _attachedTrack = chosen);
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                          child: Container(width: 36, height: 36, decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle), child: Center(child: KodaVectorIcon(KodaIcon.plus, size: 17.5, color: p.lime))),
                        ),
                        const SizedBox(width: 6),
                        KodaTapScale(
                          scale: 0.88,
                          onTap: () => setState(() => _showStickers = !_showStickers),
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(color: _showStickers ? p.lime.withValues(alpha: 0.22) : p.surface2, shape: BoxShape.circle),
                            child: Center(child: KodaVectorIcon(KodaIcon.sparkles, size: 16, color: _showStickers ? p.lime : p.text2)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: _msgCtrl,
                            keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                            onChanged: (_) => setState(() {}),
                            onSubmitted: (_) => _sendGeneralMessage(),
                            style: KodaType.body(p.text, size: 14),
                            decoration: InputDecoration(
                              hintText: 'Написать в общий чат...',
                              hintStyle: KodaType.caption(p.text3, size: 13.5),
                              border: InputBorder.none,
                              isDense: true,
                            ),
                          ),
                        ),
                      ],
                      const SizedBox(width: 6),
                      if ((_msgCtrl.text.trim().isNotEmpty || _attachedTrack != null || _pendingPhotoBase64 != null) && !_recordingVoice)
                        KodaTapScale(
                          scale: 0.88,
                          onTap: _sendGeneralMessage,
                          child: Container(width: 38, height: 38, decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle), child: Center(child: KodaVectorIcon(KodaIcon.play, size: 15, color: p.onLime))),
                        )
                      else
                        GestureDetector(
                          onTap: () => store.showToast('Удерживайте микрофон для записи голосового'),
                          onLongPressStart: (_) => _startGeneralVoice(),
                          onLongPressMoveUpdate: _updateGeneralVoiceDrag,
                          onLongPressEnd: (_) {
                            if (_recordingVoice && !_voiceLocked) {
                              unawaited(_stopGeneralVoice(discard: _voiceCancelArm));
                            }
                          },
                          onLongPressCancel: () {
                            if (_recordingVoice && !_voiceLocked) {
                              unawaited(_stopGeneralVoice(discard: true));
                            }
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            width: _recordingVoice ? 44 : 38,
                            height: _recordingVoice ? 44 : 38,
                            decoration: BoxDecoration(color: _recordingVoice && _voiceCancelArm ? p.danger : p.lime, shape: BoxShape.circle),
                            child: Center(child: KodaVectorIcon(KodaIcon.mic, size: _recordingVoice ? 19 : 16.5, color: p.onLime)),
                          ),
                        ),
                    ],
                  ),
                ),
        ),
        if (_showStickers)
          SafeArea(
            top: false,
            child: KodaMediaPickerPanel(
              store: store,
              accent: p.lime,
              onSendStickerUrl: (url) => _sendGeneralOptimistic(stickerUrl: url),
              onSendGifUrl: (url) => _sendGeneralOptimistic(gifUrl: url),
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
                decoration: BoxDecoration(color: p.lime.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(14), border: Border.all(color: p.lime.withValues(alpha: 0.45), width: 0.9)),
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
                      store.isAdmin ? 'Официальных новостей пока нет — нажмите кнопку выше, чтобы опубликовать первую запись.' : 'Здесь будут появляться официальные новости и обновления KODA Music.',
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
                              Text(_fmtShortTime(post.createdAtMs), style: KodaType.monoStyle(p.text3, size: 10)),
                              const Spacer(),
                              if (store.isAdmin)
                                GestureDetector(onTap: () => _deleteNews(post.id), child: Padding(padding: const EdgeInsets.all(4), child: KodaVectorIcon(KodaIcon.trash, size: 16, color: p.danger))),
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
                Container(width: 54, height: 54, decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle), child: Center(child: KodaVectorIcon(KodaIcon.rooms, size: 25, color: p.lime))),
                const SizedBox(height: 14),
                Text('Публичных эфиров сейчас нет', style: KodaType.title(p.text, size: 16.5, weight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text('Здесь видны только открытые совместные эфиры Jam. Запустите свой (приватный по коду или публичный) или войдите по коду друга.', textAlign: TextAlign.center, style: KodaType.body(p.text2, size: 13)),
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
              KodaCoverArt(url: tr?.cover ?? '', size: 54, radius: 14, fallbackArtist: tr?.primaryArtist ?? r.hostName, fallbackTitle: tr?.title ?? r.title),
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
                        Flexible(child: Text(r.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15, weight: FontWeight.w700))),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(tr != null ? '${tr.primaryArtist} — ${tr.title}' : 'Готовится к запуску', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12.5)),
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

  Widget _buildNotificationsTab(KodaPalette p, KodaStore store) {
    final reqs = store.incomingFriendRequests;
    final notifs = store.notifications.where((n) => n.type != 'friend_request').toList();
    if (reqs.isEmpty && notifs.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(28),
          child: Text(
            'Входящих заявок в друзья и новых уведомлений пока нет.',
            textAlign: TextAlign.center,
            style: KodaType.caption(p.text3, size: 13.5),
          ),
        ),
      );
    }
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 40),
      children: [
        if (reqs.isNotEmpty) ...[
          Text('ЗАЯВКИ В ДРУЗЬЯ (${reqs.length})', style: KodaType.monoStyle(p.lime, size: 10, weight: FontWeight.w800, spacing: 1.4)),
          const SizedBox(height: 10),
          ...reqs.map((req) {
            final u = req.user;
            return Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: KodaCard(
                padding: const EdgeInsets.all(14),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => KodaFriendProfileScreen(initialFriend: u, store: store, onOpenArtist: widget.onOpenArtist),
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(shape: BoxShape.circle, color: p.surface2),
                          child: ClipOval(
                            child: u.avatarUrl.isNotEmpty
                                ? KodaSmartImage(source: u.avatarUrl, memCacheWidth: 100)
                                : Center(child: KodaVectorIcon(KodaIcon.profile, size: 19, color: p.text2)),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(u.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15, weight: FontWeight.w700)),
                              Text('Хочет добавить вас в друзья', style: KodaType.caption(p.text2, size: 12)),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: KodaTapScale(
                            scale: 0.96,
                            onTap: () => store.respondFriendRequest(u.tgId, accept: true),
                            child: Container(
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(11)),
                              child: Text('Принять', style: KodaType.title(p.onAccent, size: 13, weight: FontWeight.w700)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: KodaTapScale(
                            scale: 0.96,
                            onTap: () => store.respondFriendRequest(u.tgId, accept: false),
                            child: Container(
                              height: 36,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(11)),
                              child: Text('Отклонить', style: KodaType.title(p.text2, size: 13, weight: FontWeight.w600)),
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
          const SizedBox(height: 12),
        ],
        if (notifs.isNotEmpty) ...[
          Text('СОБЫТИЯ', style: KodaType.monoStyle(p.text3, size: 10, weight: FontWeight.w800, spacing: 1.4)),
          const SizedBox(height: 10),
          ...notifs.map((n) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: KodaCard(
                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                  child: Row(
                    children: [
                      Container(
                        width: 38,
                        height: 38,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: p.surface2),
                        child: ClipOval(
                          child: n.fromAvatar.isNotEmpty
                              ? KodaSmartImage(source: n.fromAvatar, memCacheWidth: 96)
                              : Center(child: KodaVectorIcon(KodaIcon.bell, size: 16, color: p.lime)),
                        ),
                      ),
                      const SizedBox(width: 11),
                      Expanded(child: Text(n.text, style: KodaType.body(p.text, size: 13.5))),
                      Text(_fmtShortTime(n.createdAtMs), style: KodaType.monoStyle(p.text3, size: 10)),
                    ],
                  ),
                ),
              )),
        ],
      ],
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
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 5),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(label, maxLines: 1, softWrap: false, style: KodaType.caption(active ? p.text : p.text2, size: 12.5, weight: active ? FontWeight.w700 : FontWeight.w500)),
            ),
          ),
        ),
      ),
    );
  }
}
