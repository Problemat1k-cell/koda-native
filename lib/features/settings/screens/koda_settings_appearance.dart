import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../state/koda_store.dart';
import '../widgets/koda_settings_widgets.dart';

// ==================== 1. «ВИД» (THEME, FONT, DOCK, VISUALIZER, GLASS) ====================
class KodaSettingsAppearanceScreen extends StatelessWidget {
  final KodaStore store;
  const KodaSettingsAppearanceScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return KodaSettingsSubPage(
      title: 'Вид',
      store: store,
      bodyBuilder: (ctx, p) {
        final s = store.settings;
        final previewFont = s.appFontFamily == 'System' ? null : s.appFontFamily;

        return [
          // Theme Mode + 8 Visual Palettes
          const KodaSettingsGroupLabel('Тема и цвета'),
          KodaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Режим экрана', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                KodaSettingsSegmented(
                  options: const [('system', 'Системная'), ('dark', 'Тёмная'), ('light', 'Светлая')],
                  selected: s.themeMode,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(themeMode: v)),
                ),
                const SizedBox(height: 18),
                Text('Цветовая палитра', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                SizedBox(
                  height: 86,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    itemCount: KodaColorPreset.values.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (_, idx) {
                      final preset = KodaColorPreset.values[idx];
                      final active = s.colorPreset == preset.id;
                      final pv = KodaPalette.resolve(preset: preset, isLight: p.isLight, trackTint: store.dynamicTrackTint);
                      return KodaTapScale(
                        scale: 0.94,
                        onTap: () {
                          store.hapticSelection();
                          store.updateSettings(s.copyWith(colorPreset: preset.id));
                        },
                        child: SizedBox(
                          width: 74,
                          child: Column(
                            children: [
                              Container(
                                width: 68,
                                height: 58,
                                padding: const EdgeInsets.all(7),
                                decoration: BoxDecoration(
                                  color: pv.bg,
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: active ? p.lime : p.borderHi, width: active ? 2.0 : 0.9),
                                ),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Row(
                                      children: [
                                        Container(width: 10, height: 10, decoration: BoxDecoration(color: pv.lime, shape: BoxShape.circle)),
                                        const SizedBox(width: 5),
                                        Expanded(child: Container(height: 4, decoration: BoxDecoration(color: pv.text.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(2)))),
                                      ],
                                    ),
                                    Container(height: 18, decoration: BoxDecoration(color: pv.surface2, borderRadius: BorderRadius.circular(6))),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 6),
                              FittedBox(
                                fit: BoxFit.scaleDown,
                                child: Text(preset.label, maxLines: 1, style: KodaType.caption(active ? p.text : p.text2, size: 11, weight: active ? FontWeight.w700 : FontWeight.w500)),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                KodaSettingsSliderRow(
                  title: 'Сила оттенка обложки',
                  valueLabel: '${(s.trackTintIntensity * 100).round()}%',
                  value: s.trackTintIntensity,
                  min: 0.10,
                  max: 1.0,
                  onChanged: (v) => store.updateSettings(s.copyWith(trackTintIntensity: v)),
                ),
              ],
            ),
          ),

          // Typography & Live Font Preview Card
          const KodaSettingsGroupLabel('Шрифт и типографика'),
          KodaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: p.surface2,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: p.border, width: 0.7),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Аа Яя 123 · KODA Music',
                        style: TextStyle(
                          fontFamily: previewFont,
                          fontSize: s.appFontSize + 3,
                          fontWeight: FontWeight.w700,
                          color: p.text,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Так выглядит основной текст, названия треков и меню',
                        style: TextStyle(
                          fontFamily: previewFont,
                          fontSize: s.appFontSize - 2,
                          color: p.text2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                KodaSettingsSegmented(
                  options: const [
                    ('KodaDisplay', 'KODA Sans'),
                    ('System', 'Системный'),
                    ('KodaMono', 'KODA Mono'),
                  ],
                  selected: s.appFontFamily,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(appFontFamily: v)),
                ),
                const SizedBox(height: 14),
                KodaSettingsSliderRow(
                  title: 'Размер шрифта интерфейса',
                  valueLabel: '${s.appFontSize.round()} px',
                  value: s.appFontSize,
                  min: 13.0,
                  max: 18.0,
                  divisions: 5,
                  onChanged: (v) => store.updateSettings(s.copyWith(appFontSize: v)),
                ),
              ],
            ),
          ),

          // Dock & Visualizer
          const KodaSettingsGroupLabel('Навигация и волна'),
          KodaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Стиль нижней панели', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                KodaSettingsSegmented(
                  options: const [
                    ('floating', 'Плавающий'),
                    ('compact', 'Компакт'),
                    ('classic', 'Классика'),
                  ],
                  selected: s.dockStyle,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(dockStyle: v)),
                ),
                const SizedBox(height: 16),
                Text('Визуализатор волны', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                KodaSettingsSegmented(
                  options: const [
                    ('ribbon', 'Лента'),
                    ('bars', 'Столбики'),
                    ('pulse', 'Импульс'),
                  ],
                  selected: s.visualizerStyle,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(visualizerStyle: v)),
                ),
                Divider(height: 22, color: p.border),
                KodaSettingsSwitchRow(
                  title: 'Значки площадок на треках',
                  subtitle: 'Показывать цветные логотипы VK, YouTube, SoundCloud',
                  value: s.showProviderBadges,
                  onChanged: (v) => store.updateSettings(s.copyWith(showProviderBadges: v)),
                ),
              ],
            ),
          ),

          // Glassmorphism controls
          const KodaSettingsGroupLabel('Стекло и прозрачность'),
          KodaCard(
            child: Column(
              children: [
                KodaSettingsSwitchRow(
                  title: 'Эффект матового стекла',
                  subtitle: 'Размытие под нижней панелью и мини-плеером',
                  value: s.glassEnabled,
                  onChanged: (v) => store.updateSettings(s.copyWith(glassEnabled: v)),
                ),
                if (s.glassEnabled) ...[
                  const SizedBox(height: 12),
                  KodaSettingsSliderRow(
                    title: 'Непрозрачность стекла',
                    valueLabel: '${(s.glassOpacity * 100).round()}%',
                    value: s.glassOpacity,
                    min: 0.25,
                    max: 0.95,
                    onChanged: (v) => store.updateSettings(s.copyWith(glassOpacity: v)),
                  ),
                  KodaSettingsSliderRow(
                    title: 'Сила размытия (Blur)',
                    valueLabel: '${s.glassBlur.round()} px',
                    value: s.glassBlur,
                    min: 0.0,
                    max: 32.0,
                    onChanged: (v) => store.updateSettings(s.copyWith(glassBlur: v)),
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

// ==================== 2. «ПЛЕЕР» (LIVE PREVIEW + FULL PLAYER CUSTOMIZATION!) ====================
class KodaSettingsPlayerScreen extends StatelessWidget {
  final KodaStore store;
  const KodaSettingsPlayerScreen({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return KodaSettingsSubPage(
      title: 'Плеер',
      store: store,
      bodyBuilder: (ctx, p) {
        final s = store.settings;
        final cur = store.currentTrack;
        final centered = s.playerTitleAlign == 'center';
        final playRadius = switch (s.playerPlayBtnShape) {
          'squircle' => 14.0,
          'minimal' => 24.0,
          _ => 999.0,
        };

        return [
          // Live Player Preview Card
          KodaCard(
            radius: 22,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Center(
                  child: Container(
                    width: 118,
                    height: 118,
                    decoration: BoxDecoration(
                      color: p.surface2,
                      shape: s.playerStyle == 'vinyl' ? BoxShape.circle : BoxShape.rectangle,
                      borderRadius: s.playerStyle == 'vinyl' ? null : BorderRadius.circular(s.coverRadius * 0.65),
                      border: Border.all(color: p.borderHi, width: 1.0),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(s.playerStyle == 'vinyl' ? 999 : s.coverRadius * 0.65),
                      child: cur != null && cur.cover.startsWith('http')
                          ? KodaCoverArt(url: cur.cover, size: 118, radius: s.playerStyle == 'vinyl' ? 59 : s.coverRadius * 0.65)
                          : Center(child: KodaVectorIcon(s.playerStyle == 'vinyl' ? KodaIcon.vinyl : KodaIcon.musicNote, size: 34, color: p.lime)),
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                Align(
                  alignment: centered ? Alignment.center : Alignment.centerLeft,
                  child: Column(
                    crossAxisAlignment: centered ? CrossAxisAlignment.center : CrossAxisAlignment.start,
                    children: [
                      Text(cur?.title ?? 'Название трека', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15, weight: FontWeight.w700)),
                      Text(cur?.primaryArtist ?? 'Исполнитель KODA', maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
                    ],
                  ),
                ),
                const SizedBox(height: 10),
                // Mini Scrubber Preview
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: 0.45,
                    minHeight: s.playerScrubberStyle == 'line' ? 2.5 : 4.5,
                    backgroundColor: p.surface3,
                    valueColor: AlwaysStoppedAnimation<Color>(p.lime),
                  ),
                ),
                const SizedBox(height: 12),
                // Mini Play Button Shape Preview
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    KodaVectorIcon(KodaIcon.prev, size: 16, color: p.text2),
                    const SizedBox(width: 18),
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: s.playerPlayBtnShape == 'minimal' ? Colors.transparent : p.surface2,
                        borderRadius: BorderRadius.circular(playRadius),
                        border: s.playerPlayBtnShape == 'minimal' ? null : Border.all(color: p.borderHi),
                      ),
                      child: Center(child: KodaVectorIcon(KodaIcon.play, size: 16, color: p.lime)),
                    ),
                    const SizedBox(width: 18),
                    KodaVectorIcon(KodaIcon.next, size: 16, color: p.text2),
                  ],
                ),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('Компоновка и фон'),
          KodaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Стиль обложки', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                KodaSettingsSegmented(
                  options: const [('cover', 'Обложка'), ('vinyl', 'Пластинка'), ('full', 'Весь экран')],
                  selected: s.playerStyle,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(playerStyle: v)),
                ),
                const SizedBox(height: 16),
                Text('Фон плеера', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    KodaPill(label: 'Свечение', height: 34, active: s.playerBackdrop == 'ambient', limeActive: true, onTap: () => store.updateSettings(s.copyWith(playerBackdrop: 'ambient'))),
                    KodaPill(label: 'Размытие', height: 34, active: s.playerBackdrop == 'blur', limeActive: true, onTap: () => store.updateSettings(s.copyWith(playerBackdrop: 'blur'))),
                    KodaPill(label: 'Оттенок', height: 34, active: s.playerBackdrop == 'tint', limeActive: true, onTap: () => store.updateSettings(s.copyWith(playerBackdrop: 'tint'))),
                    KodaPill(label: 'Чистый OLED', height: 34, active: s.playerBackdrop == 'none', limeActive: true, onTap: () => store.updateSettings(s.copyWith(playerBackdrop: 'none'))),
                  ],
                ),
                const SizedBox(height: 14),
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

          const KodaSettingsGroupLabel('Элементы управления'),
          KodaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Выравнивание названия', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                KodaSettingsSegmented(
                  options: const [('left', 'Слева'), ('center', 'По центру')],
                  selected: s.playerTitleAlign,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(playerTitleAlign: v)),
                ),
                const SizedBox(height: 16),
                Text('Стиль полосы перемотки', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                KodaSettingsSegmented(
                  options: const [('needle', 'Игла KODA'), ('line', 'Линия'), ('wave', 'Волна')],
                  selected: s.playerScrubberStyle,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(playerScrubberStyle: v)),
                ),
                const SizedBox(height: 16),
                Text('Форма кнопки Play', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                KodaSettingsSegmented(
                  options: const [('circle', 'Круг'), ('squircle', 'Сквиркл'), ('minimal', 'Минимал')],
                  selected: s.playerPlayBtnShape,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(playerPlayBtnShape: v)),
                ),
                Divider(height: 22, color: p.border),
                KodaSettingsSwitchRow(
                  title: 'Мини-обложка в шапке плеера',
                  subtitle: 'Компактная обложка в капсуле очереди сверху',
                  value: s.showMiniCoverInPlayer,
                  onChanged: (v) => store.updateSettings(s.copyWith(showMiniCoverInPlayer: v)),
                ),
              ],
            ),
          ),
        ];
      },
    );
  }
}

