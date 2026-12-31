import 'dart:async';
import 'dart:convert';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../widgets/koda_profile_style.dart';

class KodaProfileEditScreen extends StatefulWidget {
  final KodaStore store;
  const KodaProfileEditScreen({super.key, required this.store});

  @override
  State<KodaProfileEditScreen> createState() => _KodaProfileEditScreenState();
}

class _KodaProfileEditScreenState extends State<KodaProfileEditScreen> {
  late final TextEditingController _nameCtrl;
  late final TextEditingController _handleCtrl;
  late final TextEditingController _statusCtrl;
  late final TextEditingController _bioCtrl;
  late final TextEditingController _tgCtrl;
  late final TextEditingController _discordCtrl;
  late final TextEditingController _customLinkCtrl;

  late String _bannerTheme;
  late String _avatarUrl;
  late String _bannerUrl;
  late String _profileBgUrl;
  late String _headerStyle;
  late String _nickFont;
  late String _nickEffect;
  late String _profileAccentHex;
  late List<KodaShowcaseItem> _showcaseItems;
  int _editTab = 0; // 0 = Стиль, 1 = Витрина, 2 = Данные

  bool _saving = false;
  bool _picking = false;
  final ImagePicker _picker = ImagePicker();

  @override
  void initState() {
    super.initState();
    final prof = widget.store.profile;
    _nameCtrl = TextEditingController(text: prof?.displayName ?? '')..addListener(_refreshPreview);
    _handleCtrl = TextEditingController(text: prof?.username ?? '')..addListener(_refreshPreview);
    _statusCtrl = TextEditingController(text: prof?.statusText ?? '')..addListener(_refreshPreview);
    _bioCtrl = TextEditingController(text: prof?.bio ?? '');
    _tgCtrl = TextEditingController(text: prof?.tgLink ?? '');
    _discordCtrl = TextEditingController(text: prof?.discordHandle ?? '');
    _customLinkCtrl = TextEditingController(text: prof?.customLink ?? '');

    _bannerTheme = prof?.bannerTheme ?? 'obsidian';
    _avatarUrl = prof?.avatarUrl ?? '';
    _bannerUrl = prof?.bannerUrl ?? '';
    _profileBgUrl = prof?.profileBgUrl ?? '';
    _headerStyle = prof?.headerStyle ?? 'avatar';
    _nickFont = prof?.nickFont ?? 'default';
    _nickEffect = prof?.nickEffect ?? 'none';
    _profileAccentHex = prof?.profileAccentHex ?? '';
    _showcaseItems = List<KodaShowcaseItem>.of(prof?.showcaseItems ?? const []);
  }

