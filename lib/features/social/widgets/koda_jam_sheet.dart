import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../core/ui/koda_wave_ribbon.dart';
import '../../../state/koda_store.dart';

class KodaJamSheet extends StatefulWidget {
  final KodaStore store;
  final String? initialFriendName;
  final int? initialFriendTgId;

  const KodaJamSheet({
    super.key,
    required this.store,
    this.initialFriendName,
    this.initialFriendTgId,
  });

  @override
  State<KodaJamSheet> createState() => _KodaJamSheetState();
}

class _KodaJamSheetState extends State<KodaJamSheet> {
  final TextEditingController _codeCtrl = TextEditingController();
  final TextEditingController _titleCtrl = TextEditingController();
  bool _isPublicDraft = false; // Private by default!
  int _maxMembersDraft = 8;
  bool _busy = false;
  String? _error;

  static const _pulsePalette = [
    ('#C5FB06', Color(0xFFC5FB06), 'Лайм'),
    ('#A78BFA', Color(0xFFA78BFA), 'Неон'),
    ('#FB7185', Color(0xFFFB7185), 'Огонь'),
    ('#38BDF8', Color(0xFF38BDF8), 'Волна'),
  ];

  @override
  void initState() {
    super.initState();
    _titleCtrl.text = widget.initialFriendName != null ? 'Jam с ${widget.initialFriendName}' : 'Ночной эфир';
  }

