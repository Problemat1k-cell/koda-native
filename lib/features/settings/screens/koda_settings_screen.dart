import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_provider_icons.dart';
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

  Widget _brandLinkBadge({
    required KodaPalette p,
    required String providerId,
    required String label,
    required bool linked,
    VoidCallback? onTap,
  }) {
    final child = Container(
      height: 34,
      padding: const EdgeInsets.symmetric(horizontal: 11),
      decoration: BoxDecoration(
        color: linked ? p.lime.withValues(alpha: 0.14) : p.surface2,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: linked ? p.lime.withValues(alpha: 0.45) : p.borderHi,
          width: 0.85,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          KodaProviderIcon(providerId, size: 17),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: KodaType.caption(linked ? p.text : p.text2, size: 12, weight: FontWeight.w700),
            ),
          ),
          if (linked) ...[
            const SizedBox(width: 6),
            KodaVectorIcon(KodaIcon.check, size: 12.5, color: p.lime, strokeWidth: 2.3),
          ],
        ],
      ),
    );
    if (onTap == null) return child;
    return KodaTapScale(scale: 0.94, onTap: onTap, child: child);
  }

  void _openLinkTelegramSheet(BuildContext context, KodaPalette p) {
    final codeCtrl = TextEditingController();
    bool busy = false;
    String? err;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (sheetCtx, setSheetState) {
          final bottomInset = MediaQuery.of(sheetCtx).viewInsets.bottom;
          return Container(
            padding: EdgeInsets.fromLTRB(20, 18, 20, 24 + bottomInset),
            decoration: BoxDecoration(
              color: p.surface,
              borderRadius: const BorderRadius.vertical(top: Radius.circular(26)),
              border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Привязать Telegram к KODA ID', style: KodaType.title(p.text, size: 17, weight: FontWeight.w700)),
                const SizedBox(height: 6),
                Text(
                  'Откройте @koda_music_app_bot, отправьте /login и введите 6 цифр — ваши лайки, плейлисты и статистика объединятся в один аккаунт.',
                  style: KodaType.body(p.text2, size: 13),
                ),
                const SizedBox(height: 12),
                KodaTapScale(
                  scale: 0.97,
                  onTap: () => launchUrl(Uri.parse('https://t.me/koda_music_app_bot'), mode: LaunchMode.externalApplication),
                  child: Container(
                    width: double.infinity,
                    height: 44,
                    decoration: BoxDecoration(
                      color: p.surface2,
                      borderRadius: BorderRadius.circular(13),
                      border: Border.all(color: p.border),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        KodaVectorIcon(KodaIcon.externalLink, size: 15, color: p.lime),
                        const SizedBox(width: 8),
                        Text('Открыть @koda_music_app_bot', style: KodaType.caption(p.text, size: 13.5, weight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: codeCtrl,
                  keyboardType: TextInputType.number,
                  keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
                  maxLength: 6,
                  textAlign: TextAlign.center,
                  style: KodaType.monoStyle(p.text, size: 22, weight: FontWeight.w700, spacing: 6),
                  decoration: InputDecoration(
                    counterText: '',
                    hintText: '000000',
                    hintStyle: KodaType.monoStyle(p.text3, size: 22, spacing: 6),
                    filled: true,
                    fillColor: p.surface2,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                  ),
                ),
                if (err != null) ...[
                  const SizedBox(height: 6),
                  Text(err!, style: KodaType.caption(p.danger, size: 12.5)),
                ],
                const SizedBox(height: 12),
                KodaTapScale(
                  scale: 0.97,
                  onTap: busy
                      ? null
                      : () async {
                          setSheetState(() {
                            busy = true;
                            err = null;
                          });
                          final msg = await widget.store.linkTelegramWithCode(codeCtrl.text);
                          if (!sheetCtx.mounted) return;
                          if (msg == null) {
                            Navigator.of(sheetCtx).pop();
                          } else {
                            setSheetState(() {
                              busy = false;
                              err = msg;
                            });
                          }
                        },
                  child: Container(
                    width: double.infinity,
                    height: 46,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(14)),
                    child: busy
                        ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent))
                        : Text('Объединить аккаунты', style: KodaType.title(p.onAccent, size: 14.5, weight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    ).whenComplete(() {
      Future<void>.delayed(const Duration(milliseconds: 350), codeCtrl.dispose);
    });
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
          // In-App Update Card (shown automatically when a newer GitHub Release exists)
          if (store.availableUpdate != null) ...[
            KodaCard(
              radius: 20,
              padding: const EdgeInsets.all(14),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: p.lime.withValues(alpha: 0.16),
                      shape: BoxShape.circle,
                    ),
                    child: Center(child: KodaVectorIcon(KodaIcon.download, size: 19, color: p.lime)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Доступна KODA ${store.availableUpdate!.version}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: KodaType.title(p.text, size: 14.5, weight: FontWeight.w700),
                        ),
                        Text(
                          'Новая сборка готова к скачиванию',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: KodaType.caption(p.text3, size: 12),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  KodaTapScale(
                    scale: 0.92,
                    onTap: store.openUpdateDownload,
                    child: Container(
                      height: 34,
                      padding: const EdgeInsets.symmetric(horizontal: 13),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.lime,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text(
                        'Скачать',
                        style: KodaType.caption(p.onLime, size: 12, weight: FontWeight.w700),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
          ],

          // Compact Account Sync Banner + Unified KODA ID Linking (when signed in)
          if (store.isLoggedIn && prof != null) ...[
            KodaCard(
              radius: 20,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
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
                  const SizedBox(height: 12),
                  Divider(height: 1, color: p.border),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      _brandLinkBadge(
                        p: p,
                        providerId: 'telegram',
                        label: store.linkedTelegram ? 'Telegram привязан' : 'Привязать Telegram',
                        linked: store.linkedTelegram,
                        onTap: store.linkedTelegram ? null : () => _openLinkTelegramSheet(ctx, p),
                      ),
                      _brandLinkBadge(
                        p: p,
                        providerId: 'google',
                        label: store.linkedGoogle
                            ? (store.linkedGoogleEmail.isNotEmpty ? store.linkedGoogleEmail : 'Google привязан')
                            : 'Привязать Google',
                        linked: store.linkedGoogle,
                        onTap: store.linkedGoogle ? null : store.startLinkGoogle,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 2),
          ],

          // ==================== ГРУППА 1: ПРОФИЛЬ ====================
          const KodaSettingsGroupLabel('Профиль и общение'),
          KodaCard(
            radius: 20,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                KodaSettingsMenuTile(
                  icon: KodaIcon.shield,
                  iconColor: const Color(0xFF38BDF8),
                  title: 'Приватность',
                  valueText: s.privateSession ? 'Инкогнито' : null,
                  onTap: () => _push(KodaSettingsPrivacyScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.sparkles,
                  iconColor: const Color(0xFFA78BFA),
                  title: 'Вкус',
                  onTap: () => _push(KodaTasteScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.chartBar,
                  iconColor: const Color(0xFFC5FB06),
                  title: 'Статистика и итоги',
                  onTap: () => _push(KodaStatsScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.users,
                  iconColor: const Color(0xFFFF4D8D),
                  title: 'Сообщество и чаты',
                  onTap: () => _push(KodaCommunityScreen(store: store)),
                ),
              ],
            ),
          ),

          // ==================== ГРУППА 2: ПРИЛОЖЕНИЕ ====================
          const KodaSettingsGroupLabel('Звук, сеть и система'),
          KodaCard(
            radius: 20,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                KodaSettingsMenuTile(
                  icon: KodaIcon.settings,
                  iconColor: const Color(0xFF94A3B8),
                  title: 'Основные',
                  onTap: () => _push(KodaSettingsGeneralScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.headphones,
                  iconColor: const Color(0xFF10B981),
                  title: 'Аудио',
                  onTap: () => _push(KodaSettingsAudioScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.download,
                  iconColor: const Color(0xFFF59E0B),
                  title: 'Кэш',
                  valueText: store.offline.formattedSize(),
                  onTap: () => _push(KodaSettingsCacheScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.proxy,
                  iconColor: const Color(0xFF0EA5E9),
                  title: 'Сеть и VLESS',
                  valueText: s.localProxyHost.isNotEmpty
                      ? 'Локальный'
                      : (s.vlessKey.isNotEmpty
                          ? 'VLESS'
                          : (s.proxyMode == 'off' ? null : (s.proxyMode == 'builtin' ? 'Шлюз' : 'Свой'))),
                  onTap: () => _push(KodaSettingsProxyScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.refresh,
                  iconColor: const Color(0xFF84CC16),
                  title: 'Обновления',
                  valueText: store.checkingUpdate
                      ? 'Проверка...'
                      : (store.availableUpdate != null ? 'v${store.availableUpdate!.version}' : 'Проверить'),
                  onTap: () {
                    store.hapticLight();
                    if (store.availableUpdate != null) {
                      store.openUpdateDownload();
                    } else {
                      store.checkForUpdates(manual: true);
                    }
                  },
                ),
              ],
            ),
          ),

          // ==================== ГРУППА 3: ИНТЕРФЕЙС ====================
          const KodaSettingsGroupLabel('Оформление'),
          KodaCard(
            radius: 20,
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(
              children: [
                KodaSettingsMenuTile(
                  icon: KodaIcon.palette,
                  iconColor: const Color(0xFFFB7185),
                  title: 'Вид и цвета',
                  valueText: '$presetLabel · $accentLabel',
                  onTap: () => _push(KodaSettingsAppearanceScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.home,
                  iconColor: const Color(0xFF6366F1),
                  title: 'Главная',
                  valueText: '${s.homeSections.length} блоков',
                  onTap: () => _push(KodaSettingsHomeScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.vinyl,
                  iconColor: const Color(0xFFFF7A2F),
                  title: 'Плеер',
                  onTap: () => _push(KodaSettingsPlayerScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.lyrics,
                  iconColor: const Color(0xFFC084FC),
                  title: 'Текст песни',
                  onTap: () => _push(KodaSettingsLyricsScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.layers,
                  iconColor: const Color(0xFF14B8A6),
                  title: 'Мини-плеер',
                  onTap: () => _push(KodaSettingsMiniPlayerScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.gesture,
                  iconColor: const Color(0xFFFBBF24),
                  title: 'Жесты',
                  onTap: () => _push(KodaSettingsGesturesScreen(store: store)),
                ),
                Divider(height: 1, indent: 50, color: p.border),
                KodaSettingsMenuTile(
                  icon: KodaIcon.customize,
                  iconColor: const Color(0xFFE879F9),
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
                child: Text(
                  'KODA 6.6.0',
                  style: KodaType.monoStyle(p.text2, size: 12, weight: FontWeight.w700, spacing: 1.8),
                ),
              ),
            ),
          ),
        ];
      },
    );
  }
}
