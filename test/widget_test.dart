import 'package:flutter_test/flutter_test.dart';
import 'package:koda_native/core/theme/koda_theme.dart';
import 'package:koda_native/data/models/koda_models.dart';
import 'package:koda_native/data/wave/wave_engine.dart';

void main() {
  test('Wave Engine 2.0 filters junk, enforces cooldown & artist streak', () {
    final nowMs = 2000000000000;
    final goodTracks = List.generate(
      12,
      (i) => KodaTrack(
        id: 't_$i',
        title: 'Track $i',
        artist: i < 4 ? 'RepeatArtist' : 'Artist $i',
        duration: 195,
      ),
    );
    final junkTrack = const KodaTrack(
      id: 'junk',
      title: 'Some Song (Official Video)',
      artist: 'Artist X',
      duration: 180,
    );
    expect(isTracklikeTrack(junkTrack), isFalse);
    expect(isTracklikeTrack(goodTracks.first), isTrue);

    final pool = WaveCandidatePool()
      ..extend(goodTracks, WaveCandidateOrigin.related)
      ..insert(junkTrack, WaveCandidateOrigin.explore);

    final profile = WaveTasteProfile.build(
      history: [
        KodaHistoryEntry(
          track: goodTracks.first,
          playedAtMs: nowMs - 3600000, // 1 hour ago -> inside 24h cooldown
          completed: true,
        ),
      ],
      likes: const [],
      nowMs: nowMs,
    );

    final result = KodaWaveEngine.rankAndSelect(
      candidates: pool.toList(),
      profile: profile,
      config: const KodaWaveConfig(maxArtistStreak: 2, antiRepeatHours: 24),
      nowMs: nowMs,
      targetSize: 10,
    );

    expect(result.any((t) => t.id == 'junk'), isFalse);
    expect(result.any((t) => t.id == 't_0'), isFalse);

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

  test('All 8 KODA color presets resolve cleanly for light and dark modes', () {
    for (final preset in KodaColorPreset.values) {
      final dark = KodaPalette.resolve(preset: preset, isLight: false);
      final light = KodaPalette.resolve(preset: preset, isLight: true);
      expect(dark.isLight, isFalse);
      expect(light.isLight, isTrue);
    }
  });
}
