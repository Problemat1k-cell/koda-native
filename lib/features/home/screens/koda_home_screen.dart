import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_charts_carousel.dart';
import '../../../core/ui/koda_dot_matrix_cover.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_logo.dart';
import '../../../core/ui/koda_provider_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../core/ui/koda_wave_ribbon.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../../library/screens/koda_playlist_screen.dart';
import '../../social/widgets/koda_jam_sheet.dart';
import '../../stats/screens/koda_recap_screen.dart';
import '../../player/widgets/koda_track_sheets.dart';
import '../../taste/screens/koda_taste_screen.dart';
import '../../wave/screens/koda_wave_studio_screen.dart';

/// KODA v5.5 Flagship Borderless Editorial Home Screen:
/// - Full-canvas edge-to-edge living 120fps Wave (`Матрица` default, plus `Туманность`, `Шёлк`, `Сфера`)
///   dissolving seamlessly into pure OLED background (zero boxed containers or visual clutter).
/// - Minimal top header (`KODA` emblem + Settings + Profile avatar) and bold editorial wave controls
///   with a frosted glass `Настроить` Quick Wave Studio sheet.
/// - Paginated `Недавнее >` (4 crisp tracks per page with swipe dots), full-bleed `Для вас` mix posters,
///   and fully customizable section order driven by `store.settings.homeSections`.
class KodaHomeScreen extends StatefulWidget {
  final KodaStore store;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenProfile;
  final void Function(String artistName, String picture)? onOpenArtist;
  final bool isVisible;

  const KodaHomeScreen({
    super.key,
    required this.store,
    required this.onOpenSettings,
    required this.onOpenProfile,
    this.onOpenArtist,
    this.isVisible = true,
  });

  @override
  State<KodaHomeScreen> createState() => _KodaHomeScreenState();
}

class _KodaHomeScreenState extends State<KodaHomeScreen> {
  bool _heroOnScreen = true;

  KodaStore get store => widget.store;
  VoidCallback get onOpenSettings => widget.onOpenSettings;
  VoidCallback get onOpenProfile => widget.onOpenProfile;
  void Function(String artistName, String picture)? get onOpenArtist => widget.onOpenArtist;
  bool get isVisible => widget.isVisible;

  String _heroTitle(KodaWaveConfig cfg) {
    if (cfg.scenario != KodaWaveScenario.auto) return cfg.scenario.label;
    final h = DateTime.now().hour;
    if (h >= 5 && h < 12) return 'Утренний поток';
    if (h >= 12 && h < 18) return 'Моя волна';
    if (h >= 18 && h < 23) return 'Вечерняя волна';
    return 'Ночной эфир';
  }

  double _waveEnergy(KodaWaveScenario sc) => switch (sc) {
        KodaWaveScenario.gym => 0.96,
        KodaWaveScenario.drive => 0.88,
        KodaWaveScenario.party => 0.84,
        KodaWaveScenario.work => 0.38,
        KodaWaveScenario.chill => 0.34,
        KodaWaveScenario.sad => 0.28,
        KodaWaveScenario.night => 0.52,
        KodaWaveScenario.auto => 0.62,
      };


