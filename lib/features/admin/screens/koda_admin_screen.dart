import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../state/koda_store.dart';

class KodaAdminScreen extends StatefulWidget {
  final KodaStore store;
  const KodaAdminScreen({super.key, required this.store});

  @override
  State<KodaAdminScreen> createState() => _KodaAdminScreenState();
}

class _KodaAdminScreenState extends State<KodaAdminScreen> {
  bool _loading = true;
  Map<String, dynamic>? _data;

  bool _maintenance = false;
  bool _autoApprove = false;
  final _titleCtrl = TextEditingController();
  final _msgCtrl = TextEditingController();
  final _etaCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    _msgCtrl.dispose();
    _etaCtrl.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    final res = await widget.store.fetchAdminDashboard();
    if (!mounted) return;
    if (res != null) {
      final cfg = res['system_config'] is Map ? Map<String, dynamic>.from(res['system_config'] as Map) : <String, dynamic>{};
      _maintenance = cfg['maintenance'] == true;
      _autoApprove = cfg['auto_approve_tracks'] == true;
      _titleCtrl.text = (cfg['maintenance_title'] ?? 'Технические работы').toString();
      _msgCtrl.text = (cfg['maintenance_message'] ?? 'Обновляем серверы KODA. Скоро вернёмся!').toString();
      _etaCtrl.text = (cfg['maintenance_eta'] ?? '').toString();
    }
    setState(() {
      _loading = false;
      _data = res;
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final stats = _data?['stats'] is Map ? Map<String, dynamic>.from(_data!['stats'] as Map) : <String, dynamic>{};
    final apps = _data?['artist_applications'] is List ? _data!['artist_applications'] as List : const [];
    final rels = _data?['releases'] is List ? _data!['releases'] as List : const [];
    final tgId = widget.store.profile?.id ?? 0;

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
        title: Text('Панель управления', style: KodaType.title(p.text, size: 18, weight: FontWeight.w700)),
        actions: [
          IconButton(
            onPressed: _load,
            icon: KodaVectorIcon(KodaIcon.refresh, size: 18, color: p.liveAccent),
          ),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: p.accent))
          : ListView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 56),
              children: [
                // Diagnostics & Telegram ID Card
                KodaCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Telegram ID', style: KodaType.caption(p.text3, size: 11.5)),
                            const SizedBox(height: 2),
                            Text(
                              tgId > 0 ? '$tgId${widget.store.isAdmin ? ' · Администратор' : ''}' : 'Не авторизован',
                              style: KodaType.tabular(p.text, size: 13.5, weight: FontWeight.w600),
                            ),
                          ],
                        ),
                      ),
                      if (tgId > 0)
                        KodaPill(
                          label: 'Копировать',
                          height: 32,
                          onTap: () {
                            Clipboard.setData(ClipboardData(text: '$tgId'));
                            widget.store.showToast('Telegram ID скопирован');
                          },
                        ),
                    ],
                  ),
                ),

                if (_data == null) ...[
                  const SizedBox(height: 20),
                  KodaCard(
                    child: Text(
                      'Доступ к модерации и техработам открыт только для администратора KODA.',
                      style: KodaType.body(p.text2, size: 13.5),
                    ),
                  ),
                ] else ...[
                  const SizedBox(height: 14),
                  KodaCard(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Row(
                      children: [
                        _stat(p, '${stats['total_users'] ?? 0}', 'Юзеры'),
                        _stat(p, '${stats['pending_artists'] ?? 0}', 'Заявки'),
                        _stat(p, '${stats['pending_tracks'] ?? 0}', 'Треки'),
                        _stat(p, '${stats['approved_tracks'] ?? 0}', 'Релизы'),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),

                  KodaCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Техработы и модерация', style: KodaType.title(p.text, size: 15.5, weight: FontWeight.w700)),
                        const SizedBox(height: 12),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text('Режим техработ', style: KodaType.title(p.text, size: 14.5))),
                            Transform.scale(
                              scale: 0.85,
                              child: CupertinoSwitch(value: _maintenance, activeTrackColor: p.danger, onChanged: (v) => setState(() => _maintenance = v)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(child: Text('Авто-одобрение треков', style: KodaType.title(p.text, size: 14.5))),
                            Transform.scale(
                              scale: 0.85,
                              child: CupertinoSwitch(value: _autoApprove, activeTrackColor: p.liveAccent, onChanged: (v) => setState(() => _autoApprove = v)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        _field(p, _titleCtrl, 'Заголовок техработ'),
                        const SizedBox(height: 8),
                        _field(p, _msgCtrl, 'Сообщение пользователям', maxLines: 2),
                        const SizedBox(height: 8),
                        _field(p, _etaCtrl, 'Время окончания (например: 15 мин)'),
                        const SizedBox(height: 12),
                        KodaTapScale(
                          scale: 0.97,
                          onTap: () => widget.store.adminSetMaintenance(
                            maintenance: _maintenance,
                            title: _titleCtrl.text,
                            message: _msgCtrl.text,
                            eta: _etaCtrl.text,
                            autoApproveTracks: _autoApprove,
                          ),
                          child: Container(
                            width: double.infinity,
                            height: 46,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(13)),
                            child: Text('Сохранить параметры', style: KodaType.title(p.onAccent, size: 14, weight: FontWeight.w700)),
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (apps.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    KodaSectionHeader(title: 'Заявки артистов · ${apps.length}'),
                    const SizedBox(height: 10),
                    ...apps.whereType<Map>().map((a) {
                      final tid = (a['tg_id'] is num) ? (a['tg_id'] as num).toInt() : 0;
                      final status = (a['status'] ?? 'pending').toString();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: KodaCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${a['stage_name'] ?? a['display_name']} · $status', style: KodaType.title(p.text)),
                              const SizedBox(height: 2),
                              Text('${a['genre'] ?? ''} · ${a['social_link'] ?? ''}', style: KodaType.caption(p.text2, size: 12)),
                              const SizedBox(height: 12),
                              Row(
                                children: [
                                  Expanded(
                                    child: KodaPill(
                                      label: 'Одобрить',
                                      active: true,
                                      height: 36,
                                      onTap: () async {
                                        await widget.store.adminReviewArtist(tid, 'approved');
                                        _load();
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Expanded(
                                    child: KodaPill(
                                      label: 'Отклонить',
                                      height: 36,
                                      onTap: () async {
                                        await widget.store.adminReviewArtist(tid, 'rejected');
                                        _load();
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],

                  if (rels.isNotEmpty) ...[
                    const SizedBox(height: 20),
                    KodaSectionHeader(title: 'Релизы треков · ${rels.length}'),
                    const SizedBox(height: 10),
                    ...rels.whereType<Map>().map((r) {
                      final id = (r['id'] ?? '').toString();
                      final status = (r['status'] ?? 'pending').toString();
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: KodaCard(
                          padding: const EdgeInsets.all(14),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('${r['title']} — ${r['artist']}', style: KodaType.title(p.text)),
                              Text('Статус: $status', style: KodaType.caption(p.text2, size: 12)),
                              const SizedBox(height: 10),
                              Row(
                                children: [
                                  Expanded(
                                    child: KodaPill(
                                      label: 'Одобрить',
                                      active: true,
                                      height: 36,
                                      onTap: () async {
                                        await widget.store.adminReviewTrack(id, 'approved');
                                        _load();
                                      },
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  KodaPill(
                                    label: 'Удалить',
                                    height: 36,
                                    onTap: () async {
                                      await widget.store.adminReviewTrack(id, 'delete');
                                      _load();
                                    },
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    }),
                  ],
                ],
              ],
            ),
    );
  }

  Widget _stat(KodaPalette p, String val, String lbl) {
    return Expanded(
      child: Column(
        children: [
          Text(val, style: KodaType.tabular(p.text, size: 17, weight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(lbl, style: KodaType.caption(p.text2, size: 11)),
        ],
      ),
    );
  }

  Widget _field(KodaPalette p, TextEditingController ctrl, String hint, {int maxLines = 1}) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      style: KodaType.body(p.text, size: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: KodaType.body(p.text3, size: 14),
        filled: true,
        fillColor: p.surface2,
        contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }
}
