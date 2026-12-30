import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../data/services/koda_api.dart';
import '../../../data/services/koda_gateway.dart';
import '../../../state/koda_store.dart';
import '../../library/screens/koda_import_screen.dart';
import '../../player/widgets/koda_fx_sheet.dart';
import '../../studio/screens/koda_artist_studio_screen.dart';
import '../../taste/screens/koda_taste_screen.dart';
import '../widgets/koda_settings_widgets.dart';

// ==================== 5. «ЖЕСТЫ» (VISUAL SWIPE PREVIEW CARDS LIKE 00:06-00:13!) ====================
class KodaSettingsGesturesScreen extends StatefulWidget {
  final KodaStore store;
  const KodaSettingsGesturesScreen({super.key, required this.store});

  @override
  State<KodaSettingsGesturesScreen> createState() => _KodaSettingsGesturesScreenState();
}

class _KodaSettingsGesturesScreenState extends State<KodaSettingsGesturesScreen> {
  String _libSide = 'left';
  String _queueSide = 'left';
  String _miniSide = 'left';
  String _coverTap = 'double';

  (String label, KodaIcon icon) _metaForAction(String id) => switch (id) {
        'like' => ('Лайк', KodaIcon.heart),
        'queue' => ('В очередь', KodaIcon.plus),
        'remove' => ('Удалить', KodaIcon.trash),
        'next' => ('Следующий', KodaIcon.next),
        'prev' => ('Предыдущий', KodaIcon.prev),
        'focus' => ('Фокус', KodaIcon.focus),
        'lyrics' => ('Текст песни', KodaIcon.lyrics),
        _ => ('Отключено', KodaIcon.close),
      };

