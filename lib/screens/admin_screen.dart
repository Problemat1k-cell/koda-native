import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../state/app_state.dart';

class AdminScreen extends StatefulWidget {
  final KodaAppState appState;
  const AdminScreen({super.key, required this.appState});

  @override
  State<AdminScreen> createState() => _AdminScreenState();
}

class _AdminScreenState extends State<AdminScreen> {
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
    final res = await widget.appState.fetchAdminDashboard();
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

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.bg,
        foregroundColor: p.text,
        elevation: 0,
        title: Text('Админ-панель', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        actions: [
          IconButton(onPressed: _load, icon: Icon(CupertinoIcons.refresh, size: 19, color: p.lime)),
        ],
      ),
      body: _loading
          ? Center(child: CircularProgressIndicator(color: p.lime))
          : _data == null
              ? Center(child: Text('Нет доступа или ошибка загрузки', style: TextStyle(color: p.text2)))
              : ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 56),
                  children: [
                    // Live Stats
                    Container(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: p.border),
                      ),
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

                    // Maintenance & Auto-approve
                    _card(
                      p,
                      'ТЕХРАБОТЫ И МОДЕРАЦИЯ',
                      Column(
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(child: Text('Режим техработ', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.text))),
                              CupertinoSwitch(value: _maintenance, activeTrackColor: p.danger, onChanged: (v) => setState(() => _maintenance = v)),
                            ],
                          ),
                          const SizedBox(height: 6),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Expanded(child: Text('Авто-одобрение треков', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.text))),
                              CupertinoSwitch(value: _autoApprove, activeTrackColor: p.lime, onChanged: (v) => setState(() => _autoApprove = v)),
                            ],
                          ),
                          const SizedBox(height: 10),
                          _inp(p, _titleCtrl, 'Заголовок техработ'),
                          const SizedBox(height: 8),
                          _inp(p, _msgCtrl, 'Сообщение для пользователей', maxLines: 2),
                          const SizedBox(height: 8),
                          _inp(p, _etaCtrl, 'Время окончания (например: 15 мин)'),
                          const SizedBox(height: 12),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: p.text,
                                foregroundColor: p.bg,
                                minimumSize: const Size(double.infinity, 46),
                                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                              ),
                              onPressed: () async {
                                await widget.appState.adminSetMaintenance(
                                  maintenance: _maintenance,
                                  title: _titleCtrl.text,
                                  message: _msgCtrl.text,
                                  eta: _etaCtrl.text,
                                  autoApproveTracks: _autoApprove,
                                );
                              },
                              child: const Text('Сохранить параметры', style: TextStyle(fontWeight: FontWeight.w700)),
                            ),
                          ),
                        ],
                      ),
                    ),

                    if (apps.isNotEmpty) ...[
                      const SizedBox(height: 16),
                      Text('Заявки артистов (${apps.length})', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.text)),
                      const SizedBox(height: 8),
                      ...apps.whereType<Map>().map((a) {
                        final tid = (a['tg_id'] is num) ? (a['tg_id'] as num).toInt() : 0;
                        final status = (a['status'] ?? 'pending').toString();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: p.surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: p.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${a['stage_name'] ?? a['display_name']} ($status)', style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                                Text('${a['genre'] ?? ''} • ${a['social_link'] ?? ''}', style: TextStyle(fontSize: 12, color: p.text2)),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton(
                                        style: ElevatedButton.styleFrom(backgroundColor: p.lime, foregroundColor: Colors.black),
                                        onPressed: () async {
                                          await widget.appState.adminReviewArtist(tid, 'approved');
                                          _load();
                                        },
                                        child: const Text('Одобрить', style: TextStyle(fontWeight: FontWeight.w700)),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton(
                                        style: OutlinedButton.styleFrom(side: BorderSide(color: p.danger)),
                                        onPressed: () async {
                                          await widget.appState.adminReviewArtist(tid, 'rejected');
                                          _load();
                                        },
                                        child: Text('Отклонить', style: TextStyle(color: p.danger)),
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
                      const SizedBox(height: 16),
                      Text('Релизы треков (${rels.length})', style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: p.text)),
                      const SizedBox(height: 8),
                      ...rels.whereType<Map>().map((r) {
                        final id = (r['id'] ?? '').toString();
                        final status = (r['status'] ?? 'pending').toString();
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              color: p.surface,
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(color: p.border),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('${r['title']} — ${r['artist']}', style: TextStyle(fontWeight: FontWeight.w700, color: p.text)),
                                Text('Статус: $status', style: TextStyle(fontSize: 12, color: p.text2)),
                                const SizedBox(height: 10),
                                Row(
                                  children: [
                                    Expanded(
                                      child: ElevatedButton(
                                        style: ElevatedButton.styleFrom(backgroundColor: p.lime, foregroundColor: Colors.black),
                                        onPressed: () async {
                                          await widget.appState.adminReviewTrack(id, 'approved');
                                          _load();
                                        },
                                        child: const Text('Одобрить', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                                      ),
                                    ),
                                    const SizedBox(width: 6),
                                    OutlinedButton(
                                      style: OutlinedButton.styleFrom(side: BorderSide(color: p.danger)),
                                      onPressed: () async {
                                        await widget.appState.adminReviewTrack(id, 'delete');
                                        _load();
                                      },
                                      child: Text('Удалить', style: TextStyle(color: p.danger, fontSize: 12.5)),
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
                ),
    );
  }

  Widget _stat(KodaPalette p, String val, String lbl) {
    return Expanded(
      child: Column(
        children: [
          Text(val, style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
          Text(lbl, style: TextStyle(fontSize: 11, color: p.text2)),
        ],
      ),
    );
  }

  Widget _card(KodaPalette p, String label, Widget child) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.2, color: p.lime)),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }

  Widget _inp(KodaPalette p, TextEditingController c, String hint, {int maxLines = 1}) {
    return TextField(
      controller: c,
      maxLines: maxLines,
      style: TextStyle(color: p.text, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: p.text3),
        filled: true,
        fillColor: p.surface2,
        contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
      ),
    );
  }
}
