import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../data/services/koda_api.dart';
import '../../../state/koda_store.dart';
import '../../library/screens/koda_import_screen.dart';
import '../../player/widgets/koda_fx_sheet.dart';
import '../../studio/screens/koda_artist_studio_screen.dart';
import '../../taste/screens/koda_taste_screen.dart';
import '../widgets/koda_settings_widgets.dart';

// ==================== 5. «ЖЕСТЫ» (ALL 4 ZONES: PLAYER COVER, LISTS, QUEUE, MINI-PLAYER!) ====================
class KodaSettingsGesturesScreen extends StatelessWidget {
  final KodaStore store;
  const KodaSettingsGesturesScreen({super.key, required this.store});

  static const _coverActions = [
    ('focus', 'Фокус'),
    ('like', 'Нравится'),
    ('lyrics', 'Текст'),
    ('next', 'След.'),
    ('none', 'Выкл'),
  ];

  static const _swipeListActions = [
    ('like', 'Нравится'),
    ('queue', 'В очередь'),
    ('none', 'Выкл'),
  ];

  static const _swipeQueueActions = [
    ('remove', 'Убрать'),
    ('like', 'Нравится'),
    ('none', 'Выкл'),
  ];

  static const _swipeMiniActions = [
    ('next', 'След.'),
    ('prev', 'Пред.'),
    ('like', 'Нравится'),
    ('none', 'Выкл'),
  ];

  @override
  Widget build(BuildContext context) {
    return KodaSettingsSubPage(
      title: 'Жесты',
      store: store,
      bodyBuilder: (ctx, p) {
        final s = store.settings;
        return [
          const KodaSettingsGroupLabel('1 · Обложка в плеере'),
          KodaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Двойное нажатие', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _coverActions.map((a) {
                    return KodaPill(
                      label: a.$2,
                      height: 34,
                      active: s.doubleTapCover == a.$1,
                      limeActive: a.$1 != 'none',
                      onTap: () => store.updateSettings(s.copyWith(doubleTapCover: a.$1)),
                    );
                  }).toList(),
                ),
                Divider(height: 24, color: p.border),
                Text('Тройное нажатие', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: _coverActions.map((a) {
                    return KodaPill(
                      label: a.$2,
                      height: 34,
                      active: s.tripleTapCover == a.$1,
                      limeActive: a.$1 != 'none',
                      onTap: () => store.updateSettings(s.copyWith(tripleTapCover: a.$1)),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('2 · Треки в списках и медиатеке'),
          KodaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Свайп вправо', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 8),
                KodaSettingsSegmented(
                  options: _swipeListActions,
                  selected: s.swipeTrackRight,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(swipeTrackRight: v)),
                ),
                const SizedBox(height: 16),
                Text('Свайп влево', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 8),
                KodaSettingsSegmented(
                  options: _swipeListActions,
                  selected: s.swipeTrackLeft,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(swipeTrackLeft: v)),
                ),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('3 · Очередь воспроизведения'),
          KodaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Свайп вправо в очереди', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 8),
                KodaSettingsSegmented(
                  options: _swipeQueueActions,
                  selected: s.swipeQueueRight,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(swipeQueueRight: v)),
                ),
                const SizedBox(height: 16),
                Text('Свайп влево в очереди', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 8),
                KodaSettingsSegmented(
                  options: _swipeQueueActions,
                  selected: s.swipeQueueLeft,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(swipeQueueLeft: v)),
                ),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('4 · Мини-плеер'),
          KodaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Свайп влево по мини-плееру', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 8),
                KodaSettingsSegmented(
                  options: _swipeMiniActions,
                  selected: s.swipeMiniLeft,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(swipeMiniLeft: v)),
                ),
                const SizedBox(height: 16),
                Text('Свайп вправо по мини-плееру', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 8),
                KodaSettingsSegmented(
                  options: _swipeMiniActions,
                  selected: s.swipeMiniRight,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(swipeMiniRight: v)),
                ),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('Тактильный отклик'),
          KodaCard(
            child: Column(
              children: [
                KodaSettingsSwitchRow(
                  title: 'Вибрация (Haptics)',
                  subtitle: 'Отклик при свайпах, перемотке и настройке эквалайзера',
                  value: s.haptics,
                  onChanged: (v) => store.updateSettings(s.copyWith(haptics: v)),
                ),
                Divider(height: 20, color: p.border),
                KodaSettingsSwitchRow(
                  title: 'Микро-звуки интерфейса',
                  subtitle: 'Тихий щелчок при переключениях',
                  value: s.uiSounds,
                  onChanged: (v) => store.updateSettings(s.copyWith(uiSounds: v)),
                ),
              ],
            ),
          ),
        ];
      },
    );
  }
}

