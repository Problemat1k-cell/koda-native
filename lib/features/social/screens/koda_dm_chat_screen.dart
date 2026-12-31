import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:ui' as ui;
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
import '../../profile/screens/koda_friend_profile_screen.dart';
import '../widgets/koda_media_picker_panel.dart';
import '../widgets/koda_photo_viewer.dart';
import '../widgets/koda_reactions.dart';
import '../widgets/koda_track_picker_sheet.dart';
import '../widgets/koda_voice_bubble.dart';

/// KODA v6.6 Telegram-Grade Messenger:
/// - Custom Stickers (static/animated PNG/WebP/GIF) + Animated Stickers & GIF Search
/// - Hold-to-Record Voice Messages (slide left to cancel, slide up to lock!) + `→A` Speech-to-Text
/// - Message Reactions (floating bar on long-press + double-tap heart + interactive pills)
/// - Deep Chat Customization (Live Preview, 8 accents, 6 wallpapers, blur/dim, bubble style/radius, font size)
/// - Instant 0ms Optimistic Send & Fullscreen Photo Viewer
class KodaDmChatScreen extends StatefulWidget {
  final KodaStore store;
  final int friendTgId;
  final String friendName;
  final String friendAvatar;
  final KodaTrack? initialAttachedTrack;
  final String? initialDraftText;

  const KodaDmChatScreen({
    super.key,
    required this.store,
    required this.friendTgId,
    required this.friendName,
    this.friendAvatar = '',
    this.initialAttachedTrack,
    this.initialDraftText,
  });

  @override
  State<KodaDmChatScreen> createState() => _KodaDmChatScreenState();
}

class _KodaDmChatScreenState extends State<KodaDmChatScreen> {
  final TextEditingController _ctrl = TextEditingController();
  final FocusNode _focusNode = FocusNode();
  final ScrollController _scroll = ScrollController();
  final ImagePicker _picker = ImagePicker();

  Timer? _pollTimer;
  Timer? _voiceTimer;
  List<KodaChatMessage> _messages = const [];
  KodaChatTheme? _sharedTheme;
  bool _loading = true;
  bool _showMediaPanel = false;

  // Telegram Hold-to-Record state
  bool _recordingVoice = false;
  bool _voiceLocked = false;
  bool _voiceCancelArm = false;
  double _voiceDragDx = 0.0;
  int _recordingSec = 0;

  KodaTrack? _attachedTrack;
  String? _pendingPhotoDataUrl;
  String? _pendingPhotoBase64;
  KodaChatMessage? _replyingTo;
  int _tempSeq = 0;
  int _pollEpoch = 0;

  static const _themeAccents = [
    ('#C5FB06', 'Лайм'),
    ('#38BDF8', 'Лёд'),
    ('#FF3D8B', 'Роза'),
    ('#8B5CF6', 'Фиолет'),
    ('#FF7A2F', 'Янтарь'),
    ('#10B981', 'Изумруд'),
    ('#F43F5E', 'Рубин'),
    ('#E2E8F0', 'Серебро'),
  ];

  static const _wallpapers = [
    ('dots', 'Точки'),
    ('aura', 'Аура'),
    ('matrix', 'Матрица'),
    ('waves', 'Волны'),
    ('oled', 'OLED'),
    ('photo', 'Своё фото'),
  ];

  static const _bubbleStyles = [
    ('glass', 'Стекло'),
    ('gradient', 'Градиент'),
    ('solid', 'Плотный'),
    ('outline', 'Контур'),
    ('dark', 'Тёмный'),
  ];

  static const _bubbleColors = [
    ('', 'Как акцент'),
    ('#C5FB06', 'Лайм'),
    ('#38BDF8', 'Лёд'),
    ('#FF3D8B', 'Роза'),
    ('#8B5CF6', 'Фиолет'),
    ('#FF7A2F', 'Янтарь'),
    ('#10B981', 'Изумруд'),
    ('#272B36', 'Графит'),
  ];

  static const _inputStyles = [
    ('capsule', 'Капсула'),
    ('tinted', 'В цвет темы'),
    ('outline', 'Контур'),
  ];

  @override
  void initState() {
    super.initState();
    _attachedTrack = widget.initialAttachedTrack;
    if (widget.initialDraftText != null) _ctrl.text = widget.initialDraftText!;
    _focusNode.addListener(() {
      if (_focusNode.hasFocus && _showMediaPanel && mounted) {
        setState(() => _showMediaPanel = false);
      }
    });
    _loadBundle();
    _pollTimer = Timer.periodic(const Duration(milliseconds: 2500), (_) => _loadBundle(silent: true));
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _voiceTimer?.cancel();
    if (_recordingVoice) {
      unawaited(KodaSecureStorage.stopVoiceRecord(discard: true));
    }
    unawaited(KodaVoiceBubble.stopAll());
    _ctrl.dispose();
    _focusNode.dispose();
    _scroll.dispose();
    super.dispose();
  }

  KodaChatTheme _effectiveTheme() {
    final local = widget.store.localChatThemeFor(widget.friendTgId);
    if (local != null) return local;
    if (_sharedTheme != null) return _sharedTheme!;
    return const KodaChatTheme();
  }

  Color _parseHex(String hex, Color fallback) {
    final clean = hex.replaceAll('#', '').trim();
    if (clean.length != 6) return fallback;
    final v = int.tryParse('FF$clean', radix: 16);
    return v != null ? Color(v) : fallback;
  }

