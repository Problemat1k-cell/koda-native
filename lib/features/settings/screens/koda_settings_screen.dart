import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../state/koda_store.dart';
import '../../admin/screens/koda_admin_screen.dart';
import '../widgets/koda_settings_widgets.dart';
import 'koda_settings_advanced.dart';
import 'koda_settings_appearance.dart';

/// KODA v5.3 Modular Settings Hub:
/// Every category clearly shows what's inside & its current state before opening.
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
      Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KodaAdminScreen(store: widget.store)));
    } else if (_versionTaps >= 3) {
      widget.store.showToast('Ещё ${5 - _versionTaps} для служебного меню');
    }
  }

  void _push(Widget screen) {
    widget.store.hapticLight();
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => screen));
  }

  String _miniStyleName(String id) => switch (id) {
        'standard' => 'Стандарт',
        'minimal' => 'Мини',
        'deck' => 'Колода',
        _ => 'Капсула',
      };

  String _playerStyleName(String id) => switch (id) {
        'vinyl' => 'Пластинка',
        'full' => 'Весь экран',
        _ => 'Обложка',
      };

  String _lyricStyleName(String id) => switch (id) {
        'line' => 'Строка',
        'plain' => 'Чистый',
        _ => 'Плавная',
      };

  String _qualityName(String id) => switch (id) {
        'eco' => 'Эконом',
        'lossless' => 'Lossless',
        _ => 'Высокое',
      };

  String _proxyName(String id) => switch (id) {
        'builtin' => 'Встроенный',
        'custom' => 'Свой',
        _ => 'Выкл',
      };

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final p = KodaPalette.of(context);
        final store = widget.store;
        final s = store.settings;
        final prof = store.profile;
        final presetLabel = KodaColorPreset.fromId(s.colorPreset).label;
        final hasCustomMedia = s.customAppBg.isNotEmpty ||
            s.customPlayerBg.isNotEmpty ||
            s.customCoverFallback.isNotEmpty ||
            s.customScrubberBg.isNotEmpty;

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
            padding: const EdgeInsets.fromLTRB(20, 6, 20, 56),
            children: [
              if (store.isLoggedIn && prof != null) ...[
                KodaCard(
                  padding: const EdgeInsets.all(14),
                  child: Row(
                    children: [
                      ClipOval(
                        child: Container(
                          width: 46,
                          height: 46,
                          color: p.surface2,
                          child: prof.avatarUrl.isNotEmpty
                              ? KodaSmartImage(source: prof.avatarUrl, memCacheWidth: 120)
                              : Center(child: KodaVectorIcon(KodaIcon.profile, size: 22, color: p.text2)),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(prof.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15.5, weight: FontWeight.w700)),
                            Text(
                              prof.username.isNotEmpty ? '${prof.username} · KODA ID' : 'Облако подключено',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: KodaType.caption(p.text2, size: 12),
                            ),
                          ],
                        ),
                      ),
                      KodaTapScale(
                        scale: 0.90,
                        onTap: () {
                          store.syncCloudLibrary();
                          store.showToast('Синхронизация...');
                        },
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(color: p.surface2, shape: BoxShape.circle),
                          child: Center(child: KodaVectorIcon(KodaIcon.refresh, size: 16, color: p.lime)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      KodaTapScale(
                        scale: 0.90,
                        onTap: () async {
                          await store.logout();
                          if (context.mounted) Navigator.of(context).pop();
                        },
                        child: Container(
                          height: 34,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.danger.withValues(alpha: 0.13),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text('Выйти', style: KodaType.caption(p.danger, size: 12, weight: FontWeight.w700)),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
              ],

              // ==================== GROUP 1: ВНЕШНИЙ ВИД И КАСТОМИЗАЦИЯ ====================
              const KodaSettingsGroupLabel('Внешний вид'),
              KodaCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    KodaSettingsMenuTile(
                      icon: KodaIcon.palette,
                      iconColor: p.lime,
                      title: 'Вид',
                      subtitle: '11 тем, шрифт, док, волна и стекло',
                      valueText: presetLabel,
                      onTap: () => _push(KodaSettingsAppearanceScreen(store: store)),
                    ),
                    Divider(height: 1, indent: 60, color: p.border),
                    KodaSettingsMenuTile(
                      icon: KodaIcon.vinyl,
                      title: 'Плеер',
                      subtitle: 'Макет, фон, ползунок, кнопка Play, очередь',
                      valueText: _playerStyleName(s.playerStyle),
                      onTap: () => _push(KodaSettingsPlayerScreen(store: store)),
                    ),
                    Divider(height: 1, indent: 60, color: p.border),
                    KodaSettingsMenuTile(
                      icon: KodaIcon.lyrics,
                      title: 'Текст песни',
                      subtitle: 'Подсветка, шрифт, размытие, автоскрытие',
                      valueText: _lyricStyleName(s.lyricStyle),
                      onTap: () => _push(KodaSettingsLyricsScreen(store: store)),
                    ),
                    Divider(height: 1, indent: 60, color: p.border),
                    KodaSettingsMenuTile(
                      icon: KodaIcon.layers,
                      title: 'Мини-плеер',
                      subtitle: 'Фон, форма обложки, прогресс, углы',
                      valueText: _miniStyleName(s.miniPlayerStyle),
                      onTap: () => _push(KodaSettingsMiniPlayerScreen(store: store)),
                    ),
                    Divider(height: 1, indent: 60, color: p.border),
                    KodaSettingsMenuTile(
                      icon: KodaIcon.gesture,
                      title: 'Жесты',
                      subtitle: 'Тапы по обложке и свайпы в 4 зонах',
                      onTap: () => _push(KodaSettingsGesturesScreen(store: store)),
                    ),
                    Divider(height: 1, indent: 60, color: p.border),
                    KodaSettingsMenuTile(
                      icon: KodaIcon.customize,
                      title: 'Кастомизация',
                      subtitle: 'Пресеты, свои фото-фоны и URL',
                      valueText: hasCustomMedia ? 'Настроено' : null,
                      onTap: () => _push(KodaSettingsCustomizationScreen(store: store)),
                    ),
                  ],
                ),
              ),

              // ==================== GROUP 2: СИСТЕМА И ЗВУК ====================
              const KodaSettingsGroupLabel('Система и звук'),
              KodaCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    KodaSettingsMenuTile(
                      icon: KodaIcon.settings,
                      title: 'Основные',
                      subtitle: 'Волна 4.0, запуск, импорт и бэкап',
                      valueText: store.waveConfig.source.label,
                      onTap: () => _push(KodaSettingsGeneralScreen(store: store)),
                    ),
                    Divider(height: 1, indent: 60, color: p.border),
                    KodaSettingsMenuTile(
                      icon: KodaIcon.headphones,
                      title: 'Аудио',
                      subtitle: 'EQ / FX, кроссфейд, фокус, таймер сна',
                      valueText: _qualityName(s.audioQuality),
                      onTap: () => _push(KodaSettingsAudioScreen(store: store)),
                    ),
                    Divider(height: 1, indent: 60, color: p.border),
                    KodaSettingsMenuTile(
                      icon: KodaIcon.download,
                      title: 'Кэш и память',
                      subtitle: 'Офлайн-треки, лимит и очистка',
                      valueText: store.offline.formattedSize(),
                      onTap: () => _push(KodaSettingsCacheScreen(store: store)),
                    ),
                  ],
                ),
              ),

              // ==================== GROUP 3: ПРИВАТНОСТЬ И СЕТЬ ====================
              const KodaSettingsGroupLabel('Приватность и сеть'),
              KodaCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(
                  children: [
                    KodaSettingsMenuTile(
                      icon: KodaIcon.shield,
                      title: 'Приватность',
                      subtitle: 'Статус, активность, инкогнито',
                      valueText: s.privateSession ? 'Инкогнито' : null,
                      onTap: () => _push(KodaSettingsPrivacyScreen(store: store)),
                    ),
                    Divider(height: 1, indent: 60, color: p.border),
                    KodaSettingsMenuTile(
                      icon: KodaIcon.proxy,
                      title: 'Прокси и сеть',
                      subtitle: 'Маршрутизация и SoundCloud API',
                      valueText: _proxyName(s.proxyMode),
                      onTap: () => _push(KodaSettingsProxyScreen(store: store)),
                    ),
                  ],
                ),
              ),

              // Footer — 5 taps unlocks hidden Admin Panel
              const SizedBox(height: 28),
              Center(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: _onVersionTap,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                    child: Column(
                      children: [
                        Text('KODA 5.3', style: KodaType.monoStyle(p.text2, size: 12, weight: FontWeight.w700, spacing: 1.6)),
                        const SizedBox(height: 4),
                        Text('Infinite Wave 4.0 · Native DSP · Studio UI', style: KodaType.caption(p.text3, size: 11.5)),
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
}
