import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/services/koda_api.dart';
import '../../../state/koda_store.dart';
import '../../admin/screens/koda_admin_screen.dart';
import '../../library/screens/koda_import_screen.dart';
import '../../player/widgets/koda_fx_sheet.dart';
import '../../studio/screens/koda_artist_studio_screen.dart';
import '../../taste/screens/koda_taste_screen.dart';

class KodaSettingsScreen extends StatefulWidget {
  final KodaStore store;
  const KodaSettingsScreen({super.key, required this.store});

  @override
  State<KodaSettingsScreen> createState() => _KodaSettingsScreenState();
}

class _KodaSettingsScreenState extends State<KodaSettingsScreen> {
  int _versionTaps = 0;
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

  void _onVersionTap() {
    _versionTaps++;
    widget.store.hapticSelection();
    if (_versionTaps >= 5) {
      _versionTaps = 0;
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KodaAdminScreen(store: widget.store)));
    } else if (_versionTaps >= 3) {
      widget.store.showToast('Ещё ${5 - _versionTaps} для служебного меню');
    }
  }

  void _openJsonImportSheet(KodaPalette p) {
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
                await widget.store.importBackupJson(ctrl.text);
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
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final p = KodaPalette.of(context);
        final store = widget.store;
        final s = store.settings;
        final prof = store.profile;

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
            title: Text('Настройки', style: KodaType.title(p.text, size: 18, weight: FontWeight.w700)),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: Center(
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Text('Готово', style: KodaType.caption(p.lime, size: 14.5, weight: FontWeight.w700)),
                  ),
                ),
              ),
            ],
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 56),
            children: [
              // ==================== 1. ОФОРМЛЕНИЕ И КАСТОМИЗАЦИЯ ====================
              Text('Оформление', style: KodaType.section(p.text)),
              const SizedBox(height: 12),
              KodaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Режим экрана', style: KodaType.title(p.text, size: 14.5)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(999)),
                      child: Row(
                        children: [
                          _segOption(p, 'Системная', s.themeMode == 'system', () => store.updateSettings(s.copyWith(themeMode: 'system'))),
                          _segOption(p, 'Тёмная', s.themeMode == 'dark', () => store.updateSettings(s.copyWith(themeMode: 'dark'))),
                          _segOption(p, 'Светлая', s.themeMode == 'light', () => store.updateSettings(s.copyWith(themeMode: 'light'))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // 8 Visual Color Palette Previews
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
                          final previewPal = KodaPalette.resolve(preset: preset, isLight: p.isLight, trackTint: store.dynamicTrackTint);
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
                                      color: previewPal.bg,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(color: active ? p.lime : p.borderHi, width: active ? 2.0 : 0.9),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            Container(width: 10, height: 10, decoration: BoxDecoration(color: previewPal.lime, shape: BoxShape.circle)),
                                            const SizedBox(width: 5),
                                            Expanded(child: Container(height: 4, decoration: BoxDecoration(color: previewPal.text.withValues(alpha: 0.7), borderRadius: BorderRadius.circular(2)))),
                                          ],
                                        ),
                                        Container(height: 18, decoration: BoxDecoration(color: previewPal.surface2, borderRadius: BorderRadius.circular(6))),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 6),
                                  FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      preset.label,
                                      maxLines: 1,
                                      softWrap: false,
                                      style: KodaType.caption(active ? p.text : p.text2, size: 11, weight: active ? FontWeight.w700 : FontWeight.w500),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 14),
                    // Riff Dynamic Tint Intensity Slider
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Сила оттенка обложки', style: KodaType.title(p.text, size: 14.5)),
                        Text('${(s.trackTintIntensity * 100).round()}%', style: KodaType.monoStyle(p.lime, size: 12, weight: FontWeight.w700)),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(activeTrackColor: p.lime, inactiveTrackColor: p.surface3, thumbColor: p.accent, trackHeight: 3),
                      child: Slider(
                        value: s.trackTintIntensity,
                        min: 0.10,
                        max: 1.0,
                        onChanged: (v) => store.updateSettings(s.copyWith(trackTintIntensity: v)),
                      ),
                    ),

                    Divider(height: 20, color: p.border),

                    // 3 Visualizers (Riff-inspired: Лента KODA | Столбики | Импульс)
                    Text('Визуализатор волны', style: KodaType.title(p.text, size: 14.5)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(999)),
                      child: Row(
                        children: [
                          _segOption(p, 'Лента', s.visualizerStyle == 'ribbon', () => store.updateSettings(s.copyWith(visualizerStyle: 'ribbon'))),
                          _segOption(p, 'Столбики', s.visualizerStyle == 'bars', () => store.updateSettings(s.copyWith(visualizerStyle: 'bars'))),
                          _segOption(p, 'Импульс', s.visualizerStyle == 'pulse', () => store.updateSettings(s.copyWith(visualizerStyle: 'pulse'))),
                        ],
                      ),
                    ),

                    const SizedBox(height: 16),

                    // 3 Player Styles (Обложка | Пластинка | Весь экран)
                    Text('Вид плеера', style: KodaType.title(p.text, size: 14.5)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(999)),
                      child: Row(
                        children: [
                          _segOption(p, 'Обложка', s.playerStyle == 'cover', () => store.updateSettings(s.copyWith(playerStyle: 'cover'))),
                          _segOption(p, 'Пластинка', s.playerStyle == 'vinyl', () => store.updateSettings(s.copyWith(playerStyle: 'vinyl'))),
                          _segOption(p, 'Весь экран', s.playerStyle == 'full', () => store.updateSettings(s.copyWith(playerStyle: 'full'))),
                        ],
                      ),
                    ),

                    const SizedBox(height: 14),

                    // 4 Player Backdrops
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

                    const SizedBox(height: 16),

                    // 4 Mini-Player Styles (Капсула | Стандарт | Мини | Колода)
                    Text('Вид мини-плеера', style: KodaType.title(p.text, size: 14.5)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _miniStyleCard(p, 'capsule', 'Капсула', s.miniPlayerStyle == 'capsule', () => store.updateSettings(s.copyWith(miniPlayerStyle: 'capsule'))),
                        const SizedBox(width: 7),
                        _miniStyleCard(p, 'standard', 'Стандарт', s.miniPlayerStyle == 'standard', () => store.updateSettings(s.copyWith(miniPlayerStyle: 'standard'))),
                        const SizedBox(width: 7),
                        _miniStyleCard(p, 'minimal', 'Мини', s.miniPlayerStyle == 'minimal', () => store.updateSettings(s.copyWith(miniPlayerStyle: 'minimal'))),
                        const SizedBox(width: 7),
                        _miniStyleCard(p, 'deck', 'Колода', s.miniPlayerStyle == 'deck', () => store.updateSettings(s.copyWith(miniPlayerStyle: 'deck'))),
                      ],
                    ),

                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Скругление обложки', style: KodaType.title(p.text, size: 14.5)),
                        Text('${s.coverRadius.round()} px', style: KodaType.monoStyle(p.text2, size: 12, weight: FontWeight.w600)),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(activeTrackColor: p.accent, inactiveTrackColor: p.surface3, thumbColor: p.accent, trackHeight: 3),
                      child: Slider(
                        value: s.coverRadius,
                        min: 8,
                        max: 24,
                        divisions: 8,
                        onChanged: (v) => store.updateSettings(s.copyWith(coverRadius: v)),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 26),

              // ==================== 2. ЗВУК, ВОЛНА И ЖЕСТЫ ====================
              Text('Звук и плеер', style: KodaType.section(p.text)),
              const SizedBox(height: 12),
              KodaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Качество потока', style: KodaType.title(p.text, size: 14.5)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(999)),
                      child: Row(
                        children: [
                          _segOption(p, 'Эконом', s.audioQuality == 'eco', () => store.updateSettings(s.copyWith(audioQuality: 'eco'))),
                          _segOption(p, 'Высокое', s.audioQuality == 'high', () => store.updateSettings(s.copyWith(audioQuality: 'high'))),
                          _segOption(p, 'Lossless', s.audioQuality == 'lossless', () => store.updateSettings(s.copyWith(audioQuality: 'lossless'))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _navRow(
                      p,
                      icon: KodaIcon.audioFx,
                      iconColor: store.fx.isModified ? p.lime : p.text,
                      title: 'Звук, эквалайзер и FX',
                      subtitle: 'Комбо-пресеты, скорость, 6 полос EQ, 8D/16D и Реверб',
                      onTap: () => showKodaFxSheet(context, store),
                    ),
                    Divider(height: 16, color: p.border),
                    _navRow(
                      p,
                      icon: KodaIcon.sparkles,
                      iconColor: p.lime,
                      title: 'Движок волны и Оттенки вкуса',
                      subtitle: 'Источник: ${store.waveConfig.source.label}',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KodaTasteScreen(store: store))),
                    ),
                    Divider(height: 20, color: p.border),
                    _switchRow(p, 'Антиблюр оригиналов', 'Подбирать чистую версию без цензуры', s.uncensoredMode, (v) => store.updateSettings(s.copyWith(uncensoredMode: v))),
                    Divider(height: 20, color: p.border),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Кроссфейд', style: KodaType.title(p.text, size: 14.5)),
                        Text(s.crossfadeSec == 0 ? 'Выкл' : '${s.crossfadeSec} сек', style: KodaType.monoStyle(p.text2, size: 12, weight: FontWeight.w600)),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(activeTrackColor: p.lime, inactiveTrackColor: p.surface3, thumbColor: p.accent, trackHeight: 3),
                      child: Slider(
                        value: s.crossfadeSec.toDouble(),
                        min: 0,
                        max: 12,
                        divisions: 12,
                        onChanged: (v) => store.updateSettings(s.copyWith(crossfadeSec: v.round())),
                      ),
                    ),
                    Divider(height: 16, color: p.border),
                    Text('Восстановление при запуске', style: KodaType.title(p.text, size: 14.5)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        KodaPill(label: 'Ничего', height: 34, active: s.restoreOnStart == 'none', onTap: () => store.updateSettings(s.copyWith(restoreOnStart: 'none'))),
                        KodaPill(label: 'Трек', height: 34, active: s.restoreOnStart == 'track', onTap: () => store.updateSettings(s.copyWith(restoreOnStart: 'track'))),
                        KodaPill(label: 'Очередь', height: 34, active: s.restoreOnStart == 'queue', onTap: () => store.updateSettings(s.copyWith(restoreOnStart: 'queue'))),
                        KodaPill(label: 'Всё', height: 34, active: s.restoreOnStart == 'both', onTap: () => store.updateSettings(s.copyWith(restoreOnStart: 'both'))),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _switchRow(p, 'Бесконечная очередь', 'Автоматически догружать волну в конце списка', s.continueQueue, (v) => store.updateSettings(s.copyWith(continueQueue: v))),
                    Divider(height: 20, color: p.border),
                    Text('Двойной тап по обложке', style: KodaType.title(p.text, size: 14.5)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(999)),
                      child: Row(
                        children: [
                          _segOption(p, 'Фокус', s.doubleTapCover == 'focus', () => store.updateSettings(s.copyWith(doubleTapCover: 'focus'))),
                          _segOption(p, 'Нравится', s.doubleTapCover == 'like', () => store.updateSettings(s.copyWith(doubleTapCover: 'like'))),
                          _segOption(p, 'Выкл', s.doubleTapCover == 'none', () => store.updateSettings(s.copyWith(doubleTapCover: 'none'))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    _switchRow(p, 'Тактильный отклик', 'Haptics на плеере, скраббере и EQ', s.haptics, (v) => store.updateSettings(s.copyWith(haptics: v))),
                    const SizedBox(height: 10),
                    _switchRow(p, 'Микро-звуки интерфейса', 'Тихий отклик при нажатиях', s.uiSounds, (v) => store.updateSettings(s.copyWith(uiSounds: v))),
                    Divider(height: 20, color: p.border),
                    Text('Таймер сна', style: KodaType.title(p.text, size: 14.5)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [0, 15, 30, 45, 60].map((m) {
                        return KodaPill(
                          label: m == 0 ? 'Выкл' : '$m мин',
                          height: 34,
                          active: m == 0 ? store.sleepMinutesLeft == 0 : false,
                          onTap: () => store.setSleepTimer(m),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 26),

              // ==================== 3. КЭШ И ПАМЯТЬ (С РАЗБИВКОЙ!) ====================
              Text('Кэш и память', style: KodaType.section(p.text)),
              const SizedBox(height: 12),
              KodaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Breakdown metrics
                    Row(
                      children: [
                        _cacheMetric(p, store.offline.formattedSize(), 'Треки (${store.offline.count})'),
                        Container(width: 1, height: 28, color: p.border),
                        _cacheMetric(p, '${KodaApiClient.cachedCoverCount}', 'Обложки'),
                        Container(width: 1, height: 28, color: p.border),
                        _cacheMetric(p, '${KodaApiClient.cachedLyricsCount}', 'Тексты'),
                      ],
                    ),
                    Divider(height: 22, color: p.border),
                    _switchRow(p, 'Автоскачивание любимых', 'Сохранять треки на устройство при лайке', s.autoDownloadLikes, (v) => store.updateSettings(s.copyWith(autoDownloadLikes: v))),
                    const SizedBox(height: 10),
                    _switchRow(p, 'Кэшировать прослушанное', 'Сохранять треки в офлайн при игре', s.autoDownloadOnPlay, (v) => store.updateSettings(s.copyWith(autoDownloadOnPlay: v))),
                    Divider(height: 20, color: p.border),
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
                    Divider(height: 22, color: p.border),
                    Row(
                      children: [
                        Expanded(
                          child: KodaTapScale(
                            scale: 0.96,
                            onTap: store.clearCoversAndLyricsCache,
                            child: Container(
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.border)),
                              child: Text('Обложки и тексты', style: KodaType.caption(p.text, size: 12.5, weight: FontWeight.w600)),
                            ),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: KodaTapScale(
                            scale: 0.96,
                            onTap: store.offline.count == 0 ? null : store.clearOfflineStorage,
                            child: Container(
                              height: 40,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: store.offline.count == 0 ? p.surface2 : p.danger.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: store.offline.count == 0 ? p.border : p.danger.withValues(alpha: 0.35)),
                              ),
                              child: Text(
                                'Очистить треки',
                                style: KodaType.caption(store.offline.count == 0 ? p.text3 : p.danger, size: 12.5, weight: FontWeight.w700),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 26),

              // ==================== 4. ГРАНУЛЯРНАЯ ПРИВАТНОСТЬ ====================
              Text('Приватность', style: KodaType.section(p.text)),
              const SizedBox(height: 12),
              KodaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _privacySelector(p, 'Кто видит статус «Онлайн»', s.visibilityOnline, (v) => store.updateSettings(s.copyWith(visibilityOnline: v))),
                    const SizedBox(height: 14),
                    _privacySelector(p, 'Кто видит «Сейчас слушаю»', s.visibilityActivity, (v) => store.updateSettings(s.copyWith(visibilityActivity: v))),
                    const SizedBox(height: 14),
                    _privacySelector(p, 'Кто видит статистику', s.visibilityStats, (v) => store.updateSettings(s.copyWith(visibilityStats: v))),
                    const SizedBox(height: 14),
                    _privacySelector(p, 'Кто видит список друзей', s.visibilityFriends, (v) => store.updateSettings(s.copyWith(visibilityFriends: v))),
                    Divider(height: 22, color: p.border),
                    _switchRow(p, 'Приватная сессия', 'Не писать историю и не менять волну', s.privateSession, (v) => store.updateSettings(s.copyWith(privateSession: v))),
                    const SizedBox(height: 10),
                    _switchRow(p, 'Слушать с вами', 'Разрешать друзьям подключаться к комнате', s.allowListenTogether, (v) => store.updateSettings(s.copyWith(allowListenTogether: v))),
                  ],
                ),
              ),

              const SizedBox(height: 26),

              // ==================== 5. ПРОКСИ И СЕТЬ ====================
              Text('Прокси и сеть', style: KodaType.section(p.text)),
              const SizedBox(height: 12),
              KodaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Режим прокси', style: KodaType.title(p.text, size: 14.5)),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(999)),
                      child: Row(
                        children: [
                          _segOption(p, 'Выкл', s.proxyMode == 'off', () => store.updateSettings(s.copyWith(proxyMode: 'off'))),
                          _segOption(p, 'Встроенный', s.proxyMode == 'builtin', () => store.updateSettings(s.copyWith(proxyMode: 'builtin'))),
                          _segOption(p, 'Свой', s.proxyMode == 'custom', () => store.updateSettings(s.copyWith(proxyMode: 'custom'))),
                        ],
                      ),
                    ),
                    if (s.proxyMode == 'custom') ...[
                      const SizedBox(height: 12),
                      TextField(
                        controller: _proxyCtrl,
                        style: KodaType.monoStyle(p.text, size: 12.5),
                        onSubmitted: (v) => store.updateSettings(s.copyWith(customProxyUrl: v.trim())),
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
                    const SizedBox(height: 12),
                    _switchRow(p, 'Проксировать обложки', 'Загружать обложки через прокси-шлюз', s.proxyCovers, (v) => store.updateSettings(s.copyWith(proxyCovers: v))),
                    Divider(height: 20, color: p.border),
                    Text('SoundCloud Client ID (необязательно)', style: KodaType.caption(p.text2, size: 12, weight: FontWeight.w600)),
                    const SizedBox(height: 6),
                    Row(
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _scIdCtrl,
                            style: KodaType.monoStyle(p.text, size: 12),
                            decoration: InputDecoration(
                              hintText: 'Автоопределение (оставьте пустым)',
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
                            store.updateSettings(s.copyWith(scClientIdOverride: _scIdCtrl.text.trim()));
                            store.showToast('Ключ SoundCloud обновлён');
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 26),

              // ==================== 6. ДАННЫЕ, СТУДИЯ И АККАУНТ ====================
              Text('Данные и аккаунт', style: KodaType.section(p.text)),
              const SizedBox(height: 12),
              KodaCard(
                child: Column(
                  children: [
                    _navRow(p, icon: KodaIcon.mic, title: 'KODA для артистов', subtitle: 'Верификация и публикация своих треков', onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KodaArtistStudioScreen(store: store)))),
                    Divider(height: 16, color: p.border),
                    _navRow(p, icon: KodaIcon.download, title: 'Перенос плейлистов', subtitle: 'VK, YouTube, SoundCloud, Яндекс, Spotify', onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KodaImportScreen(store: store)))),
                    Divider(height: 16, color: p.border),
                    _navRow(
                      p,
                      icon: KodaIcon.share,
                      title: 'Экспорт бэкапа (JSON)',
                      subtitle: 'Скопировать лайки, плейлисты и настройки',
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: store.exportBackupJson()));
                        store.hapticLight();
                        store.showToast('Бэкап медиатеки скопирован');
                      },
                    ),
                    Divider(height: 16, color: p.border),
                    _navRow(p, icon: KodaIcon.plus, title: 'Восстановить из бэкапа (JSON)', subtitle: 'Загрузить сохранённую копию коллекции', onTap: () => _openJsonImportSheet(p)),
                  ],
                ),
              ),

              if (store.isLoggedIn && prof != null) ...[
                const SizedBox(height: 14),
                KodaCard(
                  child: Column(
                    children: [
                      Row(
                        children: [
                          ClipOval(
                            child: Container(
                              width: 44,
                              height: 44,
                              color: p.surface2,
                              child: prof.avatarUrl.isNotEmpty
                                  ? KodaSmartImage(source: prof.avatarUrl, memCacheWidth: 120)
                                  : Center(child: KodaVectorIcon(KodaIcon.profile, size: 20, color: p.text2)),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(prof.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15)),
                                Text(
                                  prof.username.isNotEmpty ? '${prof.username} · KODA ID' : 'Облако подключено',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: KodaType.caption(p.text2, size: 12),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Row(
                        children: [
                          Expanded(
                            child: KodaTapScale(
                              scale: 0.96,
                              onTap: () {
                                store.syncCloudLibrary();
                                store.showToast('Синхронизация с облаком...');
                              },
                              child: Container(
                                height: 42,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(12), border: Border.all(color: p.border, width: 0.8)),
                                child: Text('Синхронизировать', style: KodaType.caption(p.text, size: 13, weight: FontWeight.w600)),
                              ),
                            ),
                          ),
                          const SizedBox(width: 10),
                          KodaTapScale(
                            scale: 0.94,
                            onTap: () async {
                              await store.logout();
                              if (context.mounted) Navigator.of(context).pop();
                            },
                            child: Container(
                              height: 42,
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: p.danger.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: p.danger.withValues(alpha: 0.35), width: 0.8),
                              ),
                              child: Text('Выйти', style: KodaType.caption(p.danger, size: 13, weight: FontWeight.w700)),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],

              // Footer — 5 taps unlocks hidden Admin Panel!
              const SizedBox(height: 28),
              Center(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _onVersionTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Column(
                      children: [
                        Text('KODA 5.1', style: KodaType.monoStyle(p.text2, size: 12, weight: FontWeight.w700, spacing: 1.6)),
                        const SizedBox(height: 4),
                        Text('Infinite Wave 4.0 · Native DSP · Multi-Provider Engine', style: KodaType.caption(p.text3, size: 11.5)),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _cacheMetric(KodaPalette p, String val, String label) {
    return Expanded(
      child: Column(
        children: [
          Text(val, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.monoStyle(p.text, size: 14.5, weight: FontWeight.w700)),
          const SizedBox(height: 2),
          Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11)),
        ],
      ),
    );
  }

  Widget _privacySelector(KodaPalette p, String title, String value, ValueChanged<String> onPick) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title, style: KodaType.title(p.text, size: 14)),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(3.5),
          decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(999)),
          child: Row(
            children: [
              _segOption(p, 'Все', value == 'all', () => onPick('all')),
              _segOption(p, 'Друзья', value == 'friends', () => onPick('friends')),
              _segOption(p, 'Никто', value == 'none', () => onPick('none')),
            ],
          ),
        ),
      ],
    );
  }

  Widget _segOption(KodaPalette p, String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: KodaTapScale(
        scale: 0.95,
        onTap: () {
          widget.store.hapticSelection();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 32,
          alignment: Alignment.center,
          decoration: BoxDecoration(color: active ? p.accent : Colors.transparent, borderRadius: BorderRadius.circular(999)),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(fontFamily: KodaType.display, fontSize: 12, fontWeight: active ? FontWeight.w700 : FontWeight.w600, color: active ? p.onAccent : p.text2),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniStyleCard(KodaPalette p, String id, String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: KodaTapScale(
        scale: 0.94,
        onTap: () {
          widget.store.hapticSelection();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 6),
          decoration: BoxDecoration(
            color: p.surface2,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: active ? p.lime : p.border, width: active ? 1.6 : 0.8),
          ),
          child: Column(
            children: [
              SizedBox(
                height: 26,
                child: Center(
                  child: Stack(
                    clipBehavior: Clip.none,
                    alignment: Alignment.bottomCenter,
                    children: [
                      if (id == 'deck')
                        Positioned(
                          top: -3,
                          left: 4,
                          right: 4,
                          child: Container(
                            height: 14,
                            decoration: BoxDecoration(color: p.borderHi, borderRadius: BorderRadius.circular(4)),
                          ),
                        ),
                      Container(
                        height: id == 'minimal' ? 14 : 20,
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        decoration: BoxDecoration(
                          color: p.bg,
                          borderRadius: BorderRadius.circular(id == 'capsule' ? 999 : (id == 'minimal' ? 4 : 6)),
                          border: Border.all(color: p.borderHi, width: 0.7),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: id == 'minimal' ? 7 : 10,
                              height: id == 'minimal' ? 7 : 10,
                              decoration: BoxDecoration(
                                color: p.lime.withValues(alpha: 0.80),
                                shape: id == 'capsule' ? BoxShape.circle : BoxShape.rectangle,
                                borderRadius: id == 'capsule' ? null : BorderRadius.circular(2),
                              ),
                            ),
                            const SizedBox(width: 3),
                            Expanded(
                              child: Container(
                                height: 3,
                                decoration: BoxDecoration(color: p.text.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(2)),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 6),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(label, maxLines: 1, softWrap: false, style: KodaType.caption(active ? p.text : p.text2, size: 11, weight: active ? FontWeight.w700 : FontWeight.w500)),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _switchRow(KodaPalette p, String title, String sub, bool val, ValueChanged<bool> onChanged) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
              const SizedBox(height: 2),
              Text(sub, maxLines: 2, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Transform.scale(
          scale: 0.84,
          alignment: Alignment.centerRight,
          child: CupertinoSwitch(value: val, activeTrackColor: p.lime, onChanged: onChanged),
        ),
      ],
    );
  }

  Widget _navRow(KodaPalette p, {required KodaIcon icon, Color? iconColor, required String title, required String subtitle, required VoidCallback onTap}) {
    return KodaTapScale(
      scale: 0.985,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(10)),
              child: Center(child: KodaVectorIcon(icon, size: 17, color: iconColor ?? p.text)),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
                  const SizedBox(height: 1),
                  Text(subtitle, maxLines: 2, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
                ],
              ),
            ),
            KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text3),
          ],
        ),
      ),
    );
  }
}