// ==================== 6. «КАСТОМИЗАЦИЯ» (PRESETS + 4 MEDIA SLOTS + GALLERY & URL + LIBRARY!) ====================
class KodaSettingsCustomizationScreen extends StatefulWidget {
  final KodaStore store;
  const KodaSettingsCustomizationScreen({super.key, required this.store});

  @override
  State<KodaSettingsCustomizationScreen> createState() => _KodaSettingsCustomizationScreenState();
}

class _KodaSettingsCustomizationScreenState extends State<KodaSettingsCustomizationScreen> {
  final ImagePicker _picker = ImagePicker();
  bool _picking = false;

  Future<void> _assignMedia(String target, String uri) async {
    final s = widget.store.settings;
    final lib = List<String>.of(s.customMediaLibrary);
    if (uri.isNotEmpty && !lib.contains(uri)) {
      lib.insert(0, uri);
      if (lib.length > 6) lib.removeLast();
    }
    final next = switch (target) {
      'app' => s.copyWith(customAppBg: uri, customMediaLibrary: lib),
      'player' => s.copyWith(customPlayerBg: uri, customMediaLibrary: lib),
      'scrubber' => s.copyWith(customScrubberBg: uri, customMediaLibrary: lib),
      _ => s.copyWith(customCoverFallback: uri, customMediaLibrary: lib),
    };
    await widget.store.updateSettings(next);
    widget.store.showToast(uri.isEmpty ? 'Изображение сброшено' : 'Изображение применено');
  }

  Future<void> _pickMediaFor(String target) async {
    if (_picking) return;
    setState(() => _picking = true);
    try {
      final xf = await _picker.pickImage(
        source: ImageSource.gallery,
        maxWidth: 960,
        maxHeight: 960,
        imageQuality: 72,
      );
      if (xf != null && mounted) {
        final bytes = await xf.readAsBytes();
        final uri = 'data:image/jpeg;base64,${base64Encode(bytes)}';
        await _assignMedia(target, uri);
      }
    } catch (_) {
      widget.store.showToast('Не удалось открыть галерею');
    } finally {
      if (mounted) setState(() => _picking = false);
    }
  }

