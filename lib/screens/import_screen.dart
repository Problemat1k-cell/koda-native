import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../state/app_state.dart';

class ImportScreen extends StatefulWidget {
  final KodaAppState appState;
  const ImportScreen({super.key, required this.appState});

  @override
  State<ImportScreen> createState() => _ImportScreenState();
}

class _ImportScreenState extends State<ImportScreen> {
  bool _toLikes = false;
  String _mode = 'url';
  final TextEditingController _urlCtrl = TextEditingController();
  final TextEditingController _loginCtrl = TextEditingController();
  final TextEditingController _textCtrl = TextEditingController();
  final TextEditingController _plNameCtrl = TextEditingController(text: 'Импорт KODA');

  bool _busy = false;
  String _status = '';
  String? _error;
  List<Map<String, dynamic>> _ymPlaylists = [];

  @override
  void dispose() {
    _urlCtrl.dispose();
    _loginCtrl.dispose();
    _textCtrl.dispose();
    _plNameCtrl.dispose();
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
    final res = await widget.appState.api.importByUrl(url);
    if (!mounted) return;
    if (!res.ok || res.tracks.isEmpty) {
      setState(() {
        _busy = false;
        _status = '';
        _error = res.error ?? 'Не удалось загрузить треки';
      });
      return;
    }
    await widget.appState.importTracksToApp(
      title: res.title,
      source: res.platform,
      tracks: res.tracks,
      toLikes: forceLikes ?? _toLikes,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = 'Готово! Перенесено: ${pluralTracksRu(res.tracks.length)}';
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
      _status = 'Ищем открытые плейлисты в Яндекс Музыке...';
    });
    final res = await widget.appState.api.lookupYandexUser(_loginCtrl.text);
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = '';
      if (res.ok && res.playlists.isNotEmpty) {
        _ymPlaylists = res.playlists;
      } else {
        _error = res.error ?? 'Плейлисты не найдены';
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
      _status = 'Ищем треки (${lines.length} строк)...';
    });
    final matched = await widget.appState.api.matchTextLinesToTracks(lines);
    if (!mounted) return;
    if (matched.isEmpty) {
      setState(() {
        _busy = false;
        _status = '';
        _error = 'Не удалось распознать треки. Пишите в формате «Артист - Название».';
      });
      return;
    }
    await widget.appState.importTracksToApp(
      title: _plNameCtrl.text.trim().isEmpty ? 'Импорт списком' : _plNameCtrl.text.trim(),
      source: 'Текст',
      tracks: matched,
      toLikes: _toLikes,
    );
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = 'Готово! Добавлено ${pluralTracksRu(matched.length)}';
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
        elevation: 0,
        title: Text('Перенос музыки', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 8, 18, 48),
        children: [
          Container(
            padding: const EdgeInsets.all(3),
            decoration: BoxDecoration(
              color: p.text.withValues(alpha: 0.07),
              borderRadius: BorderRadius.circular(13),
            ),
            child: Row(
              children: [
                _segBtn(p, 'В новый плейлист', !_toLikes, () => setState(() => _toLikes = false)),
                _segBtn(p, 'В «Мне нравится»', _toLikes, () => setState(() => _toLikes = true)),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _modeChip(p, 'url', 'По ссылке'),
                const SizedBox(width: 8),
                _modeChip(p, 'ym_user', 'Яндекс по логину'),
                const SizedBox(width: 8),
                _modeChip(p, 'text', 'Списком текста'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (_mode == 'url')
            _card(
              p,
              'ЯНДЕКС МУЗЫКА, SPOTIFY, APPLE MUSIC',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Вставьте ссылку на открытый плейлист, альбом или «Мне нравится» (поддерживаются ya.cc и music.yandex.ru).',
                    style: TextStyle(fontSize: 13, color: p.text2, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  _input(p, _urlCtrl, 'https://music.yandex.ru/playlists/...'),
                  const SizedBox(height: 12),
                  _primaryBtn(p, 'Загрузить по ссылке', _busy ? null : () => _importUrl(_urlCtrl.text)),
                ],
              ),
            )
          else if (_mode == 'ym_user') ...[
            _card(
              p,
              'ЯНДЕКС МУЗЫКА ПО ЛОГИНУ',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Введите логин Яндекса (часть до @yandex.ru) или ссылку на профиль — покажем ваши открытые плейлисты и «Мне нравится».',
                    style: TextStyle(fontSize: 13, color: p.text2, height: 1.4),
                  ),
                  const SizedBox(height: 12),
                  _input(p, _loginCtrl, 'Например: egor.bakharev'),
                  const SizedBox(height: 12),
                  _primaryBtn(p, 'Найти мои плейлисты', _busy ? null : _lookupYmUser),
                ],
              ),
            ),
            if (_ymPlaylists.isNotEmpty) ...[
              const SizedBox(height: 12),
              ..._ymPlaylists.map((pl) {
                final title = (pl['title'] ?? 'Плейлист').toString();
                final cnt = (pl['trackCount'] is num) ? (pl['trackCount'] as num).toInt() : 0;
                final url = (pl['url'] ?? '').toString();
                final isLikes = pl['isLikes'] == true;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Container(
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: p.surface,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(title, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.text)),
                              if (cnt > 0) Text(pluralTracksRu(cnt), style: TextStyle(fontSize: 12, color: p.text2)),
                            ],
                          ),
                        ),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: p.lime,
                            foregroundColor: Colors.black,
                            shape: const StadiumBorder(),
                          ),
                          onPressed: _busy || url.isEmpty ? null : () => _importUrl(url, forceLikes: isLikes ? true : null),
                          child: const Text('Перенести', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5)),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ] else
            _card(
              p,
              'УМНЫЙ ИМПОРТ СПИСКОМ',
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Работает даже для закрытых плейлистов: вставьте строки вида «Артист - Название» (каждый трек с новой строки).',
                    style: TextStyle(fontSize: 13, color: p.text2, height: 1.4),
                  ),
                  if (!_toLikes) ...[
                    const SizedBox(height: 10),
                    _input(p, _plNameCtrl, 'Название нового плейлиста'),
                  ],
                  const SizedBox(height: 10),
                  _input(p, _textCtrl, 'Скриптонит - Это любовь\nKai Angel - andy warhol\n...', maxLines: 6),
                  const SizedBox(height: 12),
                  _primaryBtn(p, 'Распознать и перенести', _busy ? null : _importText),
                ],
              ),
            ),
          if (_busy || _status.isNotEmpty) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.lime.withValues(alpha: 0.3)),
              ),
              child: Row(
                children: [
                  if (_busy) ...[
                    SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2.2, color: p.lime)),
                    const SizedBox(width: 12),
                  ],
                  Expanded(child: Text(_status, style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.text))),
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
              child: Text(_error!, style: TextStyle(fontSize: 13, color: p.danger, height: 1.4)),
            ),
          ],
        ],
      ),
    );
  }

  Widget _segBtn(KodaPalette p, String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? (p.isLight ? Colors.white : const Color(0xFF2C2C32)) : Colors.transparent,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Text(label, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: active ? p.text : p.text2)),
        ),
      ),
    );
  }

  Widget _modeChip(KodaPalette p, String id, String label) {
    final on = _mode == id;
    return GestureDetector(
      onTap: () => setState(() {
        _mode = id;
        _error = null;
      }),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: on ? p.text : p.surface2,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: on ? p.text : p.border),
        ),
        child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: on ? p.bg : p.text2)),
      ),
    );
  }

  Widget _card(KodaPalette p, String lbl, Widget child) {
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
          Text(lbl, style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: p.lime)),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _input(KodaPalette p, TextEditingController ctrl, String hint, {int maxLines = 1}) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      style: TextStyle(color: p.text, fontSize: 14.5),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: TextStyle(color: p.text3),
        filled: true,
        fillColor: p.surface2,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
      ),
    );
  }

  Widget _primaryBtn(KodaPalette p, String label, VoidCallback? onTap) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: p.text,
          foregroundColor: p.bg,
          minimumSize: const Size(double.infinity, 48),
          padding: const EdgeInsets.symmetric(vertical: 13, horizontal: 16),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        onPressed: onTap,
        child: Text(label, style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14.5)),
      ),
    );
  }
}
