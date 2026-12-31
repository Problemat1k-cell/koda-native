import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../core/ui/koda_wave_ribbon.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../widgets/koda_track_picker_sheet.dart';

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
  final ScrollController _scroll = ScrollController();
  Timer? _pollTimer;
  List<KodaChatMessage> _messages = const [];
  bool _loading = true;
  bool _sending = false;
  KodaTrack? _attachedTrack;
  KodaChatMessage? _replyingTo;

  @override
  void initState() {
    super.initState();
    _attachedTrack = widget.initialAttachedTrack;
    if (widget.initialDraftText != null) _ctrl.text = widget.initialDraftText!;
    _loadMessages();
    _pollTimer = Timer.periodic(const Duration(seconds: 3), (_) => _loadMessages(silent: true));
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _ctrl.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _loadMessages({bool silent = false}) async {
    if (!silent) setState(() => _loading = true);
    final list = await widget.store.fetchDmMessages(widget.friendTgId);
    if (!mounted) return;
    final hadMore = list.length > _messages.length;
    setState(() {
      _loading = false;
      _messages = list;
    });
    if (hadMore) _scrollToBottom();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 240), curve: Curves.easeOut);
      }
    });
  }

  Future<void> _send() async {
    if (_sending) return;
    final text = _ctrl.text.trim();
    final track = _attachedTrack;
    if (text.isEmpty && track == null) return;
    final rep = _replyingTo;
    setState(() => _sending = true);
    final updated = await widget.store.sendDmMessage(
      widget.friendTgId,
      text: text,
      track: track,
      replyToSender: rep?.senderName ?? '',
      replyToText: rep == null ? '' : (rep.text.isNotEmpty ? rep.text : (rep.track != null ? '${rep.track!.primaryArtist} — ${rep.track!.title}' : '')),
    );
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (updated != null) {
        _messages = updated;
        _ctrl.clear();
        _attachedTrack = null;
        _replyingTo = null;
      }
    });
    if (updated != null) _scrollToBottom();
  }

  Future<void> _pickTrack() async {
    final chosen = await showKodaTrackPickerSheet(context, widget.store);
    if (chosen != null && mounted) setState(() => _attachedTrack = chosen);
  }

  void _showMsgMenu(KodaChatMessage m, bool isMine) {
    final p = KodaPalette.of(context);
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
            if (isMine || widget.store.isAdmin)
              ListTile(
                leading: KodaVectorIcon(KodaIcon.trash, size: 18, color: p.danger),
                title: Text('Удалить сообщение', style: KodaType.title(p.danger, size: 15)),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final updated = await widget.store.deleteDmMessage(widget.friendTgId, m.id);
                  if (updated != null && mounted) {
                    setState(() => _messages = updated);
                    widget.store.showToast('Удалено');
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

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final myId = widget.store.profile?.id ?? 0;
    final liveFriend = _findLiveFriend();
    final np = liveFriend?.nowPlaying;
    final isFriendLive = np != null && np.isPlaying && np.isFresh;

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
          onTap: isFriendLive
              ? () => widget.store.playTracks([np.toTrack()], 0, contextLabel: 'Слушает ${widget.friendName}')
              : null,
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
                      border: Border.all(color: isFriendLive ? p.lime : p.borderHi, width: isFriendLive ? 1.8 : 0.8),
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
                      child: Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle, border: Border.all(color: p.surface, width: 2)),
                      ),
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
                          KodaMiniWaveBars(playing: true, color: p.lime, height: 9),
                          const SizedBox(width: 5),
                          Expanded(
                            child: Text('слушает: ${np.artist} — ${np.title}', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.lime, size: 11, weight: FontWeight.w600)),
                          ),
                        ],
                      )
                    else
                      Text('личный чат KODA', style: KodaType.caption(p.text3, size: 11.5)),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
      body: Stack(
        fit: StackFit.expand,
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: CustomPaint(painter: _ChatWallpaperPainter(dotColor: p.text.withValues(alpha: p.isLight ? 0.045 : 0.035))),
            ),
          ),
          Column(
            children: [
              Expanded(
                child: _loading
                    ? Center(child: CircularProgressIndicator(color: p.lime))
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
                                    Container(
                                      width: 56,
                                      height: 56,
                                      decoration: BoxDecoration(color: p.lime.withValues(alpha: 0.14), shape: BoxShape.circle),
                                      child: Center(child: KodaVectorIcon(KodaIcon.chat, size: 25, color: p.lime)),
                                    ),
                                    const SizedBox(height: 14),
                                    Text('Напишите ${widget.friendName}', textAlign: TextAlign.center, style: KodaType.title(p.text, size: 16.5, weight: FontWeight.w700)),
                                    const SizedBox(height: 6),
                                    Text('Делитесь любимыми треками, моментами и обсуждайте музыку прямо в KODA.', textAlign: TextAlign.center, style: KodaType.caption(p.text2, size: 13)),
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
                              final momentAt = _extractMomentDuration(m.text);

                              return Column(
                                children: [
                                  if (showDateHeader)
                                    Padding(
                                      padding: const EdgeInsets.symmetric(vertical: 10),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                                        decoration: BoxDecoration(
                                          color: p.surface.withValues(alpha: 0.85),
                                          borderRadius: BorderRadius.circular(999),
                                          border: Border.all(color: p.border, width: 0.6),
                                        ),
                                        child: Text(curLabel, style: KodaType.caption(p.text3, size: 11, weight: FontWeight.w600)),
                                      ),
                                    ),
                                  Align(
                                    alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
                                    child: GestureDetector(
                                      onLongPress: () => _showMsgMenu(m, isMine),
                                      child: Container(
                                        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.80),
                                        margin: const EdgeInsets.only(bottom: 7),
                                        padding: const EdgeInsets.fromLTRB(13, 9, 12, 7),
                                        decoration: BoxDecoration(
                                          gradient: isMine
                                              ? LinearGradient(
                                                  begin: Alignment.topLeft,
                                                  end: Alignment.bottomRight,
                                                  colors: [
                                                    Color.lerp(p.surface2, p.lime, p.isLight ? 0.24 : 0.22)!,
                                                    Color.lerp(p.surface, p.lime, p.isLight ? 0.14 : 0.12)!,
                                                  ],
                                                )
                                              : null,
                                          color: isMine ? null : p.surface,
                                          borderRadius: BorderRadius.only(
                                            topLeft: const Radius.circular(20),
                                            topRight: const Radius.circular(20),
                                            bottomLeft: Radius.circular(isMine ? 20 : 6),
                                            bottomRight: Radius.circular(isMine ? 6 : 20),
                                          ),
                                          border: Border.all(color: isMine ? p.lime.withValues(alpha: 0.36) : p.border, width: 0.8),
                                          boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: p.isLight ? 0.05 : 0.25), blurRadius: 10, offset: const Offset(0, 4))],
                                        ),
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            if (m.replyToText.isNotEmpty) ...[
                                              Container(
                                                margin: const EdgeInsets.only(bottom: 7),
                                                padding: const EdgeInsets.fromLTRB(9, 5, 9, 5),
                                                decoration: BoxDecoration(
                                                  color: (isMine ? p.lime : p.text).withValues(alpha: 0.09),
                                                  borderRadius: BorderRadius.circular(10),
                                                  border: Border(left: BorderSide(color: p.lime, width: 2.5)),
                                                ),
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    if (m.replyToSender.isNotEmpty)
                                                      Text(m.replyToSender, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.lime, size: 11, weight: FontWeight.w700)),
                                                    Text(m.replyToText, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5)),
                                                  ],
                                                ),
                                              ),
                                            ],
                                            if (m.text.isNotEmpty)
                                              Text(m.text, style: KodaType.body(p.text, size: 14.5)),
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
                                                                decoration: BoxDecoration(color: p.lime.withValues(alpha: 0.18), borderRadius: BorderRadius.circular(6)),
                                                                child: Text('МОМЕНТ · ${formatDurationSec(momentAt.inSeconds)}', style: KodaType.monoStyle(p.lime, size: 9, weight: FontWeight.w800)),
                                                              ),
                                                            Text(m.track!.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5, weight: FontWeight.w700)),
                                                            Text(m.track!.primaryArtist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5)),
                                                          ],
                                                        ),
                                                      ),
                                                      const SizedBox(width: 8),
                                                      Container(
                                                        width: 34,
                                                        height: 34,
                                                        decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle),
                                                        child: Center(child: KodaVectorIcon(KodaIcon.play, size: 14, color: p.onLime)),
                                                      ),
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
                                                Text(_fmtTime(m.createdAtMs), style: KodaType.monoStyle(p.text3, size: 9.5)),
                                                if (isMine) ...[
                                                  const SizedBox(width: 4),
                                                  KodaVectorIcon(KodaIcon.check, size: 11, color: p.lime, strokeWidth: 2.3),
                                                ],
                                              ],
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ),
                                ],
                              );
                            },
                          ),
              ),
              if (_replyingTo != null)
                Container(
                  margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                  padding: const EdgeInsets.fromLTRB(12, 7, 8, 7),
                  decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14), border: Border(left: BorderSide(color: p.lime, width: 3))),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Ответ · ${_replyingTo!.senderName}', style: KodaType.caption(p.lime, size: 11.5, weight: FontWeight.w700)),
                            Text(
                              _replyingTo!.text.isNotEmpty
                                  ? _replyingTo!.text
                                  : (_replyingTo!.track != null ? '${_replyingTo!.track!.primaryArtist} — ${_replyingTo!.track!.title}' : 'Сообщение'),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: KodaType.caption(p.text2, size: 12),
                            ),
                          ],
                        ),
                      ),
                      GestureDetector(
                        onTap: () => setState(() => _replyingTo = null),
                        child: Padding(padding: const EdgeInsets.all(6), child: KodaVectorIcon(KodaIcon.close, size: 15, color: p.text2)),
                      ),
                    ],
                  ),
                ),
              if (_attachedTrack != null)
                Container(
                  margin: const EdgeInsets.fromLTRB(14, 0, 14, 6),
                  padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
                  decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(16), border: Border.all(color: p.lime.withValues(alpha: 0.45), width: 0.9)),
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
                      IconButton(
                        onPressed: () => setState(() => _attachedTrack = null),
                        icon: KodaVectorIcon(KodaIcon.close, size: 15, color: p.text2),
                      ),
                    ],
                  ),
                ),
              Padding(
                padding: EdgeInsets.fromLTRB(14, 4, 14, MediaQuery.of(context).padding.bottom + 12),
                child: Container(
                  padding: const EdgeInsets.fromLTRB(6, 5, 6, 5),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.borderHi, width: 0.85),
                    boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: p.isLight ? 0.08 : 0.40), blurRadius: 18, offset: const Offset(0, 6))],
                  ),
                  child: Row(
                    children: [
                      KodaTapScale(
                        scale: 0.88,
                        onTap: _pickTrack,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle),
                          child: Center(child: KodaVectorIcon(KodaIcon.musicNote, size: 17.5, color: p.lime)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: TextField(
                          controller: _ctrl,
                          keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                          onSubmitted: (_) => _send(),
                          style: KodaType.body(p.text, size: 14.5),
                          decoration: InputDecoration(
                            hintText: 'Сообщение...',
                            hintStyle: KodaType.caption(p.text3, size: 14),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      KodaTapScale(
                        scale: 0.88,
                        onTap: _sending ? null : _send,
                        child: Container(
                          width: 38,
                          height: 38,
                          decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle),
                          child: Center(
                            child: _sending
                                ? SizedBox(width: 15, height: 15, child: CircularProgressIndicator(strokeWidth: 2, color: p.onLime))
                                : KodaVectorIcon(KodaIcon.play, size: 15, color: p.onLime),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _ChatWallpaperPainter extends CustomPainter {
  final Color dotColor;
  const _ChatWallpaperPainter({required this.dotColor});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = dotColor;
    const step = 22.0;
    for (double y = 10; y < size.height; y += step) {
      for (double x = 10; x < size.width; x += step) {
        canvas.drawCircle(Offset(x, y), 1.15, paint);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ChatWallpaperPainter old) => old.dotColor != dotColor;
}
