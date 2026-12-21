import 'dart:math' as math;
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../models/track.dart';
import '../state/app_state.dart';
import '../widgets/koda_icons.dart';
import '../widgets/pulse_ribbon.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';
import 'playlist_screen.dart';

class _MoodVisual {
  final String id;
  final String label;
  final String sub;
  final List<Color> colors;
  final IconData icon;
  const _MoodVisual(this.id, this.label, this.sub, this.colors, this.icon);
}

const List<_MoodVisual> _kMoodVisuals = [
  _MoodVisual('', 'Чередом', 'Умный поток', [Color(0xFF283A12), Color(0xFF10130E)], CupertinoIcons.sparkles),
  _MoodVisual('phonk', 'Фонк', 'Бас и дрифт', [Color(0xFF471227), Color(0xFF170B19)], CupertinoIcons.flame_fill),
  _MoodVisual('night', 'Ночной', 'Ночной город', [Color(0xFF152248), Color(0xFF0A0E1C)], CupertinoIcons.moon_stars_fill),
  _MoodVisual('drive', 'Драйв', 'Скорость', [Color(0xFF481F12), Color(0xFF180C0A)], CupertinoIcons.bolt_fill),
  _MoodVisual('under', 'Андер', 'Новая школа', [Color(0xFF2F174B), Color(0xFF120B1C)], CupertinoIcons.waveform),
  _MoodVisual('sad', 'Грусть', 'Лирика', [Color(0xFF122C42), Color(0xFF0A111A)], CupertinoIcons.cloud_rain_fill),
  _MoodVisual('chill', 'Чилл', 'Мягкий вайб', [Color(0xFF0F3635), Color(0xFF091416)], CupertinoIcons.wind),
  _MoodVisual('energy', 'Бодрый', 'Заряд', [Color(0xFF44360E), Color(0xFF17130A)], CupertinoIcons.sun_max_fill),
];

class FeedScreen extends StatelessWidget {
  final KodaAppState appState;
  const FeedScreen({super.key, required this.appState});