  Future<void> _loadBundle({bool silent = false}) async {
    final epoch = _pollEpoch;
    if (!silent) setState(() => _loading = true);
    final res = await widget.store.fetchDmBundle(widget.friendTgId);
    if (!mounted || (silent && epoch != _pollEpoch)) return;
    final pending = _messages.where((m) => m.isPending).toList();
    final merged = [...res.messages, ...pending];
    final hadMore = merged.length > _messages.length;
    setState(() {
      _loading = false;
      _messages = merged;
      _sharedTheme = res.sharedTheme;
    });
    if (hadMore) _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 200), curve: Curves.easeOut);
      }
    });
  }

  void _appendOptimisticAndSend({
    String text = '',
    KodaTrack? track,
    String stickerUrl = '',
    String gifUrl = '',
    String optimisticImage = '',
    String? uploadPhotoBase64,
    String? uploadVoiceBase64,
    int voiceDuration = 0,
  }) {
    final prof = widget.store.profile;
    final myId = prof?.id ?? 0;
    final rep = _replyingTo;
    final repSender = rep?.senderName ?? '';
    final repText = rep == null ? '' : _summaryForMessage(rep);
    final tempId = 'pending_${DateTime.now().millisecondsSinceEpoch}_${++_tempSeq}';

    final optimistic = KodaChatMessage(
      id: tempId,
      senderTgId: myId,
      senderName: prof?.displayName ?? 'Я',
      avatarUrl: prof?.avatarUrl ?? '',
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
      _messages = [..._messages, optimistic];
      _ctrl.clear();
      _attachedTrack = null;
      _pendingPhotoDataUrl = null;
      _pendingPhotoBase64 = null;
      _replyingTo = null;
    });
    widget.store.hapticLight();
    _scrollToBottom();

    unawaited(_dispatchSend(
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

  Future<void> _dispatchSend({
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
    String finalImageUrl = '';
    String finalVoiceUrl = '';

    if (uploadPhotoBase64 != null && uploadPhotoBase64.isNotEmpty) {
      final up = await widget.store.uploadChatMedia(kind: 'photo', base64Data: uploadPhotoBase64, ext: 'jpg');
      if (up.url == null) {
        if (mounted) {
          setState(() => _messages = _messages.where((m) => m.id != tempId).toList());
          widget.store.showToast(up.error ?? 'Не удалось отправить фото');
        }
        return;
      }
      finalImageUrl = up.url!;
    }

    if (uploadVoiceBase64 != null && uploadVoiceBase64.isNotEmpty) {
      final up = await widget.store.uploadChatMedia(kind: 'voice', base64Data: uploadVoiceBase64, ext: 'm4a');
      if (up.url == null) {
        if (mounted) {
          setState(() => _messages = _messages.where((m) => m.id != tempId).toList());
          widget.store.showToast(up.error ?? 'Не удалось отправить голосовое');
        }
        return;
      }
      finalVoiceUrl = up.url!;
    }

    final updated = await widget.store.sendDmMessage(
      widget.friendTgId,
      text: text,
      track: track,
      stickerUrl: stickerUrl,
      gifUrl: gifUrl,
      imageUrl: finalImageUrl,
      voiceUrl: finalVoiceUrl,
      voiceDuration: voiceDuration,
      replyToSender: replyToSender,
      replyToText: replyToText,
    );

    if (!mounted) return;
    if (updated != null) {
      _pollEpoch++;
      final stillPending = _messages.where((m) => m.isPending && m.id != tempId).toList();
      setState(() => _messages = [...updated, ...stillPending]);
      _scrollToBottom();
    } else {
      setState(() => _messages = _messages.where((m) => m.id != tempId).toList());
      widget.store.showToast('Не удалось отправить сообщение');
    }
  }

  void _sendCurrentComposer() {
    final text = _ctrl.text.trim();
    final track = _attachedTrack;
    final photoB64 = _pendingPhotoBase64;
    final photoPreview = _pendingPhotoDataUrl ?? '';
    if (text.isEmpty && track == null && photoB64 == null) return;
    _appendOptimisticAndSend(
      text: text,
      track: track,
      optimisticImage: photoPreview,
      uploadPhotoBase64: photoB64,
    );
  }

  void _toggleReaction(KodaChatMessage msg, String rxKey) {
    if (msg.isPending) return;
    final myId = widget.store.profile?.id ?? 0;
    if (myId <= 0) return;
    widget.store.hapticSelection();
    _pollEpoch++;
    // Optimistic local toggle for 0ms feel!
    setState(() {
      _messages = _messages.map((m) {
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
    unawaited(widget.store.toggleDmReaction(widget.friendTgId, msg.id, rxKey).then((updated) {
      if (updated != null && mounted) {
        _pollEpoch++;
        final pending = _messages.where((m) => m.isPending).toList();
        setState(() => _messages = [...updated, ...pending]);
      }
    }));
  }

  Future<void> _pickPhotoFromGallery() async {
    try {
      final xfile = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1280, maxHeight: 1280, imageQuality: 78);
      if (xfile == null || !mounted) return;
      final bytes = await xfile.readAsBytes();
      final b64 = base64Encode(bytes);
      if (!mounted) return;
      setState(() {
        _pendingPhotoBase64 = b64;
        _pendingPhotoDataUrl = 'data:image/jpeg;base64,$b64';
      });
    } catch (_) {
      widget.store.showToast('Не удалось открыть галерею');
    }
  }

  Future<void> _pickTrack() async {
    final chosen = await showKodaTrackPickerSheet(context, widget.store);
    if (chosen != null && mounted) setState(() => _attachedTrack = chosen);
  }

  void _openAttachSheet(Color accent) {
    final p = KodaPalette.of(context);
    widget.store.hapticLight();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(18, 12, 18, MediaQuery.of(ctx).padding.bottom + 18),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 14), decoration: BoxDecoration(color: p.borderHi, borderRadius: BorderRadius.circular(999))),
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: accent.withValues(alpha: 0.16), shape: BoxShape.circle),
                child: Center(child: KodaVectorIcon(KodaIcon.palette, size: 18, color: accent)),
              ),
              title: Text('Фото из галереи', style: KodaType.title(p.text, size: 15, weight: FontWeight.w700)),
              subtitle: Text('Отправить фото с просмотром на весь экран', style: KodaType.caption(p.text2, size: 12)),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickPhotoFromGallery();
              },
            ),
            ListTile(
              leading: Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle),
                child: Center(child: KodaVectorIcon(KodaIcon.musicNote, size: 18, color: accent)),
              ),
              title: Text('Прикрепить трек', style: KodaType.title(p.text, size: 15, weight: FontWeight.w700)),
              subtitle: Text('Выбрать из любимых, недавних или поиска', style: KodaType.caption(p.text2, size: 12)),
              onTap: () {
                Navigator.of(ctx).pop();
                _pickTrack();
              },
            ),
          ],
        ),
      ),
    );
  }

  // ==================== TELEGRAM HOLD-TO-RECORD VOICE ====================
  Future<void> _beginHoldVoiceRecord() async {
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
      _showMediaPanel = false;
    });
    _voiceTimer?.cancel();
    _voiceTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _recordingSec++);
      if (_recordingSec >= 120) {
        unawaited(_finishVoiceRecording(discard: false));
      }
    });
  }

  void _updateHoldVoiceDrag(LongPressMoveUpdateDetails details) {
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
    final shouldCancel = dx < -85;
    if (shouldCancel != _voiceCancelArm) widget.store.hapticLight();
    setState(() {
      _voiceDragDx = dx.clamp(-110.0, 0.0).toDouble();
      _voiceCancelArm = shouldCancel;
    });
  }

  void _endHoldVoiceRecord() {
    if (!_recordingVoice || _voiceLocked) return;
    unawaited(_finishVoiceRecording(discard: _voiceCancelArm));
  }

  Future<void> _finishVoiceRecording({required bool discard}) async {
    if (!_recordingVoice) return;
    _voiceTimer?.cancel();
    _voiceTimer = null;
    final recordedSecs = _recordingSec;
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
    _appendOptimisticAndSend(
      uploadVoiceBase64: res.audioBase64,
      voiceDuration: res.durationSec > 0 ? res.durationSec : (recordedSecs > 0 ? recordedSecs : 1),
    );
  }

  // ==================== COMPACT 3-TAB CHAT THEME CUSTOMIZER ====================
  void _openThemeSheet() {
    final p = KodaPalette.of(context);
    final cur = _effectiveTheme();
    int sheetTab = 0; // 0 = Фон, 1 = Пузыри, 2 = Цвета
    bool forBoth = cur.isShared;
    String selAccent = cur.accentHex;
    String myBubbleHex = cur.myBubbleHex;
    String selWp = cur.wallpaper;
    String bgUrl = cur.bgImageUrl;
    double bgDim = cur.bgDim;
    double bgBlur = cur.bgBlur;
    String bubbleStyle = cur.bubbleStyle;
    double bubbleRadius = cur.bubbleRadius;
    double bubbleOpacity = cur.bubbleOpacity;
    bool bubbleTail = cur.bubbleTail;
    String inputStyle = cur.inputStyle;
    double fontSize = cur.fontSize;
    bool saving = false;
    bool uploadingBg = false;

    widget.store.hapticLight();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setSheet) {
          final accCol = _parseHex(selAccent, p.lime);
          final onAcc = accCol.computeLuminance() > 0.45 ? Colors.black : Colors.white;
          final draftTheme = KodaChatTheme(
            accentHex: selAccent,
            myBubbleHex: myBubbleHex,
            wallpaper: selWp,
            bgImageUrl: bgUrl,
            bgDim: bgDim,
            bgBlur: bgBlur,
            bubbleStyle: bubbleStyle,
            bubbleRadius: bubbleRadius,
            bubbleOpacity: bubbleOpacity,
            bubbleTail: bubbleTail,
            inputStyle: inputStyle,
            fontSize: fontSize,
            isShared: forBoth,
          );
          final draftBubbleCol = _resolveBubbleColor(draftTheme, accCol);
          final draftOnBubble = _isBrightBubble(draftBubbleCol) ? Colors.black : Colors.white;

          Widget tabPill(String label, int idx) {
            final sel = sheetTab == idx;
            return Expanded(
              child: GestureDetector(
                onTap: () {
                  widget.store.hapticSelection();
                  setSheet(() => sheetTab = idx);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: sel ? p.surface : Colors.transparent,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(label, style: KodaType.caption(sel ? p.text : p.text3, size: 12.5, weight: sel ? FontWeight.w700 : FontWeight.w500)),
                ),
              ),
            );
          }

          return Container(
            constraints: BoxConstraints(maxHeight: MediaQuery.of(ctx).size.height * 0.80),
            padding: EdgeInsets.fromLTRB(18, 10, 18, MediaQuery.of(ctx).padding.bottom + 14),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(top: BorderSide(color: p.borderHi, width: 0.85)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 12), decoration: BoxDecoration(color: p.borderHi, borderRadius: BorderRadius.circular(999))),
                Row(
                  children: [
                    Expanded(child: Text('Оформление чата', style: KodaType.title(p.text, size: 18, weight: FontWeight.w700))),
                    GestureDetector(
                      onTap: () async {
                        await widget.store.clearLocalChatTheme(widget.friendTgId);
                        if (forBoth) {
                          await widget.store.setSharedDmTheme(widget.friendTgId, reset: true);
                        }
                        if (mounted) setState(() => _sharedTheme = forBoth ? null : _sharedTheme);
                        if (ctx.mounted) Navigator.of(ctx).pop();
                        widget.store.showToast('Оформление сброшено');
                      },
                      child: Text('Сбросить', style: KodaType.caption(p.danger, size: 12.5, weight: FontWeight.w700)),
                    ),
                  ],
                ),
                const SizedBox(height: 10),

                // Sticky Live Mini-Chat Preview
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    height: 106,
                    decoration: BoxDecoration(
                      color: p.bg,
                      border: Border.all(color: p.borderHi, width: 0.7),
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        _buildChatWallpaper(p, draftTheme, accCol),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                  decoration: _bubbleDecoration(p, draftTheme, accCol, isMine: false),
                                  child: Text('Как тебе этот трек?', style: KodaType.body(p.text, size: fontSize - 0.5)),
                                ),
                              ),
                              const SizedBox(height: 6),
                              Align(
                                alignment: Alignment.centerRight,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                  decoration: _bubbleDecoration(p, draftTheme, accCol, isMine: true),
                                  child: Text(
                                    'Оформление пушка',
                                    style: KodaType.body(_usesSolidInk(draftTheme) ? draftOnBubble : p.text, size: fontSize - 0.5),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 10),

                // Scope toggle + 3 compact tabs in one sleek area
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.all(3),
                        decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(999)),
                        child: Row(
                          children: [
                            tabPill('Фон', 0),
                            tabPill('Пузыри', 1),
                            tabPill('Цвета', 2),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    KodaTapScale(
                      scale: 0.94,
                      onTap: () {
                        widget.store.hapticSelection();
                        setSheet(() => forBoth = !forBoth);
                      },
                      child: Container(
                        height: 38,
                        padding: const EdgeInsets.symmetric(horizontal: 11),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: forBoth ? accCol.withValues(alpha: 0.18) : p.surface2,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: forBoth ? accCol.withValues(alpha: 0.55) : p.border, width: 0.8),
                        ),
                        child: Text(
                          forBoth ? 'Для обоих' : 'Для меня',
                          style: KodaType.caption(forBoth ? accCol : p.text2, size: 11.5, weight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),

                // Active Tab Body (compact, zero endless scrolling!)
                Flexible(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (sheetTab == 0) ...[
                          Text('ОБОИ ЧАТА', style: KodaType.monoStyle(p.text3, size: 10, weight: FontWeight.w700, spacing: 1.3)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            children: _wallpapers.map((wp) {
                              final sel = selWp == wp.$1;
                              return KodaPill(
                                label: wp.$2,
                                height: 34,
                                active: sel,
                                limeActive: true,
                                onTap: () async {
                                  if (wp.$1 == 'photo') {
                                    if (uploadingBg) return;
                                    try {
                                      final x = await _picker.pickImage(source: ImageSource.gallery, maxWidth: 1080, imageQuality: 76);
                                      if (x == null || !ctx.mounted) return;
                                      setSheet(() => uploadingBg = true);
                                      final b64 = base64Encode(await x.readAsBytes());
                                      final up = await widget.store.uploadChatMedia(kind: 'photo', base64Data: b64, ext: 'jpg');
                                      if (!ctx.mounted) return;
                                      if (up.url != null) {
                                        setSheet(() {
                                          uploadingBg = false;
                                          selWp = 'photo';
                                          bgUrl = up.url!;
                                        });
                                      } else {
                                        setSheet(() => uploadingBg = false);
                                        widget.store.showToast(up.error ?? 'Не удалось загрузить обои');
                                      }
                                    } catch (_) {
                                      if (ctx.mounted) setSheet(() => uploadingBg = false);
                                    }
                                  } else {
                                    setSheet(() => selWp = wp.$1);
                                  }
                                },
                              );
                            }).toList(),
                          ),
                          if (selWp == 'photo' && bgUrl.isNotEmpty) ...[
                            const SizedBox(height: 12),
                            _compactSlider(p, 'Затемнение фото', '${(bgDim * 100).round()}%', bgDim, 0.15, 0.85, accCol, (v) => setSheet(() => bgDim = v)),
                            _compactSlider(p, 'Размытие фото', '${bgBlur.round()} px', bgBlur, 0.0, 20.0, accCol, (v) => setSheet(() => bgBlur = v)),
                          ],
                          const SizedBox(height: 12),
                          Text('СТРОКА ВВОДА', style: KodaType.monoStyle(p.text3, size: 10, weight: FontWeight.w700, spacing: 1.3)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            children: _inputStyles.map((st) {
                              return KodaPill(
                                label: st.$2,
                                height: 34,
                                active: inputStyle == st.$1,
                                limeActive: true,
                                onTap: () => setSheet(() => inputStyle = st.$1),
                              );
                            }).toList(),
                          ),
                        ] else if (sheetTab == 1) ...[
                          Text('СТИЛЬ ПУЗЫРЕЙ', style: KodaType.monoStyle(p.text3, size: 10, weight: FontWeight.w700, spacing: 1.3)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            children: _bubbleStyles.map((bs) {
                              return KodaPill(
                                label: bs.$2,
                                height: 34,
                                active: bubbleStyle == bs.$1,
                                limeActive: true,
                                onTap: () => setSheet(() => bubbleStyle = bs.$1),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              KodaPill(label: 'С хвостиком', height: 32, active: bubbleTail, limeActive: true, onTap: () => setSheet(() => bubbleTail = true)),
                              const SizedBox(width: 7),
                              KodaPill(label: 'Ровные углы', height: 32, active: !bubbleTail, limeActive: true, onTap: () => setSheet(() => bubbleTail = false)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _compactSlider(p, 'Прозрачность', '${(bubbleOpacity * 100).round()}%', bubbleOpacity, 0.35, 1.0, accCol, (v) => setSheet(() => bubbleOpacity = v)),
                          _compactSlider(p, 'Скругление', '${bubbleRadius.round()} px', bubbleRadius, 6.0, 26.0, accCol, (v) => setSheet(() => bubbleRadius = v), divisions: 10),
                          _compactSlider(p, 'Размер текста', '${fontSize.toStringAsFixed(1)} pt', fontSize, 13.0, 17.0, accCol, (v) => setSheet(() => fontSize = v), divisions: 8),
                        ] else ...[
                          Text('АКЦЕНТ ЧАТА', style: KodaType.monoStyle(p.text3, size: 10, weight: FontWeight.w700, spacing: 1.3)),
                          const SizedBox(height: 9),
                          SizedBox(
                            height: 58,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              itemCount: _themeAccents.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 12),
                              itemBuilder: (_, idx) {
                                final item = _themeAccents[idx];
                                final col = _parseHex(item.$1, p.lime);
                                final sel = selAccent.toUpperCase() == item.$1.toUpperCase();
                                return GestureDetector(
                                  onTap: () => setSheet(() => selAccent = item.$1),
                                  child: Column(
                                    children: [
                                      AnimatedContainer(
                                        duration: const Duration(milliseconds: 140),
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: col,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: sel ? Colors.white : Colors.transparent, width: 2.3),
                                        ),
                                        child: sel ? Center(child: KodaVectorIcon(KodaIcon.check, size: 15, color: col.computeLuminance() > 0.45 ? Colors.black : Colors.white, strokeWidth: 2.5)) : null,
                                      ),
                                      const SizedBox(height: 4),
                                      Text(item.$2, style: KodaType.caption(sel ? p.text : p.text3, size: 10)),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text('ЦВЕТ МОИХ ПУЗЫРЕЙ', style: KodaType.monoStyle(p.text3, size: 10, weight: FontWeight.w700, spacing: 1.3)),
                          const SizedBox(height: 9),
                          SizedBox(
                            height: 58,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              physics: const BouncingScrollPhysics(),
                              itemCount: _bubbleColors.length,
                              separatorBuilder: (_, __) => const SizedBox(width: 12),
                              itemBuilder: (_, idx) {
                                final bc = _bubbleColors[idx];
                                final sel = myBubbleHex.toUpperCase() == bc.$1.toUpperCase();
                                final swatch = bc.$1.isEmpty ? accCol : _parseHex(bc.$1, accCol);
                                return GestureDetector(
                                  onTap: () => setSheet(() => myBubbleHex = bc.$1),
                                  child: Column(
                                    children: [
                                      AnimatedContainer(
                                        duration: const Duration(milliseconds: 140),
                                        width: 36,
                                        height: 36,
                                        decoration: BoxDecoration(
                                          color: swatch,
                                          shape: BoxShape.circle,
                                          border: Border.all(color: sel ? Colors.white : p.borderHi, width: sel ? 2.3 : 0.8),
                                        ),
                                        child: sel
                                            ? Center(child: KodaVectorIcon(KodaIcon.check, size: 14, color: swatch.computeLuminance() > 0.45 ? Colors.black : Colors.white, strokeWidth: 2.5))
                                            : (bc.$1.isEmpty ? Center(child: KodaVectorIcon(KodaIcon.sparkles, size: 14, color: swatch.computeLuminance() > 0.45 ? Colors.black : Colors.white)) : null),
                                      ),
                                      const SizedBox(height: 4),
                                      Text(bc.$2, style: KodaType.caption(sel ? p.text : p.text3, size: 10)),
                                    ],
                                  ),
                                );
                              },
                            ),
                          ),
                        ],
                        const SizedBox(height: 8),
                      ],
                    ),
                  ),
                ),

                const SizedBox(height: 10),
                KodaTapScale(
                  scale: 0.97,
                  onTap: (saving || uploadingBg)
                      ? null
                      : () async {
                          setSheet(() => saving = true);
                          if (forBoth) {
                            await widget.store.clearLocalChatTheme(widget.friendTgId);
                            final saved = await widget.store.setSharedDmTheme(widget.friendTgId, theme: draftTheme);
                            if (mounted && saved != null) setState(() => _sharedTheme = saved);
                            widget.store.showToast('Общая тема применена для вас обоих');
                          } else {
                            await widget.store.saveLocalChatTheme(widget.friendTgId, draftTheme);
                            if (mounted) setState(() {});
                            widget.store.showToast('Тема применена только для вас');
                          }
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                  child: Container(
                    width: double.infinity,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: accCol, borderRadius: BorderRadius.circular(14)),
                    child: (saving || uploadingBg)
                        ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: onAcc))
                        : Text(forBoth ? 'Применить для нас обоих' : 'Применить только для меня', style: KodaType.title(onAcc, size: 14.5, weight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _compactSlider(
    KodaPalette p,
    String title,
    String valText,
    double value,
    double min,
    double max,
    Color activeCol,
    ValueChanged<double> onChanged, {
    int? divisions,
  }) {
    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: KodaType.caption(p.text2, size: 12, weight: FontWeight.w600)),
            Text(valText, style: KodaType.monoStyle(activeCol, size: 11, weight: FontWeight.w700)),
          ],
        ),
        SizedBox(
          height: 30,
          child: SliderTheme(
            data: SliderTheme.of(context).copyWith(
              trackHeight: 3,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
            ),
            child: Slider(
              value: value.clamp(min, max).toDouble(),
              min: min,
              max: max,
              divisions: divisions,
              activeColor: activeCol,
              inactiveColor: p.surface3,
              onChanged: onChanged,
            ),
          ),
        ),
      ],
    );
  }

  String _summaryForMessage(KodaChatMessage m) {
    if (m.text.isNotEmpty) return m.text;
    if (m.stickerUrl.isNotEmpty) return 'Стикер';
    if (m.gifUrl.isNotEmpty) return 'GIF';
    if (m.voiceUrl.isNotEmpty) return 'Голосовое (${formatDurationSec(m.voiceDuration)})';
    if (m.imageUrl.isNotEmpty) return 'Фотография';
    if (m.track != null) return '${m.track!.primaryArtist} — ${m.track!.title}';
    return 'Сообщение';
  }

  void _showMsgMenu(KodaChatMessage m, bool isMine, Color accent) {
    if (m.isPending) return;
    final p = KodaPalette.of(context);
    final myId = widget.store.profile?.id ?? 0;
    final myActiveKeys = m.reactions.entries.where((e) => e.value.contains(myId)).map((e) => e.key).toSet();
    widget.store.hapticLight();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        padding: EdgeInsets.fromLTRB(18, 12, 18, MediaQuery.of(ctx).padding.bottom + 18),
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(width: 36, height: 4, margin: const EdgeInsets.only(bottom: 14), decoration: BoxDecoration(color: p.borderHi, borderRadius: BorderRadius.circular(999))),
            KodaReactionBar(
              activeKeys: myActiveKeys,
              onSelect: (rxKey) {
                Navigator.of(ctx).pop();
                _toggleReaction(m, rxKey);
              },
            ),
            const SizedBox(height: 10),
            ListTile(
              leading: KodaVectorIcon(KodaIcon.chat, size: 18, color: accent),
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
            if (isMine || widget.store.isAdmin)
              ListTile(
                leading: KodaVectorIcon(KodaIcon.trash, size: 18, color: p.danger),
                title: Text('Удалить сообщение', style: KodaType.title(p.danger, size: 15)),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  _pollEpoch++;
                  setState(() => _messages = _messages.where((x) => x.id != m.id).toList());
                  final updated = await widget.store.deleteDmMessage(widget.friendTgId, m.id);
                  if (updated != null && mounted) {
                    _pollEpoch++;
                    setState(() => _messages = updated);
                  }
                },
              ),
          ],
        ),
      ),
    );
  }

  Duration? _extractMomentDuration(String text) {
    final m = RegExp(r'@(\d{1,2}):(\d{2})').firstMatch(text);
    if (m == null) return null;
    final min = int.tryParse(m.group(1)!) ?? 0;
    final sec = int.tryParse(m.group(2)!) ?? 0;
    final total = min * 60 + sec;
    return total > 0 ? Duration(seconds: total) : null;
  }

  String _fmtTime(int ms) {
    if (ms <= 0) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    return '${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}';
  }

  String _dateHeaderLabel(int ms) {
    if (ms <= 0) return '';
    final dt = DateTime.fromMillisecondsSinceEpoch(ms);
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) return 'Сегодня';
    final yest = now.subtract(const Duration(days: 1));
    if (dt.year == yest.year && dt.month == yest.month && dt.day == yest.day) return 'Вчера';
    const mShort = ['янв', 'фев', 'мар', 'апр', 'май', 'июн', 'июл', 'авг', 'сен', 'окт', 'ноя', 'дек'];
    return '${dt.day} ${mShort[(dt.month - 1).clamp(0, 11).toInt()]}';
  }

  KodaFriend? _findLiveFriend() {
    for (final f in widget.store.friends) {
      if (f.tgId == widget.friendTgId) return f;
    }
    return null;
  }

  Color _resolveBubbleColor(KodaChatTheme theme, Color accent) {
    if (theme.myBubbleHex.isEmpty) return accent;
    return _parseHex(theme.myBubbleHex, accent);
  }

  bool _usesSolidInk(KodaChatTheme theme) => theme.bubbleStyle == 'solid' || theme.bubbleStyle == 'gradient';

  bool _isBrightBubble(Color bubbleColor) => bubbleColor.computeLuminance() > 0.48;

  BoxDecoration _composerDecoration(KodaPalette p, KodaChatTheme theme, Color accent, bool recording, bool cancelArm) {
    final borderCol = recording
        ? (cancelArm ? p.danger : accent)
        : (theme.inputStyle == 'outline' ? accent.withValues(alpha: 0.55) : (theme.inputStyle == 'tinted' ? accent.withValues(alpha: 0.35) : p.borderHi));
    final bgCol = theme.inputStyle == 'outline'
        ? p.bg.withValues(alpha: 0.72)
        : (theme.inputStyle == 'tinted'
            ? Color.lerp(p.surface, accent, p.isLight ? 0.10 : 0.14)!.withValues(alpha: 0.94)
            : p.surface.withValues(alpha: 0.95));
    return BoxDecoration(
      color: bgCol,
      borderRadius: BorderRadius.circular(999),
      border: Border.all(color: borderCol, width: recording ? 1.2 : 0.9),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: p.isLight ? 0.08 : 0.40), blurRadius: 18, offset: const Offset(0, 6))],
    );
  }

  BoxDecoration _bubbleDecoration(KodaPalette p, KodaChatTheme theme, Color accent, {required bool isMine}) {
    final bCol = _resolveBubbleColor(theme, accent);
    final op = theme.bubbleOpacity.clamp(0.35, 1.0).toDouble();
    final r = theme.bubbleRadius;
    final tail = theme.bubbleTail ? (r * 0.28).clamp(4.0, 8.0).toDouble() : r;
    final radius = BorderRadius.only(
      topLeft: Radius.circular(r),
      topRight: Radius.circular(r),
      bottomLeft: Radius.circular(isMine ? r : tail),
      bottomRight: Radius.circular(isMine ? tail : r),
    );
    if (!isMine) {
      if (theme.bubbleStyle == 'outline') {
        return BoxDecoration(
          color: p.bg.withValues(alpha: (op * 0.65).clamp(0.25, 0.85).toDouble()),
          borderRadius: radius,
          border: Border.all(color: p.borderHi, width: 0.95),
        );
      }
      return BoxDecoration(
        color: p.surface.withValues(alpha: op),
        borderRadius: radius,
        border: Border.all(color: p.border, width: 0.8),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: p.isLight ? 0.05 : 0.22), blurRadius: 10, offset: const Offset(0, 4))],
      );
    }
    if (theme.bubbleStyle == 'solid') {
      return BoxDecoration(
        color: bCol.withValues(alpha: op),
        borderRadius: radius,
        boxShadow: [BoxShadow(color: bCol.withValues(alpha: 0.22), blurRadius: 12, offset: const Offset(0, 4))],
      );
    }
    if (theme.bubbleStyle == 'gradient') {
      final second = HSLColor.fromColor(bCol).withHue((HSLColor.fromColor(bCol).hue + 28) % 360).withLightness((HSLColor.fromColor(bCol).lightness * 0.78).clamp(0.18, 0.65).toDouble()).toColor();
      return BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [bCol.withValues(alpha: op), second.withValues(alpha: op)],
        ),
        borderRadius: radius,
        boxShadow: [BoxShadow(color: bCol.withValues(alpha: 0.24), blurRadius: 14, offset: const Offset(0, 5))],
      );
    }
    if (theme.bubbleStyle == 'outline') {
      return BoxDecoration(
        color: p.bg.withValues(alpha: (op * 0.62).clamp(0.22, 0.82).toDouble()),
        borderRadius: radius,
        border: Border.all(color: bCol, width: 1.4),
      );
    }
    if (theme.bubbleStyle == 'dark') {
      return BoxDecoration(
        color: (p.isLight ? p.surface : const Color(0xFF13151B)).withValues(alpha: op),
        borderRadius: radius,
        border: Border.all(color: bCol.withValues(alpha: 0.28), width: 0.8),
        boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.28), blurRadius: 10, offset: const Offset(0, 4))],
      );
    }
    // Default: glass tint
    return BoxDecoration(
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          Color.lerp(p.surface2, bCol, p.isLight ? 0.24 : 0.26)!.withValues(alpha: op),
          Color.lerp(p.surface, bCol, p.isLight ? 0.14 : 0.14)!.withValues(alpha: op),
        ],
      ),
      borderRadius: radius,
      border: Border.all(color: bCol.withValues(alpha: 0.45), width: 0.85),
      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: p.isLight ? 0.05 : 0.25), blurRadius: 10, offset: const Offset(0, 4))],
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final theme = _effectiveTheme();
    final accent = _parseHex(theme.accentHex, p.lime);
    final onAcc = accent.computeLuminance() > 0.45 ? Colors.black : Colors.white;
    final myId = widget.store.profile?.id ?? 0;
    final liveFriend = _findLiveFriend();
    final np = liveFriend?.nowPlaying;
    final isFriendLive = np != null && np.isPlaying && np.isFresh;
    final hasTextOrMedia = _ctrl.text.trim().isNotEmpty || _attachedTrack != null || _pendingPhotoBase64 != null;

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.surface.withValues(alpha: 0.94),
        foregroundColor: p.text,
        elevation: 0,
        leading: KodaTapScale(
          scale: 0.86,
          onTap: () => Navigator.of(context).pop(),
          child: Center(child: KodaVectorIcon(KodaIcon.chevronLeft, size: 22, color: p.text)),
        ),
        titleSpacing: 0,
        title: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () {
            widget.store.hapticLight();
            final targetFriend = liveFriend ??
                KodaFriend(
                  tgId: widget.friendTgId,
                  displayName: widget.friendName,
                  avatarUrl: widget.friendAvatar,
                );
            Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => KodaFriendProfileScreen(initialFriend: targetFriend, store: widget.store),
              ),
            );
          },
          child: Row(
            children: [
              Stack(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: p.surface2,
                      border: Border.all(color: isFriendLive ? accent : p.borderHi, width: isFriendLive ? 1.8 : 0.8),
                    ),
                    child: ClipOval(
                      child: widget.friendAvatar.isNotEmpty
                          ? KodaSmartImage(source: widget.friendAvatar, memCacheWidth: 96)
                          : Center(child: KodaVectorIcon(KodaIcon.profile, size: 18, color: p.text2)),
                    ),
                  ),
                  if (isFriendLive)
                    Positioned(
                      right: 0,
                      bottom: 0,
                      child: Container(width: 11, height: 11, decoration: BoxDecoration(color: accent, shape: BoxShape.circle, border: Border.all(color: p.surface, width: 2))),
                    ),
                ],
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.friendName, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15.5, weight: FontWeight.w700)),
                    if (isFriendLive)
                      Row(
                        children: [
                          KodaMiniWaveBars(playing: true, color: accent, height: 9),
                          const SizedBox(width: 5),
                          Expanded(child: Text('слушает: ${np.artist} — ${np.title}', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(accent, size: 11, weight: FontWeight.w600))),
                        ],
                      )
                    else
                      Text(theme.isShared ? 'общая тема чата' : 'личный чат KODA', style: KodaType.caption(p.text3, size: 11.5)),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          if (isFriendLive)
            Padding(
              padding: const EdgeInsets.only(right: 6),
              child: KodaTapScale(
                scale: 0.88,
                onTap: () => widget.store.playTracks([np.toTrack()], 0, contextLabel: 'Слушает ${widget.friendName}'),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(color: accent.withValues(alpha: 0.16), shape: BoxShape.circle),
                  child: Center(child: KodaVectorIcon(KodaIcon.play, size: 13.5, color: accent)),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: KodaTapScale(
              scale: 0.88,
              onTap: _openThemeSheet,
              child: Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(color: accent.withValues(alpha: 0.14), shape: BoxShape.circle),
                child: Center(child: KodaVectorIcon(KodaIcon.palette, size: 17, color: accent)),
              ),
            ),
          ),
        ],
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          _buildChatWallpaper(p, theme, accent),
          Column(
            children: [
              Expanded(
                child: _loading
                    ? Center(child: CircularProgressIndicator(color: accent))
                    : _messages.isEmpty
                        ? Center(
                            child: Padding(
                              padding: const EdgeInsets.all(28),
                              child: KodaCard(
                                radius: 24,
                                padding: const EdgeInsets.all(22),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(width: 56, height: 56, decoration: BoxDecoration(color: accent.withValues(alpha: 0.14), shape: BoxShape.circle), child: Center(child: KodaVectorIcon(KodaIcon.chat, size: 25, color: accent))),
                                    const SizedBox(height: 14),
                                    Text('Напишите ${widget.friendName}', textAlign: TextAlign.center, style: KodaType.title(p.text, size: 16.5, weight: FontWeight.w700)),
                                    const SizedBox(height: 6),
                                    Text('Отправляйте треки, свои стикеры, GIF, голосовые и фото прямо в KODA.', textAlign: TextAlign.center, style: KodaType.caption(p.text2, size: 13)),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: _scroll,
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                            itemCount: _messages.length,
                            itemBuilder: (_, idx) {
                              final m = _messages[idx];
                              final isMine = myId > 0 && m.senderTgId == myId;
                              final prevLabel = idx > 0 ? _dateHeaderLabel(_messages[idx - 1].createdAtMs) : '';
                              final curLabel = _dateHeaderLabel(m.createdAtMs);
                              final showDateHeader = curLabel.isNotEmpty && curLabel != prevLabel;
                              return Column(
                                children: [
                                  if (showDateHeader)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                        decoration: BoxDecoration(color: p.surface.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(999), border: Border.all(color: p.border, width: 0.6)),
                                        child: Text(curLabel, style: KodaType.caption(p.text3, size: 11, weight: FontWeight.w600)),
                                      ),
                                    ),
                                  _buildMessageItem(p, theme, m, isMine, myId, accent, onAcc),
                                ],
                              );
                            },
                          ),
              ),

              if (_replyingTo != null)
                Container(
                  margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                  padding: const EdgeInsets.fromLTRB(12, 7, 8, 7),
                  decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14), border: Border(left: BorderSide(color: accent, width: 3))),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Ответ · ${_replyingTo!.senderName}', style: KodaType.caption(accent, size: 11.5, weight: FontWeight.w700)),
                            Text(_summaryForMessage(_replyingTo!), maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
                          ],
                        ),
                      ),
                      GestureDetector(onTap: () => setState(() => _replyingTo = null), child: Padding(padding: const EdgeInsets.all(6), child: KodaVectorIcon(KodaIcon.close, size: 15, color: p.text2))),
                    ],
                  ),
                ),

              if (_pendingPhotoDataUrl != null)
                Container(
                  margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                  padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                  decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: accent.withValues(alpha: 0.45), width: 0.9)),
                  child: Row(
                    children: [
                      ClipRRect(borderRadius: BorderRadius.circular(10), child: SizedBox(width: 44, height: 44, child: KodaSmartImage(source: _pendingPhotoDataUrl!, fit: BoxFit.cover))),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Фотография готова', style: KodaType.title(p.text, size: 13.5)),
                            Text('Можно добавить подпись или отправить сразу', style: KodaType.caption(p.text2, size: 11.5)),
                          ],
                        ),
                      ),
                      IconButton(
                        onPressed: () => setState(() {
                          _pendingPhotoDataUrl = null;
                          _pendingPhotoBase64 = null;
                        }),
                        icon: KodaVectorIcon(KodaIcon.close, size: 15, color: p.text2),
                      ),
                    ],
                  ),
                ),

              if (_attachedTrack != null)
                Container(
                  margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                  padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                  decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: accent.withValues(alpha: 0.45), width: 0.9)),
                  child: Row(
                    children: [
                      KodaCoverArt(url: _attachedTrack!.cover, size: 38, radius: 9),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(_attachedTrack!.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5)),
                            Text(_attachedTrack!.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5)),
                          ],
                        ),
                      ),
                      IconButton(onPressed: () => setState(() => _attachedTrack = null), icon: KodaVectorIcon(KodaIcon.close, size: 15, color: p.text2)),
                    ],
                  ),
                ),

              // Telegram Composer with Hold-to-Record Mic + Slide-to-Cancel + Slide-Up-to-Lock!
              Padding(
                padding: EdgeInsets.fromLTRB(12, 4, 12, (_showMediaPanel ? 8 : MediaQuery.of(context).padding.bottom + 12)),
                child: _recordingVoice && _voiceLocked
                    ? Container(
                        padding: const EdgeInsets.fromLTRB(12, 6, 6, 6),
                        decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(999), border: Border.all(color: p.danger.withValues(alpha: 0.60), width: 1.0)),
                        child: Row(
                          children: [
                            Container(width: 10, height: 10, decoration: BoxDecoration(color: p.danger, shape: BoxShape.circle)),
                            const SizedBox(width: 9),
                            Text(formatDurationSec(_recordingSec), style: KodaType.monoStyle(p.text, size: 14, weight: FontWeight.w800)),
                            const SizedBox(width: 8),
                            Expanded(child: Text('Запись зафиксирована', style: KodaType.caption(p.text2, size: 12.5))),
                            GestureDetector(
                              onTap: () => _finishVoiceRecording(discard: true),
                              child: Padding(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), child: Text('Отмена', style: KodaType.caption(p.danger, size: 13, weight: FontWeight.w700))),
                            ),
                            KodaTapScale(
                              scale: 0.88,
                              onTap: () => _finishVoiceRecording(discard: false),
                              child: Container(width: 38, height: 38, decoration: BoxDecoration(color: accent, shape: BoxShape.circle), child: Center(child: KodaVectorIcon(KodaIcon.play, size: 15, color: onAcc))),
                            ),
                          ],
                        ),
                      )
                    : Container(
                        padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
                        decoration: _composerDecoration(p, theme, accent, _recordingVoice, _voiceCancelArm),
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
                                onTap: () => _openAttachSheet(accent),
                                child: Container(width: 36, height: 36, decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle), child: Center(child: KodaVectorIcon(KodaIcon.plus, size: 18, color: accent))),
                              ),
                              const SizedBox(width: 6),
                              KodaTapScale(
                                scale: 0.88,
                                onTap: () {
                                  widget.store.hapticSelection();
                                  if (!_showMediaPanel) _focusNode.unfocus();
                                  setState(() => _showMediaPanel = !_showMediaPanel);
                                },
                                child: Container(
                                  width: 36,
                                  height: 36,
                                  decoration: BoxDecoration(color: _showMediaPanel ? accent.withValues(alpha: 0.22) : p.surface2, shape: BoxShape.circle),
                                  child: Center(child: KodaVectorIcon(KodaIcon.sparkles, size: 16.5, color: _showMediaPanel ? accent : p.text2)),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: _ctrl,
                                  focusNode: _focusNode,
                                  keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                                  onChanged: (_) => setState(() {}),
                                  onSubmitted: (_) => _sendCurrentComposer(),
                                  style: KodaType.body(p.text, size: 14.5),
                                  decoration: InputDecoration(
                                    hintText: 'Сообщение...',
                                    hintStyle: KodaType.caption(p.text3, size: 14),
                                    border: InputBorder.none,
                                    isDense: true,
                                  ),
                                ),
                              ),
                            ],
                            const SizedBox(width: 6),
                            if (hasTextOrMedia && !_recordingVoice)
                              KodaTapScale(
                                scale: 0.88,
                                onTap: _sendCurrentComposer,
                                child: Container(width: 38, height: 38, decoration: BoxDecoration(color: accent, shape: BoxShape.circle), child: Center(child: KodaVectorIcon(KodaIcon.play, size: 15, color: onAcc))),
                              )
                            else
                              GestureDetector(
                                onTap: () => widget.store.showToast('Удерживайте микрофон для записи голосового'),
                                onLongPressStart: (_) => _beginHoldVoiceRecord(),
                                onLongPressMoveUpdate: _updateHoldVoiceDrag,
                                onLongPressEnd: (_) => _endHoldVoiceRecord(),
                                onLongPressCancel: () {
                                  if (_recordingVoice && !_voiceLocked) {
                                    unawaited(_finishVoiceRecording(discard: true));
                                  }
                                },
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 140),
                                  width: _recordingVoice ? 46 : 38,
                                  height: _recordingVoice ? 46 : 38,
                                  decoration: BoxDecoration(
                                    color: _recordingVoice ? (_voiceCancelArm ? p.danger : accent) : accent,
                                    shape: BoxShape.circle,
                                    boxShadow: _recordingVoice ? [BoxShadow(color: (_voiceCancelArm ? p.danger : accent).withValues(alpha: 0.45), blurRadius: 16)] : null,
                                  ),
                                  child: Center(child: KodaVectorIcon(KodaIcon.mic, size: _recordingVoice ? 20 : 17, color: onAcc)),
                                ),
                              ),
                          ],
                        ),
                      ),
              ),

              if (_showMediaPanel)
                SafeArea(
                  top: false,
                  child: KodaMediaPickerPanel(
                    store: widget.store,
                    accent: accent,
                    onSendStickerUrl: (url) {
                      setState(() => _showMediaPanel = false);
                      _appendOptimisticAndSend(stickerUrl: url);
                    },
                    onSendGifUrl: (url) {
                      setState(() => _showMediaPanel = false);
                      _appendOptimisticAndSend(gifUrl: url);
                    },
                  ),
                ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChatWallpaper(KodaPalette p, KodaChatTheme theme, Color accent) {
    if (theme.wallpaper == 'oled') return const SizedBox.shrink();
    if (theme.wallpaper == 'photo' && theme.bgImageUrl.isNotEmpty) {
      Widget img = KodaSmartImage(source: theme.bgImageUrl, fit: BoxFit.cover, memCacheWidth: 800);
      if (theme.bgBlur > 0.5) {
        img = ImageFiltered(imageFilter: ui.ImageFilter.blur(sigmaX: theme.bgBlur, sigmaY: theme.bgBlur), child: img);
      }
      return Positioned.fill(
        child: IgnorePointer(
          child: Stack(
            fit: StackFit.expand,
            children: [
              img,
              Container(color: Colors.black.withValues(alpha: theme.bgDim)),
            ],
          ),
        ),
      );
    }
    if (theme.wallpaper == 'aura') {
      return Positioned.fill(
        child: IgnorePointer(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: RadialGradient(
                center: const Alignment(0.0, -0.35),
                radius: 1.15,
                colors: [accent.withValues(alpha: p.isLight ? 0.14 : 0.22), p.bg],
              ),
            ),
          ),
        ),
      );
    }
    if (theme.wallpaper == 'waves') {
      return Positioned.fill(
        child: IgnorePointer(
          child: CustomPaint(painter: _ChatWavesPainter(color: accent.withValues(alpha: p.isLight ? 0.12 : 0.09))),
        ),
      );
    }
    return Positioned.fill(
      child: IgnorePointer(
        child: CustomPaint(
          painter: _ChatWallpaperPainter(
            dotColor: theme.wallpaper == 'matrix'
                ? accent.withValues(alpha: p.isLight ? 0.11 : 0.085)
                : p.text.withValues(alpha: p.isLight ? 0.045 : 0.035),
            step: theme.wallpaper == 'matrix' ? 16.0 : 22.0,
          ),
        ),
      ),
    );
  }

  Widget _buildMessageItem(KodaPalette p, KodaChatTheme theme, KodaChatMessage m, bool isMine, int myId, Color accent, Color onAcc) {
    // Borderless Custom / Animated Sticker!
    if (m.stickerUrl.isNotEmpty && m.text.isEmpty && m.track == null && m.imageUrl.isEmpty && m.voiceUrl.isEmpty && m.gifUrl.isEmpty) {
      return Align(
        alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
        child: GestureDetector(
          onLongPress: () => _showMsgMenu(m, isMine, accent),
          onDoubleTap: () => _toggleReaction(m, 'heart'),
          child: Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Column(
              crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
              children: [
                SizedBox(
                  width: 154,
                  height: 154,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: KodaSmartImage(source: m.stickerUrl, fit: BoxFit.contain),
                  ),
                ),
                const SizedBox(height: 4),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                  decoration: BoxDecoration(color: p.surface.withValues(alpha: 0.78), borderRadius: BorderRadius.circular(999)),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(_fmtTime(m.createdAtMs), style: KodaType.monoStyle(p.text3, size: 9.5)),
                      if (isMine) ...[
                        const SizedBox(width: 4),
                        KodaVectorIcon(m.isPending ? KodaIcon.clock : KodaIcon.check, size: 10.5, color: m.isPending ? p.text3 : accent, strokeWidth: 2.3),
                      ],
                    ],
                  ),
                ),
                KodaMessageReactionsRow(reactions: m.reactions, myTgId: myId, onToggle: (k) => _toggleReaction(m, k), alignRight: isMine),
              ],
            ),
          ),
        ),
      );
    }

    final momentAt = _extractMomentDuration(m.text);
    final heroTag = 'dm_photo_${m.id}';
    final bCol = _resolveBubbleColor(theme, accent);
    final onBubble = _isBrightBubble(bCol) ? Colors.black : Colors.white;
    final isSolidMine = _usesSolidInk(theme) && isMine;
    final bodyFg = isSolidMine ? onBubble : p.text;
    final metaFg = isSolidMine ? onBubble.withValues(alpha: 0.72) : p.text3;

    return Align(
      alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
      child: GestureDetector(
        onLongPress: () => _showMsgMenu(m, isMine, accent),
        onDoubleTap: () => _toggleReaction(m, 'heart'),
        child: Column(
          crossAxisAlignment: isMine ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Container(
              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.80),
              margin: const EdgeInsets.only(bottom: 3),
              padding: const EdgeInsets.fromLTRB(12, 9, 12, 7),
              decoration: _bubbleDecoration(p, theme, accent, isMine: isMine),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (m.replyToText.isNotEmpty) ...[
                    Container(
                      margin: const EdgeInsets.only(bottom: 7),
                      padding: const EdgeInsets.fromLTRB(9, 5, 9, 5),
                      decoration: BoxDecoration(
                        color: (isSolidMine ? onBubble : accent).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border(left: BorderSide(color: isSolidMine ? onBubble : accent, width: 2.5)),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (m.replyToSender.isNotEmpty)
                            Text(m.replyToSender, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(isSolidMine ? onBubble : accent, size: 11, weight: FontWeight.w700)),
                          Text(m.replyToText, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(bodyFg.withValues(alpha: 0.80), size: 11.5)),
                        ],
                      ),
                    ),
                  ],
                  if (m.gifUrl.isNotEmpty) ...[
                    ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxHeight: 220, minWidth: 180),
                        child: KodaSmartImage(source: m.gifUrl, fit: BoxFit.cover),
                      ),
                    ),
                    if (m.text.isNotEmpty) const SizedBox(height: 6),
                  ],
                  if (m.imageUrl.isNotEmpty) ...[
                    GestureDetector(
                      onTap: () => KodaPhotoViewerScreen.open(
                        context,
                        imageSource: m.imageUrl,
                        senderName: m.senderName,
                        timeLabel: _fmtTime(m.createdAtMs),
                        heroTag: heroTag,
                      ),
                      child: Hero(
                        tag: heroTag,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(14),
                          child: ConstrainedBox(
                            constraints: const BoxConstraints(maxHeight: 240, minWidth: 160),
                            child: KodaSmartImage(source: m.imageUrl, fit: BoxFit.cover, memCacheWidth: 720),
                          ),
                        ),
                      ),
                    ),
                    if (m.text.isNotEmpty || m.track != null) const SizedBox(height: 8),
                  ],
                  if (m.voiceUrl.isNotEmpty) ...[
                    m.voiceUrl == 'pending_voice'
                        ? Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: isSolidMine ? onBubble : accent)),
                              const SizedBox(width: 10),
                              Text('Отправка голосового (${formatDurationSec(m.voiceDuration)})...', style: KodaType.caption(bodyFg, size: 12.5)),
                            ],
                          )
                        : KodaVoiceBubble(
                            store: widget.store,
                            voiceUrl: m.voiceUrl,
                            durationSec: m.voiceDuration,
                            initialTranscript: m.voiceTranscript,
                            accent: isSolidMine ? onBubble : accent,
                            isMine: isMine,
                            friendTgId: widget.friendTgId,
                            msgId: m.id,
                            onTranscriptReady: (txt) {
                              setState(() {
                                _messages = _messages.map((x) => x.id == m.id ? x.copyWith(voiceTranscript: txt) : x).toList();
                              });
                            },
                          ),
                    if (m.text.isNotEmpty) const SizedBox(height: 6),
                  ],
                  if (m.text.isNotEmpty)
                    Text(m.text, style: KodaType.body(bodyFg, size: theme.fontSize)),
                  if (m.track != null) ...[
                    if (m.text.isNotEmpty) const SizedBox(height: 8),
                    KodaTapScale(
                      scale: 0.97,
                      onTap: () => widget.store.playTracks(
                        [m.track!],
                        0,
                        contextLabel: 'Чат · ${widget.friendName}',
                        startAt: momentAt,
                      ),
                      child: Container(
                        padding: const EdgeInsets.all(9),
                        decoration: BoxDecoration(
                          color: p.bg.withValues(alpha: p.isLight ? 0.65 : 0.52),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: p.borderHi, width: 0.7),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            KodaCoverArt(url: m.track!.cover, size: 44, radius: 10, fallbackArtist: m.track!.primaryArtist, fallbackTitle: m.track!.title),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (momentAt != null)
                                    Container(
                                      margin: const EdgeInsets.only(bottom: 2),
                                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
                                      decoration: BoxDecoration(color: accent.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(6)),
                                      child: Text('МОМЕНТ · ${formatDurationSec(momentAt.inSeconds)}', style: KodaType.monoStyle(accent, size: 9, weight: FontWeight.w800)),
                                    ),
                                  Text(m.track!.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5, weight: FontWeight.w700)),
                                  Text(m.track!.primaryArtist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5)),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(width: 34, height: 34, decoration: BoxDecoration(color: accent, shape: BoxShape.circle), child: Center(child: KodaVectorIcon(KodaIcon.play, size: 14, color: onAcc))),
                          ],
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 4),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(_fmtTime(m.createdAtMs), style: KodaType.monoStyle(metaFg, size: 9.5)),
                      if (isMine) ...[
                        const SizedBox(width: 4),
                        KodaVectorIcon(m.isPending ? KodaIcon.clock : KodaIcon.check, size: 11, color: m.isPending ? metaFg : (isSolidMine ? onBubble : accent), strokeWidth: 2.3),
                      ],
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: KodaMessageReactionsRow(
                reactions: m.reactions,
                myTgId: myId,
                onToggle: (k) => _toggleReaction(m, k),
                alignRight: isMine,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ChatWallpaperPainter extends CustomPainter {
  final Color dotColor;
  final double step;
  const _ChatWallpaperPainter({required this.dotColor, this.step = 22.0});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = dotColor;
    for (double y = 10; y < size.height; y += step) {
      for (double x = 10; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), step < 18 ? 1.4 : 1.15, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ChatWallpaperPainter old) => old.dotColor != dotColor || old.step != step;
}

class _ChatWavesPainter extends CustomPainter {
  final Color color;
  const _ChatWavesPainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.25;
    for (int row = 0; row < 12; row++) {
      final baseY = (size.height / 11) * row;
      final path = Path();
      for (double x = 0; x <= size.width; x += 14) {
        final y = baseY + math.sin((x / size.width) * math.pi * 3.0 + row * 0.7) * 14.0;
        if (x == 0) {
          path.moveTo(x, y);
        } else {
          path.lineTo(x, y);
        }
      }
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _ChatWavesPainter old) => old.color != color;
}
