import 'dart:io';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../core/ui/koda_wave_ribbon.dart';
import '../../../state/koda_store.dart';
import '../widgets/koda_settings_widgets.dart';

// ==================== 1. «ВИД» (EXACT DOTIFY-INSPIRED VISUAL GRID + SHEETS!) ====================
class KodaSettingsAppearanceScreen extends StatelessWidget {
  final KodaStore store;
  const KodaSettingsAppearanceScreen({super.key, required this.store});

  Widget _dockThumb(KodaPalette p, String id, {bool active = false}) {
    final isPill = id == 'floating' || id == 'compact';
    final isCompact = id == 'compact';
    final isRounded = id == 'rounded';
    return Container(
      width: 54,
      height: 36,
      padding: EdgeInsets.fromLTRB(isCompact ? 9 : (isPill ? 4 : 0), 0, isCompact ? 9 : (isPill ? 4 : 0), isPill ? 4 : 0),
      decoration: BoxDecoration(
        color: p.surface2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: active ? p.lime : p.border, width: active ? 1.3 : 0.8),
      ),
      alignment: Alignment.bottomCenter,
      child: Container(
        height: isCompact ? 12 : 15,
        decoration: BoxDecoration(
          color: p.surface3,
          borderRadius: isPill
              ? BorderRadius.circular(999)
              : (isRounded ? const BorderRadius.vertical(top: Radius.circular(6)) : BorderRadius.zero),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(4, (i) {
            return Container(
              width: i == 0 ? 6 : 3.2,
              height: 3.2,
              decoration: BoxDecoration(
                color: i == 0 ? p.lime : p.text3.withValues(alpha: 0.65),
                borderRadius: BorderRadius.circular(2),
              ),
            );
          }),
        ),
      ),
    );
  }

  Widget _glassTierPreview(KodaPalette p, String tier, bool active) {
    final alpha = tier == 'none' ? 0.96 : (tier == 'ultra' ? 0.45 : 0.68);
    return Container(
      width: double.infinity,
      height: 46,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        color: p.surface2.withValues(alpha: alpha),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: active ? p.lime : p.borderHi,
          width: active ? 1.5 : 0.85,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 24,
            height: 24,
            decoration: BoxDecoration(
              color: p.text.withValues(alpha: tier == 'ultra' ? 0.25 : 0.55),
              shape: BoxShape.circle,
            ),
          ),
          const Spacer(),
          Container(
            width: 16,
            height: 16,
            decoration: BoxDecoration(
              color: p.text3.withValues(alpha: 0.45),
              shape: BoxShape.circle,
            ),
          ),
        ],
      ),
    );
  }

  void _openDockStyleSheet(BuildContext context, KodaPalette p) {
    final s = store.settings;
    showKodaOptionSheet(
      context: context,
      title: 'Стиль вкладок (Док)',
      selectedId: s.dockStyle,
      onHaptic: store.hapticSelection,
      onSelect: (v) => store.updateSettings(s.copyWith(dockStyle: v)),
      options: [
        KodaSheetOption(
          id: 'classic',
          title: 'Стандартный',
          subtitle: 'Панель во всю нижнюю кромку',
          preview: _dockThumb(p, 'classic', active: s.dockStyle == 'classic'),
        ),
        KodaSheetOption(
          id: 'rounded',
          title: 'Закруглённый',
          subtitle: 'Та же панель со скруглёнными верхними углами',
          preview: _dockThumb(p, 'rounded', active: s.dockStyle == 'rounded'),
        ),
        KodaSheetOption(
          id: 'floating',
          title: 'Плавающий',
          subtitle: 'Стеклянная капсула парит над кромкой',
          preview: _dockThumb(p, 'floating', active: s.dockStyle == 'floating'),
        ),
        KodaSheetOption(
          id: 'compact',
          title: 'Компактный',
          subtitle: 'Узкая минималистичная капсула без подписей',
          preview: _dockThumb(p, 'compact', active: s.dockStyle == 'compact'),
        ),
      ],
    );
  }

  void _openFontPickerSheet(BuildContext context, KodaPalette p) {
    final fonts = [
      ('KodaDisplay', 'KODA Sans', 'KodaDisplay'),
      ('System', 'Системный', null),
      ('KodaMono', 'KODA Mono', 'KodaMono'),
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return AnimatedBuilder(
          animation: store,
          builder: (_, __) {
            final curFontId = store.settings.appFontFamily;
            final activeEntry = fonts.firstWhere((e) => e.$1 == curFontId, orElse: () => fonts.first);
            return Container(
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(top: BorderSide(color: p.borderHi, width: 0.85)),
              ),
              padding: EdgeInsets.fromLTRB(20, 10, 20, 22 + MediaQuery.of(ctx).padding.bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 38, height: 4, decoration: BoxDecoration(color: p.text3.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(4))),
                  const SizedBox(height: 16),
                  // Giant live typography preview box (matching 02:38 of video!)
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 18),
                    decoration: BoxDecoration(
                      color: p.surface2,
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(color: p.border, width: 0.8),
                    ),
                    child: Column(
                      children: [
                        Text(
                          'Аа Яя 123',
                          style: TextStyle(
                            fontFamily: activeEntry.$3,
                            fontSize: 32,
                            fontWeight: FontWeight.w700,
                            color: p.text,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(activeEntry.$2, style: KodaType.caption(p.text3, size: 13)),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  ...fonts.map((entry) {
                    final active = curFontId == entry.$1;
                    return KodaTapScale(
                      scale: 0.98,
                      onTap: () {
                        store.hapticSelection();
                        store.updateSettings(store.settings.copyWith(appFontFamily: entry.$1));
                      },
                      child: Container(
                        margin: const EdgeInsets.symmetric(vertical: 3),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                        decoration: BoxDecoration(
                          color: active ? p.surface2 : Colors.transparent,
                          borderRadius: BorderRadius.circular(14),
                          border: active ? Border.all(color: p.borderHi, width: 0.8) : null,
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Text(
                                entry.$2,
                                style: TextStyle(
                                  fontFamily: entry.$3,
                                  fontSize: 16,
                                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                                  color: active ? p.lime : p.text,
                                ),
                              ),
                            ),
                            Text(
                              'Аа Яя 123',
                              style: TextStyle(
                                fontFamily: entry.$3,
                                fontSize: 14,
                                color: p.text3,
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        );
      },
    );
  }

  void _openGlassTierSheet(BuildContext context, KodaPalette p) {
    final tiers = [
      ('balance', 'Баланс'),
      ('ultra', 'Ультра'),
      ('none', 'Без блюра'),
    ];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return AnimatedBuilder(
          animation: store,
          builder: (_, __) {
            final cur = store.settings.glassEnabled ? store.settings.glassTier : 'none';
            return Container(
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(top: BorderSide(color: p.borderHi, width: 0.85)),
              ),
              padding: EdgeInsets.fromLTRB(20, 10, 20, 22 + MediaQuery.of(ctx).padding.bottom),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(width: 38, height: 4, decoration: BoxDecoration(color: p.text3.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(4))),
                  const SizedBox(height: 16),
                  ...tiers.map((t) {
                    final active = cur == t.$1;
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 14),
                      child: KodaTapScale(
                        scale: 0.97,
                        onTap: () {
                          store.hapticSelection();
                          store.updateSettings(store.settings.copyWith(
                            glassTier: t.$1,
                            glassEnabled: t.$1 != 'none',
                          ));
                          Navigator.of(ctx).pop();
                        },
                        child: Column(
                          children: [
                            _glassTierPreview(p, t.$1, active),
                            const SizedBox(height: 6),
                            Text(
                              t.$2,
                              style: KodaType.caption(active ? p.lime : p.text2, size: 13.5, weight: active ? FontWeight.w700 : FontWeight.w500),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            );
          },
        );
      },
    );
  }


  String _colorToHex(Color c) {
    final r = (c.r * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final g = (c.g * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    final b = (c.b * 255).round().clamp(0, 255).toRadixString(16).padLeft(2, '0');
    return '#${(r + g + b).toUpperCase()}';
  }

  void _openCustomAccentSheet(BuildContext context, KodaPalette p) {
    final initialColor = KodaPalette.parseHexColor(store.settings.customAccentHex) ?? const Color(0xFF7CC4FF);
    HSLColor curHsl = HSLColor.fromColor(initialColor);
    if (curHsl.saturation < 0.15) curHsl = curHsl.withSaturation(0.75);
    if (curHsl.lightness < 0.35 || curHsl.lightness > 0.85) curHsl = curHsl.withLightness(0.62);
    final hexCtrl = TextEditingController(text: _colorToHex(curHsl.toColor()));

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            final previewCol = curHsl.toColor();
            final onCol = previewCol.computeLuminance() > 0.45 ? Colors.black : Colors.white;

            void applyColor(HSLColor nextHsl) {
              curHsl = nextHsl;
              final hex = _colorToHex(curHsl.toColor());
              hexCtrl.text = hex;
              setSheet(() {});
            }

            return Container(
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(top: BorderSide(color: p.borderHi, width: 0.85)),
              ),
              padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 38,
                      height: 4,
                      decoration: BoxDecoration(
                        color: p.text3.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: previewCol,
                          shape: BoxShape.circle,
                          border: Border.all(color: p.borderHi, width: 1.0),
                          boxShadow: [
                            BoxShadow(color: previewCol.withValues(alpha: 0.45), blurRadius: 16),
                          ],
                        ),
                        child: Center(child: KodaVectorIcon(KodaIcon.play, size: 17, color: onCol)),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Свой акцентный цвет', style: KodaType.title(p.text, size: 16.5, weight: FontWeight.w700)),
                            Text(
                              'Применяется ко всем кнопкам, волне и индикаторам',
                              style: KodaType.caption(p.text3, size: 12),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),

                  // Hue rainbow bar + slider
                  Text('Оттенок', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Container(
                    height: 10,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(999),
                      gradient: const LinearGradient(
                        colors: [
                          Color(0xFFFF3B30),
                          Color(0xFFFFCC00),
                          Color(0xFF34C759),
                          Color(0xFF32ADE6),
                          Color(0xFF5856D6),
                          Color(0xFFFF2D55),
                          Color(0xFFFF3B30),
                        ],
                      ),
                    ),
                  ),
                  SliderTheme(
                    data: SliderTheme.of(ctx).copyWith(
                      activeTrackColor: previewCol,
                      inactiveTrackColor: p.surface3,
                      thumbColor: previewCol,
                      trackHeight: 3,
                    ),
                    child: Slider(
                      value: curHsl.hue.clamp(0.0, 360.0),
                      min: 0.0,
                      max: 360.0,
                      onChanged: (v) => applyColor(curHsl.withHue(v)),
                    ),
                  ),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Насыщенность', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                      Text('${(curHsl.saturation * 100).round()}%', style: KodaType.monoStyle(previewCol, size: 11.5, weight: FontWeight.w700)),
                    ],
                  ),
                  SliderTheme(
                    data: SliderTheme.of(ctx).copyWith(
                      activeTrackColor: previewCol,
                      inactiveTrackColor: p.surface3,
                      thumbColor: previewCol,
                      trackHeight: 3,
                    ),
                    child: Slider(
                      value: curHsl.saturation.clamp(0.10, 1.0),
                      min: 0.10,
                      max: 1.0,
                      onChanged: (v) => applyColor(curHsl.withSaturation(v)),
                    ),
                  ),

                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('Яркость', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                      Text('${(curHsl.lightness * 100).round()}%', style: KodaType.monoStyle(previewCol, size: 11.5, weight: FontWeight.w700)),
                    ],
                  ),
                  SliderTheme(
                    data: SliderTheme.of(ctx).copyWith(
                      activeTrackColor: previewCol,
                      inactiveTrackColor: p.surface3,
                      thumbColor: previewCol,
                      trackHeight: 3,
                    ),
                    child: Slider(
                      value: curHsl.lightness.clamp(0.30, 0.88),
                      min: 0.30,
                      max: 0.88,
                      onChanged: (v) => applyColor(curHsl.withLightness(v)),
                    ),
                  ),

                  const SizedBox(height: 6),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: hexCtrl,
                          keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                          style: KodaType.monoStyle(p.text, size: 14, weight: FontWeight.w700),
                          decoration: InputDecoration(
                            hintText: '#7CC4FF',
                            hintStyle: KodaType.monoStyle(p.text3, size: 13),
                            filled: true,
                            fillColor: p.surface2,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                          ),
                          onChanged: (val) {
                            final parsed = KodaPalette.parseHexColor(val);
                            if (parsed != null) {
                              setSheet(() => curHsl = HSLColor.fromColor(parsed));
                            }
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      KodaTapScale(
                        scale: 0.95,
                        onTap: () {
                          final hex = _colorToHex(curHsl.toColor());
                          store.hapticSelection();
                          store.updateSettings(store.settings.copyWith(
                            accentColorId: 'custom',
                            customAccentHex: hex,
                          ));
                          Navigator.of(ctx).pop();
                        },
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: previewCol,
                            borderRadius: BorderRadius.circular(14),
                          ),
                          child: Text('Применить', style: KodaType.title(onCol, size: 14, weight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            );
          },
        );
      },
    ).whenComplete(hexCtrl.dispose);
  }

  String _fontLabel(String id) => switch (id) {
        'System' => 'Системный',
        'KodaMono' => 'KODA Mono',
        _ => 'KODA Sans',
      };

  @override
  Widget build(BuildContext context) {
    return KodaSettingsSubPage(
      title: 'Вид',
      store: store,
      bodyBuilder: (ctx, p) {
        final s = store.settings;
        final visStyle = switch (s.visualizerStyle) {
          'matrix' || 'nebula' || 'silk' || 'orb' => s.visualizerStyle,
          'liquid' => 'nebula',
          'aurora' => 'silk',
          _ => 'matrix',
        };
        final onLime = p.lime.computeLuminance() > 0.45 ? Colors.black : Colors.white;
        final activeAccentPreset = KodaAccentPreset.fromId(s.accentColorId);

        return [
          // ==================== 1. РЕЖИМ ТЕМЫ (3 VISUAL MINI CARDS) ====================
          const KodaSettingsGroupLabel('Режим темы'),
          Row(
            children: [
              _themeModeCard(p, 'system', 'Системная', s.themeMode == 'system'),
              const SizedBox(width: 10),
              _themeModeCard(p, 'dark', 'Тёмная', s.themeMode == 'dark'),
              const SizedBox(width: 10),
              _themeModeCard(p, 'light', 'Светлая', s.themeMode == 'light'),
            ],
          ),

          // ==================== 2. АКЦЕНТНЫЙ ЦВЕТ (10 PRESETS + CUSTOM HSV/HEX STUDIO!) ====================
          const KodaSettingsGroupLabel('Акцентный цвет'),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 0.94,
            ),
            itemCount: KodaAccentPreset.values.length,
            itemBuilder: (_, idx) {
              final ap = KodaAccentPreset.values[idx];
              final active = s.accentColorId == ap.id;
              final isAdaptive = ap.id == 'adaptive';
              final isCustom = ap.id == 'custom';
              final isMono = ap.id == 'mono';
              final swatchColor = isCustom
                  ? (KodaPalette.parseHexColor(s.customAccentHex) ?? const Color(0xFF7CC4FF))
                  : (isMono ? (p.isLight ? const Color(0xFF0B0C0E) : Colors.white) : ap.swatch);

              return KodaTapScale(
                scale: 0.93,
                onTap: () {
                  store.hapticSelection();
                  if (isCustom) {
                    _openCustomAccentSheet(ctx, p);
                  } else {
                    store.updateSettings(s.copyWith(accentColorId: ap.id));
                  }
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
                  decoration: BoxDecoration(
                    color: p.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: active ? p.lime : p.border,
                      width: active ? 1.8 : 0.85,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Container(
                        width: 32,
                        height: 32,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: (isAdaptive || isCustom) ? null : swatchColor,
                          gradient: isAdaptive
                              ? const SweepGradient(
                                  colors: [
                                    Color(0xFFFF4D6D),
                                    Color(0xFFF3C669),
                                    Color(0xFF34D399),
                                    Color(0xFF7CC4FF),
                                    Color(0xFFA78BFA),
                                    Color(0xFFFF4D6D),
                                  ],
                                )
                              : (isCustom
                                  ? RadialGradient(
                                      colors: [swatchColor, swatchColor.withValues(alpha: 0.55)],
                                    )
                                  : null),
                          border: Border.all(
                            color: active ? p.text : p.borderHi,
                            width: active ? 2.0 : 0.9,
                          ),
                        ),
                        child: isCustom
                            ? Center(
                                child: KodaVectorIcon(
                                  KodaIcon.plus,
                                  size: 14,
                                  color: swatchColor.computeLuminance() > 0.45 ? Colors.black : Colors.white,
                                ),
                              )
                            : (active
                                ? Center(
                                    child: KodaVectorIcon(
                                      KodaIcon.check,
                                      size: 14,
                                      color: isAdaptive
                                          ? Colors.white
                                          : (swatchColor.computeLuminance() > 0.45 ? Colors.black : Colors.white),
                                    ),
                                  )
                                : null),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        ap.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KodaType.caption(
                          active ? p.text : p.text2,
                          size: 10.5,
                          weight: active ? FontWeight.w700 : FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 12),

          // Live Mini-Preview Bar for Active Accent Color!
          KodaCard(
            radius: 18,
            padding: const EdgeInsets.fromLTRB(14, 11, 14, 13),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      'Предпросмотр: ${s.accentColorId == 'custom' ? s.customAccentHex : activeAccentPreset.label}',
                      style: KodaType.caption(p.text3, size: 11.5, weight: FontWeight.w600),
                    ),
                    const Spacer(),
                    if (s.accentColorId == 'custom')
                      GestureDetector(
                        onTap: () => _openCustomAccentSheet(ctx, p),
                        child: Text('Изменить', style: KodaType.caption(p.lime, size: 11.5, weight: FontWeight.w700)),
                      ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    KodaVectorIcon(KodaIcon.heartFilled, size: 17, color: p.lime),
                    const SizedBox(width: 14),
                    KodaVectorIcon(KodaIcon.prev, size: 16, color: p.text2),
                    const SizedBox(width: 12),
                    Container(
                      width: 34,
                      height: 34,
                      decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle),
                      child: Center(child: KodaVectorIcon(KodaIcon.pause, size: 14, color: onLime)),
                    ),
                    const SizedBox(width: 12),
                    KodaVectorIcon(KodaIcon.next, size: 16, color: p.text2),
                    const SizedBox(width: 14),
                    Expanded(
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: 0.62,
                          minHeight: 3.5,
                          backgroundColor: p.surface3,
                          valueColor: AlwaysStoppedAnimation<Color>(p.lime),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // ==================== 3. ТЕМА ФОНА (4-COLUMN VISUAL GRID OF ALL 11 PALETTES!) ====================
          const KodaSettingsGroupLabel('Фон и палитра'),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 10,
              mainAxisSpacing: 12,
              childAspectRatio: 0.90,
            ),
            itemCount: KodaColorPreset.values.length,
            itemBuilder: (_, idx) {
              final preset = KodaColorPreset.values[idx];
              final active = s.colorPreset == preset.id;
              final pv = KodaPalette.resolve(
                preset: preset,
                isLight: p.isLight,
                trackTint: store.dynamicTrackTint,
                accentColorId: s.accentColorId,
                customAccentHex: s.customAccentHex,
              );
              return KodaTapScale(
                scale: 0.93,
                onTap: () {
                  store.hapticSelection();
                  store.updateSettings(s.copyWith(colorPreset: preset.id));
                },
                child: Column(
                  children: [
                    Expanded(
                      child: Container(
                        width: double.infinity,
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: pv.surface,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: active ? p.lime : p.border,
                            width: active ? 2.0 : 0.85,
                          ),
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Container(
                              height: 5,
                              width: double.infinity,
                              decoration: BoxDecoration(
                                color: pv.lime.withValues(alpha: 0.88),
                                borderRadius: BorderRadius.circular(3),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Row(
                              children: [
                                Expanded(
                                  flex: 3,
                                  child: Container(
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: pv.text.withValues(alpha: 0.35),
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Expanded(
                                  flex: 2,
                                  child: Container(
                                    height: 4,
                                    decoration: BoxDecoration(
                                      color: pv.surface3,
                                      borderRadius: BorderRadius.circular(2),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      preset.label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KodaType.caption(
                        active ? p.text : p.text2,
                        size: 11,
                        weight: active ? FontWeight.w700 : FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          // ==================== 4. СТИЛЬ ВОЛНЫ (2×2 LIVE VISUAL PREVIEW GRID!) ====================
          const KodaSettingsGroupLabel('Стиль волны'),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.55,
            children: [
              for (final (id, lbl) in [
                ('matrix', 'Матрица'),
                ('nebula', 'Туманность'),
                ('silk', 'Шёлк'),
                ('orb', 'Сфера'),
              ])
                KodaTapScale(
                  scale: 0.96,
                  onTap: () {
                    store.hapticSelection();
                    store.updateSettings(s.copyWith(visualizerStyle: id));
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Container(
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: visStyle == id ? p.lime : p.border,
                          width: visStyle == id ? 1.8 : 0.85,
                        ),
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          IgnorePointer(
                            child: KodaWaveRibbon(
                              playing: visStyle == id,
                              active: visStyle == id,
                              energy: 0.65,
                              style: id,
                              height: 110,
                            ),
                          ),
                          DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [
                                  Colors.transparent,
                                  p.bg.withValues(alpha: 0.86),
                                ],
                                stops: const [0.45, 1.0],
                              ),
                            ),
                          ),
                          Positioned(
                            left: 12,
                            right: 10,
                            bottom: 9,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    lbl,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: KodaType.caption(
                                      visStyle == id ? p.text : p.text2,
                                      size: 12.5,
                                      weight: visStyle == id ? FontWeight.w700 : FontWeight.w600,
                                    ),
                                  ),
                                ),
                                if (visStyle == id)
                                  KodaVectorIcon(KodaIcon.check, size: 14, color: p.lime),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          KodaCard(
            radius: 18,
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
            child: KodaSettingsSliderRow(
              title: 'Сила оттенка обложки',
              valueLabel: '${(s.trackTintIntensity * 100).round()}%',
              value: s.trackTintIntensity,
              min: 0.10,
              max: 1.0,
              onChanged: (v) => store.updateSettings(s.copyWith(trackTintIntensity: v)),
            ),
          ),

          // ==================== 4. ВКЛАДКИ, ПЛОЩАДКИ, ШРИФТ ====================
          const SizedBox(height: 16),
          KodaCard(
            radius: 20,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                KodaSettingsMenuTile(
                  title: 'Стиль вкладок',
                  subtitle: 'Вид нижней навигации (Док)',
                  trailing: _dockThumb(p, s.dockStyle, active: true),
                  onTap: () => _openDockStyleSheet(ctx, p),
                ),
                Divider(height: 1, indent: 16, color: p.border),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: KodaSettingsSwitchRow(
                    title: 'Сворачивать док при скролле',
                    subtitle: 'Сливается с мини-плеером в 1 компактную строку',
                    value: s.dockAutoCollapse,
                    onChanged: (v) => store.updateSettings(s.copyWith(dockAutoCollapse: v)),
                  ),
                ),
                Divider(height: 1, indent: 16, color: p.border),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: KodaSettingsSwitchRow(
                    title: 'Подписи под иконками дока',
                    subtitle: 'Выключите для чистого минимализма с иконками',
                    value: s.dockShowLabels,
                    onChanged: (v) => store.updateSettings(s.copyWith(dockShowLabels: v)),
                  ),
                ),
                Divider(height: 1, indent: 16, color: p.border),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: KodaSettingsSwitchRow(
                    title: 'Показывать площадки',
                    subtitle: 'Отображает логотип площадки на треке и в плеере',
                    value: s.showProviderBadges,
                    onChanged: (v) => store.updateSettings(s.copyWith(showProviderBadges: v)),
                  ),
                ),
                Divider(height: 1, indent: 16, color: p.border),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: KodaSettingsSwitchRow(
                    title: 'Миксы в стиле Dot-Matrix',
                    subtitle: 'Точечный LED-эффект на обложках миксов «Для вас»',
                    value: s.dotMatrixMixes,
                    onChanged: (v) => store.updateSettings(s.copyWith(dotMatrixMixes: v)),
                  ),
                ),
                Divider(height: 1, indent: 16, color: p.border),
                KodaSettingsMenuTile(
                  title: 'Шрифт',
                  subtitle: 'Шрифт всего приложения',
                  valueText: _fontLabel(s.appFontFamily),
                  onTap: () => _openFontPickerSheet(ctx, p),
                ),
                Divider(height: 1, indent: 16, color: p.border),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 6),
                  child: KodaSettingsSliderRow(
                    title: 'Размер шрифта',
                    valueLabel: '${s.appFontSize.round()} px',
                    value: s.appFontSize,
                    min: 13.0,
                    max: 18.0,
                    divisions: 5,
                    onChanged: (v) => store.updateSettings(s.copyWith(appFontSize: v)),
                  ),
                ),
              ],
            ),
          ),

          // ==================== 5. ПРОЗРАЧНОСТЬ И ТИП СТЕКЛА ====================
          const SizedBox(height: 14),
          KodaCard(
            radius: 20,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: KodaSettingsSwitchRow(
                    title: 'Прозрачность (Liquid Glass)',
                    subtitle: s.glassEnabled ? 'Включено (${(s.glassOpacity * 100).round()}%)' : 'Выключено',
                    value: s.glassEnabled,
                    onChanged: (v) => store.updateSettings(s.copyWith(
                      glassEnabled: v,
                      glassTier: v ? (s.glassTier == 'none' ? 'balance' : s.glassTier) : 'none',
                    )),
                  ),
                ),
                if (s.glassEnabled) ...[
                  Divider(height: 1, indent: 16, color: p.border),
                  KodaSettingsMenuTile(
                    title: 'Тип стекла',
                    subtitle: 'Насколько глубокое размытие и нагрузка',
                    valueText: switch (s.glassTier) {
                      'ultra' => 'Ультра',
                      'none' => 'Без блюра',
                      _ => 'Баланс',
                    },
                    onTap: () => _openGlassTierSheet(ctx, p),
                  ),
                  Divider(height: 1, indent: 16, color: p.border),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
                    child: KodaSettingsSliderRow(
                      title: 'Плотность стекла',
                      valueLabel: '${(s.glassOpacity * 100).round()}%',
                      value: s.glassOpacity,
                      min: 0.30,
                      max: 0.95,
                      onChanged: (v) => store.updateSettings(s.copyWith(glassOpacity: v)),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: KodaSettingsSliderRow(
                      title: 'Сила размытия (Blur)',
                      valueLabel: '${s.glassBlur.round()} px',
                      value: s.glassBlur,
                      min: 4.0,
                      max: 32.0,
                      onChanged: (v) => store.updateSettings(s.copyWith(glassBlur: v)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ];
      },
    );
  }

  Widget _themeModeCard(KodaPalette p, String id, String label, bool active) {
    final isSplit = id == 'system';
    final isLightPreview = id == 'light';
    return Expanded(
      child: KodaTapScale(
        scale: 0.95,
        onTap: () {
          store.hapticSelection();
          store.updateSettings(store.settings.copyWith(themeMode: id));
        },
        child: Column(
          children: [
            Container(
              height: 58,
              decoration: BoxDecoration(
                color: isLightPreview ? const Color(0xFFECEEF2) : const Color(0xFF15161B),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: active ? p.lime : p.border, width: active ? 2.0 : 0.9),
              ),
              clipBehavior: Clip.antiAlias,
              child: Stack(
                children: [
                  if (isSplit)
                    Positioned.fill(
                      child: Row(
                        children: [
                          Expanded(child: Container(color: const Color(0xFF14151A))),
                          Expanded(child: Container(color: const Color(0xFFE7E9EF))),
                        ],
                      ),
                    ),
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 34,
                          height: 4,
                          decoration: BoxDecoration(
                            color: isLightPreview ? const Color(0xFF20222A) : Colors.white.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(height: 5),
                        Container(
                          width: 22,
                          height: 3.5,
                          decoration: BoxDecoration(
                            color: isLightPreview ? const Color(0xFF7B8090) : Colors.white.withValues(alpha: 0.32),
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 6),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: KodaType.caption(active ? p.text : p.text2, size: 12, weight: active ? FontWeight.w700 : FontWeight.w500),
            ),
          ],
        ),
      ),
    );
  }
}

// ==================== 2. «ПЛЕЕР» (VISUAL SCHEMATIC BADGES + BOTTOM SHEETS!) ====================
class KodaSettingsPlayerScreen extends StatelessWidget {
  final KodaStore store;
  const KodaSettingsPlayerScreen({super.key, required this.store});

  Widget _badgeBox(KodaPalette p, Widget child) {
    return Container(
      width: 52,
      height: 34,
      decoration: BoxDecoration(
        color: p.surface2,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: p.border, width: 0.8),
      ),
      child: Center(child: child),
    );
  }

  Widget _queueSchematic(KodaPalette p, String style) {
    final rows = style == 'compact' ? 3 : 2;
    return _badgeBox(
      p,
      Column(
        mainAxisSize: MainAxisSize.min,
        children: List.generate(rows, (i) {
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 1.5, horizontal: 8),
            child: Row(
              children: [
                Container(width: 6, height: 6, decoration: BoxDecoration(color: i == 0 ? p.lime : p.text3, borderRadius: BorderRadius.circular(2))),
                const SizedBox(width: 4),
                Expanded(child: Container(height: 2.5, decoration: BoxDecoration(color: p.text3.withValues(alpha: 0.65), borderRadius: BorderRadius.circular(2)))),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _titleAlignSchematic(KodaPalette p, String align) {
    final centered = align == 'center';
    return _badgeBox(
      p,
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
          children: [
            Container(width: 28, height: 3.5, decoration: BoxDecoration(color: p.text, borderRadius: BorderRadius.circular(2))),
            const SizedBox(height: 4),
            Container(width: 18, height: 2.5, decoration: BoxDecoration(color: p.text3, borderRadius: BorderRadius.circular(2))),
          ],
        ),
      ),
    );
  }

  Widget _scrubberSchematic(KodaPalette p, String style) {
    if (style == 'wave') {
      return _badgeBox(
        p,
        Row(
          mainAxisSize: MainAxisSize.min,
          children: List.generate(7, (i) {
            final h = [6.0, 12.0, 9.0, 14.0, 7.0, 11.0, 6.0][i];
            return Container(
              width: 2.5,
              height: h,
              margin: const EdgeInsets.symmetric(horizontal: 1.2),
              decoration: BoxDecoration(color: i < 4 ? p.lime : p.text3.withValues(alpha: 0.45), borderRadius: BorderRadius.circular(2)),
            );
          }),
        ),
      );
    }
    return _badgeBox(
      p,
      Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8),
        child: Row(
          children: [
            Expanded(flex: 5, child: Container(height: 2.5, color: p.lime)),
            Container(
              width: style == 'line' ? 6 : 2.5,
              height: style == 'line' ? 6 : 11,
              decoration: BoxDecoration(
                color: p.text,
                borderRadius: BorderRadius.circular(999),
              ),
            ),
            Expanded(flex: 5, child: Container(height: 2.5, color: p.text3.withValues(alpha: 0.4))),
          ],
        ),
      ),
    );
  }

  Widget _playBtnSchematic(KodaPalette p, String shape) {
    final rad = shape == 'squircle' ? 7.0 : 999.0;
    return _badgeBox(
      p,
      Container(
        width: 22,
        height: 22,
        decoration: shape == 'minimal'
            ? null
            : BoxDecoration(color: p.surface3, borderRadius: BorderRadius.circular(rad)),
        child: Center(child: KodaVectorIcon(KodaIcon.play, size: 11, color: p.lime)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return KodaSettingsSubPage(
      title: 'Плеер',
      store: store,
      bodyBuilder: (ctx, p) {
        final s = store.settings;
        final cur = store.currentTrack;

        return [
          // Live Player Mini Preview
          KodaCard(
            radius: 22,
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 78,
                  height: 78,
                  decoration: BoxDecoration(
                    color: p.surface2,
                    borderRadius: BorderRadius.circular(s.playerStyle == 'vinyl' ? 39 : s.coverRadius * 0.55),
                    border: Border.all(color: p.borderHi, width: 0.9),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(s.playerStyle == 'vinyl' ? 39 : s.coverRadius * 0.55),
                    child: cur != null && cur.cover.startsWith('http')
                        ? KodaCoverArt(url: cur.cover, size: 78, radius: s.playerStyle == 'vinyl' ? 39 : s.coverRadius * 0.55)
                        : Center(child: KodaVectorIcon(s.playerStyle == 'vinyl' ? KodaIcon.vinyl : KodaIcon.musicNote, size: 28, color: p.lime)),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: s.playerTitleAlign == 'center' ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                    children: [
                      Text(cur?.title ?? 'Название трека', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15.5, weight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(cur?.primaryArtist ?? 'Исполнитель KODA', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12.5)),
                      const SizedBox(height: 10),
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: 0.48,
                          minHeight: s.playerScrubberStyle == 'line' ? 2.5 : 4.0,
                          backgroundColor: p.surface3,
                          valueColor: AlwaysStoppedAnimation<Color>(p.lime),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('Стиль и фон'),
          KodaCard(
            radius: 20,
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Макет плеера', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                const SizedBox(height: 8),
                KodaSettingsSegmented(
                  options: const [('cover', 'Обложка'), ('vinyl', 'Пластинка'), ('full', 'Весь экран')],
                  selected: s.playerStyle,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(playerStyle: v)),
                ),
                const SizedBox(height: 16),
                Text('Фон плеера', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    KodaPill(label: 'Свечение', height: 34, active: s.playerBackdrop == 'ambient', limeActive: true, onTap: () => store.updateSettings(s.copyWith(playerBackdrop: 'ambient'))),
                    KodaPill(label: 'Размытие', height: 34, active: s.playerBackdrop == 'blur', limeActive: true, onTap: () => store.updateSettings(s.copyWith(playerBackdrop: 'blur'))),
                    KodaPill(label: 'Цвет', height: 34, active: s.playerBackdrop == 'tint', limeActive: true, onTap: () => store.updateSettings(s.copyWith(playerBackdrop: 'tint'))),
                    KodaPill(label: 'Чистый OLED', height: 34, active: s.playerBackdrop == 'none', limeActive: true, onTap: () => store.updateSettings(s.copyWith(playerBackdrop: 'none'))),
                  ],
                ),
                const SizedBox(height: 12),
                KodaSettingsSliderRow(
                  title: 'Скругление обложки',
                  valueLabel: '${s.coverRadius.round()} px',
                  value: s.coverRadius,
                  min: 8,
                  max: 24,
                  divisions: 8,
                  onChanged: (v) => store.updateSettings(s.copyWith(coverRadius: v)),
                ),
              ],
            ),
          ),

          // Visual Schematic Rows (just like 01:48 of the 4-minute video!)
          const SizedBox(height: 16),
          KodaCard(
            radius: 20,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                KodaSettingsMenuTile(
                  title: 'Очередь',
                  subtitle: 'Как выглядит список очереди',
                  trailing: _queueSchematic(p, s.queueStyle),
                  onTap: () => showKodaOptionSheet(
                    context: ctx,
                    title: 'Вид очереди',
                    selectedId: s.queueStyle,
                    onHaptic: store.hapticSelection,
                    onSelect: (v) => store.updateSettings(s.copyWith(queueStyle: v)),
                    options: [
                      KodaSheetOption(id: 'list', title: 'Полный список', subtitle: 'Обложки, причины волны и кнопки', preview: _queueSchematic(p, 'list')),
                      KodaSheetOption(id: 'compact', title: 'Компактный', subtitle: 'Больше треков на одном экране', preview: _queueSchematic(p, 'compact')),
                    ],
                  ),
                ),
                Divider(height: 1, indent: 16, color: p.border),
                KodaSettingsMenuTile(
                  title: 'Заголовок',
                  subtitle: 'Где стоит название трека',
                  trailing: _titleAlignSchematic(p, s.playerTitleAlign),
                  onTap: () => showKodaOptionSheet(
                    context: ctx,
                    title: 'Выравнивание заголовка',
                    selectedId: s.playerTitleAlign,
                    onHaptic: store.hapticSelection,
                    onSelect: (v) => store.updateSettings(s.copyWith(playerTitleAlign: v)),
                    options: [
                      KodaSheetOption(id: 'left', title: 'Слева', preview: _titleAlignSchematic(p, 'left')),
                      KodaSheetOption(id: 'center', title: 'По центру', preview: _titleAlignSchematic(p, 'center')),
                    ],
                  ),
                ),
                Divider(height: 1, indent: 16, color: p.border),
                KodaSettingsMenuTile(
                  title: 'Ползунок',
                  subtitle: 'Вид полосы перемотки',
                  trailing: _scrubberSchematic(p, s.playerScrubberStyle),
                  onTap: () => showKodaOptionSheet(
                    context: ctx,
                    title: 'Вид полосы перемотки',
                    selectedId: s.playerScrubberStyle,
                    onHaptic: store.hapticSelection,
                    onSelect: (v) => store.updateSettings(s.copyWith(playerScrubberStyle: v)),
                    options: [
                      KodaSheetOption(id: 'needle', title: 'Игла KODA', subtitle: 'Тонкая вертикальная метка с линейкой', preview: _scrubberSchematic(p, 'needle')),
                      KodaSheetOption(id: 'line', title: 'Линия', subtitle: 'Классическая полоса с точкой', preview: _scrubberSchematic(p, 'line')),
                      KodaSheetOption(id: 'wave', title: 'Волна', subtitle: 'Звуковая дорожка из 46 полос', preview: _scrubberSchematic(p, 'wave')),
                    ],
                  ),
                ),
                Divider(height: 1, indent: 16, color: p.border),
                KodaSettingsMenuTile(
                  title: 'Кнопка воспроизведения',
                  subtitle: 'Форма кнопки Play / Pause',
                  trailing: _playBtnSchematic(p, s.playerPlayBtnShape),
                  onTap: () => showKodaOptionSheet(
                    context: ctx,
                    title: 'Форма кнопки воспроизведения',
                    selectedId: s.playerPlayBtnShape,
                    onHaptic: store.hapticSelection,
                    onSelect: (v) => store.updateSettings(s.copyWith(playerPlayBtnShape: v)),
                    options: [
                      KodaSheetOption(id: 'circle', title: 'Круг', preview: _playBtnSchematic(p, 'circle')),
                      KodaSheetOption(id: 'squircle', title: 'Сквиркл', preview: _playBtnSchematic(p, 'squircle')),
                      KodaSheetOption(id: 'minimal', title: 'Минимал', subtitle: 'Только иконка без подложки', preview: _playBtnSchematic(p, 'minimal')),
                    ],
                  ),
                ),
                Divider(height: 1, indent: 16, color: p.border),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                  child: KodaSettingsSwitchRow(
                    title: 'Обложка в обложке',
                    subtitle: 'Показывать маленькую обложку в шапке плеера',
                    value: s.showMiniCoverInPlayer,
                    onChanged: (v) => store.updateSettings(s.copyWith(showMiniCoverInPlayer: v)),
                  ),
                ),
                if (Platform.isIOS) ...[
                  Divider(height: 1, indent: 16, color: p.border),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: KodaSettingsSwitchRow(
                      title: 'Переход с Dynamic Island в плеер',
                      subtitle: 'Сразу открывать экран трека при возврате с Dynamic Island или из фона',
                      value: s.autoOpenPlayerOnResume,
                      onChanged: (v) => store.updateSettings(s.copyWith(autoOpenPlayerOnResume: v)),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ];
      },
    );
  }
}

// ==================== 3. «ТЕКСТ ПЕСНИ» (LIVE CINEMATIC PREVIEW + FULL CUSTOMIZATION!) ====================
class KodaSettingsLyricsScreen extends StatelessWidget {
  final KodaStore store;
  const KodaSettingsLyricsScreen({super.key, required this.store});

  FontWeight _w(String w) => switch (w) {
        'regular' => FontWeight.w400,
        'medium' => FontWeight.w500,
        'bold' => FontWeight.w800,
        _ => FontWeight.w600,
      };

  @override
  Widget build(BuildContext context) {
    return KodaSettingsSubPage(
      title: 'Текст песни',
      store: store,
      bodyBuilder: (ctx, p) {
        final s = store.settings;
        final align = s.lyricAlign == 'center' ? TextAlign.center : TextAlign.left;
        final sz = 19.0 * s.lyricFontScale;
        final baseStyle = TextStyle(
          fontFamily: s.appFontFamily == 'System' ? null : s.appFontFamily,
          fontSize: sz,
          fontWeight: _w(s.lyricWeight),
          height: s.lyricLineHeight,
          letterSpacing: -0.3,
        );
        final blurSigma = (1.6 * s.lyricInactiveBlur).clamp(0.0, 2.4);

        Widget inactiveLine(String text) {
          final t = SizedBox(
            width: double.infinity,
            child: Text(text, textAlign: align, style: baseStyle.copyWith(color: Colors.white.withValues(alpha: 0.34))),
          );
          if (s.lyricStyle == 'plain' || blurSigma < 0.2) return t;
          return ImageFiltered(imageFilter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma), child: t);
        }

        Widget activeLine() {
          if (s.lyricStyle == 'smooth') {
            return SizedBox(
              width: double.infinity,
              child: RichText(
                textAlign: align,
                text: TextSpan(
                  children: [
                    TextSpan(text: 'Как будто дождём ', style: baseStyle.copyWith(color: Colors.white)),
                    TextSpan(text: 'мне по коже', style: baseStyle.copyWith(color: Colors.white.withValues(alpha: 0.42))),
                  ],
                ),
              ),
            );
          }
          return SizedBox(
            width: double.infinity,
            child: Text('Как будто дождём мне по коже', textAlign: align, style: baseStyle.copyWith(color: Colors.white)),
          );
        }

        return [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [store.dynamicTrackTint.withValues(alpha: 0.36), const Color(0xFF0A0B0E)],
              ),
              borderRadius: BorderRadius.circular(22),
              border: Border.all(color: p.borderHi, width: 0.8),
            ),
            child: Column(
              crossAxisAlignment: s.lyricAlign == 'center' ? CrossAxisAlignment.center : CrossAxisAlignment.start,
              children: [
                inactiveLine('Мне кажется, мы не подходим'),
                const SizedBox(height: 10),
                activeLine(),
                const SizedBox(height: 10),
                inactiveLine('Все твои слова в ночи'),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('Стиль и отображение'),
          KodaCard(
            radius: 20,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Подсветка строк', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                const SizedBox(height: 8),
                KodaSettingsSegmented(
                  options: const [('smooth', 'Плавная'), ('line', 'Строка'), ('plain', 'Чистый')],
                  selected: s.lyricStyle,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(lyricStyle: v)),
                ),
                const SizedBox(height: 16),
                Text('Выравнивание', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                const SizedBox(height: 8),
                KodaSettingsSegmented(
                  options: const [('left', 'Слева'), ('center', 'По центру')],
                  selected: s.lyricAlign,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(lyricAlign: v)),
                ),
                const SizedBox(height: 16),
                Text('Толщина шрифта', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                const SizedBox(height: 8),
                KodaSettingsSegmented(
                  options: const [
                    ('regular', 'Обычный'),
                    ('medium', 'Средний'),
                    ('semibold', 'Плотный'),
                    ('bold', 'Жирный'),
                  ],
                  selected: s.lyricWeight,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(lyricWeight: v)),
                ),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('Размеры и погружение'),
          KodaCard(
            radius: 20,
            child: Column(
              children: [
                KodaSettingsSliderRow(
                  title: 'Размер текста',
                  valueLabel: '${(22 * s.lyricFontScale).round()} px',
                  value: s.lyricFontScale,
                  min: 0.78,
                  max: 1.38,
                  onChanged: (v) => store.updateSettings(s.copyWith(lyricFontScale: v)),
                ),
                KodaSettingsSliderRow(
                  title: 'Межстрочный интервал',
                  valueLabel: '${s.lyricLineHeight.toStringAsFixed(2)}×',
                  value: s.lyricLineHeight,
                  min: 1.15,
                  max: 1.65,
                  onChanged: (v) => store.updateSettings(s.copyWith(lyricLineHeight: v)),
                ),
                KodaSettingsSliderRow(
                  title: 'Размытие неактивных строк',
                  valueLabel: '${(s.lyricInactiveBlur * 100).round()}%',
                  value: s.lyricInactiveBlur,
                  min: 0.0,
                  max: 1.0,
                  onChanged: (v) => store.updateSettings(s.copyWith(lyricInactiveBlur: v)),
                ),
                Divider(height: 20, color: p.border),
                KodaSettingsSwitchRow(
                  title: 'Скрывать кнопки при чтении',
                  subtitle: 'Через 3.5 сек остаётся только чистый текст песни',
                  value: s.lyricAutoHide,
                  onChanged: (v) => store.updateSettings(s.copyWith(lyricAutoHide: v)),
                ),
              ],
            ),
          ),
        ];
      },
    );
  }
}

// ==================== 4. «МИНИ-ПЛЕЕР» (EXACT VISUAL STYLE LIST + BOTTOM SHEET PICKERS!) ====================
class KodaSettingsMiniPlayerScreen extends StatelessWidget {
  final KodaStore store;
  const KodaSettingsMiniPlayerScreen({super.key, required this.store});

  Widget _miniStyleThumb(KodaPalette p, String id, bool active) {
    final isPill = id == 'capsule';
    final isDeck = id == 'deck';
    final isMin = id == 'minimal';
    return Container(
      width: 68,
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 6),
      decoration: BoxDecoration(
        color: p.surface2,
        borderRadius: BorderRadius.circular(isPill ? 999 : (isMin ? 8 : 10)),
        border: Border.all(color: active ? p.lime : p.border, width: active ? 1.4 : 0.8),
      ),
      child: Row(
        children: [
          if (!isDeck)
            Container(
              width: isMin ? 12 : 16,
              height: isMin ? 12 : 16,
              decoration: BoxDecoration(
                color: p.surface3,
                borderRadius: BorderRadius.circular(isPill ? 8 : 4),
              ),
            ),
          if (!isDeck) const SizedBox(width: 5),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(height: 3, width: 22, decoration: BoxDecoration(color: p.text.withValues(alpha: 0.65), borderRadius: BorderRadius.circular(2))),
                if (!isMin) ...[
                  const SizedBox(height: 3),
                  Container(height: 2.5, width: 14, decoration: BoxDecoration(color: p.text3.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(2))),
                ],
              ],
            ),
          ),
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: active ? p.lime : p.text3, shape: BoxShape.circle),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return KodaSettingsSubPage(
      title: 'Мини-плеер',
      store: store,
      bodyBuilder: (ctx, p) {
        final s = store.settings;
        final cur = store.currentTrack;
        final cornerR = switch (s.miniCornerStyle) {
          'sharp' => 10.0,
          'rounded' => 18.0,
          _ => 999.0,
        };
        final covR = switch (s.miniCoverShape) {
          'circle' => 20.0,
          'square' => 4.0,
          _ => 10.0,
        };
        final bgCol = s.miniPlayerBg == 'tint'
            ? Color.lerp(p.surface, store.dynamicTrackTint, 0.24)!
            : p.surface;

        final bgLabel = switch (s.miniPlayerBg) {
          'dotmatrix' => 'Dot-Matrix LED',
          'tint' => 'Цвет обложки',
          'cover' => 'Сама обложка',
          _ => 'Стандартный',
        };
        final covLabel = switch (s.miniCoverShape) {
          'circle' => 'Круг',
          'square' => 'Квадрат',
          'hidden' => 'Скрыть',
          _ => 'Закругленная',
        };
        final cornerLabel = switch (s.miniCornerStyle) {
          'sharp' => 'Чёткие',
          'rounded' => 'Плавные',
          _ => 'Капсула',
        };
        final progLabel = switch (s.miniProgressStyle) {
          'line' => 'Линия внизу',
          'ring' => 'Кольцо',
          'none' => 'Нет',
          _ => 'Заливка',
        };

        return [
          // Live Mini-Player Preview (exact top schematic feel from 01:06!)
          ClipRRect(
            borderRadius: BorderRadius.circular(cornerR),
            child: Container(
              height: s.miniPlayerStyle == 'minimal' ? 48 : 60,
              decoration: BoxDecoration(
                color: bgCol,
                borderRadius: BorderRadius.circular(cornerR),
                border: Border.all(color: p.borderHi, width: 0.85),
              ),
              child: Stack(
                children: [
                  if (s.miniProgressStyle == 'fill')
                    Positioned.fill(
                      child: FractionallySizedBox(
                        alignment: Alignment.centerLeft,
                        widthFactor: 0.48,
                        child: Container(color: p.lime.withValues(alpha: 0.13)),
                      ),
                    ),
                  if (s.miniProgressStyle == 'line')
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: LinearProgressIndicator(
                        value: 0.48,
                        minHeight: 2.2,
                        backgroundColor: Colors.transparent,
                        valueColor: AlwaysStoppedAnimation<Color>(p.lime),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    child: Row(
                      children: [
                        if (s.miniCoverShape != 'hidden') ...[
                          KodaCoverArt(
                            url: cur?.cover ?? '',
                            size: s.miniPlayerStyle == 'minimal' ? 30 : 40,
                            radius: covR,
                            fallbackArtist: cur?.primaryArtist,
                            fallbackTitle: cur?.title,
                          ),
                          const SizedBox(width: 11),
                        ],
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(cur?.title ?? 'Ваш трек', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5, weight: FontWeight.w700)),
                              if (s.miniPlayerStyle != 'minimal')
                                Text(cur?.primaryArtist ?? 'Артист KODA', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5)),
                            ],
                          ),
                        ),
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            if (s.miniProgressStyle == 'ring')
                              SizedBox(
                                width: 35,
                                height: 35,
                                child: CircularProgressIndicator(value: 0.48, strokeWidth: 2.0, color: p.lime, backgroundColor: p.surface3),
                              ),
                            Container(
                              width: 31,
                              height: 31,
                              decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle),
                              child: Center(child: KodaVectorIcon(KodaIcon.play, size: 13, color: p.lime)),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),

          // 4 Visual Style Rows with thumbnails & checkmark (exact match to 01:06!)
          const KodaSettingsGroupLabel('Стиль'),
          KodaCard(
            radius: 20,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                for (final (idx, item) in [
                  ('capsule', 'Капсула'),
                  ('standard', 'Стандартный'),
                  ('minimal', 'Минимализм'),
                  ('deck', 'Колода'),
                ].indexed) ...[
                  if (idx > 0) Divider(height: 1, indent: 92, color: p.border),
                  KodaSettingsMenuTile(
                    leading: _miniStyleThumb(p, item.$1, s.miniPlayerStyle == item.$1),
                    title: item.$2,
                    trailing: s.miniPlayerStyle == item.$1
                        ? KodaVectorIcon(KodaIcon.check, size: 18, color: p.lime)
                        : const SizedBox(width: 18),
                    onTap: () {
                      store.hapticSelection();
                      store.updateSettings(s.copyWith(miniPlayerStyle: item.$1));
                    },
                  ),
                ],
              ],
            ),
          ),

          // 4 Clean Option-Sheet Rows (exact match to 01:06-01:23!)
          const SizedBox(height: 14),
          KodaCard(
            radius: 20,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                KodaSettingsMenuTile(
                  title: 'Фон',
                  subtitle: 'Фон мини-плеера',
                  valueText: bgLabel,
                  onTap: () => showKodaOptionSheet(
                    context: ctx,
                    title: 'Фон мини-плеера',
                    selectedId: s.miniPlayerBg,
                    onHaptic: store.hapticSelection,
                    onSelect: (v) => store.updateSettings(s.copyWith(miniPlayerBg: v)),
                    options: const [
                      KodaSheetOption(id: 'dotmatrix', title: 'Dot-Matrix LED'),
                      KodaSheetOption(id: 'standard', title: 'Стандартный'),
                      KodaSheetOption(id: 'tint', title: 'Цвет обложки'),
                      KodaSheetOption(id: 'cover', title: 'Сама обложка'),
                    ],
                  ),
                ),
                Divider(height: 1, indent: 16, color: p.border),
                KodaSettingsMenuTile(
                  title: 'Форма обложки',
                  subtitle: 'Форма обложки в нём',
                  valueText: covLabel,
                  onTap: () => showKodaOptionSheet(
                    context: ctx,
                    title: 'Форма обложки',
                    selectedId: s.miniCoverShape,
                    onHaptic: store.hapticSelection,
                    onSelect: (v) => store.updateSettings(s.copyWith(miniCoverShape: v)),
                    options: const [
                      KodaSheetOption(id: 'rounded', title: 'Закругленная'),
                      KodaSheetOption(id: 'circle', title: 'Круг'),
                      KodaSheetOption(id: 'square', title: 'Квадрат'),
                      KodaSheetOption(id: 'hidden', title: 'Скрыть'),
                    ],
                  ),
                ),
                Divider(height: 1, indent: 16, color: p.border),
                KodaSettingsMenuTile(
                  title: 'Скругление границ',
                  subtitle: 'Форма его краёв',
                  valueText: cornerLabel,
                  onTap: () => showKodaOptionSheet(
                    context: ctx,
                    title: 'Скругление границ',
                    selectedId: s.miniCornerStyle,
                    onHaptic: store.hapticSelection,
                    onSelect: (v) => store.updateSettings(s.copyWith(miniCornerStyle: v)),
                    options: const [
                      KodaSheetOption(id: 'pill', title: 'Капсула'),
                      KodaSheetOption(id: 'rounded', title: 'Плавные'),
                      KodaSheetOption(id: 'sharp', title: 'Чёткие'),
                    ],
                  ),
                ),
                Divider(height: 1, indent: 16, color: p.border),
                KodaSettingsMenuTile(
                  title: 'Индикаторы прогресса',
                  subtitle: 'Как отображается прогресс',
                  valueText: progLabel,
                  onTap: () => showKodaOptionSheet(
                    context: ctx,
                    title: 'Индикатор прогресса',
                    selectedId: s.miniProgressStyle,
                    onHaptic: store.hapticSelection,
                    onSelect: (v) => store.updateSettings(s.copyWith(miniProgressStyle: v)),
                    options: const [
                      KodaSheetOption(id: 'fill', title: 'Заливка фона'),
                      KodaSheetOption(id: 'line', title: 'Линия внизу'),
                      KodaSheetOption(id: 'ring', title: 'Кольцо вокруг Play'),
                      KodaSheetOption(id: 'none', title: 'Нет'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ];
      },
    );
  }
}


// ==================== 5. «ГЛАВНАЯ» (HOME FEED BUILDER & QUICK FILTERS TOGGLE!) ====================
class KodaSettingsHomeScreen extends StatelessWidget {
  final KodaStore store;
  const KodaSettingsHomeScreen({super.key, required this.store});

  static const List<String> _allSectionIds = [
    'recent',
    'mixes',
    'similar',
    'releases',
    'playlists',
    'niche',
    'scene',
    'charts',
    'stream',
  ];

  static const Map<String, (String title, String subtitle, KodaIcon icon)> _sectionMeta = {
    'recent': ('Недавнее', 'Постраничная история прослушиваний (4 трека на экран)', KodaIcon.clock),
    'mixes': ('Для вас (миксы)', 'Полноформатные постеры: Твой микс, Открытия, Ночной вайб', KodaIcon.sparkles),
    'similar': ('Похоже на...', 'Персональная полка похожих треков и артистов', KodaIcon.musicNote),
    'releases': ('Релизы', 'Свежие альбомы и релизы артистов KODA', KodaIcon.vinyl),
    'playlists': ('Плейлисты', 'Твои плейлисты и подборки VK / SoundCloud / Яндекс / KODA', KodaIcon.library),
    'niche': ('Нишевое', 'Андерграунд и редкие находки', KodaIcon.bolt),
    'scene': ('Сцена', 'Круглые портреты главных артистов RU и GLOBAL', KodaIcon.users),
    'charts': ('Чарты', '4-страничная карусель: Треки · Артисты · Альбомы · Плейлисты', KodaIcon.chartBar),
    'stream': ('Сейчас в потоке', 'Живой список очереди «Моей волны»', KodaIcon.wave),
  };

  @override
  Widget build(BuildContext context) {
    return KodaSettingsSubPage(
      title: 'Главная',
      store: store,
      bodyBuilder: (ctx, p) {
        final s = store.settings;
        final active = List<String>.of(s.homeSections);
        final hidden = _allSectionIds.where((id) => !active.contains(id)).toList();

        void moveSection(int idx, int delta) {
          final target = idx + delta;
          if (target < 0 || target >= active.length) return;
          final next = List<String>.of(active);
          final item = next.removeAt(idx);
          next.insert(target, item);
          store.hapticSelection();
          store.updateSettings(s.copyWith(homeSections: next));
        }

        void toggleSection(String id, bool enable) {
          final next = List<String>.of(active);
          if (enable) {
            if (!next.contains(id)) next.add(id);
          } else {
            if (next.length <= 1) {
              store.showToast('Оставьте хотя бы 1 раздел на Главной');
              return;
            }
            next.remove(id);
          }
          store.hapticSelection();
          store.updateSettings(s.copyWith(homeSections: next));
        }

        return [
          const KodaSettingsGroupLabel('Волна и управление'),
          KodaCard(
            radius: 20,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: KodaSettingsSwitchRow(
              title: 'Быстрые фильтры под волной',
              subtitle: 'Показывать полосу «Знакомое / Новое» и сценарии сразу на экране',
              value: s.homeShowQuickChips,
              onChanged: (v) => store.updateSettings(s.copyWith(homeShowQuickChips: v)),
            ),
          ),

          KodaSettingsGroupLabel(
            'Порядок разделов (${active.length})',
            trailing: GestureDetector(
              onTap: () {
                store.hapticSelection();
                store.updateSettings(s.copyWith(homeSections: _allSectionIds));
                store.showToast('Порядок разделов сброшен');
              },
              child: Text('Сбросить', style: KodaType.caption(p.lime, size: 12.5, weight: FontWeight.w700)),
            ),
          ),
          KodaCard(
            radius: 20,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: List.generate(active.length, (idx) {
                final id = active[idx];
                final meta = _sectionMeta[id] ?? (id, '', KodaIcon.layers);
                return Column(
                  children: [
                    if (idx > 0) Divider(height: 1, indent: 50, color: p.border),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      child: Row(
                        children: [
                          KodaVectorIcon(meta.$3, size: 19, color: p.lime),
                          const SizedBox(width: 13),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(meta.$1, style: KodaType.title(p.text, size: 14.5, weight: FontWeight.w600)),
                                if (meta.$2.isNotEmpty)
                                  Text(meta.$2, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text3, size: 11.5)),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          KodaTapScale(
                            scale: 0.85,
                            onTap: idx > 0 ? () => moveSection(idx, -1) : null,
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: Transform.rotate(
                                angle: 3.14159265,
                                child: KodaVectorIcon(
                                  KodaIcon.chevronDown,
                                  size: 15,
                                  color: idx > 0 ? p.text2 : p.text3.withValues(alpha: 0.25),
                                ),
                              ),
                            ),
                          ),
                          KodaTapScale(
                            scale: 0.85,
                            onTap: idx < active.length - 1 ? () => moveSection(idx, 1) : null,
                            child: Padding(
                              padding: const EdgeInsets.all(6),
                              child: KodaVectorIcon(
                                KodaIcon.chevronDown,
                                size: 15,
                                color: idx < active.length - 1 ? p.text2 : p.text3.withValues(alpha: 0.25),
                              ),
                            ),
                          ),
                          Transform.scale(
                            scale: 0.78,
                            alignment: Alignment.centerRight,
                            child: CupertinoSwitch(
                              value: true,
                              activeTrackColor: p.lime,
                              onChanged: (v) => toggleSection(id, v),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                );
              }),
            ),
          ),

          if (hidden.isNotEmpty) ...[
            const KodaSettingsGroupLabel('Скрытые разделы'),
            KodaCard(
              radius: 20,
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: List.generate(hidden.length, (idx) {
                  final id = hidden[idx];
                  final meta = _sectionMeta[id] ?? (id, '', KodaIcon.layers);
                  return Column(
                    children: [
                      if (idx > 0) Divider(height: 1, indent: 50, color: p.border),
                      Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        child: Row(
                          children: [
                            KodaVectorIcon(meta.$3, size: 19, color: p.text3),
                            const SizedBox(width: 13),
                            Expanded(
                              child: Text(meta.$1, style: KodaType.title(p.text2, size: 14.5, weight: FontWeight.w500)),
                            ),
                            Transform.scale(
                              scale: 0.78,
                              alignment: Alignment.centerRight,
                              child: CupertinoSwitch(
                                value: false,
                                activeTrackColor: p.lime,
                                onChanged: (v) => toggleSection(id, v),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ],
        ];
      },
    );
  }
}