  void _openUrlInputDialog(String target, String slotTitle) {
    final p = KodaPalette.of(context);
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text(slotTitle, style: KodaType.title(p.text, size: 16.5, weight: FontWeight.w700)),
        content: TextField(
          controller: ctrl,
          keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
          style: KodaType.body(p.text, size: 13.5),
          decoration: InputDecoration(
            hintText: 'https://example.com/image.jpg',
            hintStyle: KodaType.body(p.text3, size: 13),
            filled: true,
            fillColor: p.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Отмена', style: KodaType.caption(p.text2, size: 14)),
          ),
          TextButton(
            onPressed: () {
              final url = ctrl.text.trim();
              Navigator.pop(ctx);
              if (url.startsWith('http://') || url.startsWith('https://')) {
                _assignMedia(target, url);
              } else {
                widget.store.showToast('Укажите корректную ссылку https://...');
              }
            },
            child: Text('Применить', style: KodaType.caption(p.lime, size: 14, weight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _openSavePresetDialog() {
    final p = KodaPalette.of(context);
    final ctrl = TextEditingController(text: 'Мой стиль ${widget.store.settings.customLookPresets.length + 1}');
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Сохранить пресет', style: KodaType.title(p.text, size: 16.5, weight: FontWeight.w700)),
        content: TextField(
          controller: ctrl,
          keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
          style: KodaType.body(p.text),
          decoration: InputDecoration(
            hintText: 'Название пресета...',
            hintStyle: KodaType.body(p.text3),
            filled: true,
            fillColor: p.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Отмена', style: KodaType.caption(p.text2, size: 14))),
          TextButton(
            onPressed: () {
              final name = ctrl.text.trim().isEmpty ? 'Мой стиль' : ctrl.text.trim();
              final s = widget.store.settings;
              final nextPreset = KodaCustomLookPreset(
                id: 'pr_${DateTime.now().millisecondsSinceEpoch}',
                name: name,
                colorPreset: s.colorPreset,
                appBg: s.customAppBg,
                playerBg: s.customPlayerBg,
                coverFallback: s.customCoverFallback,
                scrubberBg: s.customScrubberBg,
                coverMode: s.customCoverMode,
              );
              final list = [nextPreset, ...s.customLookPresets].take(8).toList();
              widget.store.updateSettings(s.copyWith(customLookPresets: list));
              widget.store.hapticSelection();
              widget.store.showToast('Пресет «$name» сохранён');
              Navigator.pop(ctx);
            },
            child: Text('Сохранить', style: KodaType.caption(p.lime, size: 14, weight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _applyFromLibrary(String uri) {
    final p = KodaPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
        ),
        padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + MediaQuery.of(ctx).padding.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Куда применить картинку', style: KodaType.section(p.text)),
            const SizedBox(height: 12),
            KodaSettingsMenuTile(
              icon: KodaIcon.home,
              title: 'Фон приложения',
              onTap: () {
                Navigator.pop(ctx);
                _assignMedia('app', uri);
              },
            ),
            KodaSettingsMenuTile(
              icon: KodaIcon.play,
              title: 'Фон плеера',
              onTap: () {
                Navigator.pop(ctx);
                _assignMedia('player', uri);
              },
            ),
            KodaSettingsMenuTile(
              icon: KodaIcon.musicNote,
              title: 'Заглушка обложки',
              onTap: () {
                Navigator.pop(ctx);
                _assignMedia('cover', uri);
              },
            ),
            KodaSettingsMenuTile(
              icon: KodaIcon.sliders,
              title: 'Фон ползунка в плеере',
              onTap: () {
                Navigator.pop(ctx);
                _assignMedia('scrubber', uri);
              },
            ),
            KodaSettingsMenuTile(
              icon: KodaIcon.trash,
              iconColor: p.danger,
              title: 'Удалить из библиотеки',
              onTap: () {
                Navigator.pop(ctx);
                final s = widget.store.settings;
                final lib = List<String>.of(s.customMediaLibrary)..remove(uri);
                widget.store.updateSettings(s.copyWith(
                  customMediaLibrary: lib,
                  customAppBg: s.customAppBg == uri ? '' : s.customAppBg,
                  customPlayerBg: s.customPlayerBg == uri ? '' : s.customPlayerBg,
                  customCoverFallback: s.customCoverFallback == uri ? '' : s.customCoverFallback,
                  customScrubberBg: s.customScrubberBg == uri ? '' : s.customScrubberBg,
                ));
              },
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return KodaSettingsSubPage(
      title: 'Кастомизация',
      store: widget.store,
      bodyBuilder: (ctx, p) {
        final s = widget.store.settings;
        return [
          // Presets Bar (save & switch full custom looks in 1 tap!)
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const KodaSettingsGroupLabel('Пресеты оформления'),
              Padding(
                padding: const EdgeInsets.only(top: 10),
                child: GestureDetector(
                  onTap: _openSavePresetDialog,
                  child: Text('+ Сохранить текущий', style: KodaType.caption(p.lime, size: 12.5, weight: FontWeight.w700)),
                ),
              ),
            ],
          ),
          if (s.customLookPresets.isEmpty)
            KodaCard(
              onTap: _openSavePresetDialog,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(11)),
                    child: Center(child: KodaVectorIcon(KodaIcon.bookmark, size: 18, color: p.lime)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Сохраняйте наборы своих фонов и палитр, чтобы переключаться между ними в 1 нажатие',
                      style: KodaType.caption(p.text2, size: 12),
                    ),
                  ),
                ],
              ),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: s.customLookPresets.map((pr) {
                return Container(
                  height: 36,
                  padding: const EdgeInsets.only(left: 12, right: 6),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: p.borderHi, width: 0.8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      GestureDetector(
                        onTap: () {
                          widget.store.hapticSelection();
                          widget.store.updateSettings(s.copyWith(
                            colorPreset: pr.colorPreset,
                            customAppBg: pr.appBg,
                            customPlayerBg: pr.playerBg,
                            customCoverFallback: pr.coverFallback,
                            customScrubberBg: pr.scrubberBg,
                            customCoverMode: pr.coverMode,
                          ));
                          widget.store.showToast('Применён «${pr.name}»');
                        },
                        child: Text(pr.name, style: KodaType.caption(p.text, size: 12.5, weight: FontWeight.w600)),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        onTap: () {
                          final nextList = s.customLookPresets.where((e) => e.id != pr.id).toList();
                          widget.store.updateSettings(s.copyWith(customLookPresets: nextList));
                        },
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: KodaVectorIcon(KodaIcon.close, size: 13, color: p.text3),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),

          const KodaSettingsGroupLabel('Свои фоны и медиа'),
          _mediaSlotCard(
            p,
            title: 'Фон приложения',
            subtitle: 'Отображается за всеми вкладками с мягким затемнением',
            imageUri: s.customAppBg,
            onPick: () => _pickMediaFor('app'),
            onUrl: () => _openUrlInputDialog('app', 'Фон приложения (URL)'),
            onClear: s.customAppBg.isEmpty ? null : () => _assignMedia('app', ''),
          ),
          const SizedBox(height: 10),
          _mediaSlotCard(
            p,
            title: 'Фон плеера',
            subtitle: 'Своя картинка на экране воспроизведения',
            imageUri: s.customPlayerBg,
            onPick: () => _pickMediaFor('player'),
            onUrl: () => _openUrlInputDialog('player', 'Фон плеера (URL)'),
            onClear: s.customPlayerBg.isEmpty ? null : () => _assignMedia('player', ''),
          ),
          const SizedBox(height: 10),
          _mediaSlotCard(
            p,
            title: 'Своя заглушка обложки',
            subtitle: s.customCoverMode == 'always' ? 'Заменяет все обложки треков' : 'Если у трека нет обложки',
            imageUri: s.customCoverFallback,
            onPick: () => _pickMediaFor('cover'),
            onUrl: () => _openUrlInputDialog('cover', 'Заглушка обложки (URL)'),
            onClear: s.customCoverFallback.isEmpty ? null : () => _assignMedia('cover', ''),
          ),
          const SizedBox(height: 10),
          _mediaSlotCard(
            p,
            title: 'Фон ползунка в плеере',
            subtitle: 'Текстура или картинка внутри полосы перемотки',
            imageUri: s.customScrubberBg,
            onPick: () => _pickMediaFor('scrubber'),
            onUrl: () => _openUrlInputDialog('scrubber', 'Фон ползунка (URL)'),
            onClear: s.customScrubberBg.isEmpty ? null : () => _assignMedia('scrubber', ''),
          ),

          if (s.customCoverFallback.isNotEmpty) ...[
            const SizedBox(height: 12),
            KodaCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Режим заглушки обложки', style: KodaType.title(p.text, size: 14.5)),
                  const SizedBox(height: 10),
                  KodaSettingsSegmented(
                    options: const [('fallback', 'Только без обложки'), ('always', 'На всех треках')],
                    selected: s.customCoverMode,
                    onHaptic: widget.store.hapticSelection,
                    onSelect: (v) => widget.store.updateSettings(s.copyWith(customCoverMode: v)),
                  ),
                ],
              ),
            ),
          ],

          const KodaSettingsGroupLabel('Обработка фонов'),
          KodaCard(
            child: Column(
              children: [
                KodaSettingsSliderRow(
                  title: 'Размытие фона',
                  valueLabel: '${s.customBgBlur.round()} px',
                  value: s.customBgBlur,
                  min: 0.0,
                  max: 24.0,
                  onChanged: (v) => widget.store.updateSettings(s.copyWith(customBgBlur: v)),
                ),
                KodaSettingsSliderRow(
                  title: 'Затемнение фона',
                  valueLabel: '${(s.customBgDim * 100).round()}%',
                  value: s.customBgDim,
                  min: 0.0,
                  max: 0.85,
                  onChanged: (v) => widget.store.updateSettings(s.copyWith(customBgDim: v)),
                ),
              ],
            ),
          ),

          if (s.customMediaLibrary.isNotEmpty) ...[
            const KodaSettingsGroupLabel('Сохранённые изображения'),
            SizedBox(
              height: 82,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                itemCount: s.customMediaLibrary.length,
                separatorBuilder: (_, __) => const SizedBox(width: 10),
                itemBuilder: (_, idx) {
                  final uri = s.customMediaLibrary[idx];
                  return KodaTapScale(
                    scale: 0.94,
                    onTap: () => _applyFromLibrary(uri),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        width: 82,
                        height: 82,
                        color: p.surface2,
                        child: KodaSmartImage(source: uri, fit: BoxFit.cover, memCacheWidth: 200),
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ];
      },
    );
  }

  Widget _mediaSlotCard(
    KodaPalette p, {
    required String title,
    required String subtitle,
    required String imageUri,
    required VoidCallback onPick,
    required VoidCallback onUrl,
    VoidCallback? onClear,
  }) {
    return KodaCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: [
          Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  width: 52,
                  height: 52,
                  color: p.surface2,
                  child: imageUri.isNotEmpty
                      ? KodaSmartImage(source: imageUri, fit: BoxFit.cover, memCacheWidth: 160)
                      : Center(child: KodaVectorIcon(KodaIcon.customize, size: 20, color: p.text3)),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: KodaType.title(p.text, size: 14.5)),
                    const SizedBox(height: 2),
                    Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5)),
                  ],
                ),
              ),
              if (onClear != null)
                KodaTapScale(
                  scale: 0.88,
                  onTap: onClear,
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle),
                    child: Center(child: KodaVectorIcon(KodaIcon.close, size: 14, color: p.text2)),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: KodaPill(
                  label: _picking ? '...' : 'Из галереи',
                  height: 34,
                  active: imageUri.isEmpty,
                  onTap: _picking ? null : onPick,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: KodaPill(
                  label: 'По ссылке URL',
                  icon: KodaIcon.globe,
                  height: 34,
                  onTap: onUrl,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ==================== 7. «ОСНОВНЫЕ» (GENERAL, WAVE, PLAYLISTS, BACKUP) ====================
class KodaSettingsGeneralScreen extends StatelessWidget {
  final KodaStore store;
  const KodaSettingsGeneralScreen({super.key, required this.store});

  void _openJsonImportSheet(BuildContext context, KodaPalette p) {
    final ctrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
        ),
        padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: p.text3.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(4)))),
            const SizedBox(height: 16),
            Text('Импорт бэкапа (JSON)', style: KodaType.section(p.text)),
            const SizedBox(height: 12),
            TextField(
              controller: ctrl,
              maxLines: 6,
              keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
              style: KodaType.monoStyle(p.text, size: 12),
              decoration: InputDecoration(
                hintText: 'Вставьте JSON-бэкап KODA сюда...',
                hintStyle: KodaType.body(p.text3),
                filled: true,
                fillColor: p.surface2,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 14),
            KodaTapScale(
              scale: 0.97,
              onTap: () async {
                if (ctrl.text.trim().isEmpty) return;
                await store.importBackupJson(ctrl.text);
                if (ctx.mounted) Navigator.pop(ctx);
              },
              child: Container(
                width: double.infinity,
                height: 48,
                alignment: Alignment.center,
                decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(14)),
                child: Text('Восстановить медиатеку', style: KodaType.title(p.onAccent, size: 14.5, weight: FontWeight.w700)),
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return KodaSettingsSubPage(
      title: 'Основные',
      store: store,
      bodyBuilder: (ctx, p) {
        final s = store.settings;
        return [
          const KodaSettingsGroupLabel('Запуск и очередь'),
          KodaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Восстановление при запуске', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                KodaSettingsSegmented(
                  options: const [('none', 'Ничего'), ('track', 'Трек'), ('queue', 'Очередь'), ('both', 'Всё')],
                  selected: s.restoreOnStart,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(restoreOnStart: v)),
                ),
                Divider(height: 22, color: p.border),
                KodaSettingsSwitchRow(
                  title: 'Бесконечная очередь',
                  subtitle: 'Автоматически догружать волну 4.0 в конце списка',
                  value: s.continueQueue,
                  onChanged: (v) => store.updateSettings(s.copyWith(continueQueue: v)),
                ),
                Divider(height: 20, color: p.border),
                KodaSettingsSwitchRow(
                  title: 'Добавлять треки в начало плейлиста',
                  subtitle: 'Новые добавленные треки сразу сверху списка',
                  value: s.playlistInsertTop,
                  onChanged: (v) => store.updateSettings(s.copyWith(playlistInsertTop: v)),
                ),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('Инструменты и перенос'),
          KodaCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                KodaSettingsMenuTile(
                  icon: KodaIcon.sparkles,
                  iconColor: p.lime,
                  title: 'Движок волны и Оттенки вкуса',
                  subtitle: 'Источник: ${store.waveConfig.source.label}',
                  onTap: () => Navigator.of(ctx).push(MaterialPageRoute<void>(builder: (_) => KodaTasteScreen(store: store))),
                ),
                Divider(height: 1, indent: 60, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.download,
                  title: 'Перенос плейлистов',
                  subtitle: 'VK, YouTube, SoundCloud, Яндекс, Spotify',
                  onTap: () => Navigator.of(ctx).push(MaterialPageRoute<void>(builder: (_) => KodaImportScreen(store: store))),
                ),
                Divider(height: 1, indent: 60, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.mic,
                  title: 'KODA для артистов',
                  subtitle: 'Верификация и публикация своих треков',
                  onTap: () => Navigator.of(ctx).push(MaterialPageRoute<void>(builder: (_) => KodaArtistStudioScreen(store: store))),
                ),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('Резервная копия'),
          KodaCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                KodaSettingsMenuTile(
                  icon: KodaIcon.share,
                  title: 'Экспорт бэкапа (JSON)',
                  subtitle: 'Скопировать лайки, плейлисты и настройки',
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: store.exportBackupJson()));
                    store.hapticLight();
                    store.showToast('Бэкап медиатеки скопирован');
                  },
                ),
                Divider(height: 1, indent: 60, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.plus,
                  title: 'Восстановить из JSON',
                  subtitle: 'Загрузить сохранённую копию коллекции',
                  onTap: () => _openJsonImportSheet(ctx, p),
                ),
              ],
            ),
          ),
        ];
      },
    );
  }
}

