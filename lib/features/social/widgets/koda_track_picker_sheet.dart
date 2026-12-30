import 'dart:async';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';

/// KODA v6.3 Universal Track Picker (Current / Likes / Recent / Live Search)
Future<KodaTrack?> showKodaTrackPickerSheet(BuildContext context, KodaStore store) {
  return showModalBottomSheet<KodaTrack>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _KodaTrackPickerSheet(store: store),
  );
}

class _KodaTrackPickerSheet extends StatefulWidget {
  final KodaStore store;
  const _KodaTrackPickerSheet({required this.store});

  @override
  State<_KodaTrackPickerSheet> createState() => _KodaTrackPickerSheetState();
}

class _KodaTrackPickerSheetState extends State<_KodaTrackPickerSheet> {
  final TextEditingController _ctrl = TextEditingController();
  Timer? _deb;
  int _tab = 0; // 0 = Любимое, 1 = Недавнее
  bool _searching = false;
  List<KodaTrack> _searchResults = const [];

  @override
  void dispose() {
    _deb?.cancel();
    _ctrl.dispose();
    super.dispose();
  }

  void _onQueryChanged(String q) {
    _deb?.cancel();
    final clean = q.trim();
    if (clean.length < 2) {
      setState(() {
        _searching = false;
        _searchResults = const [];
      });
      return;
    }
    _deb = Timer(const Duration(milliseconds: 320), () async {
      if (!mounted) return;
      setState(() => _searching = true);
      final res = await widget.store.api.search(clean);
      if (!mounted) return;
      setState(() {
        _searching = false;
        _searchResults = res.tracks.take(25).toList();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final store = widget.store;
    final cur = store.currentTrack;
    final hasQuery = _ctrl.text.trim().length >= 2;
    final items = hasQuery ? _searchResults : (_tab == 0 ? store.likes : store.recentTracks);

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.50,
      maxChildSize: 0.94,
      expand: false,
      builder: (_, sc) {
        return Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(width: 38, height: 4, decoration: BoxDecoration(color: p.borderHi, borderRadius: BorderRadius.circular(999))),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 14, 16, 10),
                child: Row(
                  children: [
                    KodaVectorIcon(KodaIcon.musicNote, size: 19, color: p.lime),
                    const SizedBox(width: 9),
                    Text('Выбрать трек', style: KodaType.title(p.text, size: 17, weight: FontWeight.w700)),
                    const Spacer(),
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Text('Отмена', style: KodaType.caption(p.text2, size: 13.5, weight: FontWeight.w600)),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  height: 44,
                  padding: const EdgeInsets.symmetric(horizontal: 13),
                  decoration: BoxDecoration(
                    color: p.surface2,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.border, width: 0.8),
                  ),
                  child: Row(
                    children: [
                      KodaVectorIcon(KodaIcon.search, size: 16, color: p.text2),
                      const SizedBox(width: 9),
                      Expanded(
                        child: TextField(
                          controller: _ctrl,
                          keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                          style: KodaType.body(p.text, size: 14),
                          onChanged: _onQueryChanged,
                          decoration: InputDecoration(
                            hintText: 'Найти любой трек или артиста...',
                            hintStyle: KodaType.caption(p.text3, size: 13.5),
                            border: InputBorder.none,
                            isDense: true,
                          ),
                        ),
                      ),
                      if (_ctrl.text.isNotEmpty)
                        GestureDetector(
                          onTap: () {
                            _ctrl.clear();
                            _onQueryChanged('');
                          },
                          child: KodaVectorIcon(KodaIcon.close, size: 15, color: p.text3),
                        ),
                    ],
                  ),
                ),
              ),
              if (!hasQuery) ...[
                if (cur != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    child: KodaCard(
                      radius: 16,
                      padding: const EdgeInsets.all(10),
                      onTap: () => Navigator.of(context).pop(cur),
                      child: Row(
                        children: [
                          KodaCoverArt(url: cur.cover, size: 42, radius: 9, fallbackArtist: cur.primaryArtist, fallbackTitle: cur.title),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('СЕЙЧАС ИГРАЕТ', style: KodaType.monoStyle(p.lime, size: 9.5, weight: FontWeight.w700, spacing: 1.2)),
                                Text(cur.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14)),
                                Text(cur.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
                              ],
                            ),
                          ),
                          const KodaPill(label: 'Выбрать', height: 30, active: true, limeActive: true),
                        ],
                      ),
                    ),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
                  child: Row(
                    children: [
                      KodaPill(label: 'Мне нравится (${store.likes.length})', height: 32, active: _tab == 0, limeActive: true, onTap: () => setState(() => _tab = 0)),
                      const SizedBox(width: 8),
                      KodaPill(label: 'Недавние', height: 32, active: _tab == 1, limeActive: true, onTap: () => setState(() => _tab = 1)),
                    ],
                  ),
                ),
              ] else
                const SizedBox(height: 10),
              Expanded(
                child: _searching
                    ? Center(child: CircularProgressIndicator(color: p.lime))
                    : items.isEmpty
                        ? Center(
                            child: Text(
                              hasQuery ? 'Ничего не нашлось' : 'Список пуст — воспользуйтесь поиском выше',
                              style: KodaType.caption(p.text3, size: 13.5),
                            ),
                          )
                        : ListView.builder(
                            controller: sc,
                            physics: const BouncingScrollPhysics(),
                            padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                            itemCount: items.length,
                            itemBuilder: (_, idx) {
                              final t = items[idx];
                              return KodaTapScale(
                                scale: 0.98,
                                onTap: () => Navigator.of(context).pop(t),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 7),
                                  child: Row(
                                    children: [
                                      KodaCoverArt(url: t.cover, size: 46, radius: 10, fallbackArtist: t.primaryArtist, fallbackTitle: t.title),
                                      const SizedBox(width: 11),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
                                            Text(t.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12.5)),
                                          ],
                                        ),
                                      ),
                                      KodaVectorIcon(KodaIcon.plus, size: 18, color: p.lime),
                                    ],
                                  ),
                                ),
                              );
                            },
                          ),
              ),
            ],
          ),
        );
      },
    );
  }
}
