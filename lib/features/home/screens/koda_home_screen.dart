import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_charts_carousel.dart';
import '../../../core/ui/koda_provider_icons.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_logo.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../core/ui/koda_wave_ribbon.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../../player/widgets/koda_track_sheets.dart';
import '../../library/screens/koda_playlist_screen.dart';
import '../../taste/screens/koda_taste_screen.dart';
import '../../wave/screens/koda_wave_studio_screen.dart';

class KodaHomeScreen extends StatelessWidget {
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

  String _timeTitle() {
    final h = DateTime.now().hour;
    if (h >= 5 && h < 12) return 'Утренний поток';
    if (h >= 12 && h < 18) return 'Дневной эфир';
    if (h >= 18 && h < 23) return 'Вечерняя волна';
    return 'Ночной эфир';
  }

  double _waveEnergy(KodaWaveScenario sc) => switch (sc) {
        KodaWaveScenario.gym => 0.95,
        KodaWaveScenario.drive => 0.88,
        KodaWaveScenario.party => 0.84,
        KodaWaveScenario.work => 0.34,
        KodaWaveScenario.chill => 0.30,
        KodaWaveScenario.sad => 0.24,
        KodaWaveScenario.night => 0.48,
        KodaWaveScenario.auto => 0.58,
      };

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final cfg = store.waveConfig;
    final wavePlaying = store.isPlaying && store.playContext.startsWith('Моя волна');
    final cur = store.currentTrack;
    final upcoming = store.waveTracks.take(4).toList();
    final recent = store.recentTracks.take(10).toList();
    final avatarUrl = store.profile?.avatarUrl ?? '';

    final mixCovers = store.likes
        .where((t) => t.cover.startsWith('http'))
        .map((t) => t.cover)
        .take(3)
        .toList();
    final discoveryCovers = store.waveTracks
        .where((t) => t.cover.startsWith('http'))
        .map((t) => t.cover)
        .take(3)
        .toList();