// ==================== 8. «АУДИО» (QUALITY, DSP FX, FOCUS MODE, BACKGROUND, SLEEP TIMER) ====================
class KodaSettingsAudioScreen extends StatelessWidget {
  final KodaStore store;
  const KodaSettingsAudioScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return KodaSettingsSubPage(
      title: 'Аудио',
      store: store,
      bodyBuilder: (ctx, p) {
        final s = store.settings;
        return [
          const KodaSettingsGroupLabel('Качество и обработка'),
          KodaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Качество потока', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                KodaSettingsSegmented(
                  options: const [('eco', 'Эконом'), ('high', 'Высокое'), ('lossless', 'Lossless')],
                  selected: s.audioQuality,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(audioQuality: v)),
                ),
                Divider(height: 22, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.audioFx,
                  iconColor: store.fx.isModified ? p.lime : p.text,
                  title: 'Пульт звука EQ / FX',
                  subtitle: '6 полос EQ, Реверб 0–100%, 8D/16D, Slowed/Sped',
                  onTap: () => showKodaFxSheet(ctx, store),
                ),
                Divider(height: 20, color: p.border),
                KodaSettingsSwitchRow(
                  title: 'Антиблюр оригиналов',
                  subtitle: 'Подбирать полную версию трека без цензуры',
                  value: s.uncensoredMode,
                  onChanged: (v) => store.updateSettings(s.copyWith(uncensoredMode: v)),
                ),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('Поведение и фокус звука'),
          KodaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('При уведомлениях и навигации', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 3),
                Text('Что делать с музыкой, когда приходит звуковое уведомление', style: KodaType.caption(p.text2, size: 11.5)),
                const SizedBox(height: 10),
                KodaSettingsSegmented(
                  options: const [('duck', 'Приглушить'), ('pause', 'Пауза'), ('ignore', 'Игнорировать')],
                  selected: s.audioFocusMode,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(audioFocusMode: v)),
                ),
                Divider(height: 22, color: p.border),
                KodaSettingsSliderRow(
                  title: 'Кроссфейд',
                  valueLabel: s.crossfadeSec == 0 ? 'Выкл' : '${s.crossfadeSec} сек',
                  value: s.crossfadeSec.toDouble(),
                  min: 0,
                  max: 12,
                  divisions: 12,
                  onChanged: (v) => store.updateSettings(s.copyWith(crossfadeSec: v.round())),
                ),
                Divider(height: 18, color: p.border),
                KodaSettingsSwitchRow(
                  title: 'Бесшовное переключение',
                  subtitle: 'Без пауз между треками альбома',
                  value: s.gaplessPlayback,
                  onChanged: (v) => store.updateSettings(s.copyWith(gaplessPlayback: v)),
                ),
                Divider(height: 20, color: p.border),
                KodaSettingsSwitchRow(
                  title: 'Выравнивание громкости',
                  subtitle: 'Сглаживать перепады между площадками',
                  value: s.normalizeVolume,
                  onChanged: (v) => store.updateSettings(s.copyWith(normalizeVolume: v)),
                ),
                Divider(height: 20, color: p.border),
                KodaSettingsSwitchRow(
                  title: 'Фоновое воспроизведение',
                  subtitle: 'Продолжать играть при сворачивании и блокировке экрана',
                  value: s.keepAudioInBackground,
                  onChanged: (v) => store.updateSettings(s.copyWith(keepAudioInBackground: v)),
                ),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('Таймер сна'),
          KodaCard(
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [0, 15, 30, 45, 60].map((m) {
                return KodaPill(
                  label: m == 0 ? 'Выкл' : '$m мин',
                  height: 36,
                  active: m == 0 ? store.sleepMinutesLeft == 0 : false,
                  onTap: () => store.setSleepTimer(m),
                );
              }).toList(),
            ),
          ),
        ];
      },
    );
  }
}