  void _refreshPreview() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _handleCtrl.dispose();
    _statusCtrl.dispose();
    _bioCtrl.dispose();
    _tgCtrl.dispose();
    _discordCtrl.dispose();
    _customLinkCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickPhoto(String target) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final isWide = target != 'avatar';
      final xf = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: target == 'bg' ? 1080 : (isWide ? 1080 : 512),
        maxHeight: target == 'bg' ? 1440 : (isWide ? 540 : 512),
        imageQuality: isWide ? 72 : 78,
      );
      if (xf != null && mounted) {
        final bytes = await xf.readAsBytes();
        final uri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        setState(() {
          if (target == 'banner') {
            _bannerUrl = uri;
          } else if (target == 'bg') {
            _profileBgUrl = uri;
          } else {
            _avatarUrl = uri;
          }
        });
      }
    } catch (_) {
      widget.store.showToast('Не удалось открыть галерею');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _openAddShowcaseSheet() {
    if (_showcaseItems.length >= 3) {
      widget.store.showToast('В витрине максимум 3 карточки');
      return;
    }
    final p = KodaPalette.of(context);
    final store = widget.store;
    int tab = 0; // 0 = Плейлисты, 1 = Артисты, 2 = Поиск альбома/артиста
    final qCtrl = TextEditingController();
    Timer? deb;
    bool searching = false;
    List<KodaAlbum> foundAlbums = [];
    List<KodaArtist> foundArtists = [];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            void addItem(KodaShowcaseItem item) {
              final exists = _showcaseItems.any((e) => e.type == item.type && e.id == item.id && e.title == item.title);
              if (exists) {
                store.showToast('Уже есть в витрине');
                return;
              }
              setState(() => _showcaseItems.add(item));
              store.hapticSelection();
              Navigator.pop(ctx);
            }

            return Container(
              height: MediaQuery.of(ctx).size.height * 0.72,
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
              ),
              padding: EdgeInsets.fromLTRB(20, 12, 20, 16 + MediaQuery.of(ctx).padding.bottom),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: p.text3.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(4)))),
                  const SizedBox(height: 14),
                  Text('Добавить в витрину', style: KodaType.section(p.text)),
                  const SizedBox(height: 4),
                  Text('Закрепите до 3 любимых плейлистов, альбомов или артистов', style: KodaType.caption(p.text2, size: 12)),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      KodaPill(label: 'Плейлисты', height: 32, active: tab == 0, onTap: () => setSheet(() => tab = 0)),
                      const SizedBox(width: 8),
                      KodaPill(label: 'Артисты', height: 32, active: tab == 1, onTap: () => setSheet(() => tab = 1)),
                      const SizedBox(width: 8),
                      KodaPill(label: 'Альбомы', height: 32, active: tab == 2, onTap: () => setSheet(() => tab = 2)),
                    ],
                  ),
                  const SizedBox(height: 12),
                  if (tab == 2) ...[
                    TextField(
                      controller: qCtrl,
                      keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                      onChanged: (v) {
                        deb?.cancel();
                        if (v.trim().length < 2) return;
                        setSheet(() => searching = true);
                        deb = Timer(const Duration(milliseconds: 300), () async {
                          final res = await store.api.search(v.trim());
                          if (ctx.mounted) {
                            setSheet(() {
                              searching = false;
                              foundAlbums = res.albums;
                              foundArtists = res.artists;
                            });
                          }
                        });
                      },
                      style: KodaType.body(p.text),
                      decoration: InputDecoration(
                        hintText: 'Найти альбом или артиста...',
                        hintStyle: KodaType.body(p.text3),
                        filled: true,
                        fillColor: p.surface2,
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                    ),
                    const SizedBox(height: 10),
                  ],
                  Expanded(
                    child: tab == 0
                        ? (store.playlists.isEmpty
                            ? Center(child: Text('У вас пока нет плейлистов', style: KodaType.caption(p.text2)))
                            : ListView.separated(
                                physics: const BouncingScrollPhysics(),
                                itemCount: store.playlists.length,
                                separatorBuilder: (_, __) => Divider(height: 1, color: p.border),
                                itemBuilder: (_, idx) {
                                  final pl = store.playlists[idx];
                                  return ListTile(
                                    contentPadding: EdgeInsets.zero,
                                    leading: KodaCoverArt(url: pl.cover, size: 46, radius: 10, fallbackTitle: pl.title),
                                    title: Text(pl.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
                                    subtitle: Text(pluralTracksRu(pl.tracks.length), style: KodaType.caption(p.text2, size: 12)),
                                    trailing: KodaVectorIcon(KodaIcon.plus, size: 18, color: p.lime),
                                    onTap: () => addItem(KodaShowcaseItem(
                                      type: 'playlist',
                                      id: pl.id,
                                      title: pl.title,
                                      subtitle: pluralTracksRu(pl.tracks.length),
                                      cover: pl.cover,
                                    )),
                                  );
                                },
                              ))
                        : tab == 1
                            ? (store.favoriteArtists.isEmpty
                                ? Center(child: Text('Добавьте любимых артистов или найдите их в «Альбомы»', textAlign: TextAlign.center, style: KodaType.caption(p.text2)))
                                : ListView.separated(
                                    physics: const BouncingScrollPhysics(),
                                    itemCount: store.favoriteArtists.length,
                                    separatorBuilder: (_, __) => Divider(height: 1, color: p.border),
                                    itemBuilder: (_, idx) {
                                      final a = store.favoriteArtists[idx];
                                      final pic = store.cachedArtistPic(a.name) ?? a.picture;
                                      return ListTile(
                                        contentPadding: EdgeInsets.zero,
                                        leading: KodaCoverArt(url: pic, size: 46, radius: 23, fallbackArtist: a.name),
                                        title: Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
                                        subtitle: Text('Исполнитель', style: KodaType.caption(p.text2, size: 12)),
                                        trailing: KodaVectorIcon(KodaIcon.plus, size: 18, color: p.lime),
                                        onTap: () => addItem(KodaShowcaseItem(
                                          type: 'artist',
                                          id: a.name,
                                          title: a.name,
                                          subtitle: 'Исполнитель',
                                          cover: pic,
                                        )),
                                      );
                                    },
                                  ))
                            : searching
                                ? Center(child: CircularProgressIndicator(color: p.lime))
                                : ListView(
                                    physics: const BouncingScrollPhysics(),
                                    children: [
                                      if (foundAlbums.isEmpty && foundArtists.isEmpty)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 24),
                                          child: Center(child: Text('Введите название альбома или имя артиста', style: KodaType.caption(p.text2))),
                                        ),
                                      ...foundAlbums.take(6).map((alb) => ListTile(
                                            contentPadding: EdgeInsets.zero,
                                            leading: KodaCoverArt(url: alb.cover, size: 46, radius: 10, fallbackArtist: alb.artist, fallbackTitle: alb.title),
                                            title: Text(alb.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
                                            subtitle: Text('Альбом · ${alb.artist}', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
                                            trailing: KodaVectorIcon(KodaIcon.plus, size: 18, color: p.lime),
                                            onTap: () => addItem(KodaShowcaseItem(
                                              type: 'album',
                                              id: alb.ymId ?? alb.dzId ?? alb.title,
                                              title: alb.title,
                                              subtitle: alb.artist,
                                              cover: alb.cover,
                                            )),
                                          )),
                                      ...foundArtists.take(4).map((a) => ListTile(
                                            contentPadding: EdgeInsets.zero,
                                            leading: KodaCoverArt(url: a.picture, size: 46, radius: 23, fallbackArtist: a.name),
                                            title: Text(a.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
                                            subtitle: Text('Исполнитель', style: KodaType.caption(p.text2, size: 12)),
                                            trailing: KodaVectorIcon(KodaIcon.plus, size: 18, color: p.lime),
                                            onTap: () => addItem(KodaShowcaseItem(
                                              type: 'artist',
                                              id: a.name,
                                              title: a.name,
                                              subtitle: 'Исполнитель',
                                              cover: a.picture,
                                            )),
                                          )),
                                    ],
                                  ),
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(() {
      deb?.cancel();
      qCtrl.dispose();
    });
  }

  Future<void> _save() async {
    if (_saving || _picking) return;
    setState(() => _saving = true);
    await widget.store.updateProfile(
      displayName: _nameCtrl.text,
      username: _handleCtrl.text,
      bio: _bioCtrl.text,
      statusText: _statusCtrl.text,
      bannerTheme: _bannerTheme,
      avatarUrl: _avatarUrl,
      bannerUrl: _bannerUrl,
      profileBgUrl: _profileBgUrl,
      headerStyle: _headerStyle,
      nickFont: _nickFont,
      nickEffect: _nickEffect,
      profileAccentHex: _profileAccentHex,
      tgLink: _tgCtrl.text,
      discordHandle: _discordCtrl.text,
      customLink: _customLinkCtrl.text,
      showcaseItems: _showcaseItems,
    );
    if (mounted) Navigator.of(context).pop();
  }

  Widget _buildLiveHeaderPreview(KodaPalette p) {
    final bt = bannerThemeById(_bannerTheme);
    final accent = KodaProfileStyle.resolveAccent(p, _profileAccentHex);
    final name = _nameCtrl.text.trim().isEmpty ? 'Слушатель KODA' : _nameCtrl.text.trim();
    final handle = _handleCtrl.text.trim();
    final status = _statusCtrl.text.trim();

    Widget avatarWidget(double sz) {
      return Container(
        width: sz,
        height: sz,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: _headerStyle == 'large' ? accent : p.bg,
            width: _headerStyle == 'large' ? 2.5 : 3.0,
          ),
          color: p.surface2,
        ),
        child: ClipOval(
          child: _avatarUrl.isNotEmpty
              ? KodaSmartImage(source: _avatarUrl, fit: BoxFit.cover, memCacheWidth: 200)
              : Center(child: KodaVectorIcon(KodaIcon.profile, size: sz * 0.44, color: p.text2)),
        ),
      );
    }

    final nick = KodaProfileStyle.buildStyledNick(
      p,
      displayName: name,
      nickFont: _nickFont,
      nickEffect: _nickEffect,
      profileAccentHex: _profileAccentHex,
      fontSize: 20,
      textAlign: _headerStyle == 'centered' ? TextAlign.center : TextAlign.left,
      baseColorOverride: _headerStyle == 'banner' ? Colors.white : null,
    );

    return ClipRRect(
      borderRadius: BorderRadius.circular(22),
      child: Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: p.borderHi, width: 0.85),
        ),
        child: Stack(
          children: [
            if (_profileBgUrl.isNotEmpty)
              Positioned.fill(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ImageFiltered(
                      imageFilter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                      child: KodaSmartImage(source: _profileBgUrl, fit: BoxFit.cover, memCacheWidth: 420),
                    ),
                    Container(color: Colors.black.withValues(alpha: 0.56)),
                  ],
                ),
              ),
            if (_headerStyle == 'banner')
              SizedBox(
                height: 158,
                width: double.infinity,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(decoration: BoxDecoration(gradient: LinearGradient(colors: bt.colors))),
                    if (_bannerUrl.isNotEmpty) KodaSmartImage(source: _bannerUrl, fit: BoxFit.cover, memCacheWidth: 500),
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.black.withValues(alpha: 0.12), Colors.black.withValues(alpha: 0.80)],
                        ),
                      ),
                    ),
                    Positioned(
                      left: 14,
                      right: 14,
                      bottom: 14,
                      child: Row(
                        children: [
                          avatarWidget(56),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                nick,
                                if (handle.isNotEmpty) Text(handle, style: KodaType.caption(Colors.white70, size: 12)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )
            else
              Column(
                crossAxisAlignment: _headerStyle == 'centered' ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    height: 82,
                    width: double.infinity,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Container(decoration: BoxDecoration(gradient: LinearGradient(colors: bt.colors))),
                        if (_bannerUrl.isNotEmpty) KodaSmartImage(source: _bannerUrl, fit: BoxFit.cover, memCacheWidth: 500),
                        Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Colors.transparent, (_profileBgUrl.isNotEmpty ? Colors.black : p.surface).withValues(alpha: 0.85)],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
                    child: Transform.translate(
                      offset: const Offset(0, -24),
                      child: _headerStyle == 'large'
                          ? Row(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                avatarWidget(72),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      nick,
                                      if (handle.isNotEmpty) Text(handle, style: KodaType.caption(p.text2, size: 12)),
                                    ],
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              crossAxisAlignment: _headerStyle == 'centered' ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                              children: [
                                avatarWidget(56),
                                const SizedBox(height: 8),
                                nick,
                                if (handle.isNotEmpty) Text(handle, style: KodaType.caption(p.text2, size: 12)),
                                if (status.isNotEmpty) ...[
                                  const SizedBox(height: 4),
                                  Text(status, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(accent, size: 11.5)),
                                ],
                              ],
                            ),
                    ),
                  ),
                ],
              ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final accent = KodaProfileStyle.resolveAccent(p, _profileAccentHex);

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
        centerTitle: true,
        title: Text('Кастомизация профиля', style: KodaType.title(p.text, size: 17.5, weight: FontWeight.w700)),
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 16),
            child: Center(
              child: GestureDetector(
                onTap: _save,
                child: Text(
                  _saving ? '...' : 'Готово',
                  style: KodaType.caption(accent, size: 14.5, weight: FontWeight.w700),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
            child: Column(
              children: [
                if (MediaQuery.of(context).viewInsets.bottom < 60) ...[
                  _buildLiveHeaderPreview(p),
                  const SizedBox(height: 10),
                ],
                Container(
                  padding: const EdgeInsets.all(3.5),
                  decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(999), border: Border.all(color: p.border, width: 0.8)),
                  child: Row(
                    children: [
                      _editTabBtn(p, 'Стиль', 0),
                      _editTabBtn(p, 'Витрина (${_showcaseItems.length}/3)', 1),
                      _editTabBtn(p, 'Данные', 2),
                    ],
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              physics: const BouncingScrollPhysics(),
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              padding: const EdgeInsets.fromLTRB(18, 2, 18, 42),
              children: [
                if (_editTab == 0) ...[
                  Row(
                    children: [
                      Expanded(child: _mediaActionBtn(p, 'Аватар', _avatarUrl.isNotEmpty, () => _pickPhoto('avatar'), _avatarUrl.isEmpty ? null : () => setState(() => _avatarUrl = ''))),
                      const SizedBox(width: 8),
                      Expanded(child: _mediaActionBtn(p, 'Баннер', _bannerUrl.isNotEmpty, () => _pickPhoto('banner'), _bannerUrl.isEmpty ? null : () => setState(() => _bannerUrl = ''))),
                      const SizedBox(width: 8),
                      Expanded(child: _mediaActionBtn(p, 'Фон', _profileBgUrl.isNotEmpty, () => _pickPhoto('bg'), _profileBgUrl.isEmpty ? null : () => setState(() => _profileBgUrl = ''))),
                    ],
                  ),
                  const SizedBox(height: 14),
                  KodaCard(
                    radius: 18,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label(p, 'Цвет профиля'),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 54,
                          child: ListView.separated(
                            scrollDirection: Axis.horizontal,
                            physics: const BouncingScrollPhysics(),
                            itemCount: KodaProfileStyle.accentSwatches.length,
                            separatorBuilder: (_, __) => const SizedBox(width: 11),
                            itemBuilder: (_, idx) {
                              final (hex, lbl, sw) = KodaProfileStyle.accentSwatches[idx];
                              final active = _profileAccentHex == hex;
                              final c = sw ?? p.lime;
                              return KodaTapScale(
                                scale: 0.92,
                                onTap: () {
                                  widget.store.hapticSelection();
                                  setState(() => _profileAccentHex = hex);
                                },
                                child: Column(
                                  children: [
                                    Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        color: c,
                                        shape: BoxShape.circle,
                                        border: Border.all(color: active ? p.text : p.borderHi, width: active ? 2.4 : 0.9),
                                      ),
                                      child: active ? const Center(child: KodaVectorIcon(KodaIcon.check, size: 14, color: Colors.black)) : null,
                                    ),
                                    const SizedBox(height: 4),
                                    Text(lbl, style: KodaType.caption(active ? p.text : p.text3, size: 10, weight: active ? FontWeight.w700 : FontWeight.w500)),
                                  ],
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(height: 14),
                        _label(p, 'Вид шапки'),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: KodaProfileStyle.headerStyles.map((st) {
                            return KodaPill(
                              label: st.$2,
                              height: 34,
                              active: _headerStyle == st.$1,
                              limeActive: true,
                              onTap: () {
                                widget.store.hapticSelection();
                                setState(() => _headerStyle = st.$1);
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  KodaCard(
                    radius: 18,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label(p, 'Шрифт ника'),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: KodaProfileStyle.nickFonts.map((f) {
                            return KodaPill(
                              label: f.$2,
                              height: 32,
                              active: _nickFont == f.$1,
                              onTap: () {
                                widget.store.hapticSelection();
                                setState(() => _nickFont = f.$1);
                              },
                            );
                          }).toList(),
                        ),
                        const SizedBox(height: 14),
                        _label(p, 'Эффект ника'),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: KodaProfileStyle.nickEffects.map((e) {
                            return KodaPill(
                              label: e.$2,
                              height: 32,
                              active: _nickEffect == e.$1,
                              limeActive: e.$1 != 'none',
                              onTap: () {
                                widget.store.hapticSelection();
                                setState(() => _nickEffect = e.$1);
                              },
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  KodaCard(
                    radius: 18,
                    padding: const EdgeInsets.all(14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _label(p, 'Градиент шапки (без фото-баннера)'),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: kBannerThemes.map((t) {
                            final active = _bannerTheme == t.id;
                            return KodaTapScale(
                              scale: 0.94,
                              onTap: () {
                                widget.store.hapticSelection();
                                setState(() => _bannerTheme = t.id);
                              },
                              child: Container(
                                height: 34,
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(colors: t.colors),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(color: active ? accent : p.border, width: active ? 1.8 : 0.8),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    if (active) ...[
                                      KodaVectorIcon(KodaIcon.check, size: 12, color: accent),
                                      const SizedBox(width: 5),
                                    ],
                                    Text(t.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Colors.white)),
                                  ],
                                ),
                              ),
                            );
                          }).toList(),
                        ),
                      ],
                    ),
                  ),
                ] else if (_editTab == 1) ...[
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      _label(p, 'Закреплённые карточки (${_showcaseItems.length}/3)'),
                      if (_showcaseItems.length < 3)
                        KodaPill(label: '+ Добавить', height: 32, active: true, limeActive: true, onTap: _openAddShowcaseSheet),
                    ],
                  ),
                  const SizedBox(height: 10),
                  if (_showcaseItems.isEmpty)
                    KodaCard(
                      onTap: _openAddShowcaseSheet,
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Container(width: 40, height: 40, decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(12)), child: Center(child: KodaVectorIcon(KodaIcon.plus, size: 18, color: accent))),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Собрать витрину', style: KodaType.title(p.text, size: 14.5)),
                                Text('Закрепите любимый плейлист, альбом или артиста в профиле', style: KodaType.caption(p.text2, size: 12)),
                              ],
                            ),
                          ),
                        ],
                      ),
                    )
                  else
                    Column(
                      children: List.generate(_showcaseItems.length, (idx) {
                        final item = _showcaseItems[idx];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: KodaCard(
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                            child: Row(
                              children: [
                                KodaCoverArt(
                                  url: item.cover,
                                  size: 44,
                                  radius: item.type == 'artist' ? 22 : 10,
                                  fallbackArtist: item.subtitle,
                                  fallbackTitle: item.title,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
                                      Text('${KodaProfileStyle.showcaseTypeLabel(item.type)} · ${item.subtitle}', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
                                    ],
                                  ),
                                ),
                                KodaTapScale(
                                  scale: 0.85,
                                  onTap: () => setState(() => _showcaseItems.removeAt(idx)),
                                  child: Padding(padding: const EdgeInsets.all(6), child: KodaVectorIcon(KodaIcon.close, size: 16, color: p.text3)),
                                ),
                              ],
                            ),
                          ),
                        );
                      }),
                    ),
                ] else ...[
                  _label(p, 'Имя и описание'),
                  const SizedBox(height: 8),
                  _field(p, _nameCtrl, 'Отображаемое имя'),
                  const SizedBox(height: 9),
                  _field(p, _handleCtrl, '@username'),
                  const SizedBox(height: 9),
                  _field(p, _statusCtrl, 'Статус (например: В наушниках 24/7)'),
                  const SizedBox(height: 9),
                  _field(p, _bioCtrl, 'О себе, любимые жанры...', maxLines: 3),
                  const SizedBox(height: 16),
                  _label(p, 'Ссылки и соцсети'),
                  const SizedBox(height: 8),
                  _field(p, _tgCtrl, 'Telegram (@username или ссылка)'),
                  const SizedBox(height: 9),
                  _field(p, _discordCtrl, 'Discord (ник)'),
                  const SizedBox(height: 9),
                  _field(p, _customLinkCtrl, 'Своя ссылка (https://...)'),
                ],
                const SizedBox(height: 18),
                KodaTapScale(
                  scale: 0.97,
                  onTap: _saving ? null : _save,
                  child: Container(
                    width: double.infinity,
                    height: 48,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(14)),
                    child: Text(
                      _saving ? 'Сохраняем...' : 'Сохранить профиль',
                      style: KodaType.title(p.onAccent, size: 15, weight: FontWeight.w700),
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

  Widget _editTabBtn(KodaPalette p, String label, int idx) {
    final sel = _editTab == idx;
    return Expanded(
      child: GestureDetector(
        onTap: () {
          widget.store.hapticSelection();
          setState(() => _editTab = idx);
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: sel ? p.surface2 : Colors.transparent, borderRadius: BorderRadius.circular(999)),
          child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(sel ? p.text : p.text3, size: 12.5, weight: sel ? FontWeight.w700 : FontWeight.w500)),
        ),
      ),
    );
  }

  Widget _mediaActionBtn(KodaPalette p, String label, bool hasPhoto, VoidCallback onPick, VoidCallback? onClear) {
    return Container(
      height: 40,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: hasPhoto ? p.lime.withValues(alpha: 0.45) : p.border, width: 0.8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _picking ? null : onPick,
              child: Center(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: KodaType.caption(hasPhoto ? p.lime : p.text, size: 12, weight: FontWeight.w600),
                ),
              ),
            ),
          ),
          if (onClear != null)
            GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: onClear,
              child: Padding(
                padding: const EdgeInsets.only(left: 4),
                child: KodaVectorIcon(KodaIcon.close, size: 13, color: p.text3),
              ),
            ),
        ],
      ),
    );
  }

  Widget _label(KodaPalette p, String text) {
    return Text(text, style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600));
  }

  Widget _field(KodaPalette p, TextEditingController ctrl, String hint, {int maxLines = 1}) {
    return TextField(
      controller: ctrl,
      maxLines: maxLines,
      keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
      style: KodaType.body(p.text),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: KodaType.body(p.text3),
        filled: true,
        fillColor: p.surface,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border, width: 0.8)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.lime, width: 1.0)),
      ),
    );
  }
}
