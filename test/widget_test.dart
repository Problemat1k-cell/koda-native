import 'package:flutter_test/flutter_test.dart';
import 'package:koda_native/core/theme/koda_theme.dart';
import 'package:koda_native/data/models/koda_models.dart';
import 'package:koda_native/data/wave/wave_engine_v3.dart';

void main() {
  test('Wave Engine 3.0 filters junk, enforces cooldown, streak & Taste Shades mute', () {
    const nowMs = 2000000000000;
    final candidates = <KodaTrack>[
      const KodaTrack(id: 't0', title: 'Played Recently', artist: 'Kai Angel', duration: 185, provider: 'soundcloud'),
      const KodaTrack(id: 't1', title: 'Muted Track', artist: 'MutedArtist', duration: 190, provider: 'vk'),
      const KodaTrack(id: 't2', title: 'Streak One', artist: 'madk1d', duration: 175, provider: 'vk'),
      const KodaTrack(id: 't3', title: 'Streak Two', artist: 'madk1d', duration: 182, provider: 'youtube'),
      const KodaTrack(id: 't4', title: 'Streak Three', artist: 'madk1d', duration: 195, provider: 'soundcloud'),
      const KodaTrack(id: 't5', title: 'Discovery Alpha', artist: '9mice', duration: 204, provider: 'soundcloud'),
      const KodaTrack(id: 't6', title: 'Discovery Beta', artist: 'FORTUNA 812', duration: 168, provider: 'vk'),
      const KodaTrack(id: 't7', title: 'Discovery Gamma', artist: 'CUPSIZE', duration: 210, provider: 'youtube'),
      const KodaTrack(id: 't8', title: 'Discovery Delta', artist: 'SALUKI', duration: 224, provider: 'yandex'),
      const KodaTrack(id: 't9', title: 'Discovery Epsilon', artist: 'ANIKV', duration: 192, provider: 'deezer'),
    ];
    const junk = KodaTrack(
      id: 'junk',
      title: 'Some Song (Official Video)',
      artist: 'Random Artist',
      duration: 180,
    );
    const typeBeat = KodaTrack(
      id: 'beat',
      title: 'Opium Type Beat 2026',
      artist: 'Prod X',
      duration: 150,
    );
    expect(isTracklikeTrack(junk), isFalse);
    expect(isTracklikeTrack(typeBeat), isFalse);
    expect(isTracklikeTrack(candidates.first), isTrue);

    final pool = WaveCandidatePool()
      ..extend(candidates.take(5), WaveCandidateOrigin.core)
      ..extend(candidates.skip(5), WaveCandidateOrigin.discovery)
      ..insert(junk, WaveCandidateOrigin.related)
      ..insert(typeBeat, WaveCandidateOrigin.discovery);

    final profile = WaveTasteProfile.build(
      history: [
        KodaHistoryEntry(
          track: candidates.first,
          playedAtMs: nowMs - 3600000, // 1h ago -> in 24h cooldown
          listenedSec: 180,
          completed: true,
        ),
        KodaHistoryEntry(
          track: candidates[1],
          playedAtMs: nowMs - 40 * 3600000,
          listenedSec: 170,
          completed: true,
        ),
      ],
      likes: [candidates[2]],
      starterArtists: const ['Kai Angel', 'madk1d', 'MutedArtist'],
      nowMs: nowMs,
    );

    final shades = profile.buildTasteShades(const {});
    expect(shades.isNotEmpty, isTrue);

    // Mute the shade containing MutedArtist
    final weights = <String, KodaTasteWeight>{};
    for (final sh in shades) {
      if (sh.artists.any((a) => a.toLowerCase() == 'mutedartist')) {
        weights[sh.id] = KodaTasteWeight.never;
      }
    }

    final result = KodaWaveEngineV3.rankAndSelect(
      candidates: pool.toList(),
      profile: profile,
      config: const KodaWaveConfig(
        source: KodaWaveSource.hybrid,
        maxArtistStreak: 2,
        antiRepeatHours: 24,
      ),
      nowMs: nowMs,
      shadeWeights: weights,
      targetSize: 10,
    );

    expect(result.any((t) => t.id == 'junk' || t.id == 'beat'), isFalse);
    expect(result.any((t) => t.id == 't0'), isFalse);
    expect(result.any((t) => t.primaryArtist == 'MutedArtist'), isFalse);

    int streak = 1;
    for (int i = 1; i < result.length; i++) {
      if (result[i].primaryArtist == result[i - 1].primaryArtist) {
        streak++;
      } else {
        streak = 1;
      }
      expect(streak <= 2, isTrue);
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
