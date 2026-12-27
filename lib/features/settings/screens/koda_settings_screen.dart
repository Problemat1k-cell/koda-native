import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../state/koda_store.dart';
import '../../admin/screens/koda_admin_screen.dart';
import '../../social/screens/koda_community_screen.dart';
import '../../stats/screens/koda_stats_screen.dart';
import '../../taste/screens/koda_taste_screen.dart';
import '../widgets/koda_settings_widgets.dart';
import 'koda_settings_advanced.dart';
import 'koda_settings_appearance.dart';

/// KODA v5.4 Clean Flagship Settings Hub (inspired by 4-minute reference video):
/// Floating liquid-glass header + crisp single-line categorized menu groups.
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

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return KodaSettingsSubPage(
      title: 'Настройки',
      store: store,
      bodyBuilder: (ctx, p) {
        final s = store.settings;
        final prof = store.profile;
        final presetLabel = KodaColorPreset.fromId(s.colorPreset).label;
        final accentLabel = s.accentColorId == 'custom' ? s.customAccentHex : KodaAccentPreset.fromId(s.accentColorId).label;
        final hasCustomMedia = s.customAppBg.isNotEmpty ||
            s.customPlayerBg.isNotEmpty ||
            s.customCoverFallback.isNotEmpty ||
            s.customScrubberBg.isNotEmpty;

        return [
          // Compact Account Sync Banner (when signed in)
          if (store.isLoggedIn && prof != null) ...[
            KodaCard(
              radius: 20,
              padding: const EdgeInsets.all(14),
              child: Row(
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
                        Text(prof.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15.5, weight: FontWeight.w700)),
                        Text(
                          prof.username.isNotEmpty ? '${prof.username} · KODA ID' : 'Облако синхронизировано',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: KodaType.caption(p.text3, size: 12),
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
                      if (ctx.mounted) Navigator.of(ctx).pop();
                    },
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.danger.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text('Выйти', style: KodaType.caption(p.danger, size: 12, weight: FontWeight.w700)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),
          ],

          // ==================== ГРУППА 1: ПРОФИЛЬ ====================
          const KodaSettingsGroupLabel('Профиль'),
          KodaCard(
            radius: 20,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                KodaSettingsMenuTile(
                  icon: KodaIcon.shield,
                  title: 'Приватность',
                  valueText: s.privateSession ? 'Инкогнито' : null,
                  onTap: () => _push(KodaSettingsPrivacyScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.sparkles,
                  title: 'Вкус',
                  onTap: () => _push(KodaTasteScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.chartBar,
                  title: 'Статистика',
                  onTap: () => _push(KodaStatsScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.users,
                  title: 'Сообщество',
                  onTap: () => _push(KodaCommunityScreen(store: store)),
                ),
              ],
            ),
          ),

          // ==================== ГРУППА 2: ПРИЛОЖЕНИЕ ====================
          const KodaSettingsGroupLabel('Приложение'),
          KodaCard(
            radius: 20,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                KodaSettingsMenuTile(
                  icon: KodaIcon.settings,
                  title: 'Основные',
                  onTap: () => _push(KodaSettingsGeneralScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.headphones,
                  title: 'Аудио',
                  onTap: () => _push(KodaSettingsAudioScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.download,
                  title: 'Кэш',
                  valueText: store.offline.formattedSize(),
                  onTap: () => _push(KodaSettingsCacheScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.proxy,
                  title: 'Прокси',
                  valueText: s.proxyMode == 'off' ? null : (s.proxyMode == 'builtin' ? 'Вкл' : 'Свой'),
                  onTap: () => _push(KodaSettingsProxyScreen(store: store)),
                ),
              ],
            ),
          ),

          // ==================== ГРУППА 3: ИНТЕРФЕЙС ====================
          const KodaSettingsGroupLabel('Интерфейс'),
          KodaCard(
            radius: 20,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                KodaSettingsMenuTile(
                  icon: KodaIcon.palette,
                  title: 'Вид и цвета',
                  valueText: '$presetLabel · $accentLabel',
                  onTap: () => _push(KodaSettingsAppearanceScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.home,
                  title: 'Главная',
                  valueText: '${s.homeSections.length} блоков',
                  onTap: () => _push(KodaSettingsHomeScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.vinyl,
                  title: 'Плеер',
                  onTap: () => _push(KodaSettingsPlayerScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.lyrics,
                  title: 'Текст песни',
                  onTap: () => _push(KodaSettingsLyricsScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.layers,
                  title: 'Мини-плеер',
                  onTap: () => _push(KodaSettingsMiniPlayerScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.gesture,
                  title: 'Жесты',
                  onTap: () => _push(KodaSettingsGesturesScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.customize,
                  title: 'Кастомизация',
                  valueText: hasCustomMedia ? 'Активно' : null,
                  onTap: () => _push(KodaSettingsCustomizationScreen(store: store)),
                ),
              ],
            ),
          ),

          // Version footer (5 taps opens hidden Admin Panel!)
          const SizedBox(height: 26),
          Center(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: _onVersionTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                child: Column(
                  children: [
                    Text('KODA 5.9.1', style: KodaType.monoStyle(p.text2, size: 12, weight: FontWeight.w700, spacing: 1.8)),
                    const SizedBox(height: 4),
                    Text('Dynamic Island Live · Cloud Sync · Google ID · Zero-VPN', style: KodaType.caption(p.text3, size: 11.5)),
                  ],
                ),
              ),
            ),
          ),
        ];
      },
    );
  }
}