  Widget _buildSwipeZoneCard({
    required BuildContext context,
    required KodaPalette p,
    required String side,
    required ValueChanged<String> onSideChanged,
    required String currentAction,
    required List<String> actionIds,
    required ValueChanged<String> onSelectAction,
  }) {
    final (actLabel, actIcon) = _metaForAction(currentAction);
    final isLeft = side == 'left';

    return KodaCard(
      radius: 22,
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          KodaSettingsSegmented(
            options: const [('left', 'Свайп влево'), ('right', 'Свайп вправо')],
            selected: side,
            onHaptic: widget.store.hapticSelection,
            onSelect: onSideChanged,
          ),
          const SizedBox(height: 12),

          // Live Visual Swipe Track Mockup (tapping opens full action sheet!)
          KodaTapScale(
            scale: 0.98,
            onTap: () => showKodaOptionSheet(
              context: context,
              title: isLeft ? 'Свайп влево' : 'Свайп вправо',
              selectedId: currentAction,
              onHaptic: widget.store.hapticSelection,
              onSelect: onSelectAction,
              options: actionIds.map((id) {
                final (lbl, ic) = _metaForAction(id);
                return KodaSheetOption(id: id, title: lbl, icon: ic);
              }).toList(),
            ),
            child: Container(
              height: 64,
              decoration: BoxDecoration(
                color: p.surface2.withValues(alpha: 0.55),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: p.border, width: 0.8),
              ),
              clipBehavior: Clip.antiAlias,
              child: Row(
                children: [
                  if (!isLeft)
                    Container(
                      width: 96,
                      color: currentAction == 'none' ? p.surface2 : p.surface3,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          KodaVectorIcon(actIcon, size: 17, color: currentAction == 'none' ? p.text3 : p.lime),
                          const SizedBox(height: 4),
                          Text(
                            actLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KodaType.caption(currentAction == 'none' ? p.text3 : p.text, size: 10.5, weight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(width: 112, height: 7, decoration: BoxDecoration(color: p.text.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(4))),
                          const SizedBox(height: 7),
                          Container(width: 72, height: 5.5, decoration: BoxDecoration(color: p.text3.withValues(alpha: 0.35), borderRadius: BorderRadius.circular(4))),
                        ],
                      ),
                    ),
                  ),
                  if (isLeft)
                    Container(
                      width: 96,
                      color: currentAction == 'none' ? p.surface2 : p.surface3,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          KodaVectorIcon(actIcon, size: 17, color: currentAction == 'none' ? p.text3 : p.lime),
                          const SizedBox(height: 4),
                          Text(
                            actLabel,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KodaType.caption(currentAction == 'none' ? p.text3 : p.text, size: 10.5, weight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 11),
          // Quick horizontal action pills right below mockup (exact match to 00:06!)
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: actionIds.length,
              separatorBuilder: (_, __) => const SizedBox(width: 8),
              itemBuilder: (_, idx) {
                final id = actionIds[idx];
                final (lbl, ic) = _metaForAction(id);
                return KodaPill(
                  label: lbl,
                  icon: ic,
                  height: 34,
                  active: currentAction == id,
                  onTap: () {
                    widget.store.hapticSelection();
                    onSelectAction(id);
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return KodaSettingsSubPage(
      title: 'Жесты',
      store: store,
      bodyBuilder: (ctx, p) {
        final s = store.settings;
        final curCoverAct = _coverTap == 'double' ? s.doubleTapCover : s.tripleTapCover;
        const coverIds = ['focus', 'like', 'lyrics', 'next', 'none'];

        return [
          const KodaSettingsGroupLabel('Библиотека'),
          _buildSwipeZoneCard(
            context: ctx,
            p: p,
            side: _libSide,
            onSideChanged: (v) => setState(() => _libSide = v),
            currentAction: _libSide == 'left' ? s.swipeTrackLeft : s.swipeTrackRight,
            actionIds: const ['queue', 'like', 'none'],
            onSelectAction: (v) => store.updateSettings(
              _libSide == 'left' ? s.copyWith(swipeTrackLeft: v) : s.copyWith(swipeTrackRight: v),
            ),
          ),

          const KodaSettingsGroupLabel('Очередь'),
          _buildSwipeZoneCard(
            context: ctx,
            p: p,
            side: _queueSide,
            onSideChanged: (v) => setState(() => _queueSide = v),
            currentAction: _queueSide == 'left' ? s.swipeQueueLeft : s.swipeQueueRight,
            actionIds: const ['remove', 'like', 'none'],
            onSelectAction: (v) => store.updateSettings(
              _queueSide == 'left' ? s.copyWith(swipeQueueLeft: v) : s.copyWith(swipeQueueRight: v),
            ),
          ),

          const KodaSettingsGroupLabel('Мини-плеер'),
          _buildSwipeZoneCard(
            context: ctx,
            p: p,
            side: _miniSide,
            onSideChanged: (v) => setState(() => _miniSide = v),
            currentAction: _miniSide == 'left' ? s.swipeMiniLeft : s.swipeMiniRight,
            actionIds: const ['next', 'prev', 'like', 'none'],
            onSelectAction: (v) => store.updateSettings(
              _miniSide == 'left' ? s.copyWith(swipeMiniLeft: v) : s.copyWith(swipeMiniRight: v),
            ),
          ),

          const KodaSettingsGroupLabel('Плеер (нажатия по обложке)'),
          KodaCard(
            radius: 22,
            padding: const EdgeInsets.all(14),
            child: Column(
              children: [
                KodaSettingsSegmented(
                  options: const [('double', 'Двойной тап'), ('triple', 'Тройной тап')],
                  selected: _coverTap,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => setState(() => _coverTap = v),
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: coverIds.map((id) {
                    final (lbl, ic) = _metaForAction(id);
                    return KodaPill(
                      label: lbl,
                      icon: ic,
                      height: 34,
                      active: curCoverAct == id,
                      onTap: () {
                        store.hapticSelection();
                        store.updateSettings(
                          _coverTap == 'double' ? s.copyWith(doubleTapCover: id) : s.copyWith(tripleTapCover: id),
                        );
                      },
                    );
                  }).toList(),
                ),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('Отклик'),
          KodaCard(
            radius: 20,
            child: Column(
              children: [
                KodaSettingsSwitchRow(
                  title: 'Тактильный отклик (Haptics)',
                  subtitle: 'Вибрация при свайпах и переключениях',
                  value: s.haptics,
                  onChanged: (v) => store.updateSettings(s.copyWith(haptics: v)),
                ),
                Divider(height: 20, color: p.border),
                KodaSettingsSwitchRow(
                  title: 'Микро-звуки интерфейса',
                  subtitle: 'Тихий щелчок при нажатиях',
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

// ==================== 6. «КАСТОМИЗАЦИЯ» (EXACT 00:20-00:46 CLEAN SLOTS + LIBRARY + SHEET!) ====================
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
      'library' => s.copyWith(customMediaLibrary: lib),
      _ => s.copyWith(customCoverFallback: uri, customMediaLibrary: lib),
    };
    await widget.store.updateSettings(next);
    if (uri.isNotEmpty) {
      widget.store.showToast(target == 'library' ? 'Добавлено в библиотеку' : 'Изображение применено');
    } else {
      widget.store.showToast('Сброшено');
    }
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
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text('Отмена', style: KodaType.caption(p.text2, size: 14))),
          TextButton(
            onPressed: () {
              final url = ctrl.text.trim();
              Navigator.pop(ctx);
              if (url.startsWith('https://') && KodaGateway.safeExternalUri(url) != null) {
                _assignMedia(target, url);
              } else {
                widget.store.showToast('Укажите защищённую ссылку https://...');
              }
            },
            child: Text('Применить', style: KodaType.caption(p.lime, size: 14, weight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  void _openSlotActionSheet(String target, String title, String currentUri) {
    final p = KodaPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
          border: Border(top: BorderSide(color: p.borderHi, width: 0.85)),
        ),
        padding: EdgeInsets.fromLTRB(18, 12, 18, 18 + MediaQuery.of(ctx).padding.bottom),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: p.text3.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(4)))),
            const SizedBox(height: 14),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(title, style: KodaType.title(p.text, size: 17, weight: FontWeight.w700)),
            ),
            const SizedBox(height: 8),
            KodaSettingsMenuTile(
              icon: KodaIcon.customize,
              title: 'Выбрать из галереи',
              onTap: () {
                Navigator.pop(ctx);
                _pickMediaFor(target);
              },
            ),
            KodaSettingsMenuTile(
              icon: KodaIcon.globe,
              title: 'Вставить ссылку URL',
              onTap: () {
                Navigator.pop(ctx);
                _openUrlInputDialog(target, '$title (URL)');
              },
            ),
            if (currentUri.isNotEmpty)
              KodaSettingsMenuTile(
                icon: KodaIcon.trash,
                iconColor: p.danger,
                title: 'Убрать изображение',
                onTap: () {
                  Navigator.pop(ctx);
                  _assignMedia(target, '');
                },
              ),
          ],
        ),
      ),
    );
  }

  /// Exact Dotify 00:33 Image Preview & 2×2 Apply Sheet!
  void _openMediaItemSheet(String uri) {
    final p = KodaPalette.of(context);
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) => AnimatedBuilder(
        animation: widget.store,
        builder: (_, __) {
          final s = widget.store.settings;
          return Container(
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(top: BorderSide(color: p.borderHi, width: 0.85)),
            ),
            padding: EdgeInsets.fromLTRB(18, 12, 18, 22 + MediaQuery.of(ctx).padding.bottom),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: p.text3.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(4)))),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: SizedBox(
                    width: double.infinity,
                    height: 156,
                    child: KodaSmartImage(source: uri, fit: BoxFit.cover, memCacheWidth: 640),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Применить к', style: KodaType.caption(p.text2, size: 13, weight: FontWeight.w600)),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: KodaPill(
                        label: 'Фон прилож.',
                        icon: KodaIcon.home,
                        height: 40,
                        active: s.customAppBg == uri,
                        onTap: () => _assignMedia('app', s.customAppBg == uri ? '' : uri),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: KodaPill(
                        label: 'Фон плеера',
                        icon: KodaIcon.vinyl,
                        height: 40,
                        active: s.customPlayerBg == uri,
                        onTap: () => _assignMedia('player', s.customPlayerBg == uri ? '' : uri),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: KodaPill(
                        label: 'Обложка',
                        icon: KodaIcon.customize,
                        height: 40,
                        active: s.customCoverFallback == uri,
                        onTap: () => _assignMedia('cover', s.customCoverFallback == uri ? '' : uri),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: KodaPill(
                        label: 'Ползунок',
                        icon: KodaIcon.sliders,
                        height: 40,
                        active: s.customScrubberBg == uri,
                        onTap: () => _assignMedia('scrubber', s.customScrubberBg == uri ? '' : uri),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Text('Режим обложки', style: KodaType.caption(p.text2, size: 13, weight: FontWeight.w600)),
                const SizedBox(height: 8),
                KodaSettingsSegmented(
                  options: const [('always', 'Всегда'), ('fallback', 'Заглушка')],
                  selected: s.customCoverMode,
                  onHaptic: widget.store.hapticSelection,
                  onSelect: (v) => widget.store.updateSettings(s.copyWith(customCoverMode: v)),
                ),
                const SizedBox(height: 14),
                Center(
                  child: TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      final lib = List<String>.of(s.customMediaLibrary)..remove(uri);
                      widget.store.updateSettings(s.copyWith(
                        customMediaLibrary: lib,
                        customAppBg: s.customAppBg == uri ? '' : s.customAppBg,
                        customPlayerBg: s.customPlayerBg == uri ? '' : s.customPlayerBg,
                        customCoverFallback: s.customCoverFallback == uri ? '' : s.customCoverFallback,
                        customScrubberBg: s.customScrubberBg == uri ? '' : s.customScrubberBg,
                      ));
                    },
                    icon: KodaVectorIcon(KodaIcon.trash, size: 16, color: p.danger),
                    label: Text('Удалить', style: KodaType.caption(p.danger, size: 14, weight: FontWeight.w600)),
                  ),
                ),
              ],
            ),
          );
        },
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

  @override
  Widget build(BuildContext context) {
    return KodaSettingsSubPage(
      title: 'Кастомизация',
      store: widget.store,
      bodyBuilder: (ctx, p) {
        final s = widget.store.settings;
        return [
          // 1. Активно — 4 ultra-clean rows (exact match to 00:20 & 00:40!)
          const KodaSettingsGroupLabel('Активно'),
          KodaCard(
            radius: 20,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                _activeSlotRow(p, KodaIcon.home, 'Фон приложения', s.customAppBg, () => _openSlotActionSheet('app', 'Фон приложения', s.customAppBg)),
                Divider(height: 1, indent: 50, color: p.border),
                _activeSlotRow(p, KodaIcon.vinyl, 'Фон плеера', s.customPlayerBg, () => _openSlotActionSheet('player', 'Фон плеера', s.customPlayerBg)),
                Divider(height: 1, indent: 50, color: p.border),
                _activeSlotRow(p, KodaIcon.customize, 'Обложка', s.customCoverFallback, () => _openSlotActionSheet('cover', 'Обложка', s.customCoverFallback)),
                Divider(height: 1, indent: 50, color: p.border),
                _activeSlotRow(p, KodaIcon.sliders, 'Ползунок', s.customScrubberBg, () => _openSlotActionSheet('scrubber', 'Ползунок', s.customScrubberBg)),
              ],
            ),
          ),

          // 2. Библиотека (exact match to 00:20 & 00:46!)
          KodaSettingsGroupLabel(
            'Библиотека',
            trailing: GestureDetector(
              onTap: _picking ? null : () => _pickMediaFor('library'),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: KodaVectorIcon(KodaIcon.plus, size: 18, color: p.text2),
              ),
            ),
          ),
          if (s.customMediaLibrary.isEmpty)
            KodaCard(
              radius: 20,
              onTap: _picking ? null : () => _pickMediaFor('library'),
              padding: const EdgeInsets.symmetric(vertical: 28, horizontal: 20),
              child: Column(
                children: [
                  KodaVectorIcon(KodaIcon.plus, size: 22, color: p.text2),
                  const SizedBox(height: 10),
                  Text('Нет элементов', style: KodaType.title(p.text, size: 15.5, weight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                    'Добавляйте изображения для кастомизации',
                    textAlign: TextAlign.center,
                    style: KodaType.caption(p.text3, size: 12.5),
                  ),
                ],
              ),
            )
          else
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
                childAspectRatio: 0.92,
              ),
              itemCount: s.customMediaLibrary.length,
              itemBuilder: (_, idx) {
                final uri = s.customMediaLibrary[idx];
                final used = s.customAppBg == uri ||
                    s.customPlayerBg == uri ||
                    s.customCoverFallback == uri ||
                    s.customScrubberBg == uri;
                return KodaTapScale(
                  scale: 0.95,
                  onTap: () => _openMediaItemSheet(uri),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(16),
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        Container(color: p.surface2, child: KodaSmartImage(source: uri, fit: BoxFit.cover, memCacheWidth: 260)),
                        if (used)
                          Positioned(
                            top: 6,
                            right: 6,
                            child: Container(
                              width: 22,
                              height: 22,
                              decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.65), shape: BoxShape.circle),
                              child: Center(child: KodaVectorIcon(KodaIcon.check, size: 12, color: p.lime)),
                            ),
                          ),
                      ],
                    ),
                  ),
                );
              },
            ),

          // 3. Пресеты (exact match to 00:20!)
          KodaSettingsGroupLabel(
            'Пресеты',
            trailing: GestureDetector(
              onTap: _openSavePresetDialog,
              child: Text('+ Сохранить', style: KodaType.caption(p.lime, size: 12.5, weight: FontWeight.w700)),
            ),
          ),
          if (s.customLookPresets.isEmpty)
            KodaCard(
              radius: 20,
              onTap: _openSavePresetDialog,
              padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 20),
              child: Column(
                children: [
                  KodaVectorIcon(KodaIcon.bookmark, size: 22, color: p.text2),
                  const SizedBox(height: 10),
                  Text('Нет сохранённых пресетов', style: KodaType.title(p.text, size: 15, weight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(
                    'Создайте пресет, чтобы сохранить текущие настройки',
                    textAlign: TextAlign.center,
                    style: KodaType.caption(p.text3, size: 12.5),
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
                  padding: const EdgeInsets.only(left: 13, right: 6),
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
                        child: Text(pr.name, style: KodaType.caption(p.text, size: 13, weight: FontWeight.w600)),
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

          const KodaSettingsGroupLabel('Обработка фона'),
          KodaCard(
            radius: 20,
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
        ];
      },
    );
  }

  Widget _activeSlotRow(KodaPalette p, KodaIcon icon, String title, String uri, VoidCallback onTap) {
    final active = uri.isNotEmpty;
    return KodaSettingsMenuTile(
      icon: icon,
      iconColor: active ? p.lime : p.text2,
      title: title,
      subtitle: active ? 'Активно' : 'Не используется',
      trailing: KodaVectorIcon(active ? KodaIcon.check : KodaIcon.plus, size: 17, color: active ? p.lime : p.text3),
      onTap: onTap,
    );
  }
}

// ==================== 7. «ОСНОВНЫЕ» ====================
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
            radius: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Восстановление при запуске', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                const SizedBox(height: 8),
                KodaSettingsSegmented(
                  options: const [('none', 'Ничего'), ('track', 'Трек'), ('queue', 'Очередь'), ('both', 'Всё')],
                  selected: s.restoreOnStart,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(restoreOnStart: v)),
                ),
                if (s.restoreOnStart != 'none') ...[
                  Divider(height: 20, color: p.border),
                  KodaSettingsSwitchRow(
                    title: 'Продолжать воспроизведение',
                    subtitle: 'Сразу запускать восстановленный трек с сохранённой секунды',
                    value: s.autoPlayOnStart,
                    onChanged: (v) => store.updateSettings(s.copyWith(autoPlayOnStart: v)),
                  ),
                ],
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
            radius: 20,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                KodaSettingsMenuTile(
                  icon: KodaIcon.sparkles,
                  iconColor: p.lime,
                  title: 'Движок волны и Оттенки вкуса',
                  valueText: store.waveConfig.source.label,
                  onTap: () => Navigator.of(ctx).push(MaterialPageRoute<void>(builder: (_) => KodaTasteScreen(store: store))),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.download,
                  title: 'Перенос плейлистов',
                  onTap: () => Navigator.of(ctx).push(MaterialPageRoute<void>(builder: (_) => KodaImportScreen(store: store))),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.mic,
                  title: 'KODA для артистов',
                  onTap: () => Navigator.of(ctx).push(MaterialPageRoute<void>(builder: (_) => KodaArtistStudioScreen(store: store))),
                ),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('Резервная копия'),
          KodaCard(
            radius: 20,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                KodaSettingsMenuTile(
                  icon: KodaIcon.share,
                  title: 'Экспорт бэкапа (JSON)',
                  onTap: () {
                    Clipboard.setData(ClipboardData(text: store.exportBackupJson()));
                    store.hapticLight();
                    store.showToast('Бэкап медиатеки скопирован');
                  },
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.plus,
                  title: 'Восстановить из JSON',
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

// ==================== 8. «АУДИО» ====================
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
            radius: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Качество потока', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                const SizedBox(height: 8),
                KodaSettingsSegmented(
                  options: const [('eco', 'Эконом'), ('high', 'Высокое'), ('lossless', 'Lossless')],
                  selected: s.audioQuality,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(audioQuality: v)),
                ),
                Divider(height: 22, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.audioFx,
                  iconColor: store.fx.isModified ? p.lime : p.text2,
                  title: 'Пульт звука EQ / FX',
                  valueText: store.fx.isModified ? 'Вкл' : null,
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
            radius: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('При уведомлениях', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                const SizedBox(height: 8),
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
                  subtitle: 'Продолжать играть при блокировке экрана',
                  value: s.keepAudioInBackground,
                  onChanged: (v) => store.updateSettings(s.copyWith(keepAudioInBackground: v)),
                ),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('Таймер сна'),
          KodaCard(
            radius: 20,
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

// ==================== 9. «КЭШ» ====================
class KodaSettingsCacheScreen extends StatelessWidget {
  final KodaStore store;
  const KodaSettingsCacheScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return KodaSettingsSubPage(
      title: 'Кэш',
      store: store,
      bodyBuilder: (ctx, p) {
        final s = store.settings;
        return [
          const KodaSettingsGroupLabel('Занято на устройстве'),
          KodaCard(
            radius: 20,
            child: Row(
              children: [
                _metric(p, store.offline.formattedSize(store.offline.autoCacheBytes), 'Автокэш (${store.offline.autoCacheCount})'),
                Container(width: 1, height: 30, color: p.border),
                _metric(p, store.offline.formattedSize(store.offline.manualBytes), 'Скачано (${store.offline.manualCount})'),
                Container(width: 1, height: 30, color: p.border),
                _metric(p, '${KodaApiClient.cachedCoverCount + KodaApiClient.cachedLyricsCount}', 'Мета'),
              ],
            ),
          ),
          const KodaSettingsGroupLabel('Офлайн и лимит'),
          KodaCard(
            radius: 20,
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
                  subtitle: 'Автосохранение треков через 5 сек игры для мгновенного старта',
                  value: s.autoDownloadOnPlay,
                  onChanged: (v) => store.updateSettings(s.copyWith(autoDownloadOnPlay: v)),
                ),
                Divider(height: 20, color: p.border),
                KodaSettingsSwitchRow(
                  title: 'Умный авто-офлайн по Wi-Fi',
                  subtitle: store.wifiOfflineRunning
                      ? 'Идёт фоновая докачка треков по Wi-Fi...'
                      : 'Тихо докачивать до 25 недавних и любимых треков только по Wi-Fi',
                  value: s.smartWifiOffline,
                  onChanged: (v) => store.updateSettings(s.copyWith(smartWifiOffline: v)),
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
                  onTap: store.offline.autoCacheCount == 0 ? null : store.clearAutoCacheOnly,
                  child: Container(
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: store.offline.autoCacheCount == 0 ? p.surface : p.surface2,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.border),
                    ),
                    child: Text(
                      'Очистить автокэш',
                      style: KodaType.caption(store.offline.autoCacheCount == 0 ? p.text3 : p.text, size: 13, weight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          KodaTapScale(
            scale: 0.97,
            onTap: store.offline.count == 0 ? null : store.clearOfflineStorage,
            child: Container(
              height: 46,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: store.offline.count == 0 ? p.surface : p.danger.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: store.offline.count == 0 ? p.border : p.danger.withValues(alpha: 0.35)),
              ),
              child: Text(
                'Удалить все сохранённые треки (${store.offline.formattedSize()})',
                style: KodaType.caption(store.offline.count == 0 ? p.text3 : p.danger, size: 13, weight: FontWeight.w700),
              ),
            ),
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
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text3, size: 11)),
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
            radius: 20,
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
            radius: 20,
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

// ==================== 11. «ПРОКСИ» ====================
class KodaSettingsProxyScreen extends StatefulWidget {
  final KodaStore store;
  const KodaSettingsProxyScreen({super.key, required this.store});

  @override
  State<KodaSettingsProxyScreen> createState() => _KodaSettingsProxyScreenState();
}

class _KodaSettingsProxyScreenState extends State<KodaSettingsProxyScreen> {
  late final TextEditingController _proxyCtrl;
  late final TextEditingController _vlessCtrl;
  late final TextEditingController _localProxyCtrl;
  late final TextEditingController _scIdCtrl;
  bool _testingGateway = false;
  String? _gatewayStatus;
  bool _gatewayOk = false;

  Future<void> _testGateway() async {
    if (_testingGateway) return;
    setState(() {
      _testingGateway = true;
      _gatewayStatus = 'Проверяем соединение...';
    });
    final res = await widget.store.api.checkGatewayHealth();
    if (!mounted) return;
    setState(() {
      _testingGateway = false;
      _gatewayOk = res.ok;
      _gatewayStatus = res.detail;
    });
  }

  @override
  void initState() {
    super.initState();
    _proxyCtrl = TextEditingController(text: widget.store.settings.customProxyUrl);
    _vlessCtrl = TextEditingController(text: widget.store.settings.vlessKey);
    _localProxyCtrl = TextEditingController(text: widget.store.settings.localProxyHost);
    _scIdCtrl = TextEditingController(text: widget.store.settings.scClientIdOverride);
  }

  @override
  void dispose() {
    _proxyCtrl.dispose();
    _vlessCtrl.dispose();
    _localProxyCtrl.dispose();
    _scIdCtrl.dispose();
    super.dispose();
  }

  Future<void> _openInVlessClient(String schemePrefix, String rawKey) async {
    final enc = Uri.encodeComponent(rawKey.trim());
    final uri = Uri.tryParse('$schemePrefix$enc');
    if (uri != null) {
      try {
        final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
        if (!ok) {
          await Clipboard.setData(ClipboardData(text: rawKey.trim()));
          widget.store.showToast('Ключ VLESS скопирован — вставьте его в VPN-клиент');
        }
      } catch (_) {
        await Clipboard.setData(ClipboardData(text: rawKey.trim()));
        widget.store.showToast('Ключ VLESS скопирован — вставьте его в VPN-клиент');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return KodaSettingsSubPage(
      title: 'Сеть и VLESS',
      store: widget.store,
      bodyBuilder: (ctx, p) {
        final s = widget.store.settings;
        return [
          const KodaSettingsGroupLabel('Маршрутизация'),
          KodaCard(
            radius: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Режим прокси', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                const SizedBox(height: 8),
                KodaSettingsSegmented(
                  options: const [('off', 'Выкл'), ('builtin', 'Встроенный'), ('custom', 'Свой')],
                  selected: s.proxyMode,
                  onHaptic: widget.store.hapticSelection,
                  onSelect: (v) => widget.store.updateSettings(s.copyWith(proxyMode: v)),
                ),
                const SizedBox(height: 8),
                Text(
                  s.proxyMode == 'builtin'
                      ? 'Встроенный шлюз KODA (${KodaGateway.defaultGateway.replaceFirst('https://', '')}) — работа в РФ без VPN и быстрая раздача кэша.'
                      : (s.proxyMode == 'custom'
                          ? 'Укажите адрес своего Caddy-шлюза (например https://stream.site.ru).'
                          : 'Прямое подключение к серверам (требует VPN в РФ).'),
                  style: KodaType.caption(p.text3, size: 11.5),
                ),
                if (s.proxyMode == 'custom') ...[
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: _proxyCtrl,
                          keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                          style: KodaType.monoStyle(p.text, size: 12.5),
                          onSubmitted: (v) {
                            final clean = v.trim();
                            if (clean.isNotEmpty && !KodaGateway.isSafeHttpsOrigin(clean)) {
                              widget.store.showToast('Только защищённый HTTPS-адрес (https://...)');
                              return;
                            }
                            widget.store.updateSettings(s.copyWith(customProxyUrl: clean));
                          },
                          decoration: InputDecoration(
                            hintText: 'https://stream.yourdomain.ru',
                            hintStyle: KodaType.monoStyle(p.text3, size: 12),
                            filled: true,
                            fillColor: p.surface2,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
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
                          final clean = _proxyCtrl.text.trim();
                          if (clean.isNotEmpty && !KodaGateway.isSafeHttpsOrigin(clean)) {
                            widget.store.showToast('Только защищённый HTTPS-адрес (https://...)');
                            return;
                          }
                          widget.store.updateSettings(s.copyWith(customProxyUrl: clean));
                          widget.store.showToast('Адрес шлюза сохранён');
                        },
                      ),
                    ],
                  ),
                ],
                const SizedBox(height: 12),
                Row(
                  children: [
                    KodaPill(
                      label: _testingGateway ? 'Проверка...' : 'Проверить шлюз',
                      icon: KodaIcon.bolt,
                      height: 34,
                      active: _gatewayOk,
                      limeActive: true,
                      onTap: _testingGateway ? null : _testGateway,
                    ),
                    if (_gatewayStatus != null) ...[
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          _gatewayStatus!,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: KodaType.caption(_gatewayOk ? p.lime : p.text2, size: 11.5, weight: FontWeight.w600),
                        ),
                      ),
                    ],
                  ],
                ),
                Divider(height: 22, color: p.border),
                KodaSettingsSwitchRow(
                  title: 'Проксировать обложки',
                  subtitle: 'Загружать обложки SoundCloud / YouTube / Deezer через шлюз без VPN',
                  value: s.proxyCovers,
                  onChanged: (v) => widget.store.updateSettings(s.copyWith(proxyCovers: v)),
                ),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('VLESS-ключ и локальный прокси'),
          KodaCard(
            radius: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Ваш ключ VLESS (vless://)', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 4),
                Text(
                  'Сохраните ключ VLESS для быстрого запуска в V2RayTun / Happ / Streisand. Если провайдер режет sslip.io — укажите свой домен выше или включите VLESS.',
                  style: KodaType.caption(p.text3, size: 11.5),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _vlessCtrl,
                        keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                        style: KodaType.monoStyle(p.text, size: 11.5),
                        decoration: InputDecoration(
                          hintText: 'vless://uuid@host:443?security=reality...',
                          hintStyle: KodaType.monoStyle(p.text3, size: 11),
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
                        final raw = _vlessCtrl.text.trim();
                        if (raw.isNotEmpty && KodaVlessConfig.tryParse(raw) == null) {
                          widget.store.showToast('Неверный формат ключа (должен начинаться с vless://)');
                          return;
                        }
                        widget.store.updateSettings(s.copyWith(vlessKey: raw));
                        widget.store.showToast(raw.isEmpty ? 'Ключ VLESS очищен' : 'Ключ VLESS сохранён');
                      },
                    ),
                  ],
                ),
                Builder(
                  builder: (_) {
                    final parsed = KodaVlessConfig.tryParse(s.vlessKey);
                    if (parsed == null) return const SizedBox.shrink();
                    return Padding(
                      padding: const EdgeInsets.only(top: 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(11),
                            decoration: BoxDecoration(
                              color: p.lime.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(13),
                              border: Border.all(color: p.lime.withValues(alpha: 0.40), width: 0.8),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(parsed.remark, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.lime, size: 13.5, weight: FontWeight.w700)),
                                const SizedBox(height: 2),
                                Text(
                                  '${parsed.host}:${parsed.port} · ${parsed.security.toUpperCase()} · SNI: ${parsed.sni}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: KodaType.monoStyle(p.text2, size: 10.5),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 7,
                            runSpacing: 7,
                            children: [
                              KodaPill(label: 'V2RayTun', height: 30, active: true, limeActive: true, onTap: () => _openInVlessClient('v2raytun://import/', parsed.rawUri)),
                              KodaPill(label: 'Happ', height: 30, active: true, limeActive: true, onTap: () => _openInVlessClient('happ://add/', parsed.rawUri)),
                              KodaPill(label: 'Streisand', height: 30, active: true, limeActive: true, onTap: () => _openInVlessClient('streisand://import/', parsed.rawUri)),
                              KodaPill(
                                label: 'Копировать',
                                height: 30,
                                onTap: () {
                                  Clipboard.setData(ClipboardData(text: parsed.rawUri));
                                  widget.store.showToast('Ключ VLESS скопирован');
                                },
                              ),
                            ],
                          ),
                        ],
                      ),
                    );
                  },
                ),
                Divider(height: 24, color: p.border),
                Text('Локальный HTTP-прокси (если запущен Xray/Happ)', style: KodaType.title(p.text, size: 13.5)),
                const SizedBox(height: 4),
                Text('Например 127.0.0.1:10809 — направит трафик KODA через локальный туннель', style: KodaType.caption(p.text3, size: 11.5)),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _localProxyCtrl,
                        keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                        style: KodaType.monoStyle(p.text, size: 12),
                        decoration: InputDecoration(
                          hintText: '127.0.0.1:10809 (пусто = выкл)',
                          hintStyle: KodaType.monoStyle(p.text3, size: 11.5),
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
                        widget.store.updateSettings(s.copyWith(localProxyHost: _localProxyCtrl.text.trim()));
                        widget.store.showToast(_localProxyCtrl.text.trim().isEmpty ? 'Локальный прокси выключен' : 'Локальный прокси применён');
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('SoundCloud API v2'),
          KodaCard(
            radius: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Свой SoundCloud Client ID', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 4),
                Text('Оставьте пустым для автоматического ключа', style: KodaType.caption(p.text3, size: 12)),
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