  /// Sleek Frosted Quick Wave Tuning Bottom Sheet (keeps Home clean while giving 1-tap full Wave 4.0 control!)
  void _showQuickWaveSheet(BuildContext context) {
    store.hapticLight();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (ctx) {
        return AnimatedBuilder(
          animation: store,
          builder: (_, __) {
            final p = KodaPalette.of(ctx);
            final cfg = store.waveConfig;
            final s = store.settings;
            final wavePlaying = store.isPlaying && store.playContext.startsWith('Моя волна');

            return Container(
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
                border: Border(top: BorderSide(color: p.borderHi, width: 0.85)),
              ),
              padding: EdgeInsets.fromLTRB(20, 10, 20, 22 + MediaQuery.of(ctx).padding.bottom),
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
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
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Настройка волны', style: KodaType.section(p.text)),
                              Text(
                                '${cfg.source.label} · ${cfg.scenario.label}',
                                style: KodaType.caption(p.text3, size: 12),
                              ),
                            ],
                          ),
                        ),
                        KodaTapScale(
                          scale: 0.90,
                          onTap: () {
                            store.refreshWave(startPlayback: wavePlaying);
                            store.showToast('Волна обновляется...');
                          },
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: p.surface2,
                              shape: BoxShape.circle,
                              border: Border.all(color: p.border, width: 0.8),
                            ),
                            child: Center(
                              child: store.loadingWave
                                  ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 1.8, color: p.lime))
                                  : KodaVectorIcon(KodaIcon.refresh, size: 16, color: p.text),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),

                    // 1. Balance (Знакомое | Вперемешку | Новое)
                    Text('Баланс рекомендаций', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: p.surface2,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        children: [
                          _balanceBtn(p, KodaWaveMode.favorites, cfg.mode == KodaWaveMode.favorites, wavePlaying),
                          _balanceBtn(p, KodaWaveMode.balanced, cfg.mode == KodaWaveMode.balanced, wavePlaying),
                          _balanceBtn(p, KodaWaveMode.discovery, cfg.mode == KodaWaveMode.discovery, wavePlaying),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),

                    // 2. Scenarios
                    Text('Настроение и сценарий', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: KodaWaveScenario.values.map((sc) {
                        return KodaPill(
                          label: sc.label,
                          height: 34,
                          active: cfg.scenario == sc,
                          limeActive: true,
                          onTap: () => store.updateWaveConfig(cfg.copyWith(scenario: sc), relaunch: wavePlaying),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),

                    // 3. Wave Source (6 engines)
                    Text('Источник потока', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: KodaWaveSource.values.map((src) {
                        return KodaPill(
                          label: src.label,
                          height: 34,
                          active: cfg.source == src,
                          onTap: () {
                            store.hapticSelection();
                            store.updateSettings(s.copyWith(waveSource: src.id));
                            store.updateWaveConfig(cfg.copyWith(source: src), relaunch: wavePlaying);
                          },
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),



                    // 5. Full Wave Studio & Taste Shades links
                    Row(
                      children: [
                        Expanded(
                          child: KodaTapScale(
                            scale: 0.97,
                            onTap: () {
                              Navigator.of(ctx).pop();
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(builder: (_) => KodaTasteScreen(store: store)),
                              );
                            },
                            child: Container(
                              height: 44,
                              decoration: BoxDecoration(
                                color: p.surface2,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: p.border, width: 0.8),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  KodaVectorIcon(KodaIcon.sparkles, size: 15, color: p.lime),
                                  const SizedBox(width: 7),
                                  Text('Оттенки вкуса', style: KodaType.caption(p.text, size: 13, weight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: KodaTapScale(
                            scale: 0.97,
                            onTap: () {
                              Navigator.of(ctx).pop();
                              Navigator.of(context).push(
                                MaterialPageRoute<void>(builder: (_) => KodaWaveStudioScreen(store: store)),
                              );
                            },
                            child: Container(
                              height: 44,
                              decoration: BoxDecoration(
                                color: p.surface2,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(color: p.border, width: 0.8),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  KodaVectorIcon(KodaIcon.sliders, size: 15, color: p.text2),
                                  const SizedBox(width: 7),
                                  Text('Жанры и эпохи', style: KodaType.caption(p.text, size: 13, weight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final s = store.settings;
    final cfg = store.waveConfig;
    final wavePlaying = store.isPlaying && store.playContext.startsWith('Моя волна');
    final cur = store.currentTrack;
    final upcoming = store.waveTracks.take(4).toList();
    final recent = store.recentTracks.take(16).toList();
    final avatarUrl = store.profile?.avatarUrl ?? '';
    final topInset = MediaQuery.of(context).padding.top;
    final onLimeColor = p.lime.computeLuminance() > 0.45 ? Colors.black : Colors.white;

    // Build dynamic ordered section slivers based on store.settings.homeSections
    final List<Widget> feedSlivers = [];
    for (final secId in s.homeSections) {
      feedSlivers.addAll(_buildSectionSlivers(context, p, secId, recent: recent, cfg: cfg));
    }

    return RefreshIndicator(
      color: p.lime,
      backgroundColor: p.surface2,
      edgeOffset: topInset + 56,
      onRefresh: () async {
        await Future.wait([
          store.refreshWave(startPlayback: false),
          store.loadChart(store.chartRegion, force: true),
          store.loadHomeDiscovery(force: true),
          store.loadReleaseRadar(force: true),
        ]);
      },
      child: NotificationListener<ScrollNotification>(
        onNotification: (n) {
          if (n.metrics.axis == Axis.vertical) {
            final visibleNow = n.metrics.pixels < 300.0;
            if (visibleNow != _heroOnScreen) {
              setState(() => _heroOnScreen = visibleNow);
            }
          }
          return false;
        },
        child: CustomScrollView(
          physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          // ==================== 1. BORDERLESS FULL-CANVAS EDITORIAL WAVE STAGE ====================
          SliverToBoxAdapter(
            child: SizedBox(
              height: topInset + 356,
              width: double.infinity,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // 1A. Full-bleed edge-to-edge living Wave (style changed only in Settings; auto-pauses offscreen!)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: topInset + 296,
                    child: IgnorePointer(
                      child: KodaWaveRibbon(
                        playing: wavePlaying,
                        active: isVisible && _heroOnScreen,
                        energy: _waveEnergy(cfg.scenario),
                        style: s.visualizerStyle,
                        height: topInset + 296,
                      ),
                    ),
                  ),

                  // 1B. Seamless top & bottom OLED fade masks so wave dissolves cleanly into pure background
                  Positioned.fill(
                    child: IgnorePointer(
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              p.bg.withValues(alpha: 0.72),
                              p.bg.withValues(alpha: 0.0),
                              p.bg.withValues(alpha: 0.0),
                              p.bg.withValues(alpha: 0.88),
                              p.bg,
                            ],
                            stops: const [0.0, 0.22, 0.56, 0.84, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),

                  // 1C. Minimal Top Navigation Header (KODA mark + Settings + Avatar)
                  Positioned(
                    top: topInset + 8,
                    left: 20,
                    right: 18,
                    child: Row(
                      children: [
                        const KodaLogoMark(size: 26),
                        const SizedBox(width: 9),
                        Text(
                          'KODA',
                          style: TextStyle(
                            fontFamily: KodaType.display,
                            fontSize: 16,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 2.6,
                            color: p.text,
                          ),
                        ),
                        const Spacer(),
                        if (store.isOfflineMode)
                          Padding(
                            padding: const EdgeInsets.only(right: 8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                              decoration: BoxDecoration(
                                color: p.surface.withValues(alpha: 0.72),
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: p.lime.withValues(alpha: 0.45)),
                              ),
                              child: Text('ОФЛАЙН', style: KodaType.monoStyle(p.lime, size: 9.5, weight: FontWeight.w700, spacing: 0.8)),
                            ),
                          ),
                        KodaTapScale(
                          scale: 0.88,
                          onTap: onOpenSettings,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: p.surface.withValues(alpha: p.isLight ? 0.80 : 0.58),
                              shape: BoxShape.circle,
                              border: Border.all(color: p.borderHi, width: 0.8),
                            ),
                            child: Center(child: KodaVectorIcon(KodaIcon.settings, size: 17, color: p.text)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        KodaTapScale(
                          scale: 0.88,
                          onTap: onOpenProfile,
                          child: Container(
                            width: 36,
                            height: 36,
                            decoration: BoxDecoration(
                              color: p.surface.withValues(alpha: p.isLight ? 0.80 : 0.58),
                              shape: BoxShape.circle,
                              border: Border.all(color: p.borderHi, width: 0.8),
                            ),
                            child: ClipOval(
                              child: avatarUrl.isNotEmpty
                                  ? KodaSmartImage(source: avatarUrl, memCacheWidth: 100)
                                  : Center(child: KodaVectorIcon(KodaIcon.profile, size: 16, color: p.text2)),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  // 1D. Editorial Title, Artist Subtitle & Minimal Action Bar anchored at bottom of wave
                  Positioned(
                    left: 20,
                    right: 20,
                    bottom: 8,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _heroTitle(cfg),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: KodaType.heroDisplay(p.text).copyWith(fontSize: 31, letterSpacing: -0.9),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          wavePlaying && cur != null
                              ? '${cur.primaryArtist} — ${cur.title}'
                              : (upcoming.isEmpty
                                  ? cfg.scenario.subtitle
                                  : upcoming.map((t) => t.primaryArtist).toSet().take(3).join(' · ')),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: KodaType.caption(
                            wavePlaying ? p.lime : p.text2,
                            size: 13.5,
                            weight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            // High-contrast Pure White (or custom accent) Play Button
                            KodaTapScale(
                              scale: 0.88,
                              onTap: () {
                                if (wavePlaying) {
                                  store.togglePlayPause();
                                } else if (store.waveTracks.isNotEmpty) {
                                  store.playTracks(store.waveTracks, 0, contextLabel: 'Моя волна · ${cfg.scenario.label}');
                                } else {
                                  store.refreshWave(startPlayback: true);
                                }
                              },
                              child: Container(
                                width: 52,
                                height: 52,
                                decoration: BoxDecoration(
                                  color: p.lime,
                                  shape: BoxShape.circle,
                                  boxShadow: [
                                    BoxShadow(
                                      color: p.lime.withValues(alpha: p.isLight ? 0.20 : 0.28),
                                      blurRadius: 18,
                                      offset: const Offset(0, 6),
                                    ),
                                  ],
                                ),
                                child: Center(
                                  child: store.loadingWave && store.waveTracks.isEmpty
                                      ? SizedBox(
                                          width: 19,
                                          height: 19,
                                          child: CircularProgressIndicator(strokeWidth: 2.2, color: onLimeColor),
                                        )
                                      : KodaVectorIcon(
                                          wavePlaying ? KodaIcon.pause : KodaIcon.play,
                                          size: 21,
                                          color: onLimeColor,
                                        ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),

                            // Minimal Like Button
                            KodaTapScale(
                              scale: 0.84,
                              onTap: () {
                                final t = cur ?? (upcoming.isNotEmpty ? upcoming.first : null);
                                if (t != null) store.toggleLike(t);
                              },
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: p.surface.withValues(alpha: 0.65),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: (cur != null && store.isLiked(cur)) ? p.lime.withValues(alpha: 0.55) : p.border,
                                    width: 0.8,
                                  ),
                                ),
                                child: Center(
                                  child: KodaVectorIcon(
                                    (cur != null && store.isLiked(cur)) ? KodaIcon.heartFilled : KodaIcon.heart,
                                    size: 18,
                                    color: (cur != null && store.isLiked(cur)) ? p.lime : p.text2,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),

                            // Minimal Dislike / Skip-Similar Button
                            KodaTapScale(
                              scale: 0.84,
                              onTap: cur != null ? store.dislikeCurrentTrack : () => store.refreshWave(startPlayback: wavePlaying),
                              child: Container(
                                width: 42,
                                height: 42,
                                decoration: BoxDecoration(
                                  color: p.surface.withValues(alpha: 0.65),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: p.border, width: 0.8),
                                ),
                                child: Center(
                                  child: KodaVectorIcon(
                                    cur != null ? KodaIcon.dislike : KodaIcon.refresh,
                                    size: 17,
                                    color: p.text2,
                                  ),
                                ),
                              ),
                            ),

                            const Spacer(),

                            // Single sleek translucent glass `Настроить` capsule (zero extra GPU blur pass!)
                            KodaTapScale(
                              scale: 0.93,
                              onTap: () => _showQuickWaveSheet(context),
                              child: Container(
                                height: 40,
                                padding: const EdgeInsets.symmetric(horizontal: 15),
                                decoration: BoxDecoration(
                                  color: p.surface.withValues(alpha: p.isLight ? 0.88 : 0.78),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: cfg.activeFilterCount > 0 ? p.lime.withValues(alpha: 0.55) : p.borderHi,
                                    width: 0.85,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    KodaVectorIcon(
                                      KodaIcon.sliders,
                                      size: 14.5,
                                      color: cfg.activeFilterCount > 0 ? p.lime : p.text,
                                    ),
                                    const SizedBox(width: 7),
                                    Text(
                                      cfg.activeFilterCount > 0 ? 'Фильтры · ${cfg.activeFilterCount}' : 'Настроить',
                                      style: KodaType.caption(
                                        cfg.activeFilterCount > 0 ? p.lime : p.text,
                                        size: 13,
                                        weight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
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

          // End-of-Month KODA Recap Ready Banner (auto-appears at the end of every month!)
          if (store.hasEndOfMonthRecapBanner)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
                child: KodaTapScale(
                  scale: 0.97,
                  onTap: () {
                    store.hapticMedium();
                    Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => KodaRecapScreen(store: store)),
                    );
                  },
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [p.lime.withValues(alpha: 0.24), p.surface2],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: p.lime.withValues(alpha: 0.45), width: 0.9),
                      ),
                      child: Stack(
                        children: [
                          Positioned.fill(
                            child: IgnorePointer(
                              child: KodaDotMatrixAura(color: p.lime, height: 76, step: 7.5),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            child: Row(
                              children: [
                                Container(
                                  width: 38,
                                  height: 38,
                                  decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle),
                                  child: Center(child: KodaVectorIcon(KodaIcon.play, size: 16, color: p.onLime)),
                                ),
                                const SizedBox(width: 11),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'Итоги · ${store.currentRecapPeriod.monthLabel} готовы',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: KodaType.title(p.text, size: 14, weight: FontWeight.w700),
                                      ),
                                      Text(
                                        'Смотреть KODA Recap со своим саундтреком',
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: KodaType.caption(p.text2, size: 11.5),
                                      ),
                                    ],
                                  ),
                                ),
                                GestureDetector(
                                  behavior: HitTestBehavior.opaque,
                                  onTap: store.dismissEndOfMonthRecapBanner,
                                  child: Padding(
                                    padding: const EdgeInsets.all(5),
                                    child: KodaVectorIcon(KodaIcon.close, size: 14, color: p.text3),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),

          // Active Jam Live Pill on Home
          if (store.inJam)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
                child: KodaCard(
                  radius: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  onTap: () => showModalBottomSheet<void>(
                    context: context,
                    isScrollControlled: true,
                    backgroundColor: Colors.transparent,
                    builder: (_) => KodaJamSheet(store: store),
                  ),
                  child: Row(
                    children: [
                      KodaMiniWaveBars(playing: store.isPlaying, color: p.lime, height: 12),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'JAM · ${store.activeJam!.code} · ${store.activeJam!.members.length} в эфире',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: KodaType.monoStyle(p.lime, size: 11.5, weight: FontWeight.w700, spacing: 1.0),
                        ),
                      ),
                      KodaVectorIcon(KodaIcon.chevronRight, size: 16, color: p.text2),
                    ],
                  ),
                ),
              ),
            ),

          // Cross-Device Handoff card ("Продолжить с iPhone / Android / Windows")
          if (store.hasVisibleHandoff)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
                child: KodaCard(
                  radius: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  child: Row(
                    children: [
                      KodaCoverArt(
                        url: store.remoteHandoff!.track.cover,
                        size: 42,
                        radius: 10,
                      ),
                      const SizedBox(width: 11),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Продолжить с ${store.remoteHandoff!.deviceName}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: KodaType.caption(p.lime, size: 11.5, weight: FontWeight.w700),
                            ),
                            const SizedBox(height: 1),
                            Text(
                              '${store.remoteHandoff!.track.title} · ${formatDurationSec(store.remoteHandoff!.positionSec)}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: KodaType.title(p.text, size: 13.5, weight: FontWeight.w700),
                            ),
                            Text(
                              store.remoteHandoff!.track.primaryArtist,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: KodaType.caption(p.text3, size: 11.5),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      KodaTapScale(
                        scale: 0.90,
                        onTap: store.resumeFromHandoff,
                        child: Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle),
                          child: Center(child: KodaVectorIcon(KodaIcon.play, size: 14, color: p.onLime)),
                        ),
                      ),
                      const SizedBox(width: 6),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: store.dismissHandoff,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: KodaVectorIcon(KodaIcon.close, size: 14, color: p.text3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Subtle dismissible in-app update pill (only appears when a newer GitHub Release exists)
          if (store.hasVisibleUpdate)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 6),
                child: KodaCard(
                  radius: 18,
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  child: Row(
                    children: [
                      KodaVectorIcon(KodaIcon.download, size: 16, color: p.lime),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          'Доступна KODA ${store.availableUpdate!.version}',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: KodaType.caption(p.text, size: 13, weight: FontWeight.w600),
                        ),
                      ),
                      KodaTapScale(
                        scale: 0.92,
                        onTap: store.openUpdateDownload,
                        child: Container(
                          height: 28,
                          padding: const EdgeInsets.symmetric(horizontal: 11),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: p.lime,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text('Обновить', style: KodaType.caption(p.onLime, size: 11.5, weight: FontWeight.w700)),
                        ),
                      ),
                      const SizedBox(width: 8),
                      GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: store.dismissAvailableUpdate,
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: KodaVectorIcon(KodaIcon.close, size: 14, color: p.text3),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

          // Optional inline quick-filter bar (only if user enables `homeShowQuickChips` in Settings → Главная)
          if (s.homeShowQuickChips)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.border, width: 0.8),
                      ),
                      child: Row(
                        children: [
                          _balanceBtn(p, KodaWaveMode.favorites, cfg.mode == KodaWaveMode.favorites, wavePlaying),
                          _balanceBtn(p, KodaWaveMode.balanced, cfg.mode == KodaWaveMode.balanced, wavePlaying),
                          _balanceBtn(p, KodaWaveMode.discovery, cfg.mode == KodaWaveMode.discovery, wavePlaying),
                        ],
                      ),
                    ),
                    const SizedBox(height: 10),
                    SizedBox(
                      height: 34,
                      child: ListView.separated(
                        scrollDirection: Axis.horizontal,
                        physics: const BouncingScrollPhysics(),
                        itemCount: KodaWaveScenario.values.length,
                        separatorBuilder: (_, __) => const SizedBox(width: 8),
                        itemBuilder: (_, idx) {
                          final sc = KodaWaveScenario.values[idx];
                          return KodaPill(
                            label: sc.label,
                            height: 34,
                            active: cfg.scenario == sc,
                            limeActive: true,
                            onTap: () => store.updateWaveConfig(cfg.copyWith(scenario: sc), relaunch: wavePlaying),
                          );
                        },
                      ),
                    ),
                  ],
                ),
              ),
            ),

          // ==================== 2. DYNAMIC CUSTOMIZABLE HOME FEED SECTIONS ====================
          ...feedSlivers,

          // Bottom breathing room above floating Liquid Glass Morph Dock
          const SliverToBoxAdapter(child: SizedBox(height: 168)),
        ],
        ),
      ),
    );
  }

  List<Widget> _buildSectionSlivers(
    BuildContext context,
    KodaPalette p,
    String id, {
    required List<KodaTrack> recent,
    required KodaWaveConfig cfg,
  }) {
    switch (id) {
      case 'recent':
        if (recent.isEmpty) return const [];
        return [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 18),
              child: _KodaRecentPager(
                tracks: recent,
                store: store,
                onOpenArtist: onOpenArtist,
              ),
            ),
          ),
        ];

      case 'mixes':
        final likeCov = store.likes.where((t) => t.cover.startsWith('http')).map((t) => t.cover).toList();
        final waveCov = store.waveTracks.where((t) => t.cover.startsWith('http')).map((t) => t.cover).toList();
        final primaryArt = store.likes.isNotEmpty
            ? store.likes.first.primaryArtist
            : (store.waveTracks.isNotEmpty ? store.waveTracks.first.primaryArtist : '');
        final secondArt = store.waveTracks.length > 2 ? store.waveTracks[2].primaryArtist : primaryArt;
        final covA = likeCov.isNotEmpty ? likeCov.first : (waveCov.isNotEmpty ? waveCov.first : '');
        final covB = waveCov.length > 1 ? waveCov[1] : (likeCov.length > 1 ? likeCov[1] : covA);
        final covC = waveCov.length > 2 ? waveCov[2] : covB;
        final covD = waveCov.length > 3 ? waveCov[3] : covA;

        return [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
              child: const KodaSectionHeader(title: 'Для вас'),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 184,
              child: ListView(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                children: [
                  _EditorialPosterCard(
                    title: 'Твой микс',
                    subtitle: 'Любимые и похожие',
                    coverUrl: covA,
                    artistAvatarUrl: store.cachedArtistPic(primaryArt) ?? '',
                    tint: p.lime,
                    dotMatrix: store.settings.dotMatrixMixes,
                    onTap: () => store.updateWaveConfig(
                      cfg.copyWith(mode: KodaWaveMode.favorites, novelty: 0.14),
                      relaunch: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  _EditorialPosterCard(
                    title: 'Открытия',
                    subtitle: 'Новые артисты 24/7',
                    coverUrl: covB,
                    artistAvatarUrl: store.cachedArtistPic(secondArt) ?? '',
                    tint: const Color(0xFF7B9BFF),
                    dotMatrix: store.settings.dotMatrixMixes,
                    onTap: () => store.updateWaveConfig(
                      cfg.copyWith(mode: KodaWaveMode.discovery, novelty: 0.82),
                      relaunch: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  _EditorialPosterCard(
                    title: 'Ночной вайб',
                    subtitle: 'Атмосферный поток',
                    coverUrl: covC,
                    artistAvatarUrl: '',
                    tint: const Color(0xFFA78BFA),
                    dotMatrix: store.settings.dotMatrixMixes,
                    onTap: () => store.updateWaveConfig(
                      cfg.copyWith(scenario: KodaWaveScenario.night),
                      relaunch: true,
                    ),
                  ),
                  const SizedBox(width: 12),
                  _EditorialPosterCard(
                    title: 'Драйв и ритм',
                    subtitle: 'Энергичная волна',
                    coverUrl: covD,
                    artistAvatarUrl: '',
                    tint: const Color(0xFFFF6B4A),
                    dotMatrix: store.settings.dotMatrixMixes,
                    onTap: () => store.updateWaveConfig(
                      cfg.copyWith(scenario: KodaWaveScenario.drive),
                      relaunch: true,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ];

      case 'similar':
        if (store.similarFeed == null || store.similarFeed!.isEmpty) return const [];
        return [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
              child: KodaTapScale(
                scale: 0.985,
                onTap: () => onOpenArtist?.call(
                  store.similarFeed!.seedArtistName,
                  store.similarFeed!.seedArtistPic,
                ),
                child: Row(
                  children: [
                    Text('Похоже на', style: KodaType.section(p.text)),
                    const SizedBox(width: 9),
                    KodaCoverArt(
                      url: store.similarFeed!.seedArtistPic,
                      size: 26,
                      radius: 13,
                      fallbackArtist: store.similarFeed!.seedArtistName,
                    ),
                    const SizedBox(width: 7),
                    Flexible(
                      child: Text(
                        store.similarFeed!.seedArtistName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KodaType.section(p.text2),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 196,
              child: _buildSimilarMixedShelf(context, p, store.similarFeed!),
            ),
          ),
        ];

      case 'releases':
        final radar = store.releaseRadar;
        final albums = store.currentChartBundle?.albums ?? const <KodaAlbum>[];
        final kodaRels = store.approvedReleases;
        if (radar.isEmpty && albums.isEmpty && kodaRels.isEmpty) return const [];
        return [
          if (radar.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
                child: KodaSectionHeader(
                  title: 'Радар новинок',
                  actionLabel: 'Слушать',
                  onAction: () => store.playTracks(
                    radar.map((r) => r.track).toList(),
                    0,
                    contextLabel: 'Радар новинок',
                  ),
                ),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 204,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: radar.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, idx) {
                    final item = radar[idx];
                    final tr = item.track;
                    return KodaTapScale(
                      scale: 0.96,
                      onTap: () => store.playTracks(
                        radar.map((r) => r.track).toList(),
                        idx,
                        contextLabel: 'Радар новинок',
                      ),
                      child: SizedBox(
                        width: 142,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Stack(
                              children: [
                                KodaCoverArt(
                                  url: tr.cover,
                                  size: 142,
                                  radius: 16,
                                  fallbackArtist: tr.primaryArtist,
                                  fallbackTitle: tr.title,
                                ),
                                Positioned(
                                  top: 8,
                                  left: 8,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                                    decoration: BoxDecoration(
                                      color: item.isFresh ? p.lime : Colors.black.withValues(alpha: 0.72),
                                      borderRadius: BorderRadius.circular(999),
                                      border: item.isFresh ? null : Border.all(color: Colors.white.withValues(alpha: 0.16), width: 0.6),
                                    ),
                                    child: Text(
                                      item.badgeLabel,
                                      style: KodaType.monoStyle(
                                        item.isFresh ? p.onLime : Colors.white,
                                        size: 9.5,
                                        weight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(tr.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5, weight: FontWeight.w700)),
                            const SizedBox(height: 1),
                            Text(tr.primaryArtist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
          if (albums.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
                child: const KodaSectionHeader(title: 'Релизы'),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 192,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: albums.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, idx) {
                    final alb = albums[idx];
                    return KodaTapScale(
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => KodaPlaylistScreen(
                            title: alb.title,
                            subtitle: alb.artist,
                            cover: alb.cover,
                            store: store,
                            onOpenArtist: onOpenArtist,
                            loader: () => store.api.fetchAlbumTracks(alb),
                          ),
                        ),
                      ),
                      child: SizedBox(
                        width: 138,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            KodaCoverArt(url: alb.cover, size: 138, radius: 15, fallbackArtist: alb.artist, fallbackTitle: alb.title),
                            const SizedBox(height: 7),
                            Text(alb.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5, weight: FontWeight.w700)),
                            Text(alb.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
          if (kodaRels.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
                child: const KodaSectionHeader(title: 'Релизы KODA'),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 184,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: kodaRels.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, idx) {
                    final rel = kodaRels[idx];
                    final tracks = kodaRels.map((r) => r.toTrack()).toList();
                    return KodaTapScale(
                      onTap: () => store.playTracks(tracks, idx, contextLabel: 'Релизы KODA'),
                      child: SizedBox(
                        width: 132,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            KodaCoverArt(url: rel.coverUrl, size: 132, radius: 14, fallbackArtist: rel.artist, fallbackTitle: rel.title),
                            const SizedBox(height: 7),
                            Text(rel.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5)),
                            Text(rel.artist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12, weight: FontWeight.w400)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],
        ];

      case 'playlists':
        return [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
              child: const KodaSectionHeader(title: 'Плейлисты'),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 196,
              child: _buildMultiPlatformPlaylistsShelf(context, p),
            ),
          ),
        ];

      case 'niche':
        if (store.nicheTracks.isEmpty) return const [];
        return [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
              child: const KodaSectionHeader(title: 'Нишевое'),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 192,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: store.nicheTracks.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, idx) {
                  final t = store.nicheTracks[idx];
                  return KodaTapScale(
                    onTap: () => store.playTracks(store.nicheTracks, idx, contextLabel: 'Нишевое'),
                    child: SizedBox(
                      width: 138,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Stack(
                            children: [
                              KodaCoverArt(url: t.cover, size: 138, radius: 15, fallbackArtist: t.primaryArtist, fallbackTitle: t.title),
                              if (store.settings.showProviderBadges)
                                Positioned(
                                  right: 7,
                                  bottom: 7,
                                  child: Container(
                                    padding: const EdgeInsets.all(4),
                                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.65), shape: BoxShape.circle),
                                    child: KodaProviderIcon(t.provider, size: 13),
                                  ),
                                ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5, weight: FontWeight.w700)),
                          Text(t.primaryArtist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ];

      case 'scene':
        return [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Сцена', style: KodaType.section(p.text)),
                  Row(
                    children: [
                      _regionTab(p, 'RU', store.sceneRegion == 'RU', () => store.setSceneRegion('RU')),
                      const SizedBox(width: 14),
                      _regionTab(p, 'GLOBAL', store.sceneRegion == 'GLOBAL', () => store.setSceneRegion('GLOBAL')),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 112,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: store.currentScene.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (_, idx) {
                  final a = store.currentScene[idx];
                  return KodaTapScale(
                    onTap: () => onOpenArtist?.call(a.name, a.picture),
                    child: SizedBox(
                      width: 78,
                      child: Column(
                        children: [
                          Container(
                            width: 74,
                            height: 74,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: p.surface2,
                              border: Border.all(color: p.borderHi, width: 0.8),
                            ),
                            child: ClipOval(
                              child: a.picture.startsWith('http')
                                  ? CachedNetworkImage(
                                      imageUrl: kodaResolveImageUrl(a.picture),
                                      httpHeaders: kKodaImageHeaders,
                                      fit: BoxFit.cover,
                                      memCacheWidth: 160,
                                      errorWidget: (_, __, ___) => _artistInitial(p, a.name),
                                    )
                                  : _artistInitial(p, a.name),
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            a.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: KodaType.caption(p.text, size: 11.5, weight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ];

      case 'charts':
        return [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 26),
              child: KodaChartsCarousel(
                store: store,
                onOpenArtist: onOpenArtist,
              ),
            ),
          ),
        ];

      case 'stream':
        return [
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Сейчас в потоке', style: KodaType.section(p.text)),
                  Text('${store.waveTracks.length}', style: KodaType.monoStyle(p.text3, size: 12)),
                ],
              ),
            ),
          ),
          if (store.waveTracks.isEmpty && store.loadingWave)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Center(child: CircularProgressIndicator(color: p.lime)),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, idx) {
                    final t = store.waveTracks[idx];
                    return KodaTrackRow(
                      track: t,
                      store: store,
                      showReason: true,
                      showProvider: true,
                      onTap: () => store.playTracks(store.waveTracks, idx, contextLabel: 'Моя волна · ${cfg.scenario.label}'),
                      onMore: () => showKodaTrackActionsSheet(
                        context,
                        store,
                        t,
                        onOpenArtist: onOpenArtist,
                      ),
                    );
                  },
                  childCount: store.waveTracks.length,
                ),
              ),
            ),
        ];

      default:
        return const [];
    }
  }

  Widget _balanceBtn(KodaPalette p, KodaWaveMode mode, bool active, bool relaunch) {
    final onLimeColor = p.lime.computeLuminance() > 0.45 ? Colors.black : Colors.white;
    return Expanded(
      child: KodaTapScale(
        scale: 0.96,
        onTap: () {
          final nov = switch (mode) {
            KodaWaveMode.favorites => 0.14,
            KodaWaveMode.discovery => 0.80,
            KodaWaveMode.radio => 0.48,
            KodaWaveMode.balanced => 0.45,
          };
          store.updateWaveConfig(
            store.waveConfig.copyWith(mode: mode, novelty: nov),
            relaunch: relaunch,
          );
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          height: 33,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? p.lime : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 6),
              child: Text(
                mode.label,
                maxLines: 1,
                softWrap: false,
                style: TextStyle(
                  fontFamily: KodaType.activeFontFamily,
                  fontSize: 12.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? onLimeColor : p.text2,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _regionTab(KodaPalette p, String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: KodaType.monoStyle(
              active ? p.text : p.text3,
              size: 11.5,
              weight: FontWeight.w700,
              spacing: 0.6,
            ),
          ),
          const SizedBox(height: 3),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            height: 1.8,
            width: active ? 20 : 0,
            color: p.lime,
          ),
        ],
      ),
    );
  }

  Widget _artistInitial(KodaPalette p, String name) {
    return Center(
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : 'K',
        style: KodaType.title(p.text2, size: 22, weight: FontWeight.w700),
      ),
    );
  }

  Widget _buildSimilarMixedShelf(BuildContext context, KodaPalette p, KodaSimilarFeed feed) {
    final items = <Object>[];
    final maxLen = feed.tracks.length > feed.relatedArtists.length ? feed.tracks.length : feed.relatedArtists.length;
    for (int i = 0; i < maxLen; i++) {
      if (i < feed.tracks.length) items.add(feed.tracks[i]);
      if (i < feed.relatedArtists.length) items.add(feed.relatedArtists[i]);
    }
    return ListView.separated(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: items.length,
      separatorBuilder: (_, __) => const SizedBox(width: 13),
      itemBuilder: (_, idx) {
        final item = items[idx];
        if (item is KodaArtist) {
          final pic = store.cachedArtistPic(item.name) ?? item.picture;
          return KodaTapScale(
            onTap: () => onOpenArtist?.call(item.name, pic),
            child: SizedBox(
              width: 136,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  KodaCoverArt(url: pic, size: 136, radius: 68, fallbackArtist: item.name),
                  const SizedBox(height: 8),
                  Text(item.name, maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: KodaType.title(p.text, size: 13.5, weight: FontWeight.w700)),
                  Text(formatFansRu(item.fans), maxLines: 1, overflow: TextOverflow.ellipsis, textAlign: TextAlign.center, style: KodaType.caption(p.text2, size: 11.5)),
                ],
              ),
            ),
          );
        }
        final t = item as KodaTrack;
        final tIdx = feed.tracks.indexOf(t);
        return KodaTapScale(
          onTap: () => store.playTracks(feed.tracks, tIdx < 0 ? 0 : tIdx, contextLabel: 'Похоже на ${feed.seedArtistName}'),
          child: SizedBox(
            width: 138,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KodaCoverArt(url: t.cover, size: 138, radius: 15, fallbackArtist: t.primaryArtist, fallbackTitle: t.title),
                const SizedBox(height: 7),
                Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5, weight: FontWeight.w700)),
                Text(t.primaryArtist, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildMultiPlatformPlaylistsShelf(BuildContext context, KodaPalette p) {
    final personal = store.personalPlaylists;
    final editorialRu = store.api.buildEditorialPlaylists(isGlobal: false, sampleTracks: store.waveTracks.skip(4).toList());
    final editorialGl = store.api.buildEditorialPlaylists(isGlobal: true, sampleTracks: store.currentChart);
    final showBadges = store.settings.showProviderBadges;

    final cards = <Widget>[];
    for (final pl in store.playlists.take(3)) {
      cards.add(
        KodaTapScale(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => KodaPlaylistScreen(
                title: pl.title,
                subtitle: pl.source.isNotEmpty ? pl.source : 'Ваш плейлист',
                cover: pl.cover,
                initialTracks: pl.tracks,
                store: store,
                ownPlaylistId: pl.id,
                onOpenArtist: onOpenArtist,
              ),
            ),
          ),
          child: SizedBox(
            width: 138,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                KodaCoverArt(url: pl.cover, size: 138, radius: 15, fallbackTitle: pl.title),
                const SizedBox(height: 7),
                Text(pl.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5, weight: FontWeight.w700)),
                Text(pluralTracksRu(pl.tracks.length), maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
              ],
            ),
          ),
        ),
      );
    }

    for (final ed in [...personal, ...editorialRu.take(2), ...editorialGl.take(2)]) {
      final isPersonal = ed.id.startsWith('pers_');
      cards.add(
        KodaTapScale(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => KodaPlaylistScreen(
                title: ed.title,
                subtitle: ed.subtitle,
                cover: ed.cover,
                initialTracks: (ed.id == 'pers_on_repeat' || ed.tracks.length >= 6) ? ed.tracks : const [],
                store: store,
                onOpenArtist: onOpenArtist,
                loader: (ed.id == 'pers_on_repeat' || ed.tracks.length >= 6)
                    ? null
                    : () async {
                        if (ed.providerId == 'soundcloud') {
                          final batches = await Future.wait(ed.seeds.take(3).map((s) => store.api.soundcloud.searchTracks(s, limit: 6)));
                          final out = <KodaTrack>[];
                          final seen = <String>{};
                          for (final b in batches) {
                            for (final t in b) {
                              if (seen.add(t.trackKey)) out.add(t);
                            }
                          }
                          if (out.length >= 6) return out;
                        }
                        return store.api.fetchCollectionTracks(ed.seeds);
                      },
              ),
            ),
          ),
          child: SizedBox(
            width: 138,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Stack(
                  children: [
                    KodaCoverArt(url: ed.cover, size: 138, radius: 15, fallbackArtist: ed.source, fallbackTitle: ed.title),
                    if (showBadges && !isPersonal)
                      Positioned(
                        right: 7,
                        bottom: 7,
                        child: Container(
                          padding: const EdgeInsets.all(4.5),
                          decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.68), shape: BoxShape.circle),
                          child: KodaProviderIcon(ed.providerId, size: 14),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 7),
                Text(ed.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5, weight: FontWeight.w700)),
                Text(ed.subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5)),
              ],
            ),
          ),
        ),
      );
    }

    return ListView.separated(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: cards.length,
      separatorBuilder: (_, __) => const SizedBox(width: 12),
      itemBuilder: (_, idx) => cards[idx],
    );
  }
}

/// Paginated `Недавнее >` section (4 crisp tracks per page + swipe indicator dots!)
class _KodaRecentPager extends StatefulWidget {
  final List<KodaTrack> tracks;
  final KodaStore store;
  final void Function(String artistName, String picture)? onOpenArtist;

  const _KodaRecentPager({
    required this.tracks,
    required this.store,
    this.onOpenArtist,
  });

  @override
  State<_KodaRecentPager> createState() => _KodaRecentPagerState();
}

class _KodaRecentPagerState extends State<_KodaRecentPager> {
  final PageController _ctrl = PageController();
  int _page = 0;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final total = widget.tracks.length;
    final pageCount = ((total + 3) ~/ 4).clamp(1, 4);
    final safePage = _page.clamp(0, pageCount - 1);
    final firstPageCount = total < 4 ? total : 4;
    final pagerHeight = firstPageCount * 66.0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
          child: Row(
            children: [
              KodaTapScale(
                scale: 0.97,
                onTap: () {
                  widget.store.hapticLight();
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => KodaPlaylistScreen(
                        title: 'Недавнее',
                        subtitle: pluralTracksRu(widget.store.recentTracks.length),
                        cover: widget.tracks.first.cover,
                        initialTracks: widget.store.recentTracks,
                        store: widget.store,
                        onOpenArtist: widget.onOpenArtist,
                      ),
                    ),
                  );
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text('Недавнее', style: KodaType.section(p.text)),
                    const SizedBox(width: 5),
                    KodaVectorIcon(KodaIcon.chevronRight, size: 17, color: p.text2),
                  ],
                ),
              ),
              const Spacer(),
              if (pageCount > 1)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: List.generate(pageCount, (i) {
                    final active = i == safePage;
                    return GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        widget.store.hapticSelection();
                        _ctrl.animateToPage(
                          i,
                          duration: const Duration(milliseconds: 280),
                          curve: Curves.easeOutCubic,
                        );
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 2.5, vertical: 6),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          width: active ? 16 : 5.5,
                          height: 5.5,
                          decoration: BoxDecoration(
                            color: active ? p.lime : p.text3.withValues(alpha: 0.38),
                            borderRadius: BorderRadius.circular(999),
                          ),
                        ),
                      ),
                    );
                  }),
                ),
            ],
          ),
        ),
        SizedBox(
          height: pagerHeight,
          child: PageView.builder(
            controller: _ctrl,
            physics: const BouncingScrollPhysics(),
            itemCount: pageCount,
            onPageChanged: (idx) => setState(() => _page = idx),
            itemBuilder: (_, pageIdx) {
              final start = pageIdx * 4;
              final end = (start + 4).clamp(0, total);
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Column(
                  children: [
                    for (int idx = start; idx < end; idx++)
                      KodaTrackRow(
                        track: widget.tracks[idx],
                        store: widget.store,
                        onTap: () => widget.store.playTracks(widget.tracks, idx, contextLabel: 'Недавнее'),
                        onMore: () => showKodaTrackActionsSheet(
                          context,
                          widget.store,
                          widget.tracks[idx],
                          onOpenArtist: widget.onOpenArtist,
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Full-bleed Atmospheric Editorial Mix Poster Card (replaces old dull grey boxes!)
class _EditorialPosterCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String coverUrl;
  final String artistAvatarUrl;
  final Color tint;
  final bool dotMatrix;
  final VoidCallback onTap;

  const _EditorialPosterCard({
    required this.title,
    required this.subtitle,
    required this.coverUrl,
    required this.artistAvatarUrl,
    required this.tint,
    this.dotMatrix = true,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return KodaTapScale(
      scale: 0.96,
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Container(
          width: 164,
          height: 184,
          decoration: BoxDecoration(
            color: p.surface2,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: p.borderHi, width: 0.8),
          ),
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Dotify-style LED Dot-Matrix Halftone artwork OR classic full-bleed cover
              if (dotMatrix)
                KodaDotMatrixCover(
                  imageUrl: coverUrl,
                  fallbackTint: tint,
                  dotStep: 6.8,
                  borderRadius: 22,
                )
              else if (coverUrl.startsWith('http'))
                CachedNetworkImage(
                  imageUrl: kodaResolveImageUrl(coverUrl),
                  httpHeaders: kKodaImageHeaders,
                  fit: BoxFit.cover,
                  memCacheWidth: 360,
                  errorWidget: (_, __, ___) => Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [tint.withValues(alpha: 0.34), p.surface],
                      ),
                    ),
                  ),
                )
              else
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [tint.withValues(alpha: 0.32), p.surface],
                    ),
                  ),
                ),

              // Editorial vignette so white typography is always razor sharp
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withValues(alpha: 0.14),
                      Colors.black.withValues(alpha: 0.25),
                      Colors.black.withValues(alpha: 0.84),
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),

              // Subtle glass play badge top-right
              Positioned(
                top: 10,
                right: 10,
                child: Container(
                  width: 30,
                  height: 30,
                  decoration: BoxDecoration(
                    color: Colors.black.withValues(alpha: 0.52),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white.withValues(alpha: 0.20), width: 0.7),
                  ),
                  child: const Center(child: KodaVectorIcon(KodaIcon.play, size: 12.5, color: Colors.white)),
                ),
              ),

              // Optional circular artist portrait overlay (matches left mockup!)
              if (artistAvatarUrl.startsWith('http'))
                Positioned(
                  right: 12,
                  bottom: 50,
                  child: Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white.withValues(alpha: 0.88), width: 1.8),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withValues(alpha: 0.55), blurRadius: 12),
                      ],
                    ),
                    child: ClipOval(
                      child: CachedNetworkImage(
                        imageUrl: kodaResolveImageUrl(artistAvatarUrl),
                        httpHeaders: kKodaImageHeaders,
                        fit: BoxFit.cover,
                        memCacheWidth: 120,
                      ),
                    ),
                  ),
                ),

              // Title & subtitle bottom-left
              Positioned(
                left: 14,
                right: 14,
                bottom: 13,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KodaType.title(Colors.white, size: 15.5, weight: FontWeight.w800),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KodaType.caption(Colors.white.withValues(alpha: 0.72), size: 11.5),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
