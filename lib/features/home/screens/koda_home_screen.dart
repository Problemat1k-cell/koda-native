import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_halftone_wave.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';
import '../../player/widgets/koda_queue_sheet.dart';
import '../../wave/screens/koda_wave_studio_screen.dart';

class KodaHomeScreen extends StatelessWidget {
  final KodaStore store;
  final VoidCallback onOpenSettings;
  final VoidCallback onOpenProfile;
  final void Function(String artistName, String picture)? onOpenArtist;

  const KodaHomeScreen({
    super.key,
    required this.store,
    required this.onOpenSettings,
    required this.onOpenProfile,
    this.onOpenArtist,
  });

  String _timeGreeting() {
    final h = DateTime.now().hour;
    if (h >= 5 && h < 12) return 'Утро';
    if (h >= 12 && h < 18) return 'День';
    if (h >= 18 && h < 23) return 'Вечер';
    return 'Ночь';
  }

  double _waveEnergy(KodaWaveScenario sc) {
    return switch (sc) {
      KodaWaveScenario.gym => 0.95,
      KodaWaveScenario.run => 0.85,
      KodaWaveScenario.work => 0.30,
      KodaWaveScenario.sad => 0.25,
      KodaWaveScenario.night => 0.45,
      KodaWaveScenario.auto => 0.55,
    };
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final cfg = store.waveConfig;
    final wavePlaying = store.isPlaying && store.playContext.startsWith('Моя волна');
    final upcoming = store.waveTracks.take(3).toList();
    final recent = store.recentTracks.take(10).toList();
    final avatarUrl = store.profile?.avatarUrl ?? '';

    return RefreshIndicator(
      color: p.accent,
      backgroundColor: p.surface2,
      onRefresh: () => store.refreshWave(startPlayback: false),
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          // ==================== 1. CLEAN TOP BAR (KODA Logo | Filter | Settings | Avatar) ====================
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 18, 4),
                child: Row(
                  children: [
                    const KodaLogoMark(size: 22),
                    const SizedBox(width: 9),
                    Text(
                      'KODA',
                      style: TextStyle(
                        fontFamily: KodaType.display,
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 2.0,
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
                            border: Border.all(color: p.liveAccent.withValues(alpha: 0.45)),
                          ),
                          child: Text('ОФЛАЙН', style: KodaType.tabular(p.liveAccent, size: 9.5, weight: FontWeight.w700, spacing: 0.8)),
                        ),
                      ),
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
                        child: Center(child: KodaVectorIcon(KodaIcon.settings, size: 17, color: p.text)),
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

          // ==================== 2. SIGNATURE DOTIFY HALFTONE WAVE HERO (ZERO BOX, PURE OLED!) ====================
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Sculptural Halftone Cloud with floating Tune / Refresh buttons at corners
                  Stack(
                    children: [
                      KodaHalftoneWave(
                        playing: wavePlaying,
                        energy: _waveEnergy(cfg.scenario),
                      ),
                      Positioned(
                        top: 8,
                        left: 0,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: p.surface.withValues(alpha: 0.88),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: p.border, width: 0.8),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                width: 6,
                                height: 6,
                                decoration: BoxDecoration(
                                  color: wavePlaying ? p.liveAccent : p.text3,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 6),
                              Text(
                                '${_timeGreeting()} · ${cfg.scenario.label}',
                                style: KodaType.caption(p.text2, size: 11.5, weight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                      Positioned(
                        top: 6,
                        right: 0,
                        child: Row(
                          children: [
                            KodaTapScale(
                              scale: 0.88,
                              onTap: () => store.refreshWave(startPlayback: wavePlaying),
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: p.surface.withValues(alpha: 0.90),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: p.border, width: 0.8),
                                ),
                                child: Center(
                                  child: store.loadingWave
                                      ? SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 1.8, color: p.text))
                                      : KodaVectorIcon(KodaIcon.refresh, size: 16, color: p.text2),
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
                                  color: p.surface.withValues(alpha: 0.90),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: cfg.activeFilterCount > 0 ? p.liveAccent.withValues(alpha: 0.5) : p.border,
                                    width: 0.8,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    KodaVectorIcon(
                                      KodaIcon.sliders,
                                      size: 14,
                                      color: cfg.activeFilterCount > 0 ? p.liveAccent : p.text2,
                                    ),
                                    if (cfg.activeFilterCount > 0) ...[
                                      const SizedBox(width: 5),
                                      Text('${cfg.activeFilterCount}', style: KodaType.tabular(p.liveAccent, size: 11.5, weight: FontWeight.w700)),
                                    ],
                                  ],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 4),

                  // Hero Title + Subtitle Left | Crisp Play Circle Right
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Моя волна', style: KodaType.heroDisplay(p.text)),
                            const SizedBox(height: 4),
                            Text(
                              upcoming.isEmpty
                                  ? cfg.scenario.subtitle
                                  : upcoming.map((t) => t.primaryArtist).toSet().take(3).join(' · '),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: KodaType.caption(p.text2, size: 13.5, weight: FontWeight.w400),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 14),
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
                          width: 58,
                          height: 58,
                          decoration: BoxDecoration(
                            color: p.accent,
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: store.loadingWave && store.waveTracks.isEmpty
                                ? SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.2, color: p.onAccent))
                                : KodaVectorIcon(
                                    wavePlaying ? KodaIcon.pause : KodaIcon.play,
                                    size: 24,
                                    color: p.onAccent,
                                  ),
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 18),

                  // 3-Way Balance Segmented Control (Ravage + Noverplay: Знакомое | Баланс | Открытия)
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

                  const SizedBox(height: 12),

                  // Scenarios Horizontal Rail (Для меня · Для бега · Для работы · Для зала · Ночной · Грусть)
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
                          onTap: () => store.updateWaveConfig(cfg.copyWith(scenario: sc), relaunch: wavePlaying),
                        );
                      },
                    ),
                  ),

                  // Subtle Next-Up Line (No heavy box!)
                  if (upcoming.isNotEmpty) ...[
                    const SizedBox(height: 14),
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

          // ==================== 3. НЕДАВНО СЛУШАЛИ ====================
          if (recent.isNotEmpty) ...[
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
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

          // ==================== 4. СЦЕНА (RU | GLOBAL) ====================
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 28, 20, 12),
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
                                        style: KodaType.tabular(p.text3, size: 26, weight: FontWeight.w700),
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

          // ==================== 5. РЕЛИЗЫ KODA (COMMUNITY ARTISTS) ====================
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

          // ==================== 6. СЕЙЧАС В ПОТОКЕ (WAVE ENGINE 2.0 TRACKS WITH REASONS!) ====================
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 26, 20, 10),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Сейчас в потоке', style: KodaType.section(p.text)),
                  Text('${store.waveTracks.length}', style: KodaType.tabular(p.text3, size: 12)),
                ],
              ),
            ),
          ),
          if (store.waveTracks.isEmpty && store.loadingWave)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Center(child: CircularProgressIndicator(color: p.accent)),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 168),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (context, idx) {
                    final t = store.waveTracks[idx];
                    return KodaTrackRow(
                      track: t,
                      store: store,
                      showReason: true,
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
    );
  }

  Widget _balanceBtn(KodaPalette p, KodaWaveMode mode, bool active, bool relaunch) {
    final novelty = switch (mode) {
      KodaWaveMode.favorites => 0.15,
      KodaWaveMode.discovery => 0.78,
      _ => 0.35,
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
          Text(label, style: KodaType.tabular(active ? p.text : p.text3, size: 11.5, weight: FontWeight.w700, spacing: 0.6)),
          const SizedBox(height: 3),
          Container(height: 1.8, width: 20, color: active ? p.liveAccent : Colors.transparent),
        ],
      ),
    );
  }
}