// ==================== 9. «КЭШ И ПАМЯТЬ» ====================
class KodaSettingsCacheScreen extends StatelessWidget {
  final KodaStore store;
  const KodaSettingsCacheScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return KodaSettingsSubPage(
      title: 'Кэш и память',
      store: store,
      bodyBuilder: (ctx, p) {
        final s = store.settings;
        return [
          const KodaSettingsGroupLabel('Занято на устройстве'),
          KodaCard(
            child: Row(
              children: [
                _metric(p, store.offline.formattedSize(), 'Треки (${store.offline.count})'),
                Container(width: 1, height: 30, color: p.border),
                _metric(p, '${KodaApiClient.cachedCoverCount}', 'Обложки'),
                Container(width: 1, height: 30, color: p.border),
                _metric(p, '${KodaApiClient.cachedLyricsCount}', 'Тексты'),
              ],
            ),
          ),
          const KodaSettingsGroupLabel('Офлайн и лимит'),
          KodaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KodaSettingsSwitchRow(
                  title: 'Автоскачивание любимых',
                  subtitle: 'Сохранять трек на устройство при лайке',
                  value: s.autoDownloadLikes,
                  onChanged: (v) => store.updateSettings(s.copyWith(autoDownloadLikes: v)),
                ),
                Divider(height: 20, color: p.border),
                KodaSettingsSwitchRow(
                  title: 'Кэшировать прослушанное',
                  subtitle: 'Автоматически сохранять треки при игре',
                  value: s.autoDownloadOnPlay,
                  onChanged: (v) => store.updateSettings(s.copyWith(autoDownloadOnPlay: v)),
                ),
                Divider(height: 22, color: p.border),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Лимит кэша', style: KodaType.title(p.text, size: 14.5)),
                    Text(formatStorageLimitRu(s.offlineLimitGb), style: KodaType.monoStyle(p.lime, size: 12, weight: FontWeight.w700)),
                  ],
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [0.5, 1.0, 2.0, 5.0, 10.0, 0.0].map((gb) {
                    return KodaPill(
                      label: formatStorageLimitRu(gb),
                      height: 34,
                      active: (s.offlineLimitGb - gb).abs() < 0.05,
                      onTap: () => store.updateSettings(s.copyWith(offlineLimitGb: gb)),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
          const KodaSettingsGroupLabel('Очистка'),
          Row(
            children: [
              Expanded(
                child: KodaTapScale(
                  scale: 0.96,
                  onTap: store.clearCoversAndLyricsCache,
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: p.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.border)),
                    child: Text('Обложки и тексты', style: KodaType.caption(p.text, size: 13, weight: FontWeight.w600)),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: KodaTapScale(
                  scale: 0.96,
                  onTap: store.offline.count == 0 ? null : store.clearOfflineStorage,
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: store.offline.count == 0 ? p.surface : p.danger.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: store.offline.count == 0 ? p.border : p.danger.withValues(alpha: 0.35)),
                    ),
                    child: Text('Очистить треки', style: KodaType.caption(store.offline.count == 0 ? p.text3 : p.danger, size: 13, weight: FontWeight.w700)),
                  ),
                ),
              ),
            ],
          ),
        ];
      },
    );
  }

  Widget _metric(KodaPalette p, String val, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(val, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.monoStyle(p.text, size: 15, weight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11)),
        ],
      ),
    );
  }
}