  @override
  void dispose() {
    _codeCtrl.dispose();
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _startNew() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final title = _titleCtrl.text.trim().isEmpty ? null : _titleCtrl.text.trim();
    final res = await widget.store.startJam(title: title, isPublic: _isPublicDraft, maxMembers: _maxMembersDraft);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = res.error;
    });
  }

  Future<void> _joinByCode() async {
    final code = _codeCtrl.text.trim().toUpperCase();
    if (code.length < 4) {
      setState(() => _error = 'Введите 6-символьный код комнаты Jam');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await widget.store.joinJam(code: code);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = res.error;
    });
  }

  Future<void> _joinFriendActive() async {
    if (widget.initialFriendTgId == null) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final res = await widget.store.joinJam(hostTgId: widget.initialFriendTgId);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = res.error;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom + MediaQuery.of(context).padding.bottom;

    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final jam = widget.store.activeJam;
        return Container(
          padding: EdgeInsets.fromLTRB(20, 14, 20, 22 + bottomInset),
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
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(color: p.borderHi, borderRadius: BorderRadius.circular(999)),
                  ),
                ),
                Row(
                  children: [
                    KodaVectorIcon(KodaIcon.rooms, size: 20, color: p.lime),
                    const SizedBox(width: 9),
                    Text('Совместный эфир (Jam)', style: KodaType.title(p.text, size: 17.5, weight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  jam != null
                      ? 'Синхронизация активна — треки, пауза, перемотка и цветовые импульсы общие для всех.'
                      : 'По умолчанию эфир приватный (вход только по коду). При желании можно открыть его для всех в Сообществе.',
                  style: KodaType.body(p.text2, size: 13),
                ),
                const SizedBox(height: 16),

                if (jam != null) ...[
                  KodaCard(
                    radius: 18,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            KodaMiniWaveBars(playing: widget.store.isPlaying, color: p.lime, height: 12),
                            const SizedBox(width: 8),
                            Text('КОД КОМНАТЫ', style: KodaType.monoStyle(p.text3, size: 10.5, weight: FontWeight.w700, spacing: 1.4)),
                            const Spacer(),
                            Text('${jam.members.length}/${jam.maxMembers} в эфире', style: KodaType.caption(p.lime, size: 12, weight: FontWeight.w700)),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Text(jam.code, style: KodaType.monoStyle(p.text, size: 28, weight: FontWeight.w700, spacing: 5)),
                            const Spacer(),
                            KodaPill(
                              label: 'Копировать',
                              icon: KodaIcon.share,
                              height: 34,
                              active: true,
                              limeActive: true,
                              onTap: () {
                                Clipboard.setData(ClipboardData(text: jam.code));
                                widget.store.hapticLight();
                                widget.store.showToast('Код Jam ${jam.code} скопирован');
                              },
                            ),
                          ],
                        ),
                        if (widget.store.isJamHost) ...[
                          const SizedBox(height: 12),
                          Divider(height: 1, color: p.border),
                          const SizedBox(height: 8),
                          Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text('Показывать всем в Сообществе', style: KodaType.title(p.text, size: 13.5)),
                                    Text(
                                      jam.isPublic ? 'Виден в разделе Эфиры' : 'Скрыт — вход только по коду',
                                      style: KodaType.caption(p.text3, size: 11.5),
                                    ),
                                  ],
                                ),
                              ),
                              CupertinoSwitch(
                                value: jam.isPublic,
                                activeTrackColor: p.lime,
                                onChanged: (v) => widget.store.setJamPublic(v),
                              ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 12),
                        Divider(height: 1, color: p.border),
                        const SizedBox(height: 10),
                        Text('ПОСЛАТЬ ИМПУЛЬС-ВОЛНУ', style: KodaType.monoStyle(p.text3, size: 10, weight: FontWeight.w700, spacing: 1.3)),
                        const SizedBox(height: 8),
                        Row(
                          children: _pulsePalette.map((item) {
                            final (hex, col, label) = item;
                            return Expanded(
                              child: Padding(
                                padding: const EdgeInsets.only(right: 6),
                                child: KodaTapScale(
                                  scale: 0.92,
                                  onTap: () => widget.store.sendJamReaction(colorHex: hex),
                                  child: Container(
                                    height: 34,
                                    alignment: Alignment.center,
                                    decoration: BoxDecoration(
                                      color: col.withValues(alpha: 0.16),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(color: col.withValues(alpha: 0.50), width: 0.9),
                                    ),
                                    child: Text(label, style: KodaType.caption(col, size: 11.5, weight: FontWeight.w700)),
                                  ),
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                        if (jam.members.isNotEmpty) ...[
                          const SizedBox(height: 12),
                          Divider(height: 1, color: p.border),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            children: jam.members.map((m) {
                              return Container(
                                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: p.surface2,
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: p.border),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (m.avatarUrl.startsWith('http'))
                                      Padding(
                                        padding: const EdgeInsets.only(right: 6),
                                        child: ClipOval(
                                          child: SizedBox(width: 18, height: 18, child: KodaSmartImage(source: m.avatarUrl, memCacheWidth: 64)),
                                        ),
                                      ),
                                    Text(m.name, style: KodaType.caption(p.text, size: 12, weight: FontWeight.w600)),
                                  ],
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  KodaTapScale(
                    scale: 0.97,
                    onTap: () async {
                      await widget.store.leaveJam();
                      if (context.mounted) Navigator.of(context).pop();
                    },
                    child: Container(
                      width: double.infinity,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.danger.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.danger.withValues(alpha: 0.35)),
                      ),
                      child: Text(
                        widget.store.isJamHost ? 'Завершить эфир Jam' : 'Покинуть Jam',
                        style: KodaType.title(p.danger, size: 14, weight: FontWeight.w700),
                      ),
                    ),
                  ),
                ] else ...[
                  TextField(
                    controller: _titleCtrl,
                    keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                    style: KodaType.body(p.text, size: 14.5),
                    decoration: InputDecoration(
                      hintText: 'Название эфира...',
                      hintStyle: KodaType.caption(p.text3, size: 13.5),
                      filled: true,
                      fillColor: p.surface2,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
                    ),
                  ),
                  const SizedBox(height: 12),
                  KodaCard(
                    radius: 16,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Показывать всем в Сообществе', style: KodaType.title(p.text, size: 13.5)),
                              Text(
                                _isPublicDraft ? 'Любой сможет найти эфир во вкладке Эфиры' : 'Выкл — вход строго по 6-значному коду',
                                style: KodaType.caption(p.text3, size: 11.5),
                              ),
                            ],
                          ),
                        ),
                        CupertinoSwitch(
                          value: _isPublicDraft,
                          activeTrackColor: p.lime,
                          onChanged: (v) => setState(() => _isPublicDraft = v),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [4, 8, 16].map((n) {
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: KodaPill(
                          label: '$n мест',
                          height: 32,
                          active: _maxMembersDraft == n,
                          limeActive: true,
                          onTap: () => setState(() => _maxMembersDraft = n),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 14),
                  KodaTapScale(
                    scale: 0.97,
                    onTap: _busy ? null : _startNew,
                    child: Container(
                      width: double.infinity,
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(14)),
                      child: _busy
                          ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent))
                          : Text('Создать комнату Jam', style: KodaType.title(p.onAccent, size: 14.5, weight: FontWeight.w700)),
                    ),
                  ),
                  if (widget.initialFriendTgId != null) ...[
                    const SizedBox(height: 10),
                    KodaTapScale(
                      scale: 0.97,
                      onTap: _busy ? null : _joinFriendActive,
                      child: Container(
                        width: double.infinity,
                        height: 46,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.surface2,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: p.borderHi),
                        ),
                        child: Text(
                          'Подключиться к эфиру ${widget.initialFriendName ?? 'друга'}',
                          style: KodaType.caption(p.text, size: 13.5, weight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _codeCtrl,
                          textCapitalization: TextCapitalization.characters,
                          keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                          maxLength: 6,
                          style: KodaType.monoStyle(p.text, size: 16, weight: FontWeight.w700, spacing: 3),
                          decoration: InputDecoration(
                            counterText: '',
                            hintText: 'Код Jam (например A7K9P2)',
                            hintStyle: KodaType.caption(p.text3, size: 13),
                            filled: true,
                            fillColor: p.surface2,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      KodaTapScale(
                        scale: 0.94,
                        onTap: _busy ? null : _joinByCode,
                        child: Container(
                          height: 46,
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(color: p.lime, borderRadius: BorderRadius.circular(13)),
                          child: Text('Войти', style: KodaType.title(p.onLime, size: 13.5, weight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                  if (_error != null) ...[
                    const SizedBox(height: 8),
                    Text(_error!, style: KodaType.caption(p.danger, size: 12.5)),
                  ],
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
