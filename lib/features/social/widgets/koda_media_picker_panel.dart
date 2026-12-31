import 'dart:async';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';

class _BuiltInSticker {
  final String code;
  final String tags;
  const _BuiltInSticker(this.code, this.tags);

  String get animatedUrl => 'https://fonts.gstatic.com/s/e/notoemoji/latest/$code/512.gif';
  String get staticUrl => 'https://fonts.gstatic.com/s/e/notoemoji/latest/$code/512.png';
}

class KodaMediaPickerPanel extends StatefulWidget {
  final KodaStore store;
  final Color accent;
  final ValueChanged<String> onSendStickerUrl;
  final ValueChanged<String> onSendGifUrl;

  const KodaMediaPickerPanel({
    super.key,
    required this.store,
    required this.accent,
    required this.onSendStickerUrl,
    required this.onSendGifUrl,
  });

  @override
  State<KodaMediaPickerPanel> createState() => _KodaMediaPickerPanelState();
}

class _KodaMediaPickerPanelState extends State<KodaMediaPickerPanel> {
  static const List<_BuiltInSticker> _builtInStickers = [
    _BuiltInSticker('1f525', 'огонь fire имба топ хайп горячо'),
    _BuiltInSticker('2764_fe0f', 'сердце любовь heart love лайк'),
    _BuiltInSticker('1f602', 'смех хаха лол lol смешно угар'),
    _BuiltInSticker('1f923', 'ржу хахах угар смех rofl'),
    _BuiltInSticker('1f62d', 'плачу слезы грусть cry sad'),
    _BuiltInSticker('1f60e', 'крутой очки cool вайб swag'),
    _BuiltInSticker('1f929', 'звезды восторг вау star wow'),
    _BuiltInSticker('1f60d', 'влюблен сердце love мило'),
    _BuiltInSticker('1f631', 'шок ужас ого omg shock'),
    _BuiltInSticker('1f92f', 'взрыв мозга шок mindblown'),
    _BuiltInSticker('1f480', 'череп умер хаха skull dead'),
    _BuiltInSticker('1f47b', 'призрак бу ghost ночь'),
    _BuiltInSticker('1f608', 'чертик хитрый devil злой'),
    _BuiltInSticker('1f97a', 'милый прошу пожалуйста please'),
    _BuiltInSticker('1f60f', 'ухмылка хитрый smirk'),
    _BuiltInSticker('1f634', 'сон сплю спать ночь sleep'),
    _BuiltInSticker('1f973', 'праздник вечеринка party ура'),
    _BuiltInSticker('1f618', 'поцелуй чмок kiss love'),
    _BuiltInSticker('1f914', 'думаю хм think вопрос'),
    _BuiltInSticker('1f643', 'перевернутый окей upside'),
    _BuiltInSticker('1f621', 'злой бесит angry mad'),
    _BuiltInSticker('1f976', 'холодно лед cold freeze'),
    _BuiltInSticker('1f975', 'жарко огонь hot'),
    _BuiltInSticker('1f921', 'клоун clown рофл'),
    _BuiltInSticker('1f44d', 'лайк ок круто like thumbsup'),
    _BuiltInSticker('1f44f', 'аплодисменты браво clap'),
    _BuiltInSticker('1f64f', 'спасибо пожалуйста pray'),
    _BuiltInSticker('1f44b', 'привет хай пока wave hi'),
    _BuiltInSticker('1f91d', 'рукопожатие бро deal'),
    _BuiltInSticker('1f4aa', 'сила мощь strong'),
    _BuiltInSticker('1f3b5', 'музыка нота трек music vibe'),
    _BuiltInSticker('1f3a7', 'наушники звук музыка headphones'),
    _BuiltInSticker('1f4af', '100 сто процентов топ'),
    _BuiltInSticker('2728', 'искры магия вайб sparkles'),
    _BuiltInSticker('26a1', 'молния энергия bolt'),
    _BuiltInSticker('1f451', 'корона король легенда crown'),
    _BuiltInSticker('1f431', 'кот котик мяу cat'),
    _BuiltInSticker('1f436', 'собака пес dog'),
    _BuiltInSticker('1f98b', 'бабочка красиво butterfly'),
    _BuiltInSticker('1f319', 'луна ночь чилл moon night'),
  ];

  final TextEditingController _searchCtrl = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  Timer? _deb;

  int _tab = 0; // 0 = Анимация, 1 = Стикеры, 2 = GIF, 3 = Мои
  bool _loadingGifs = false;
  bool _uploadingSticker = false;
  List<KodaCustomSticker> _myStickers = const [];
  List<KodaGifItem> _gifs = const [];

  @override
  void initState() {
    super.initState();
    _loadMyStickers();
    _loadGifs('');
  }

