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

/// KODA v6.6 Telegram-Style Sticker & GIF Drawer:
/// - Tab 0: «Мои стикеры» (upload your own PNG/WebP/GIF stickers from gallery + saved favorites)
/// - Tab 1: «Стикеры» (live search & trending transparent animated stickers)
/// - Tab 2: «GIF» (live search & trending animated GIFs)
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
  final TextEditingController _searchCtrl = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  Timer? _deb;

  int _tab = 0; // 0 = Мои, 1 = Стикеры (анимация), 2 = GIF
  bool _loading = false;
  bool _uploadingSticker = false;
  List<KodaCustomSticker> _myStickers = const [];
  List<KodaGifItem> _animStickers = const [];
  List<KodaGifItem> _gifs = const [];

  @override
  void initState() {
    super.initState();
    _loadMyStickers();
    _loadRemote(stickers: true, query: '');
    _loadRemote(stickers: false, query: '');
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

  Future<void> _loadRemote({required bool stickers, required String query}) async {
    if (mounted) setState(() => _loading = true);
    final list = await widget.store.searchChatMedia(query: query, stickers: stickers);
    if (!mounted) return;
    setState(() {
      _loading = false;
      if (stickers) {
        _animStickers = list;
      } else {
        _gifs = list;
      }
    });
  }

  void _onSearchChanged(String val) {
    setState(() {});
    _deb?.cancel();
    if (_tab == 0) return;
    final wantStickers = _tab == 1;
    _deb = Timer(const Duration(milliseconds: 280), () {
      _loadRemote(stickers: wantStickers, query: val.trim());
    });
  }

  Future<void> _uploadMySticker() async {
    if (_uploadingSticker) return;
    try {
      // pickImage without maxWidth/imageQuality preserves original GIF/WebP animation & PNG transparency!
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
      widget.store.showToast('Стикер добавлен в ваш пак');
    } catch (_) {
      if (mounted) setState(() => _uploadingSticker = false);
      widget.store.showToast('Не удалось выбрать стикер');
    }
  }

  Future<void> _saveRemoteToMyPack(KodaGifItem item) async {
    widget.store.hapticMedium();
    final updated = await widget.store.addCustomSticker(item.url, isAnimated: true);
    if (mounted && updated != null) {
      setState(() => _myStickers = updated);
      widget.store.showToast('Сохранено в «Мои стикеры»');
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
      height: 300,
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.borderHi, width: 0.85)),
      ),
      child: Column(
        children: [
          // Top Segmented Tabs: Мои стикеры | Анимация | GIF
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 8),
            child: Row(
              children: [
                _tabChip(p, 'Мои (${_myStickers.length})', 0, onAcc),
                const SizedBox(width: 7),
                _tabChip(p, 'Стикеры', 1, onAcc),
                const SizedBox(width: 7),
                _tabChip(p, 'GIF', 2, onAcc),
                const Spacer(),
                if (_tab == 0)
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
            ),
          ),

          if (_tab != 0)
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
                          hintText: _tab == 1 ? 'Поиск анимированных стикеров...' : 'Поиск GIF (коты, мем, музыка)...',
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
            child: _tab == 0
                ? _buildMyStickersGrid(p)
                : (_tab == 1 ? _buildRemoteGrid(p, _animStickers, isGif: false) : _buildRemoteGrid(p, _gifs, isGif: true)),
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
        final q = _searchCtrl.text.trim();
        if (idx == 1 && (_animStickers.isEmpty || q.isNotEmpty)) _loadRemote(stickers: true, query: q);
        if (idx == 2 && (_gifs.isEmpty || q.isNotEmpty)) _loadRemote(stickers: false, query: q);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: sel ? widget.accent : p.surface2, borderRadius: BorderRadius.circular(999)),
        child: Text(label, style: KodaType.caption(sel ? onAcc : p.text2, size: 12, weight: sel ? FontWeight.w700 : FontWeight.w500)),
      ),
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
              Text('Свои стикеры и гифки', style: KodaType.title(p.text, size: 15, weight: FontWeight.w700)),
              const SizedBox(height: 5),
              Text(
                'Нажмите «+ Загрузить» сверху, чтобы добавить любую PNG, WebP или GIF-анимацию из галереи, либо зажмите любой стикер во вкладке «Стикеры».',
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

  Widget _buildRemoteGrid(KodaPalette p, List<KodaGifItem> items, {required bool isGif}) {
    if (_loading && items.isEmpty) {
      return Center(child: CircularProgressIndicator(color: widget.accent));
    }
    if (items.isEmpty) {
      return Center(
        child: Text(
          isGif ? 'GIF не найдены — попробуйте другой запрос' : 'Стикеры не найдены — введите слово для поиска',
          style: KodaType.caption(p.text3, size: 12.5),
        ),
      );
    }
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(12, 2, 12, 12),
      physics: const BouncingScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: isGif ? 2 : 4,
        childAspectRatio: isGif ? 1.45 : 1.0,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: items.length,
      itemBuilder: (_, idx) {
        final it = items[idx];
        return KodaTapScale(
          scale: 0.93,
          onTap: () => isGif ? widget.onSendGifUrl(it.url) : widget.onSendStickerUrl(it.url),
          onLongPress: isGif ? null : () => _saveRemoteToMyPack(it),
          child: Container(
            decoration: BoxDecoration(
              color: p.surface2.withValues(alpha: isGif ? 0.85 : 0.45),
              borderRadius: BorderRadius.circular(isGif ? 12 : 14),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(isGif ? 12 : 14),
              child: KodaSmartImage(source: it.previewUrl, fit: isGif ? BoxFit.cover : BoxFit.contain),
            ),
          ),
        );
      },
    );
  }
}