  void _openWaveStudioSheet(BuildContext context) {
    final p = KodaPalette.of(context);
    appState.hapticLight();
    KodaWaveFilters draft = appState.waveFilters;
    const activities = ['Ночь', 'Дорога', 'Фокус', 'Спорт', 'Чилл', 'Прогулка', 'Вечеринка'];
    const scenes = ['Всё', 'RU', 'Global'];
    const langs = ['Любой', 'Русский', 'Иностранный'];
    const characters = ['Атмосферный', 'Тёмный', 'Мелодичный', 'Качовый', 'Лиричный', 'Агрессивный'];
    const eras = ['Любая', 'Свежее (24–26)', '2020-е', '2010-е', '2000-е', '90-е', '80-е'];
    const genres = ['Хип-хоп', 'R&B', 'Андерграунд', 'Трэп', 'Альтернатива', 'Поп', 'Рок', 'Фонк'];

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setSheet) {
            Widget chipGroup(List<String> opts, String selected, ValueChanged<String> onPick, {bool toggleable = false}) {
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: opts.map((o) {
                  final on = selected == o;
                  return GestureDetector(
                    onTap: () => setSheet(() => onPick(toggleable && on ? '' : o)),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                      decoration: BoxDecoration(
                        color: on ? p.text : p.surface2,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: on ? p.text : p.border),
                      ),
                      child: Text(
                        o,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: on ? p.bg : p.text2,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              );
            }

            Widget toggleRow(String title, String sub, bool val, ValueChanged<bool> onCh) {
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text)),
                          Text(sub, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: p.text2)),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Transform.scale(
                      scale: 0.85,
                      alignment: Alignment.centerRight,
                      child: CupertinoSwitch(
                        value: val,
                        activeTrackColor: p.lime,
                        onChanged: (v) => setSheet(() => onCh(v)),
                      ),
                    ),
                  ],
                ),
              );
            }

            return DraggableScrollableSheet(
              initialChildSize: 0.82,
              maxChildSize: 0.94,
              minChildSize: 0.50,
              expand: false,
              builder: (_, sc) {
                return Column(
                  children: [
                    // Sticky clean header (ZERO clipping on "Сбросить"!)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 10, 16, 10),
                      child: Column(
                        children: [
                          Container(
                            width: 38,
                            height: 4,
                            decoration: BoxDecoration(
                              color: p.text3,
                              borderRadius: BorderRadius.circular(4),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  'Настройка волны',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 21, fontWeight: FontWeight.w800, color: p.text),
                                ),
                              ),
                              const SizedBox(width: 10),
                              KodaTapScale(
                                onTap: () => setSheet(() => draft = const KodaWaveFilters()),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: p.surface2,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: p.border),
                                  ),
                                  child: Text(
                                    'Сбросить',
                                    style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w600, color: p.text2),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    Divider(height: 1, color: p.border),
                    Expanded(
                      child: ListView(
                        controller: sc,
                        physics: const BouncingScrollPhysics(),
                        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
                        children: [
                          Text('ЗАНЯТИЕ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.3, color: p.text2)),
                          const SizedBox(height: 8),
                          chipGroup(activities, draft.activity, (v) => draft = draft.copyWith(activity: v), toggleable: true),
                          const SizedBox(height: 16),
                          Text('СЦЕНА И ЯЗЫК', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.3, color: p.text2)),
                          const SizedBox(height: 8),
                          chipGroup(scenes, draft.scene, (v) => draft = draft.copyWith(scene: v)),
                          const SizedBox(height: 8),
                          chipGroup(langs, draft.lang, (v) => draft = draft.copyWith(lang: v)),
                          const SizedBox(height: 16),
                          Text('ХАРАКТЕР ЗВУЧАНИЯ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.3, color: p.text2)),
                          const SizedBox(height: 8),
                          chipGroup(characters, draft.character, (v) => draft = draft.copyWith(character: v), toggleable: true),
                          const SizedBox(height: 16),
                          Text('ЭПОХА', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.3, color: p.text2)),
                          const SizedBox(height: 8),
                          chipGroup(eras, draft.era, (v) => draft = draft.copyWith(era: v)),
                          const SizedBox(height: 16),
                          Text('ЖАНРЫ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.3, color: p.text2)),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: genres.map((g) {
                              final on = draft.genres.contains(g);
                              return GestureDetector(
                                onTap: () {
                                  setSheet(() {
                                    final next = List<String>.of(draft.genres);
                                    if (on) {
                                      next.remove(g);
                                    } else {
                                      next.add(g);
                                    }
                                    draft = draft.copyWith(genres: next);
                                  });
                                },
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
                                  decoration: BoxDecoration(
                                    color: on ? p.lime : p.surface2,
                                    borderRadius: BorderRadius.circular(999),
                                    border: Border.all(color: on ? p.lime : p.border),
                                  ),
                                  child: Text(
                                    g,
                                    style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: FontWeight.w600,
                                      color: on ? Colors.black : p.text2,
                                    ),
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                          const SizedBox(height: 16),
                          Text('АЛГОРИТМ ПОТОКА', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w700, letterSpacing: 1.3, color: p.text2)),
                          const SizedBox(height: 6),
                          toggleRow('Без ИИ-треков и ремиксов', 'Только оригинальные версии', draft.noAiTracks, (v) => draft = draft.copyWith(noAiTracks: v)),
                          toggleRow('Без повторов', 'Исключать недавно прослушанные', draft.noRepeat, (v) => draft = draft.copyWith(noRepeat: v)),
                          toggleRow('Только с вокалом', 'Пропускать инструменталы', draft.vocalOnly, (v) => draft = draft.copyWith(vocalOnly: v)),
                          toggleRow('Учитывать лайки', 'Опираться на «Мне нравится»', draft.useLikes, (v) => draft = draft.copyWith(useLikes: v)),
                        ],
                      ),
                    ),
                    // Sticky bottom CTA (NEVER wraps or clips!)
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(20, 8, 20, 14),
                        child: SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: p.text,
                              foregroundColor: p.bg,
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            ),
                            onPressed: () {
                              Navigator.pop(ctx);
                              appState.updateWaveFilters(draft, launchNow: true);
                            },
                            child: const Text(
                              'Запустить волну',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15.5),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final mood = appState.currentMoodPreset;
    final wavePlaying = appState.isPlaying && appState.playContext.startsWith('Моя волна');
    final upcoming = appState.waveTracks.take(3).toList();
    final filterCount = appState.waveFilters.activeCount;
    final activeTrack = appState.currentTrack ?? (upcoming.isNotEmpty ? upcoming.first : null);

    return RefreshIndicator(
      color: p.lime,
      backgroundColor: p.surface2,
      onRefresh: () => appState.refreshWave(startPlayback: false),
      child: CustomScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        slivers: [
          // ==================== FULL-BLEED ICONIC KODA PULSE HERO STAGE ====================
          SliverToBoxAdapter(
            child: KodaPulseStage(
              playing: wavePlaying,
              mood: appState.selectedMood,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                child: Column(
                  children: [
                    // Top minimal pills: Live Wave status + Wave Customizer
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                          decoration: BoxDecoration(
                            color: p.glass.withValues(alpha: 0.72),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: p.borderHi),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (wavePlaying)
                                MiniAcousticBars(playing: true, color: p.lime, height: 11)
                              else
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(color: p.lime, shape: BoxShape.circle),
                                ),
                              const SizedBox(width: 7),
                              Text(
                                'KODA PULSE',
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  letterSpacing: 1.4,
                                  color: p.text,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Row(
                          children: [
                            KodaTapScale(
                              onTap: () => appState.refreshWave(startPlayback: wavePlaying),
                              child: Container(
                                width: 34,
                                height: 34,
                                decoration: BoxDecoration(
                                  color: p.glass.withValues(alpha: 0.72),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: p.borderHi),
                                ),
                                child: Center(
                                  child: appState.loadingWave
                                      ? SizedBox(
                                          width: 14,
                                          height: 14,
                                          child: CircularProgressIndicator(strokeWidth: 2, color: p.lime),
                                        )
                                      : Icon(CupertinoIcons.refresh, size: 16, color: p.text),
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            KodaTapScale(
                              onTap: () => _openWaveStudioSheet(context),
                              child: Container(
                                height: 34,
                                padding: const EdgeInsets.symmetric(horizontal: 12),
                                decoration: BoxDecoration(
                                  color: p.glass.withValues(alpha: 0.72),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: filterCount > 0 ? p.lime.withValues(alpha: 0.55) : p.borderHi,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    KodaVectorIcon(
                                      KodaIconType.sliders,
                                      size: 13,
                                      color: filterCount > 0 ? p.lime : p.text,
                                    ),
                                    const SizedBox(width: 6),
                                    Text(
                                      filterCount > 0 ? 'Фильтры ($filterCount)' : 'Настроить',
                                      style: TextStyle(
                                        fontSize: 12,
                                        fontWeight: FontWeight.w700,
                                        color: filterCount > 0 ? p.lime : p.text,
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

                    const SizedBox(height: 54),

                    // Editorial Centered Hero Title + Tactile Luminous Play Sphere
                    Text(
                      'Моя волна',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 38,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1.1,
                        height: 1.05,
                        color: p.text,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      mood.subtitle,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500, color: p.text2),
                    ),
                    const SizedBox(height: 22),

                    // Iconic KODA Play Orb
                    KodaTapScale(
                      scale: 0.90,
                      onTap: () {
                        if (wavePlaying) {
                          appState.togglePlayPause();
                        } else if (appState.waveTracks.isNotEmpty) {
                          appState.playTracks(
                            appState.waveTracks,
                            0,
                            contextLabel: 'Моя волна • ${mood.label}',
                          );
                        } else {
                          appState.refreshWave(startPlayback: true);
                        }
                      },
                      child: Container(
                        width: 68,
                        height: 68,
                        decoration: BoxDecoration(
                          color: p.isLight ? const Color(0xFF0E1015) : KodaColors.lime,
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: p.lime.withValues(alpha: wavePlaying ? 0.45 : 0.25),
                              blurRadius: wavePlaying ? 32 : 20,
                              spreadRadius: wavePlaying ? 2 : 0,
                            ),
                          ],
                        ),
                        child: Center(
                          child: appState.loadingWave && appState.waveTracks.isEmpty
                              ? SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.4,
                                    color: p.isLight ? Colors.white : Colors.black,
                                  ),
                                )
                              : KodaVectorIcon(
                                  wavePlaying ? KodaIconType.pause : KodaIconType.play,
                                  color: p.isLight ? Colors.white : Colors.black,
                                  size: 26,
                                ),
                        ),
                      ),
                    ),

                    const SizedBox(height: 22),

                    // Sleek Glass Track / Next-Up Pill
                    if (activeTrack != null)
                      KodaTapScale(
                        scale: 0.97,
                        onTap: () {
                          if (appState.waveTracks.isNotEmpty) {
                            appState.playTracks(appState.waveTracks, 0, contextLabel: 'Моя волна • ${mood.label}');
                          }
                        },
                        child: Container(
                          height: 48,
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          decoration: BoxDecoration(
                            color: p.surface.withValues(alpha: 0.82),
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: p.borderHi),
                          ),
                          child: Row(
                            children: [
                              TrackCoverArt(url: activeTrack.cover, size: 30, radius: 15),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  '${activeTrack.primaryArtist} — ${activeTrack.title}',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.text),
                                ),
                              ),
                              const SizedBox(width: 6),
                              Icon(
                                appState.isLiked(activeTrack) ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                                size: 18,
                                color: appState.isLiked(activeTrack) ? p.lime : p.text2,
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),

          // ==================== SCULPTED VISUAL MOOD / VIBE CARDS ====================
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.only(top: 14, bottom: 4),
              child: SizedBox(
                height: 112,
                child: ListView.separated(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  itemCount: _kMoodVisuals.length,
                  separatorBuilder: (_, __) => const SizedBox(width: 10),
                  itemBuilder: (_, idx) {
                    final mv = _kMoodVisuals[idx];
                    final active = appState.selectedMood == mv.id;
                    return KodaTapScale(
                      onTap: () => appState.setMood(mv.id, playNow: wavePlaying),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        width: 124,
                        padding: const EdgeInsets.all(13),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: mv.colors,
                          ),
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(
                            color: active ? KodaColors.lime : Colors.white.withValues(alpha: 0.12),
                            width: active ? 1.8 : 1.0,
                          ),
                          boxShadow: active
                              ? [
                                  BoxShadow(
                                    color: KodaColors.lime.withValues(alpha: 0.18),
                                    blurRadius: 16,
                                  ),
                                ]
                              : null,
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: active
                                    ? KodaColors.lime.withValues(alpha: 0.22)
                                    : Colors.white.withValues(alpha: 0.10),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                mv.icon,
                                size: 17,
                                color: active ? KodaColors.lime : Colors.white,
                              ),
                            ),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  mv.label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w800, color: Colors.white),
                                ),
                                Text(
                                  mv.sub,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 11, color: Colors.white.withValues(alpha: 0.65)),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),

          // Scene section
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Сцена', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.text)),
                  Row(
                    children: [
                      _regionTab(p, 'RU', appState.sceneRegion == 'RU', () => appState.setSceneRegion('RU')),
                      const SizedBox(width: 14),
                      _regionTab(p, 'GLOBAL', appState.sceneRegion == 'GLOBAL', () => appState.setSceneRegion('GLOBAL')),
                    ],
                  ),
                ],
              ),
            ),
          ),
          SliverToBoxAdapter(
            child: SizedBox(
              height: 224,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                physics: const BouncingScrollPhysics(),
                padding: const EdgeInsets.symmetric(horizontal: 20),
                itemCount: appState.currentScene.length,
                separatorBuilder: (_, __) => const SizedBox(width: 12),
                itemBuilder: (context, idx) {
                  final artist = appState.currentScene[idx];
                  return KodaTapScale(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => ArtistScreen(
                            artistName: artist.name,
                            initialPicture: artist.picture,
                            appState: appState,
                          ),
                        ),
                      );
                    },
                    child: SizedBox(
                      width: 144,
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ClipRRect(
                            borderRadius: BorderRadius.circular(18),
                            child: Container(
                              width: 144,
                              height: 174,
                              decoration: BoxDecoration(
                                color: p.surface2,
                                border: Border.all(color: p.border),
                                borderRadius: BorderRadius.circular(18),
                              ),
                              child: artist.picture.startsWith('http')
                                  ? CachedNetworkImage(imageUrl: artist.picture, fit: BoxFit.cover, memCacheWidth: 360)
                                  : Center(
                                      child: Text(
                                        artist.name.substring(0, math.min(2, artist.name.length)).toUpperCase(),
                                        style: TextStyle(fontSize: 30, fontWeight: FontWeight.w800, color: p.text3),
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 7),
                          Text(
                            artist.name,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.text),
                          ),
                          Text(
                            artist.genre,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 12, color: p.text2),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),

          // 2x2 Curated Collections
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 22, 20, 12),
              child: Text('Подборки', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.text)),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            sliver: SliverGrid(
              delegate: SliverChildBuilderDelegate(
                (context, idx) {
                  final col = appState.collections[idx];
                  return KodaTapScale(
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PlaylistScreen(
                            title: col.title,
                            subtitle: col.tag,
                            cover: col.cover,
                            tracks: const [],
                            loader: () => appState.api.fetchCollectionTracks(col.queries),
                            appState: appState,
                          ),
                        ),
                      );
                    },
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(20),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: col.colors.map((c) => Color(c)).toList(),
                          ),
                          border: Border.all(color: p.border),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            if (col.cover.startsWith('http'))
                              Opacity(
                                opacity: 0.42,
                                child: CachedNetworkImage(imageUrl: col.cover, fit: BoxFit.cover, memCacheWidth: 320),
                              ),
                            Container(
                              decoration: const BoxDecoration(
                                gradient: LinearGradient(
                                  begin: Alignment.topCenter,
                                  end: Alignment.bottomCenter,
                                  colors: [Color(0x220A0A0C), Color(0xDF0A0A0C)],
                                ),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.all(14),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.end,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    col.tag,
                                    style: TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: 1.3,
                                      color: Colors.white.withValues(alpha: 0.65),
                                    ),
                                  ),
                                  const SizedBox(height: 3),
                                  Text(
                                    col.title,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: Colors.white),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
                childCount: appState.collections.length,
              ),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: 1.5,
              ),
            ),
          ),

          // Stream tracks
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 10),
              child: Text('Сейчас в потоке', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: p.text)),
            ),
          ),
          if (appState.waveTracks.isEmpty && appState.loadingWave)
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 36),
                child: Center(child: CircularProgressIndicator(color: p.lime)),
              ),
            )
          else
            SliverPadding(
              padding: const EdgeInsets.fromLTRB(10, 0, 10, 175),
              sliver: SliverList(
                delegate: SliverChildBuilderDelegate(
                  (_, idx) {
                    final t = appState.waveTracks[idx];
                    return KodaTrackTile(
                      track: t,
                      appState: appState,
                      onTap: () => appState.playTracks(
                        appState.waveTracks,
                        idx,
                        contextLabel: 'Моя волна • ${mood.label}',
                      ),
                    );
                  },
                  childCount: appState.waveTracks.length,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _regionTab(KodaPalette p, String label, bool active, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: active ? p.text : p.text3,
            ),
          ),
          const SizedBox(height: 3),
          Container(
            height: 2,
            width: 24,
            decoration: BoxDecoration(
              color: active ? p.text : Colors.transparent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ],
      ),
    );
  }
}
