import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../state/koda_store.dart';

class KodaImportScreen extends StatefulWidget {
  final KodaStore store;
  const KodaImportScreen({super.key, required this.store});

  @override
  State<KodaImportScreen> createState() => _KodaImportScreenState();
}

class _KodaImportScreenState extends State<KodaImportScreen> {
  bool _toLikes = false;
  String _mode = 'url'; // 'url' | 'ym_user' | 'text'
  final _urlCtrl = TextEditingController();
  final _loginCtrl = TextEditingController();
  final _textCtrl = TextEditingController();
  final _nameCtrl = TextEditingController(text: 'Импорт KODA');

  bool _busy = false;
  String _status = '';
  String? _error;
  List<Map<String, dynamic>> _ymPlaylists = [];

  @override
  void dispose() {
    _urlCtrl.dispose();
    _loginCtrl.dispose();
    _textCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _importUrl(String url, {bool? forceLikes}) async {
    if (url.trim().isEmpty) {
      setState(() => _error = 'Вставьте ссылку на плейлист или альбом');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _status = 'Читаем плейлист с площадки...';
    });
    final res = await widget.store.api.importByUrl(url);
    if (!mounted) return;
    if (!res.ok || res.tracks.isEmpty) {
      setState(() {
        _busy = false;
        _status = '';
        _error = res.error ?? 'Не удалось загрузить треки';
      });
      return;
    }
    await widget.store.importTracksToApp(
      title: res.title,
      source: res.platform,
      tracks: res.tracks,
      toLikes: forceLikes ?? _toLikes,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = 'Готово · перенесено ${pluralTracksRu(res.tracks.length)}';
    });
    _urlCtrl.clear();
  }

  Future<void> _lookupYmUser() async {
    if (_loginCtrl.text.trim().isEmpty) {
      setState(() => _error = 'Введите логин Яндекса (часть до @yandex.ru)');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _ymPlaylists = [];
      _status = 'Ищем открытые плейлисты...';
    });
    final res = await widget.store.api.lookupYandexUser(_loginCtrl.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = '';
      if (res.ok && res.playlists.isNotEmpty) {
        _ymPlaylists = res.playlists;
      } else {
        _error = res.error ?? 'Открытые плейлисты не найдены';
      }
    });
  }

  Future<void> _importText() async {
    final lines = _textCtrl.text.split('\n').where((l) => l.trim().isNotEmpty).toList();
    if (lines.isEmpty) {
      setState(() => _error = 'Вставьте список треков (каждый с новой строки)');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
      _status = 'Распознаём треки (${lines.length})...';
    });
    final matched = await widget.store.api.matchTextLinesToTracks(lines);
    if (!mounted) return;
    if (matched.isEmpty) {
      setState(() {
        _busy = false;
        _status = '';
        _error = 'Треки не распознаны. Используйте формат «Артист - Название».';
      });
      return;
    }
    await widget.store.importTracksToApp(
      title: _nameCtrl.text.trim().isEmpty ? 'Импорт списком' : _nameCtrl.text.trim(),
      source: 'Список',
      tracks: matched,
      toLikes: _toLikes,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = 'Готово · добавлено ${pluralTracksRu(matched.length)}';
    });
    _textCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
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
        title: Text('Перенос музыки', style: KodaType.title(p.text, size: 18, weight: FontWeight.w700)),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 48),
        children: [
          // Destination segmented switch
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: p.border, width: 0.8),
            ),
            child: Row(
              children: [
                _segBtn(p, 'В новый плейлист', !_toLikes, () => setState(() => _toLikes = false)),
                _segBtn(p, 'В любимые', _toLikes, () => setState(() => _toLikes = true)),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Source mode pills
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            child: Row(
              children: [
                KodaPill(label: 'По ссылке', active: _mode == 'url', onTap: () => setState(() { _mode = 'url'; _error = null; })),
                const SizedBox(width: 8),
                KodaPill(label: 'Яндекс по логину', active: _mode == 'ym_user', onTap: () => setState(() { _mode = 'ym_user'; _error = null; })),
                const SizedBox(width: 8),
                KodaPill(label: 'Списком текста', active: _mode == 'text', onTap: () => setState(() { _mode = 'text'; _error = null; })),
              ],
            ),
          ),
          const SizedBox(height: 16),

          if (_mode == 'url')
            KodaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Яндекс Музыка · Spotify · VK · SoundCloud', style: KodaType.caption(p.liveAccent, size: 11.5, weight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(
                    'Вставьте ссылку на открытый плейлист, альбом или «Мне нравится» (поддерживаются короткие ссылки ya.cc).',
                    style: KodaType.body(p.text2, size: 13.5),
                  ),
                  const SizedBox(height: 14),
                  _field(p, _urlCtrl, 'https://music.yandex.ru/playlists/...'),
                  const SizedBox(height: 12),
                  _cta(p, 'Загрузить по ссылке', _busy ? null : () => _importUrl(_urlCtrl.text)),
                ],
              ),
            )
          else if (_mode == 'ym_user') ...[
            KodaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Яндекс Музыка по логину', style: KodaType.caption(p.liveAccent, size: 11.5, weight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(
                    'Введите логин Яндекса (часть до @yandex.ru) — покажем все открытые плейлисты и «Мне нравится».',
                    style: KodaType.body(p.text2, size: 13.5),
                  ),
                  const SizedBox(height: 14),
                  _field(p, _loginCtrl, 'Логин или ссылка на профиль'),
                  const SizedBox(height: 12),
                  _cta(p, 'Найти плейлисты', _busy ? null : _lookupYmUser),
                ],
              ),
            ),
            if (_ymPlaylists.isNotEmpty) ...[
              const SizedBox(height: 14),
              ..._ymPlaylists.map((pl) {
                final title = (pl['title'] ?? 'Плейлист').toString();
                final cnt = (pl['trackCount'] is num) ? (pl['trackCount'] as num).toInt() : 0;
                final url = (pl['url'] ?? '').toString();
                final isLikes = pl['isLikes'] == true;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: KodaCard(
                    padding: const EdgeInsets.all(14),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: KodaType.title(p.text, size: 15)),
                              if (cnt > 0) Text(pluralTracksRu(cnt), style: KodaType.caption(p.text2, size: 12)),
                            ],
                          ),
                        ),
                        KodaPill(
                          label: 'Перенести',
                          active: true,
                          height: 34,
                          onTap: _busy || url.isEmpty ? null : () => _importUrl(url, forceLikes: isLikes ? true : null),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ] else
            KodaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Умный импорт списком', style: KodaType.caption(p.liveAccent, size: 11.5, weight: FontWeight.w700)),
                  const SizedBox(height: 8),
                  Text(
                    'Работает даже для закрытых плейлистов: вставьте строки вида «Артист - Название».',
                    style: KodaType.body(p.text2, size: 13.5),
                  ),
                  if (!_toLikes) ...[
                    const SizedBox(height: 12),
                    _field(p, _nameCtrl, 'Название нового плейлиста'),
                  ],
                  const SizedBox(height: 10),
                  _field(p, _textCtrl, 'Скриптонит - Это любовь\nKai Angel - andy warhol\n...', maxLines: 6),
                  const SizedBox(height: 12),
                  _cta(p, 'Распознать и перенести', _busy ? null : _importText),
                ],
              ),
            ),

          if (_busy || _status.isNotEmpty) ...[
            const SizedBox(height: 14),
            KodaCard(
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  if (_busy) ...[
                    SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2, color: p.liveAccent)),
                    const SizedBox(width: 12),
                  ],
                  Expanded(child: Text(_status, style: KodaType.title(p.text, size: 13.5))),
                ],
              ),
            ),
          ],

          if (_error != null) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.danger.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.danger.withValues(alpha: 0.35)),
              ),
              child: Text(_error!, style: KodaType.body(p.danger, size: 13)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _segBtn(KodaPalette p, String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: KodaTapScale(
        scale: 0.96,
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? p.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            style: TextStyle(
              fontFamily: KodaType.display,
              fontSize: 13,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              color: active ? p.onAccent : p.text2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(KodaPalette p, TextEditingController ctrl, String hint, {int maxLines = 1}) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      style: KodaType.body(p.text),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: KodaType.body(p.text3),
        filled: true,
        fillColor: p.surface2,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _cta(KodaPalette p, String label, VoidCallback? onTap) {
    return KodaTapScale(
      scale: 0.97,
      onTap: onTap,
      child: Container(
        width: double.infinity,
        height: 48,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: onTap == null ? p.surface3 : p.accent,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Text(label, style: KodaType.title(onTap == null ? p.text3 : p.onAccent, size: 14.5, weight: FontWeight.w700)),
      ),
    );
  }
}