// ==================== 10. «ПРИВАТНОСТЬ» ====================
class KodaSettingsPrivacyScreen extends StatelessWidget {
  final KodaStore store;
  const KodaSettingsPrivacyScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return KodaSettingsSubPage(
      title: 'Приватность',
      store: store,
      bodyBuilder: (ctx, p) {
        final s = store.settings;
        return [
          const KodaSettingsGroupLabel('Видимость профиля'),
          KodaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _privBlock(p, 'Кто видит статус «Онлайн»', s.visibilityOnline, (v) => store.updateSettings(s.copyWith(visibilityOnline: v))),
                const SizedBox(height: 16),
                _privBlock(p, 'Кто видит «Сейчас слушаю»', s.visibilityActivity, (v) => store.updateSettings(s.copyWith(visibilityActivity: v))),
                const SizedBox(height: 16),
                _privBlock(p, 'Кто видит статистику', s.visibilityStats, (v) => store.updateSettings(s.copyWith(visibilityStats: v))),
                const SizedBox(height: 16),
                _privBlock(p, 'Кто видит список друзей', s.visibilityFriends, (v) => store.updateSettings(s.copyWith(visibilityFriends: v))),
              ],
            ),
          ),
          const KodaSettingsGroupLabel('Сессия и комнаты'),
          KodaCard(
            child: Column(
              children: [
                KodaSettingsSwitchRow(
                  title: 'Приватная сессия',
                  subtitle: 'Не писать историю и не менять волну',
                  value: s.privateSession,
                  onChanged: (v) => store.updateSettings(s.copyWith(privateSession: v)),
                ),
                Divider(height: 20, color: p.border),
                KodaSettingsSwitchRow(
                  title: 'Слушать с вами',
                  subtitle: 'Разрешать друзьям подключаться к вашей комнате',
                  value: s.allowListenTogether,
                  onChanged: (v) => store.updateSettings(s.copyWith(allowListenTogether: v)),
                ),
              ],
            ),
          ),
        ];
      },
    );
  }

  Widget _privBlock(KodaPalette p, String title, String value, ValueChanged<String> onSelect) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: KodaType.title(p.text, size: 14)),
        const SizedBox(height: 8),
        KodaSettingsSegmented(
          options: const [('all', 'Все'), ('friends', 'Друзья'), ('none', 'Никто')],
          selected: value,
          onHaptic: store.hapticSelection,
          onSelect: onSelect,
        ),
      ],
    );
  }
}