    final topInset = MediaQuery.of(context).padding.top;
    return Stack(
      children: [
        RefreshIndicator(
          color: p.lime,
          backgroundColor: p.surface2,
          edgeOffset: topInset,
          onRefresh: () async {
            await Future.wait([
              store.refreshWave(startPlayback: false),
              store.loadHomeDiscovery(force: true),
            ]);
          },
          child: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          // ==================== 1. CLEAN KODA HEADER WITH AUTHENTIC EMBLEM ====================
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 18, 6),
                child: Row(
                  children: [
                    const KodaLogoMark(size: 28),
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
                            color: p.surface2,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: p.lime.withValues(alpha: 0.45)),
                          ),
                          child: Text('ОФЛАЙН', style: KodaType.monoStyle(p.lime, size: 9.5, weight: FontWeight.w700, spacing: 0.8)),
                        ),
                      ),
                    // Direct shortcut to «Оттенки вкуса»
                    KodaTapScale(
                      scale: 0.90,
                      onTap: () {
                        store.hapticLight();
                        Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => KodaTasteScreen(store: store)));
                      },
                      child: Container(
                        height: 34,
                        padding: const EdgeInsets.symmetric(horizontal: 11),
                        decoration: BoxDecoration(
                          color: p.surface,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: p.border, width: 0.8),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            KodaVectorIcon(KodaIcon.sparkles, size: 14, color: p.lime),
                            const SizedBox(width: 5),
                            Text('Вкус', style: KodaType.caption(p.text, size: 12, weight: FontWeight.w600)),
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    KodaTapScale(
                      scale: 0.88,
                      onTap: onOpenSettings,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: p.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: p.border, width: 0.8),
                        ),
                        child: Center(child: KodaVectorIcon(KodaIcon.settings, size: 16.5, color: p.text)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    KodaTapScale(
                      scale: 0.88,
                      onTap: onOpenProfile,
                      child: Container(
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: p.surface,
                          shape: BoxShape.circle,
                          border: Border.all(color: p.border, width: 0.8),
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
            ),
          ),

          // ==================== 2. UNIQUE KODA ACOUSTIC HERO STAGE (ZERO DOTIFY HALFTONE!) ====================
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Full-Bleed Cinematic Wave Hero Card (visualizer spans 100% edge-to-edge!)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(26),
                    child: Container(
                      height: 246,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: p.surface,
                        borderRadius: BorderRadius.circular(26),
                        border: Border.all(color: p.borderHi, width: 0.9),
                        boxShadow: [
                          BoxShadow(
                            color: p.lime.withValues(alpha: p.isLight ? 0.10 : (wavePlaying ? 0.16 : 0.08)),
                            blurRadius: 28,
                            offset: const Offset(0, 12),
                          ),
                        ],
                      ),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          // 1. Living 120fps Full-Bleed Wave Visualizer (tap background to cycle visualizer!)
                          Positioned.fill(
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTap: () {
                                const order = ['liquid', 'aurora', 'orb', 'bars'];
                                final curIdx = order.indexOf(store.settings.visualizerStyle);
                                final nextStyle = order[(curIdx + 1) % order.length];
                                store.hapticSelection();
                                store.updateSettings(store.settings.copyWith(visualizerStyle: nextStyle));
                                final lbl = switch (nextStyle) {
                                  'aurora' => 'Визуализатор: Аврора',
                                  'orb' => 'Визуализатор: Сфера',
                                  'bars' => 'Визуализатор: Спектр',
                                  _ => 'Визуализатор: Жидкая волна',
                                };
                                store.showToast(lbl);
                              },
                              child: KodaWaveRibbon(
                                playing: wavePlaying,
                                active: isVisible,
                                energy: _waveEnergy(cfg.scenario),
                                style: store.settings.visualizerStyle,
                                height: 246,
                              ),
                            ),
                          ),

                          // 2. Subtle top & bottom gradient scrims for razor-sharp readability
                          IgnorePointer(
                            child: Container(
                              decoration: BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [
                                    p.bg.withValues(alpha: p.isLight ? 0.25 : 0.42),
                                    Colors.transparent,
                                    p.bg.withValues(alpha: p.isLight ? 0.72 : 0.82),
                                  ],
                                  stops: const [0.0, 0.36, 1.0],
                                ),
                              ),
                            ),
                          ),

                          // 3. Top Glass Controls Row + Bottom Hero Title & Luminous Play Button
                          Padding(
                            padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                Row(
                                  children: [
                                    KodaTapScale(
                                      scale: 0.94,
                                      onTap: () => Navigator.of(context).push(
                                        MaterialPageRoute<void>(builder: (_) => KodaTasteScreen(store: store)),
                                      ),
                                      child: Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                                        decoration: BoxDecoration(
                                          color: p.surface.withValues(alpha: p.isLight ? 0.78 : 0.62),
                                          borderRadius: BorderRadius.circular(999),
                                          border: Border.all(color: p.borderHi, width: 0.75),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            Container(
                                              width: 6.5,
                                              height: 6.5,
                                              decoration: BoxDecoration(
                                                color: wavePlaying ? p.lime : p.text3,
                                                shape: BoxShape.circle,
                                                boxShadow: wavePlaying
                                                    ? [BoxShadow(color: p.lime.withValues(alpha: 0.75), blurRadius: 6)]
                                                    : null,
                                              ),
                                            ),
                                            const SizedBox(width: 6),
                                            Text(
                                              cfg.source.label,
                                              style: KodaType.caption(p.text, size: 11.5, weight: FontWeight.w600),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                    const Spacer(),
                                    KodaTapScale(
                                      scale: 0.88,
                                      onTap: () => store.refreshWave(startPlayback: wavePlaying),
                                      child: Container(
                                        width: 34,
                                        height: 34,
                                        decoration: BoxDecoration(
                                          color: p.surface.withValues(alpha: p.isLight ? 0.78 : 0.62),
                                          shape: BoxShape.circle,
                                          border: Border.all(color: p.borderHi, width: 0.75),
                                        ),
                                        child: Center(
                                          child: store.loadingWave
                                              ? SizedBox(width: 13, height: 13, child: CircularProgressIndicator(strokeWidth: 1.8, color: p.lime))
                                              : KodaVectorIcon(KodaIcon.refresh, size: 15, color: p.text),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    KodaTapScale(
                                      scale: 0.90,
                                      onTap: () {
                                        store.hapticLight();
                                        Navigator.of(context).push(
                                          MaterialPageRoute<void>(builder: (_) => KodaWaveStudioScreen(store: store)),
                                        );
                                      },
                                      child: Container(
                                        height: 34,
                                        padding: const EdgeInsets.symmetric(horizontal: 12),
                                        decoration: BoxDecoration(
                                          color: p.surface.withValues(alpha: p.isLight ? 0.78 : 0.62),
                                          borderRadius: BorderRadius.circular(999),
                                          border: Border.all(
                                            color: cfg.activeFilterCount > 0 ? p.lime.withValues(alpha: 0.65) : p.borderHi,
                                            width: 0.8,
                                          ),
                                        ),
                                        child: Row(
                                          mainAxisSize: MainAxisSize.min,
                                          children: [
                                            KodaVectorIcon(
                                              KodaIcon.sliders,
                                              size: 13.5,
                                              color: cfg.activeFilterCount > 0 ? p.lime : p.text,
                                            ),
                                            const SizedBox(width: 5),
                                            Text(
                                              cfg.activeFilterCount > 0 ? 'Фильтры · ${cfg.activeFilterCount}' : 'Настроить',
                                              style: KodaType.caption(
                                                cfg.activeFilterCount > 0 ? p.lime : p.text,
                                                size: 11.5,
                                                weight: FontWeight.w600,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                Row(
                                  crossAxisAlignment: CrossAxisAlignment.end,
                                  children: [
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment: CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(_timeTitle(), style: KodaType.heroDisplay(p.text).copyWith(fontSize: 28)),
                                          const SizedBox(height: 4),
                                          Text(
                                            wavePlaying && cur != null
                                                ? '${cur.primaryArtist} — ${cur.title}'
                                                : (upcoming.isEmpty
                                                    ? cfg.scenario.subtitle
                                                    : upcoming.map((t) => t.primaryArtist).toSet().take(3).join(' · ')),
                                            maxLines: 1,
                                            overflow: TextOverflow.ellipsis,
                                            style: KodaType.caption(wavePlaying ? p.lime : p.text2, size: 13, weight: FontWeight.w500),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    if (wavePlaying && cur != null) ...[
                                      KodaTapScale(
                                        scale: 0.84,
                                        onTap: store.dislikeCurrentTrack,
                                        child: Container(
                                          width: 38,
                                          height: 38,
                                          decoration: BoxDecoration(
                                            color: p.surface.withValues(alpha: 0.72),
                                            shape: BoxShape.circle,
                                            border: Border.all(color: p.borderHi, width: 0.8),
                                          ),
                                          child: Center(child: KodaVectorIcon(KodaIcon.dislike, size: 17, color: p.text2)),
                                        ),
                                      ),
                                      const SizedBox(width: 7),
                                      KodaTapScale(
                                        scale: 0.84,
                                        onTap: () => store.toggleLike(cur),
                                        child: Container(
                                          width: 38,
                                          height: 38,
                                          decoration: BoxDecoration(
                                            color: p.surface.withValues(alpha: 0.72),
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: store.isLiked(cur) ? p.lime.withValues(alpha: 0.65) : p.borderHi,
                                              width: 0.8,
                                            ),
                                          ),
                                          child: Center(
                                            child: KodaVectorIcon(
                                              store.isLiked(cur) ? KodaIcon.heartFilled : KodaIcon.heart,
                                              size: 17,
                                              color: store.isLiked(cur) ? p.lime : p.text2,
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                    ],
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
                                        width: 56,
                                        height: 56,
                                        decoration: BoxDecoration(
                                          color: p.lime,
                                          shape: BoxShape.circle,
                                          boxShadow: [
                                            BoxShadow(
                                              color: p.lime.withValues(alpha: 0.44),
                                              blurRadius: 18,
                                              offset: const Offset(0, 6),
                                            ),
                                          ],
                                        ),
                                        child: Center(
                                          child: store.loadingWave && store.waveTracks.isEmpty
                                              ? SizedBox(
                                                  width: 20,
                                                  height: 20,
                                                  child: CircularProgressIndicator(
                                                    strokeWidth: 2.2,
                                                    color: p.lime.computeLuminance() > 0.45 ? Colors.black : Colors.white,
                                                  ),
                                                )
                                              : KodaVectorIcon(
                                                  wavePlaying ? KodaIcon.pause : KodaIcon.play,
                                                  size: 23,
                                                  color: p.lime.computeLuminance() > 0.45 ? Colors.black : Colors.white,
                                                ),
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
                  const SizedBox(height: 14),

                  // 3-Way Balance Control (Знакомое | Вперемешку | Новое)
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

                  const SizedBox(height: 11),

                  // 8 Scenarios Rail
                  SizedBox(
                    height: 36,
                    child: ListView.separated(
                      scrollDirection: Axis.horizontal,
                      physics: const BouncingScrollPhysics(),
                      itemCount: KodaWaveScenario.values.length,
                      separatorBuilder: (_, __) => const SizedBox(width: 8),
                      itemBuilder: (_, idx) {
                        final sc = KodaWaveScenario.values[idx];
                        return KodaPill(
                          label: sc.label,
                          active: cfg.scenario == sc,
                          limeActive: true,
                          onTap: () => store.updateWaveConfig(cfg.copyWith(scenario: sc), relaunch: wavePlaying),
                        );
                      },
                    ),
                  ),

                  // Subtle Next-Up Row
                  if (upcoming.isNotEmpty) ...[
                    const SizedBox(height: 13),
                    GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => store.playTracks(store.waveTracks, 0, contextLabel: 'Моя волна · ${cfg.scenario.label}'),
                      child: Row(
                        children: [
                          Text('Далее: ', style: KodaType.caption(p.text3, size: 12.5)),
                          Expanded(
                            child: Text(
                              '${upcoming.first.primaryArtist} — ${upcoming.first.title}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600),
                            ),
                          ),
                          KodaVectorIcon(KodaIcon.chevronRight, size: 15, color: p.text3),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),

          // ==================== 3. TWO EDITORIAL MIX CARDS («Твой микс» & «Открытия») ====================
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
              child: Row(
                children: [
                  Expanded(
                    child: _EditorialMixCard(
                      title: 'Твой микс',
                      subtitle: 'Любимые и похожие',
                      covers: mixCovers.isNotEmpty ? mixCovers : discoveryCovers,
                      accentColor: p.lime,
                      onTap: () => store.updateWaveConfig(
                        cfg.copyWith(mode: KodaWaveMode.favorites, novelty: 0.14),
                        relaunch: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _EditorialMixCard(
                      title: 'Открытия',
                      subtitle: 'Новые артисты 24/7',
                      covers: discoveryCovers.reversed.toList(),
                      accentColor: const Color(0xFF7B9BFF),
                      onTap: () => store.updateWaveConfig(
                        cfg.copyWith(mode: KodaWaveMode.discovery, novelty: 0.82),
                        relaunch: true,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // ==================== 4. НЕДАВНО СЛУШАЛИ ====================
          if (recent.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
                child: const KodaSectionHeader(title: 'Недавно слушали'),
              ),
            ),
            SliverToBoxAdapter(
              child: SizedBox(
                height: 184,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: recent.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, idx) {
                    final t = recent[idx];
                    return KodaTapScale(
                      onTap: () => store.playTracks(recent, idx, contextLabel: 'Недавние'),
                      child: SizedBox(
                        width: 132,
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            KodaCoverArt(
                              url: t.cover,
                              size: 132,
                              radius: 14,
                              fallbackArtist: t.primaryArtist,
                              fallbackTitle: t.title,
                            ),
                            const SizedBox(height: 7),
                            Text(t.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 13.5)),
                            Text(t.artistsDisplay, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12, weight: FontWeight.w400)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ],

          // ==================== 5. СЦЕНА (RU | GLOBAL) ====================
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
              height: 196,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: store.currentScene.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (_, idx) {
                  final art = store.currentScene[idx];
                  return KodaTapScale(
                    onTap: () => onOpenArtist?.call(art.name, art.picture),
                    child: SizedBox(
                      width: 142,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(16),
                            child: Container(
                              width: 142,
                              height: 142,
                              color: p.surface2,
                              child: art.picture.startsWith('http')
                                  ? CachedNetworkImage(
                                      imageUrl: art.picture,
                                      httpHeaders: kKodaImageHeaders,
                                      fit: BoxFit.cover,
                                      memCacheWidth: 320,
                                    )
                                  : Center(
                                      child: Text(
                                        art.name.substring(0, math.min(2, art.name.length)).toUpperCase(),
                                        style: KodaType.monoStyle(p.text3, size: 26, weight: FontWeight.w700),
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          Text(art.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
                          Text(art.genre, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12, weight: FontWeight.w400)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // ==================== 5B. РЕЛИЗЫ (ТРЕНДОВЫЕ АЛЬБОМЫ) ====================
          if ((store.currentChartBundle?.albums ?? const []).isNotEmpty) ...[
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
                  itemCount: store.currentChartBundle!.albums.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, idx) {
                    final alb = store.currentChartBundle!.albums[idx];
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

          // ==================== 5C. ПОХОЖЕ НА [АВАТАР] [АРТИСТ] ====================
          if (store.similarFeed != null && !store.similarFeed!.isEmpty) ...[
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
          ],

          // ==================== 5D. ПЛЕЙЛИСТЫ (СВОИ + KODA + ДРУГИЕ ПЛОЩАДКИ) ====================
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

          // ==================== 5E. НИШЕВОЕ (АНДЕРГРАУНД И РЕДКИЕ НАХОДКИ) ====================
          if (store.nicheTracks.isNotEmpty) ...[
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
          ],

          // ==================== 5F. 4-СТРАНИЧНЫЕ СВАЙПАЕМЫЕ ЧАРТЫ ====================
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 26),
              child: KodaChartsCarousel(
                store: store,
                onOpenArtist: onOpenArtist,
              ),
            ),
          ),

          // ==================== 6. РЕЛИЗЫ KODA ====================
          if (store.approvedReleases.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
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
                  itemCount: store.approvedReleases.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 12),
                  itemBuilder: (_, idx) {
                    final rel = store.approvedReleases[idx];
                    final tracks = store.approvedReleases.map((r) => r.toTrack()).toList();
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

          // ==================== 7. СЕЙЧАС В ПОТОКЕ (WAVE 3.0 LIVE QUEUE) ====================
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
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 170),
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
        ],
      ),
        ),
        // Soft top status-bar / Dynamic Island protection gradient so scrolled headers never collide with clock/island
        if (topInset > 0)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            height: topInset + 16,
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      p.bg,
                      p.bg.withValues(alpha: 0.90),
                      p.bg.withValues(alpha: 0.0),
                    ],
                    stops: const [0.0, 0.62, 1.0],
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _balanceBtn(KodaPalette p, KodaWaveMode mode, bool active, bool relaunch) {
    final novelty = switch (mode) {
      KodaWaveMode.favorites => 0.14,
      KodaWaveMode.discovery => 0.80,
      _ => 0.38,
    };
    return Expanded(
      child: KodaTapScale(
        scale: 0.96,
        onTap: () => store.updateWaveConfig(
          store.waveConfig.copyWith(mode: mode, novelty: novelty),
          relaunch: relaunch,
        ),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 36,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? p.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            mode.label,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontFamily: KodaType.display,
              fontSize: 13,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              color: active ? p.onAccent : p.text2,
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
          Text(label, style: KodaType.monoStyle(active ? p.text : p.text3, size: 11.5, weight: FontWeight.w700, spacing: 0.6)),
          const SizedBox(height: 3),
          Container(height: 1.8, width: 20, color: active ? p.lime : Colors.transparent),
        ],
      ),
    );
  }

  /// Interleaves similar tracks (square covers) + related artists (circular photos with listener counts)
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

  /// Combines user's own KODA playlists + curated multi-platform playlists (VK, SoundCloud, Yandex, KODA, Global)
  Widget _buildMultiPlatformPlaylistsShelf(BuildContext context, KodaPalette p) {
    final editorialRu = store.api.buildEditorialPlaylists(isGlobal: false, sampleTracks: store.waveTracks);
    final editorialGl = store.api.buildEditorialPlaylists(isGlobal: true, sampleTracks: store.currentChart);

    final cards = <Widget>[];
    // 1. User's own playlists first
    for (final pl in store.playlists.take(4)) {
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

    // 2. Multi-platform curated playlists (VK, SoundCloud, Yandex, KODA, Deezer, YouTube)
    for (final ed in [...editorialRu, ...editorialGl.take(2)]) {
      cards.add(
        KodaTapScale(
          onTap: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => KodaPlaylistScreen(
                title: ed.title,
                subtitle: ed.subtitle,
                cover: ed.cover,
                store: store,
                onOpenArtist: onOpenArtist,
                loader: () async {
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

class _EditorialMixCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final List<String> covers;
  final Color accentColor;
  final VoidCallback onTap;

  const _EditorialMixCard({
    required this.title,
    required this.subtitle,
    required this.covers,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return KodaTapScale(
      scale: 0.96,
      onTap: onTap,
      child: Container(
        height: 118,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              accentColor.withValues(alpha: p.isLight ? 0.14 : 0.11),
              p.surface,
            ],
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: p.border, width: 0.8),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Overlapping mini-cover trio (editorial collage)
                SizedBox(
                  width: 72,
                  height: 30,
                  child: Stack(
                    children: [
                      if (covers.isEmpty)
                        Container(
                          width: 30,
                          height: 30,
                          decoration: BoxDecoration(color: p.surface2, borderRadius: BorderRadius.circular(8)),
                          child: Center(child: KodaVectorIcon(KodaIcon.wave, size: 15, color: accentColor)),
                        )
                      else
                        for (int i = 0; i < math.min(3, covers.length); i++)
                          Positioned(
                            left: i * 18.0,
                            child: Container(
                              decoration: BoxDecoration(
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: p.surface, width: 1.5),
                              ),
                              child: KodaCoverArt(url: covers[i], size: 28, radius: 7),
                            ),
                          ),
                    ],
                  ),
                ),
                Container(
                  width: 28,
                  height: 28,
                  decoration: BoxDecoration(
                    color: p.surface2,
                    shape: BoxShape.circle,
                    border: Border.all(color: p.border, width: 0.8),
                  ),
                  child: Center(child: KodaVectorIcon(KodaIcon.play, size: 11, color: p.text)),
                ),
              ],
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 16, weight: FontWeight.w700)),
                const SizedBox(height: 1),
                Text(subtitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
