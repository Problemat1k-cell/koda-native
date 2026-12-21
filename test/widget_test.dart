import 'package:flutter_test/flutter_test.dart';
import 'package:koda_native/core/theme.dart';
import 'package:koda_native/models/track.dart';
import 'package:koda_native/services/api_service.dart';

void main() {
  test('KodaTrack trackKey and title cleanup', () {
    const t = KodaTrack(
      id: '1',
      title: 'До неба (Explicit)',
      artist: 'Овсянкин',
      artists: ['Овсянкин'],
      duration: 122,
    );
    expect(KodaTrack.cleanTitle(t.title), 'До неба');
    expect(t.trackKey, 'овсянкин__донеба');
  });

  test('Smart RU/EN keyboard layout flip', () {
    expect(KodaApiService.flipLayout('ьфвл1в'), 'madk1d');
    expect(KodaApiService.flipLayout('crhbgnjybn'), 'скриптонит');
  });

  test('Duration & Russian plural formatting', () {
    expect(formatDurationSec(122), '2:02');
    expect(pluralTracksRu(1), '1 трек');
    expect(pluralTracksRu(3), '3 трека');
    expect(pluralTracksRu(11), '11 треков');
  });
}
