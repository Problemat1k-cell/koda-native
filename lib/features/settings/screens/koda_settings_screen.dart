import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../state/koda_store.dart';
import '../../admin/screens/koda_admin_screen.dart';
import '../../library/screens/koda_import_screen.dart';
import '../../player/widgets/koda_fx_sheet.dart';
import '../../studio/screens/koda_artist_studio_screen.dart';

class KodaSettingsScreen extends StatefulWidget {
  final KodaStore store;
  const KodaSettingsScreen({super.key, required this.store});

  @override
  State<KodaSettingsScreen> createState() => _KodaSettingsScreenState();
}

class _KodaSettingsScreenState extends State<KodaSettingsScreen> {
  int _versionTaps = 0;

  void _onVersionTap() {
    _versionTaps++;
    widget.store.hapticSelection();
    if (_versionTaps >= 5) {
      _versionTaps = 0;
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => KodaAdminScreen(store: widget.store)),
      );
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
              style: KodaType.tabular(p.text, size: 12),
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
                    child: Text('Готово', style: KodaType.caption(p.liveAccent, size: 14.5, weight: FontWeight.w700)),
                  ),
                ),
              ),
            ],
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 56),
            children: [
              // ==================== 1. ОФОРМЛЕНИЕ (DOTIFY VISUAL PREVIEWS — ZERO BROKEN WRAPS!) ====================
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
                      decoration: BoxDecoration(
                        color: p.surface2,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        children: [
                          _segOption(p, 'Системная', s.themeMode == 'system', () => store.updateSettings(s.copyWith(themeMode: 'system'))),
                          _segOption(p, 'Тёмная', s.themeMode == 'dark', () => store.updateSettings(s.copyWith(themeMode: 'dark'))),
                          _segOption(p, 'Светлая', s.themeMode == 'light', () => store.updateSettings(s.copyWith(themeMode: 'light'))),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),

                    // Visual Theme Mini-Previews (All 8 Palettes!)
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
                          final previewPal = KodaPalette.resolve(
                            preset: preset,
                            isLight: p.isLight,
                            trackTint: store.dynamicTrackTint,
                          );
                          return KodaTapScale(
                            scale: 0.94,
                            onTap: () {
                              store.hapticSelection();
                              store.updateSettings(s.copyWith(colorPreset: preset.id));
                            },
                            child: SizedBox(
                              width: 72,
                              child: Column(
                                children: [
                                  Container(
                                    width: 66,
                                    height: 58,
                                    padding: const EdgeInsets.all(7),
                                    decoration: BoxDecoration(
                                      color: previewPal.bg,
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: active ? p.liveAccent : p.borderHi,
                                        width: active ? 2.0 : 0.9,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Row(
                                          children: [
                                            Container(
                                              width: 10,
                                              height: 10,
                                              decoration: BoxDecoration(
                                                color: previewPal.liveAccent,
                                                shape: BoxShape.circle,
                                              ),
                                            ),
                                            const SizedBox(width: 5),
                                            Expanded(
                                              child: Container(
                                                height: 4,
                                                decoration: BoxDecoration(
                                                  color: previewPal.text.withValues(alpha: 0.7),
                                                  borderRadius: BorderRadius.circular(2),
                                                ),
                                              ),
                                            ),
                                          ],
                                        ),
                                        Container(
                                          height: 18,
                                          decoration: BoxDecoration(
                                            color: previewPal.surface2,
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                        ),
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
                                      style: KodaType.caption(
                                        active ? p.text : p.text2,
                                        size: 11.5,
                                        weight: active ? FontWeight.w700 : FontWeight.w500,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),

                    const SizedBox(height: 18),

                    // 3 Mini-Player Styles (Dotify Customization!)
                    Text('Вид мини-плеера', style: KodaType.title(p.text, size: 14.5)),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        _miniStyleCard(p, 'capsule', 'Капсула', s.miniPlayerStyle == 'capsule', () => store.updateSettings(s.copyWith(miniPlayerStyle: 'capsule'))),
                        const SizedBox(width: 8),
                        _miniStyleCard(p, 'standard', 'Стандарт', s.miniPlayerStyle == 'standard', () => store.updateSettings(s.copyWith(miniPlayerStyle: 'standard'))),
                        const SizedBox(width: 8),
                        _miniStyleCard(p, 'minimal', 'Мини', s.miniPlayerStyle == 'minimal', () => store.updateSettings(s.copyWith(miniPlayerStyle: 'minimal'))),
                      ],
                    ),

                    const SizedBox(height: 16),

                    // Cover Corner Radius
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Скругление обложки', style: KodaType.title(p.text, size: 14.5)),
                        Text('${s.coverRadius.round()} px', style: KodaType.tabular(p.text2, size: 12, weight: FontWeight.w600)),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: p.accent,
                        inactiveTrackColor: p.surface3,
                        thumbColor: p.accent,
                        trackHeight: 3,
                      ),
                      child: Slider(
                        value: s.coverRadius,
                        min: 8,
                        max: 24,
                        divisions: 8,
                        onChanged: (v) => store.updateSettings(s.copyWith(coverRadius: v)),
                      ),
                    ),
                    Divider(height: 16, color: p.border),
                    _switchRow(
                      p,
                      'Свечение от обложки',
                      'Мягкий фоновый свет в плеере и лирике',
                      s.ambientGlow,
                      (v) => store.updateSettings(s.copyWith(ambientGlow: v)),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 26),

              // ==================== 2. ЗВУК И ПЛЕЕР ====================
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
                      iconColor: store.fx.isModified ? p.liveAccent : p.text,
                      title: 'Звук, эквалайзер и FX',
                      subtitle: 'Скорость, 6 полос EQ, 8D/16D и Реверб',
                      onTap: () => showKodaFxSheet(context, store),
                    ),
                    Divider(height: 20, color: p.border),
                    _switchRow(
                      p,
                      'Антиблюр оригиналов',
                      'Автоматически подбирать чистую версию без цензуры',
                      s.uncensoredMode,
                      (v) => store.updateSettings(s.copyWith(uncensoredMode: v)),
                    ),
                    Divider(height: 20, color: p.border),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Кроссфейд', style: KodaType.title(p.text, size: 14.5)),
                        Text(s.crossfadeSec == 0 ? 'Выкл' : '${s.crossfadeSec} сек', style: KodaType.tabular(p.text2, size: 12, weight: FontWeight.w600)),
                      ],
                    ),
                    SliderTheme(
                      data: SliderTheme.of(context).copyWith(
                        activeTrackColor: p.accent,
                        inactiveTrackColor: p.surface3,
                        thumbColor: p.accent,
                        trackHeight: 3,
                      ),
                      child: Slider(
                        value: s.crossfadeSec.toDouble(),
                        min: 0,
                        max: 12,
                        divisions: 12,
                        onChanged: (v) => store.updateSettings(s.copyWith(crossfadeSec: v.round())),
                      ),
                    ),
                    Divider(height: 16, color: p.border),

                    // Dotify Restore-On-Start Setting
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
                    _switchRow(
                      p,
                      'Продолжать очередь',
                      'Автоматически подбирать треки в конце очереди',
                      s.continueQueue,
                      (v) => store.updateSettings(s.copyWith(continueQueue: v)),
                    ),
                    Divider(height: 20, color: p.border),

                    // Double-Tap Cover Gesture (Dotify!)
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
                    _switchRow(
                      p,
                      'Тактильный отклик',
                      'Haptics при управлении плеером и EQ',
                      s.haptics,
                      (v) => store.updateSettings(s.copyWith(haptics: v)),
                    ),
                    const SizedBox(height: 10),
                    _switchRow(
                      p,
                      'Микро-звуки интерфейса',
                      'Тихий отклик при нажатии кнопок',
                      s.uiSounds,
                      (v) => store.updateSettings(s.copyWith(uiSounds: v)),
                    ),
                    Divider(height: 20, color: p.border),
                    Text('Таймер сна', style: KodaType.title(p.text, size: 14.5)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [0, 15, 30, 45, 60].map((m) {
                        final active = m == 0 ? store.sleepMinutesLeft == 0 : false;
                        return KodaPill(
                          label: m == 0 ? 'Выкл' : '$m мин',
                          height: 34,
                          active: active,
                          onTap: () => store.setSleepTimer(m),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 26),

              // ==================== 3. ОФЛАЙН И ПАМЯТЬ ====================
              Text('Офлайн и память', style: KodaType.section(p.text)),
              const SizedBox(height: 12),
              KodaCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _switchRow(
                      p,
                      'Автоскачивание любимых',
                      'Сохранять треки на устройство при лайке',
                      s.autoDownloadLikes,
                      (v) => store.updateSettings(s.copyWith(autoDownloadLikes: v)),
                    ),
                    const SizedBox(height: 10),
                    _switchRow(
                      p,
                      'Кэшировать при прослушивании',
                      'Сохранять прослушанные треки в офлайн',
                      s.autoDownloadOnPlay,
                      (v) => store.updateSettings(s.copyWith(autoDownloadOnPlay: v)),
                    ),
                    Divider(height: 20, color: p.border),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Лимит кэша', style: KodaType.title(p.text, size: 14.5)),
                        Text(formatStorageLimitRu(s.offlineLimitGb), style: KodaType.tabular(p.liveAccent, size: 12, weight: FontWeight.w700)),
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
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Занято на устройстве', style: KodaType.title(p.text, size: 14.5)),
                              Text('${pluralTracksRu(store.offline.count)} · ${store.offline.formattedSize()}', style: KodaType.caption(p.text2, size: 12)),
                            ],
                          ),
                        ),
                        KodaTapScale(
                          scale: 0.92,
                          onTap: store.offline.count == 0 ? null : store.clearOfflineStorage,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            child: Text(
                              'Очистить',
                              style: KodaType.caption(store.offline.count == 0 ? p.text3 : p.danger, size: 13.5, weight: FontWeight.w700),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 26),

              // ==================== 4. ПРИВАТНОСТЬ И ДАННЫЕ ====================
              Text('Приватность и данные', style: KodaType.section(p.text)),
              const SizedBox(height: 12),
              KodaCard(
                child: Column(
                  children: [
                    _switchRow(
                      p,
                      'Скрыть «Сейчас слушаю»',
                      'Друзья не увидят текущий трек в профиле',
                      s.hideNowPlaying,
                      (v) => store.updateSettings(s.copyWith(hideNowPlaying: v)),
                    ),
                    const SizedBox(height: 10),
                    _switchRow(
                      p,
                      'Приватная сессия',
                      'Не сохранять историю и не влиять на волну',
                      s.privateSession,
                      (v) => store.updateSettings(s.copyWith(privateSession: v)),
                    ),
                    const SizedBox(height: 10),
                    _switchRow(
                      p,
                      'Слушать с вами',
                      'Разрешать друзьям подключаться к вашему треку',
                      s.allowListenTogether,
                      (v) => store.updateSettings(s.copyWith(allowListenTogether: v)),
                    ),
                    Divider(height: 20, color: p.border),
                    _navRow(
                      p,
                      icon: KodaIcon.mic,
                      title: 'KODA для артистов',
                      subtitle: 'Верификация и загрузка своих релизов',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KodaArtistStudioScreen(store: store))),
                    ),
                    Divider(height: 16, color: p.border),
                    _navRow(
                      p,
                      icon: KodaIcon.download,
                      title: 'Перенос плейлистов',
                      subtitle: 'Яндекс Музыка, Spotify, VK, SoundCloud',
                      onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KodaImportScreen(store: store))),
                    ),
                    Divider(height: 16, color: p.border),
                    _navRow(
                      p,
                      icon: KodaIcon.share,
                      title: 'Экспорт бэкапа (JSON)',
                      subtitle: 'Скопировать лайки и плейлисты в буфер',
                      onTap: () {
                        Clipboard.setData(ClipboardData(text: store.exportBackupJson()));
                        store.hapticLight();
                        store.showToast('Бэкап медиатеки скопирован');
                      },
                    ),
                    Divider(height: 16, color: p.border),
                    _navRow(
                      p,
                      icon: KodaIcon.plus,
                      title: 'Восстановить из бэкапа (JSON)',
                      subtitle: 'Загрузить сохранённую копию коллекции',
                      onTap: () => _openJsonImportSheet(p),
                    ),
                  ],
                ),
              ),

              // ==================== 5. АККАУНТ ====================
              if (store.isLoggedIn && prof != null) ...[
                const SizedBox(height: 26),
                Text('Аккаунт', style: KodaType.section(p.text)),
                const SizedBox(height: 12),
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
                                  prof.username.isNotEmpty ? '${prof.username} · Telegram' : 'Облако подключено',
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
                                decoration: BoxDecoration(
                                  color: p.surface2,
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: p.border, width: 0.8),
                                ),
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

              // ==================== 6. FOOTER (5 TAPS FOR HIDDEN ADMIN PANEL!) ====================
              const SizedBox(height: 28),
              Center(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _onVersionTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Column(
                      children: [
                        Text('KODA 4.0', style: KodaType.tabular(p.text2, size: 12, weight: FontWeight.w700, spacing: 1.4)),
                        const SizedBox(height: 4),
                        Text('Wave Engine 2.0 · Native Audio', style: KodaType.caption(p.text3, size: 11.5)),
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
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? p.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontFamily: KodaType.display,
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                  color: active ? p.onAccent : p.text2,
                ),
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
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
          decoration: BoxDecoration(
            color: p.surface2,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: active ? p.liveAccent : p.border,
              width: active ? 1.6 : 0.8,
            ),
          ),
          child: Column(
            children: [
              // Miniature visual preview of each mini-player style
              Container(
                height: id == 'minimal' ? 16 : 22,
                margin: EdgeInsets.symmetric(vertical: id == 'minimal' ? 5 : 2),
                padding: const EdgeInsets.symmetric(horizontal: 5),
                decoration: BoxDecoration(
                  color: p.bg,
                  borderRadius: BorderRadius.circular(id == 'capsule' ? 999 : (id == 'standard' ? 6 : 4)),
                  border: Border.all(color: p.borderHi, width: 0.7),
                ),
                child: Row(
                  children: [
                    Container(
                      width: id == 'minimal' ? 8 : 12,
                      height: id == 'minimal' ? 8 : 12,
                      decoration: BoxDecoration(
                        color: p.liveAccent.withValues(alpha: 0.75),
                        shape: id == 'capsule' ? BoxShape.circle : BoxShape.rectangle,
                        borderRadius: id == 'capsule' ? null : BorderRadius.circular(2.5),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Container(
                        height: 3.5,
                        decoration: BoxDecoration(
                          color: p.text.withValues(alpha: 0.55),
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                softWrap: false,
                style: KodaType.caption(active ? p.text : p.text2, size: 11.5, weight: active ? FontWeight.w700 : FontWeight.w500),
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
          child: CupertinoSwitch(
            value: val,
            activeTrackColor: p.liveAccent,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }

  Widget _navRow(
    KodaPalette p, {
    required KodaIcon icon,
    Color? iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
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
