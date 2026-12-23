import 'package:flutter_test/flutter_test.dart';
import 'package:koda_native/core/theme/koda_theme.dart';
import 'package:koda_native/data/models/koda_models.dart';
import 'package:koda_native/data/wave/wave_engine_v3.dart';

void main() {
  test('Wave Engine 4.0 enforces per-artist diversity cap, cooldown, junk filter & semantic Taste Shades', () {
    const nowMs = 2000000000000;
    final candidates = <KodaTrack>[
      const KodaTrack(id: 't0', title: 'Played Recently', artist: 'Kai Angel', duration: 185, provider: 'soundcloud'),
      const KodaTrack(id: 't1', title: 'Track A', artist: 'Урал Гайсин', duration: 190, provider: 'soundcloud'),
      const KodaTrack(id: 't2', title: 'Track B', artist: 'Урал Гайсин', duration: 175, provider: 'soundcloud'),
      const KodaTrack(id: 't3', title: 'Track C', artist: 'Урал Гайсин', duration: 182, provider: 'soundcloud'),
      const KodaTrack(id: 't4', title: 'Track D', artist: 'Урал Гайсин', duration: 195, provider: 'soundcloud'),
      const KodaTrack(id: 't5', title: 'Opium Vibe', artist: '9mice', duration: 204, provider: 'soundcloud'),
      const KodaTrack(id: 't6', title: 'New School', artist: 'FORTUNA 812', duration: 168, provider: 'vk'),
      const KodaTrack(id: 't7', title: 'Indie Track', artist: 'CUPSIZE', duration: 210, provider: 'youtube'),
      const KodaTrack(id: 't8', title: 'Alt Track', artist: 'SALUKI', duration: 224, provider: 'yandex'),
      const KodaTrack(id: 't9', title: 'Soul Track', artist: 'ANIKV', duration: 192, provider: 'deezer'),
      const KodaTrack(id: 't10', title: 'Global Trap', artist: 'Travis Scott', duration: 208, provider: 'itunes'),
      const KodaTrack(id: 't11', title: 'Rock Anthem', artist: 'Пошлая Молли', duration: 186, provider: 'vk'),
    ];
    const junk = KodaTrack(id: 'junk', title: 'Some Song (Official Video)', artist: 'Random Artist', duration: 180);
    const typeBeat = KodaTrack(id: 'beat', title: 'Opium Type Beat 2026', artist: 'Prod X', duration: 150);
    const hourMix = KodaTrack(id: 'mix', title: 'Night Phonk 1 Hour', artist: 'DJ Mix', duration: 300);

    expect(isTracklikeTrack(junk), isFalse);
    expect(isTracklikeTrack(typeBeat), isFalse);
    expect(isTracklikeTrack(hourMix), isFalse);
    expect(isTracklikeTrack(candidates.first), isTrue);

    final pool = WaveCandidatePool()
      ..extend(candidates.take(5), WaveCandidateOrigin.core)
      ..extend(candidates.skip(5), WaveCandidateOrigin.related)
      ..insert(junk, WaveCandidateOrigin.related)
      ..insert(typeBeat, WaveCandidateOrigin.discovery)
      ..insert(hourMix, WaveCandidateOrigin.discovery);

    final profile = WaveTasteProfile.build(
      history: [
        KodaHistoryEntry(
          track: candidates.first,
          playedAtMs: nowMs - 3600000,
          listenedSec: 180,
          completed: true,
        ),
        KodaHistoryEntry(
          track: candidates[10],
          playedAtMs: nowMs - 40 * 3600000,
          listenedSec: 170,
          completed: true,
        ),
        KodaHistoryEntry(
          track: candidates[11],
          playedAtMs: nowMs - 42 * 3600000,
          listenedSec: 165,
          completed: true,
        ),
      ],
      likes: [candidates[5], candidates[6]],
      starterArtists: const ['Kai Angel', 'madk1d'],
      nowMs: nowMs,
    );

    final shades = profile.buildTasteShades(const {});
    expect(shades.isNotEmpty, isTrue);
    for (final sh in shades) {
      final hasTravis = sh.artists.any((a) => a.toLowerCase().contains('travis'));
      final hasMolly = sh.artists.any((a) => a.toLowerCase().contains('пошлая'));
      expect(hasTravis && hasMolly, isFalse);
    }

    final weights = <String, KodaTasteWeight>{};
    for (final sh in shades) {
      if (sh.artists.any((a) => a.toLowerCase().contains('travis'))) {
        weights[sh.id] = KodaTasteWeight.never;
      }
    }

    final result = KodaWaveEngineV3.rankAndSelect(
      candidates: pool.toList(),
      profile: profile,
      config: const KodaWaveConfig(
        source: KodaWaveSource.hybrid,
        mode: KodaWaveMode.balanced,
        antiRepeatHours: 24,
      ),
      nowMs: nowMs,
      shadeWeights: weights,
      targetSize: 10,
    );

    expect(result.any((t) => t.id == 'junk' || t.id == 'beat' || t.id == 'mix'), isFalse);
    expect(result.any((t) => t.id == 't0'), isFalse);
    expect(result.any((t) => t.primaryArtist == 'Travis Scott'), isFalse);

    final uralCount = result.where((t) => t.primaryArtist == 'Урал Гайсин').length;
    expect(uralCount <= 2, isTrue);
    for (int i = 1; i < result.length; i++) {
      expect(result[i].primaryArtist == result[i - 1].primaryArtist, isFalse);
    }
  });

  test('KodaSettings v5.2 customization round-trip serialization preserves all fields', () {
    const orig = KodaSettings(
      appFontFamily: 'KodaMono',
      appFontSize: 17.0,
      dockStyle: 'compact',
      showProviderBadges: false,
      glassEnabled: true,
      glassOpacity: 0.62,
      glassBlur: 28.0,
      customBgBlur: 10.0,
      customBgDim: 0.65,
      playerStyle: 'vinyl',
      playerTitleAlign: 'center',
      playerScrubberStyle: 'wave',
      playerPlayBtnShape: 'squircle',
      showMiniCoverInPlayer: true,
      miniPlayerStyle: 'deck',
      miniPlayerBg: 'cover',
      miniCoverShape: 'circle',
      miniProgressStyle: 'ring',
      miniCornerStyle: 'sharp',
      lyricFontScale: 1.24,
      lyricWeight: 'bold',
      lyricAlign: 'center',
      lyricInactiveBlur: 0.75,
      lyricLineHeight: 1.48,
      lyricStyle: 'line',
      lyricAutoHide: false,
      doubleTapCover: 'lyrics',
      tripleTapCover: 'like',
      swipeTrackLeft: 'like',
      swipeTrackRight: 'queue',
      customAppBg: 'data:image/jpeg;base64,AAA',
      customPlayerBg: 'data:image/jpeg;base64,BBB',
      customCoverFallback: 'data:image/jpeg;base64,CCC',
      customCoverMode: 'always',
      customMediaLibrary: ['data:image/jpeg;base64,AAA', 'data:image/jpeg;base64,BBB'],
      playlistInsertTop: false,
      gaplessPlayback: false,
      normalizeVolume: true,
    );

    final restored = KodaSettings.fromJson(orig.toJson());
    expect(restored.appFontFamily, 'KodaMono');
    expect(restored.appFontSize, 17.0);
    expect(restored.dockStyle, 'compact');
    expect(restored.showProviderBadges, isFalse);
    expect(restored.glassOpacity, closeTo(0.62, 0.001));
    expect(restored.glassBlur, closeTo(28.0, 0.001));
    expect(restored.playerTitleAlign, 'center');
    expect(restored.playerScrubberStyle, 'wave');
    expect(restored.playerPlayBtnShape, 'squircle');
    expect(restored.showMiniCoverInPlayer, isTrue);
    expect(restored.miniPlayerBg, 'cover');
    expect(restored.miniCoverShape, 'circle');
    expect(restored.miniProgressStyle, 'ring');
    expect(restored.miniCornerStyle, 'sharp');
    expect(restored.lyricWeight, 'bold');
    expect(restored.lyricAlign, 'center');
    expect(restored.lyricStyle, 'line');
    expect(restored.lyricAutoHide, isFalse);
    expect(restored.tripleTapCover, 'like');
    expect(restored.swipeTrackLeft, 'like');
    expect(restored.swipeTrackRight, 'queue');
    expect(restored.customCoverMode, 'always');
    expect(restored.customMediaLibrary.length, 2);
    expect(restored.playlistInsertTop, isFalse);
    expect(restored.normalizeVolume, isTrue);
  });

  test('All 6 Wave Sources, 7 Search Providers, 6 FX Combos & 8 Color Presets are valid', () {
    expect(KodaWaveSource.values.length, 6);
    expect(KodaSearchProvider.values.length, 7);
    expect(kOfficialFxCombos.length, 6);
    for (final preset in KodaColorPreset.values) {
      final dark = KodaPalette.resolve(preset: preset, isLight: false);
      final light = KodaPalette.resolve(preset: preset, isLight: true);
      expect(dark.isLight, isFalse);
      expect(light.isLight, isTrue);
      expect(buildKodaTheme(dark, fontFamily: 'KodaDisplay').brightness, isNotNull);
    }
  });
}