// ==================== 3. «ТЕКСТ ПЕСНИ» (LIVE LYRICS PREVIEW + FULL TEXT CUSTOMIZATION!) ====================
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
          // Live Cinematic Lyrics Preview Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [store.dynamicTrackTint.withValues(alpha: 0.32), const Color(0xFF0B0C0F)],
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Подсветка строк', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                KodaSettingsSegmented(
                  options: const [('smooth', 'Плавная'), ('line', 'Строка'), ('plain', 'Чистый')],
                  selected: s.lyricStyle,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(lyricStyle: v)),
                ),
                const SizedBox(height: 16),
                Text('Выравнивание', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                KodaSettingsSegmented(
                  options: const [('left', 'Слева'), ('center', 'По центру')],
                  selected: s.lyricAlign,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(lyricAlign: v)),
                ),
                const SizedBox(height: 16),
                Text('Толщина шрифта', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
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
                  title: 'Автоскрытие интерфейса',
                  subtitle: 'Через 3.5 сек остаётся только текст песни; тап возвращает кнопки',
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

// ==================== 4. «МИНИ-ПЛЕЕР» (LIVE PREVIEW + BACKGROUND, SHAPE, PROGRESS, CORNERS!) ====================
class KodaSettingsMiniPlayerScreen extends StatelessWidget {
  final KodaStore store;
  const KodaSettingsMiniPlayerScreen({super.key, required this.store});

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

        return [
          // Live Mini-Player Preview
          KodaCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Предпросмотр', style: KodaType.caption(p.text3, size: 11.5, weight: FontWeight.w600)),
                const SizedBox(height: 12),
                ClipRRect(
                  borderRadius: BorderRadius.circular(cornerR),
                  child: Container(
                    height: s.miniPlayerStyle == 'minimal' ? 46 : 58,
                    decoration: BoxDecoration(
                      color: bgCol,
                      borderRadius: BorderRadius.circular(cornerR),
                      border: Border.all(color: p.borderHi, width: 0.8),
                    ),
                    child: Stack(
                      children: [
                        if (s.miniProgressStyle == 'fill')
                          Positioned.fill(
                            child: FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: 0.48,
                              child: Container(color: p.lime.withValues(alpha: 0.12)),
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
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          child: Row(
                            children: [
                              KodaCoverArt(
                                url: cur?.cover ?? '',
                                size: s.miniPlayerStyle == 'minimal' ? 30 : 40,
                                radius: covR,
                                fallbackArtist: cur?.primaryArtist,
                                fallbackTitle: cur?.title,
                              ),
                              const SizedBox(width: 11),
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
                                      width: 34,
                                      height: 34,
                                      child: CircularProgressIndicator(value: 0.48, strokeWidth: 2.0, color: p.lime, backgroundColor: p.surface3),
                                    ),
                                  Container(
                                    width: 30,
                                    height: 30,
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
              ],
            ),
          ),

          const KodaSettingsGroupLabel('Стиль и фон'),
          KodaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Макет мини-плеера', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                KodaSettingsSegmented(
                  options: const [('capsule', 'Капсула'), ('standard', 'Стандарт'), ('minimal', 'Мини'), ('deck', 'Колода')],
                  selected: s.miniPlayerStyle,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(miniPlayerStyle: v)),
                ),
                const SizedBox(height: 16),
                Text('Фон', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                KodaSettingsSegmented(
                  options: const [('standard', 'Стандарт'), ('tint', 'В цвет'), ('cover', 'Обложка')],
                  selected: s.miniPlayerBg,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(miniPlayerBg: v)),
                ),
              ],
            ),
          ),

          const KodaSettingsGroupLabel('Детали'),
          KodaCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Форма обложки', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                KodaSettingsSegmented(
                  options: const [('circle', 'Круг'), ('rounded', 'Скругл.'), ('square', 'Квадрат')],
                  selected: s.miniCoverShape,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(miniCoverShape: v)),
                ),
                const SizedBox(height: 16),
                Text('Индикатор прогресса', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                KodaSettingsSegmented(
                  options: const [('fill', 'Заливка'), ('line', 'Линия'), ('ring', 'Кольцо'), ('none', 'Нет')],
                  selected: s.miniProgressStyle,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(miniProgressStyle: v)),
                ),
                const SizedBox(height: 16),
                Text('Углы корпуса', style: KodaType.title(p.text, size: 14.5)),
                const SizedBox(height: 10),
                KodaSettingsSegmented(
                  options: const [('pill', 'Капсула'), ('rounded', 'Плавные'), ('sharp', 'Чёткие')],
                  selected: s.miniCornerStyle,
                  onHaptic: store.hapticSelection,
                  onSelect: (v) => store.updateSettings(s.copyWith(miniCornerStyle: v)),
                ),
              ],
            ),
          ),
        ];
      },
    );
  }
}