// ==================== 11. «ПРОКСИ И СЕТЬ» ====================
class KodaSettingsProxyScreen extends StatefulWidget {
  final KodaStore store;
  const KodaSettingsProxyScreen({super.key, required this.store});

  @override
  State<KodaSettingsProxyScreen> createState() => _KodaSettingsProxyScreenState();
}

class _KodaSettingsProxyScreenState extends State<KodaSettingsProxyScreen> {
  late final TextEditingController _proxyCtrl;
  late final TextEditingController _scIdCtrl;

  @override
  void initState() {
    super.initState();
    _proxyCtrl = TextEditingController(text: widget.store.settings.customProxyUrl);
    _scIdCtrl = TextEditingController(text: widget.store.settings.scClientIdOverride);
  }

  @override
  void dispose() {
    _proxyCtrl.dispose();
    _scIdCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return KodaSettingsSubPage(
      title: 'Прокси и сеть',
      store: widget.store,
      bodyBuilder: (ctx, p) {
        final s = widget.store.settings;
        return [
          const KodaSettingsGroupLabel('Маршрутизация'),
          KodaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Режим прокси', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                KodaSettingsSegmented(
                  options: const [('off', 'Выкл'), ('builtin', 'Встроенный'), ('custom', 'Свой')],
                  selected: s.proxyMode,
                  onHaptic: widget.store.hapticSelection,
                  onSelect: (v) => widget.store.updateSettings(s.copyWith(proxyMode: v)),
                ),
                if (s.proxyMode == 'custom') ...[
                  const SizedBox(height: 12),
                  TextField(
                    controller: _proxyCtrl,
                    keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                    style: KodaType.monoStyle(p.text, size: 12.5),
                    onSubmitted: (v) => widget.store.updateSettings(s.copyWith(customProxyUrl: v.trim())),
                    decoration: InputDecoration(
                      hintText: 'http://user:pass@host:port',
                      hintStyle: KodaType.monoStyle(p.text3, size: 12),
                      filled: true,
                      fillColor: p.surface2,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
                      border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    ),
                  ),
                ],
                Divider(height: 22, color: p.border),
                KodaSettingsSwitchRow(
                  title: 'Проксировать обложки',
                  subtitle: 'Загружать обложки через шлюз при блокировках',
                  value: s.proxyCovers,
                  onChanged: (v) => widget.store.updateSettings(s.copyWith(proxyCovers: v)),
                ),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('SoundCloud API v2'),
          KodaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Свой SoundCloud Client ID (необязательно)', style: KodaType.title(p.text, size: 14)),
                const SizedBox(height: 4),
                Text('Оставьте пустым для автоматического определения ключа', style: KodaType.caption(p.text2, size: 12)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _scIdCtrl,
                        keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                        style: KodaType.monoStyle(p.text, size: 12),
                        decoration: InputDecoration(
                          hintText: 'Автоопределение',
                          hintStyle: KodaType.caption(p.text3, size: 12),
                          filled: true,
                          fillColor: p.surface2,
                          contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    KodaPill(
                      label: 'OK',
                      height: 38,
                      active: true,
                      onTap: () {
                        widget.store.updateSettings(s.copyWith(scClientIdOverride: _scIdCtrl.text.trim()));
                        widget.store.showToast('Ключ SoundCloud обновлён');
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ];
      },
    );
  }
}
