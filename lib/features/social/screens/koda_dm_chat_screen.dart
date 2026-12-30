import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../widgets/koda_track_picker_sheet.dart';

/// KODA v6.3 Private Direct Messages with Friends (Text + Track + Audio-Capsule Moment `@mm:ss`)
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
    if (hadMore && _scroll.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
        }
      });
    }
  }

  Future<void> _send() async {
    if (_sending) return;
    final text = _ctrl.text.trim();
    final track = _attachedTrack;
    if (text.isEmpty && track == null) return;
    setState(() => _sending = true);
    final updated = await widget.store.sendDmMessage(widget.friendTgId, text: text, track: track);
    if (!mounted) return;
    setState(() {
      _sending = false;
      if (updated != null) {
        _messages = updated;
        _ctrl.clear();
        _attachedTrack = null;
      }
    });
    if (updated != null && _scroll.hasClients) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) {
          _scroll.animateTo(_scroll.position.maxScrollExtent, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
        }
      });
    }
  }

  Future<void> _pickTrack() async {
    final chosen = await showKodaTrackPickerSheet(context, widget.store);
    if (chosen != null && mounted) setState(() => _attachedTrack = chosen);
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

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final myId = widget.store.profile?.id ?? 0;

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
        title: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(shape: BoxShape.circle, color: p.surface2, border: Border.all(color: p.borderHi, width: 0.8)),
              child: ClipOval(
                child: widget.friendAvatar.isNotEmpty
                    ? KodaSmartImage(source: widget.friendAvatar, memCacheWidth: 96)
                    : Center(child: KodaVectorIcon(KodaIcon.profile, size: 17, color: p.text2)),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(widget.friendName, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15.5, weight: FontWeight.w700)),
                  Text('Личный чат KODA', style: KodaType.caption(p.text3, size: 11)),
                ],
              ),
            ),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? Center(child: CircularProgressIndicator(color: p.lime))
                : _messages.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(28),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 54,
                                height: 54,
                                decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle),
                                child: Center(child: KodaVectorIcon(KodaIcon.chat, size: 24, color: p.lime)),
                              ),
                              const SizedBox(height: 12),
                              Text('Начните диалог с ${widget.friendName}', textAlign: TextAlign.center, style: KodaType.title(p.text, size: 16)),
                              const SizedBox(height: 5),
                              Text('Отправьте сообщение или поделитесь любимым треком кнопкой ноты внизу.', textAlign: TextAlign.center, style: KodaType.caption(p.text2, size: 13)),
                            ],
                          ),
                        ),
                      )
                    : ListView.builder(
                        controller: _scroll,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(16, 10, 16, 12),
                        itemCount: _messages.length,
                        itemBuilder: (_, idx) {
                          final m = _messages[idx];
                          final isMine = myId > 0 && m.senderTgId == myId;
                          final momentAt = _extractMomentDuration(m.text);
                          return Align(
                            alignment: isMine ? Alignment.centerRight : Alignment.centerLeft,
                            child: Container(
                              constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
                              margin: const EdgeInsets.only(bottom: 10),
                              padding: const EdgeInsets.fromLTRB(13, 10, 13, 9),
                              decoration: BoxDecoration(
                                color: isMine ? p.lime.withValues(alpha: 0.18) : p.surface,
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(18),
                                  topRight: const Radius.circular(18),
                                  bottomLeft: Radius.circular(isMine ? 18 : 6),
                                  bottomRight: Radius.circular(isMine ? 6 : 18),
                                ),
                                border: Border.all(
                                  color: isMine ? p.lime.withValues(alpha: 0.42) : p.border,
                                  width: 0.8,
                                ),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  if (m.text.isNotEmpty)
                                    Text(m.text, style: KodaType.body(p.text, size: 14)),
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
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: p.surface2,
                                          borderRadius: BorderRadius.circular(13),
                                          border: Border.all(color: p.borderHi, width: 0.7),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            KodaCoverArt(url: m.track!.cover, size: 40, radius: 8, fallbackArtist: m.track!.primaryArtist, fallbackTitle: m.track!.title),
                                            const SizedBox(width: 9),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment: CrossAxisAlignment.start,
                                                children: [
                                                  if (momentAt != null)
                                                    Text('МОМЕНТ · ${formatDurationSec(momentAt.inSeconds)}', style: KodaType.monoStyle(p.lime, size: 9, weight: FontWeight.w800)),
                                                  Text(m.track!.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5)),
                                                  Text(m.track!.primaryArtist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5)),
                                                ],
                                              ),
                                            ),
                                            const SizedBox(width: 6),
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
                                  const SizedBox(height: 4),
                                  Align(
                                    alignment: Alignment.centerRight,
                                    child: Text(_fmtTime(m.createdAtMs), style: KodaType.monoStyle(p.text3, size: 9.5)),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
          ),
          if (_attachedTrack != null)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              padding: const EdgeInsets.fromLTRB(10, 8, 8, 8),
              decoration: BoxDecoration(
                color: p.surface2,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: p.lime.withValues(alpha: 0.45), width: 0.8),
              ),
              child: Row(
                children: [
                  KodaCoverArt(url: _attachedTrack!.cover, size: 36, radius: 8),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(_attachedTrack!.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13)),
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
          Container(
            padding: EdgeInsets.fromLTRB(14, 8, 14, MediaQuery.of(context).padding.bottom + 12),
            decoration: BoxDecoration(color: p.surface, border: Border(top: BorderSide(color: p.border, width: 0.7))),
            child: Row(
              children: [
                KodaTapScale(
                  scale: 0.88,
                  onTap: _pickTrack,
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
                      controller: _ctrl,
                      keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                      onSubmitted: (_) => _send(),
                      style: KodaType.body(p.text, size: 14),
                      decoration: InputDecoration(
                        hintText: 'Сообщение...',
                        hintStyle: KodaType.caption(p.text3, size: 13.5),
                        border: InputBorder.none,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                KodaTapScale(
                  scale: 0.88,
                  onTap: _sending ? null : _send,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle),
                    child: Center(
                      child: _sending
                          ? SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: p.onLime))
                          : KodaVectorIcon(KodaIcon.play, size: 16, color: p.onLime),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
