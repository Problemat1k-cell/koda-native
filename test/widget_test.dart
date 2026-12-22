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
          playedAtMs: nowMs - 3600000, // 1h ago -> inside 24h cooldown
          listenedSec: 180,
          completed: true,
        ),
        KodaHistoryEntry(
          track: candidates[10], // Travis Scott (Global Hip-Hop)
          playedAtMs: nowMs - 40 * 3600000,
          listenedSec: 170,
          completed: true,
        ),
        KodaHistoryEntry(
          track: candidates[11], // Пошлая Молли (RU Indie/Rock)
          playedAtMs: nowMs - 42 * 3600000,
          listenedSec: 165,
          completed: true,
        ),
      ],
      likes: [candidates[5], candidates[6]],
      starterArtists: const ['Kai Angel', 'madk1d'],
      nowMs: nowMs,
    );

    // Semantic Taste Shades must NEVER mash Travis Scott together with Пошлая Молли!
    final shades = profile.buildTasteShades(const {});
    expect(shades.isNotEmpty, isTrue);
    for (final sh in shades) {
      final hasTravis = sh.artists.any((a) => a.toLowerCase().contains('travis'));
      final hasMolly = sh.artists.any((a) => a.toLowerCase().contains('пошлая'));
      expect(hasTravis && hasMolly, isFalse);
    }

    // Mute the global hip-hop shade (Travis Scott)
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

    // Junk, cooldown, and muted shade tracks excluded
    expect(result.any((t) => t.id == 'junk' || t.id == 'beat' || t.id == 'mix'), isFalse);
    expect(result.any((t) => t.id == 't0'), isFalse);
    expect(result.any((t) => t.primaryArtist == 'Travis Scott'), isFalse);

    // Diversity: Урал Гайсин capped at <=2 in Balanced mode & NEVER consecutive!
    final uralCount = result.where((t) => t.primaryArtist == 'Урал Гайсин').length;
    expect(uralCount <= 2, isTrue);
    for (int i = 1; i < result.length; i++) {
      expect(result[i].primaryArtist == result[i - 1].primaryArtist, isFalse);
    }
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
    }
  });
}