  @override
  void dispose() {
    _deb?.cancel();
    _searchCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadMyStickers() async {
    final list = await widget.store.fetchCustomStickers();
    if (mounted) setState(() => _myStickers = list);
  }

  Future<void> _loadGifs(String query) async {
    if (mounted) setState(() => _loadingGifs = true);
    final list = await widget.store.searchChatMedia(query: query, stickers: false);
    if (!mounted) return;
    setState(() {
      _loadingGifs = false;
      _gifs = list;
    });
  }

  void _onSearchChanged(String val) {
    setState(() {});
    _deb?.cancel();
    if (_tab == 2) {
      _deb = Timer(const Duration(milliseconds: 300), () => _loadGifs(val.trim()));
    }
  }

  List<_BuiltInSticker> _filteredBuiltIns() {
    final q = _searchCtrl.text.trim().toLowerCase();
    if (q.isEmpty) return _builtInStickers;
    return _builtInStickers.where((s) => s.tags.contains(q)).toList();
  }

  Future<void> _uploadMySticker() async {
    if (_uploadingSticker) return;
    try {
      final x = await _picker.pickImage(source: ImageSource.gallery);
      if (x == null || !mounted) return;
      setState(() => _uploadingSticker = true);
      final bytes = await x.readAsBytes();
      final nameLow = x.name.toLowerCase();
      final ext = nameLow.endsWith('.gif')
          ? 'gif'
          : (nameLow.endsWith('.webp') ? 'webp' : (nameLow.endsWith('.png') ? 'png' : 'jpg'));
      final b64 = base64Encode(bytes);
      final up = await widget.store.uploadChatMedia(kind: ext == 'gif' ? 'gif' : 'sticker', base64Data: b64, ext: ext);
      if (!mounted) return;
      if (up.url == null) {
        setState(() => _uploadingSticker = false);
        widget.store.showToast(up.error ?? 'Не удалось загрузить стикер');
        return;
      }
      final updated = await widget.store.addCustomSticker(up.url!, isAnimated: ext == 'gif' || ext == 'webp');
      if (!mounted) return;
      setState(() {
        _uploadingSticker = false;
        if (updated != null) _myStickers = updated;
      });
      widget.store.showToast('Стикер добавлен в «Мои»');
    } catch (_) {
      if (mounted) setState(() => _uploadingSticker = false);
      widget.store.showToast('Не удалось выбрать стикер');
    }
  }

  Future<void> _saveToMyPack(String url, {required bool animated}) async {
    widget.store.hapticMedium();
    final updated = await widget.store.addCustomSticker(url, isAnimated: animated);
    if (mounted && updated != null) {
      setState(() => _myStickers = updated);
      widget.store.showToast('Сохранено в «Мои»');
    }
  }

  Future<void> _deleteMySticker(KodaCustomSticker st) async {
    widget.store.hapticLight();
    final updated = await widget.store.deleteCustomSticker(st.id);
    if (mounted && updated != null) {
      setState(() => _myStickers = updated);
      widget.store.showToast('Стикер удалён');
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final onAcc = widget.accent.computeLuminance() > 0.45 ? Colors.black : Colors.white;

    return Container(
      height: 312,
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.borderHi, width: 0.85)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _tabChip(p, 'Анимация', 0, onAcc),
                  const SizedBox(width: 6),
                  _tabChip(p, 'Стикеры', 1, onAcc),
                  const SizedBox(width: 6),
                  _tabChip(p, 'GIF', 2, onAcc),
                  const SizedBox(width: 6),
                  _tabChip(p, 'Мои (${_myStickers.length})', 3, onAcc),
                  if (_tab == 3) ...[
                    const SizedBox(width: 8),
                    KodaTapScale(
                      scale: 0.92,
                      onTap: _uploadingSticker ? null : _uploadMySticker,
                      child: Container(
                        height: 30,
                        padding: const EdgeInsets.symmetric(horizontal: 11),
                        decoration: BoxDecoration(color: widget.accent, borderRadius: BorderRadius.circular(999)),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            if (_uploadingSticker)
                              SizedBox(width: 12, height: 12, child: CircularProgressIndicator(strokeWidth: 1.8, color: onAcc))
                            else
                              KodaVectorIcon(KodaIcon.plus, size: 13, color: onAcc),
                            const SizedBox(width: 5),
                            Text('Загрузить', style: KodaType.caption(onAcc, size: 11.5, weight: FontWeight.w800)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          if (_tab != 3)
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: Container(
                height: 36,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(12)),
                child: Row(
                  children: [
                    KodaVectorIcon(KodaIcon.search, size: 14.5, color: p.text3),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _searchCtrl,
                        keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                        onChanged: _onSearchChanged,
                        style: KodaType.body(p.text, size: 13),
                        decoration: InputDecoration(
                          hintText: _tab == 2 ? 'Поиск GIF (смех, танцы, привет)...' : 'Поиск стикеров (огонь, смех, кот)...',
                          hintStyle: KodaType.caption(p.text3, size: 12.5),
                          border: InputBorder.none,
                          isDense: true,
                        ),
                      ),
                    ),
                    if (_searchCtrl.text.isNotEmpty)
                      GestureDetector(
                        onTap: () {
                          _searchCtrl.clear();
                          _onSearchChanged('');
                        },
                        child: KodaVectorIcon(KodaIcon.close, size: 14, color: p.text3),
                      ),
                  ],
                ),
              ),
            ),

          Expanded(
            child: switch (_tab) {
              0 => _buildBuiltInGrid(p, animated: true),
              1 => _buildBuiltInGrid(p, animated: false),
              2 => _buildGifGrid(p),
              _ => _buildMyStickersGrid(p),
            },
          ),
        ],
      ),
    );
  }

  Widget _tabChip(KodaPalette p, String label, int idx, Color onAcc) {
    final sel = _tab == idx;
    return GestureDetector(
      onTap: () {
        widget.store.hapticSelection();
        setState(() => _tab = idx);
        if (idx == 2 && (_gifs.isEmpty || _searchCtrl.text.trim().isNotEmpty)) {
          _loadGifs(_searchCtrl.text.trim());
        }
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: sel ? widget.accent : p.surface2, borderRadius: BorderRadius.circular(999)),
        child: Text(label, style: KodaType.caption(sel ? onAcc : p.text2, size: 12, weight: sel ? FontWeight.w700 : FontWeight.w500)),
      ),
    );
  }

  Widget _buildBuiltInGrid(KodaPalette p, {required bool animated}) {
    final list = _filteredBuiltIns();
    if (list.isEmpty) {
      return Center(child: Text('По этому слову стикеров нет', style: KodaType.caption(p.text3, size: 12.5)));
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, crossAxisSpacing: 8, mainAxisSpacing: 8),
      itemCount: list.length,
      itemBuilder: (_, idx) {
        final item = list[idx];
        final url = animated ? item.animatedUrl : item.staticUrl;
        return KodaTapScale(
          scale: 0.90,
          onTap: () => widget.onSendStickerUrl(url),
          onLongPress: () => _saveToMyPack(url, animated: animated),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(color: p.surface2.withValues(alpha: 0.48), borderRadius: BorderRadius.circular(14)),
            child: KodaSmartImage(source: url, fit: BoxFit.contain),
          ),
        );
      },
    );
  }

  Widget _buildGifGrid(KodaPalette p) {
    if (_loadingGifs && _gifs.isEmpty) {
      return Center(child: CircularProgressIndicator(color: widget.accent));
    }
    if (_gifs.isEmpty) {
      return Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('GIF пока не загрузились', style: KodaType.caption(p.text3, size: 12.5)),
            const SizedBox(height: 8),
            KodaPill(label: 'Повторить', height: 32, active: true, onTap: () => _loadGifs(_searchCtrl.text.trim())),
          ],
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        childAspectRatio: 1.48,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: _gifs.length,
      itemBuilder: (_, idx) {
        final it = _gifs[idx];
        return KodaTapScale(
          scale: 0.93,
          onTap: () => widget.onSendGifUrl(it.url),
          child: Container(
            decoration: BoxDecoration(color: p.surface2.withValues(alpha: 0.85), borderRadius: BorderRadius.circular(12)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: KodaSmartImage(source: it.previewUrl, fit: BoxFit.cover),
            ),
          ),
        );
      },
    );
  }

  Widget _buildMyStickersGrid(KodaPalette p) {
    if (_myStickers.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 26),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Ваши стикеры', style: KodaType.title(p.text, size: 15, weight: FontWeight.w700)),
              const SizedBox(height: 5),
              Text(
                'Нажмите «+ Загрузить» сверху, чтобы добавить любую PNG, WebP или GIF из галереи, либо зажмите любой стикер во вкладках «Анимация» и «Стикеры».',
                textAlign: TextAlign.center,
                style: KodaType.caption(p.text2, size: 12),
              ),
            ],
          ),
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
      physics: const BouncingScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 4, crossAxisSpacing: 8, mainAxisSpacing: 8),
      itemCount: _myStickers.length,
      itemBuilder: (_, idx) {
        final st = _myStickers[idx];
        return KodaTapScale(
          scale: 0.90,
          onTap: () => widget.onSendStickerUrl(st.url),
          onLongPress: () => _deleteMySticker(st),
          child: Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(color: p.surface2.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(14)),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: KodaSmartImage(source: st.url, fit: BoxFit.contain),
            ),
          ),
        );
      },
    );
  }
}
