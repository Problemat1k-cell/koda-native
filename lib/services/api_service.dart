import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/track.dart';

class KodaApiService {
  static const String baseUrl = 'https://koda-app-otv7.vercel.app';
  final http.Client _client = http.Client();

  Map<String, String> _headers({String? sessionToken}) {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    if (sessionToken != null && sessionToken.isNotEmpty) {
      h['X-Telegram-Init-Data'] = 'koda_sess:$sessionToken';
    }
    return h;
  }

  Future<void> pingWorker() async {
    try {
      await _client
          .get(Uri.parse('$baseUrl/api/stream?ping=1'))
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  Future<({bool ok, String? token, KodaUserProfile? user, String? error})> exchangeLoginCode(String rawCode) async {
    final code = rawCode.replaceAll(RegExp(r'\D+'), '').trim();
    if (code.length != 6) {
      return (ok: false, token: null, user: null, error: 'Введите ровно 6 цифр из бота');
    }
    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(),
            body: jsonEncode({
              'action': 'exchange_login_code',
              'payload': {'code': code},
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && data is Map && data['ok'] == true && data['session_token'] != null) {
        final userMap = (data['user'] is Map) ? Map<String, dynamic>.from(data['user'] as Map) : <String, dynamic>{};
        return (
          ok: true,
          token: data['session_token'].toString(),
          user: KodaUserProfile.fromJson(userMap),
          error: null,
        );
      }
      final err = (data is Map && data['error'] != null) ? data['error'].toString() : 'Неверный или устаревший код';
      return (ok: false, token: null, user: null, error: err);
    } catch (_) {
      return (ok: false, token: null, user: null, error: 'Нет связи с сервером');
    }
  }

  Future<({KodaUserProfile? profile, List<KodaTrack> likes, List<KodaPlaylist> playlists})?> fetchLibrary(String sessionToken) async {
    if (sessionToken.isEmpty) return null;
    try {
      final resp = await _client
          .get(
            Uri.parse('$baseUrl/api/library?_t=${DateTime.now().millisecondsSinceEpoch}'),
            headers: _headers(sessionToken: sessionToken),
          )
          .timeout(const Duration(seconds: 14));
      if (resp.statusCode != 200) return null;
      final data = jsonDecode(utf8.decode(resp.bodyBytes));
      if (data is! Map) return null;

      KodaUserProfile? prof;
      if (data['profile'] is Map) {
        prof = KodaUserProfile.fromJson(Map<String, dynamic>.from(data['profile'] as Map));
      }

      final likes = <KodaTrack>[];
      if (data['likes'] is List) {
        for (final item in data['likes'] as List) {
          if (item is Map) {
            likes.add(KodaTrack.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }

      final pls = <KodaPlaylist>[];
      if (data['playlists'] is List) {
        for (final item in data['playlists'] as List) {
          if (item is Map) {
            pls.add(KodaPlaylist.fromJson(Map<String, dynamic>.from(item)));
          }
        }
      }
      return (profile: prof, likes: likes, playlists: pls);
    } catch (_) {
      return null;
    }
  }

  Future<void> syncLike(String sessionToken, KodaTrack track, bool liked) async {
    if (sessionToken.isEmpty) return;
    try {
      await _client
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({
              'action': 'toggle_like',
              'payload': {
                'track_key': track.trackKey,
                'track_data': track.toJson(),
                'liked': liked,
              },
            }),
          )
          .timeout(const Duration(seconds: 8));
    } catch (_) {}
  }

  Future<List<KodaTrack>> fetchWave({
    String mood = '',
    List<String> seedArtists = const [],
    List<String> excludeKeys = const [],
    int limit = 22,
  }) async {
    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl/api/import'),
            headers: _headers(),
            body: jsonEncode({
              'action': 'wave',
              'mode': 'wave',
              'mood': mood,
              'scene': 'Всё',
              'lang': 'Любой',
              'era': 'Любая',
              'no_ai_tracks': true,
              'use_likes': true,
              'seed_artists': seedArtists.take(8).toList(),
              'exclude_keys': excludeKeys.take(120).toList(),
              'limit': limit,
            }),
          )
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return [];
      final data = jsonDecode(utf8.decode(resp.bodyBytes));
      if (data is Map && data['ok'] == true && data['tracks'] is List) {
        return (data['tracks'] as List)
            .whereType<Map>()
            .map((m) => KodaTrack.fromJson(Map<String, dynamic>.from(m)))
            .toList();
      }
    } catch (_) {}
    return [];
  }

  Future<Map<String, String>> fetchArtistCovers(List<String> names) async {
    if (names.isEmpty) return {};
    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl/api/import'),
            headers: _headers(),
            body: jsonEncode({
              'action': 'artist_covers',
              'names': names.take(16).toList(),
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode != 200) return {};
      final data = jsonDecode(utf8.decode(resp.bodyBytes));
      final out = <String, String>{};
      if (data is Map && data['ok'] == true && data['covers'] is Map) {
        (data['covers'] as Map).forEach((k, v) {
          if (v is Map && v['picture'] != null && v['picture'].toString().isNotEmpty) {
            out[k.toString().toLowerCase()] = v['picture'].toString();
          }
        });
      }
      return out;
    } catch (_) {
      return {};
    }
  }

  Future<({KodaArtist? artist, List<KodaTrack> tracks})> fetchArtistDiscography(String artistName) async {
    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl/api/import'),
            headers: _headers(),
            body: jsonEncode({
              'action': 'artist_full',
              'artist': artistName,
            }),
          )
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode == 200) {
        final data = jsonDecode(utf8.decode(resp.bodyBytes));
        if (data is Map && data['ok'] == true) {
          final seen = <String>{};
          final tracks = <KodaTrack>[];
          for (final field in ['popularTracks', 'allTracks']) {
            if (data[field] is List) {
              for (final item in data[field] as List) {
                if (item is Map) {
                  final t = KodaTrack.fromJson(Map<String, dynamic>.from(item));
                  if (seen.add(t.trackKey)) tracks.add(t);
                }
              }
            }
          }
          final aMap = data['artist'] is Map ? Map<String, dynamic>.from(data['artist'] as Map) : null;
          final art = aMap != null
              ? KodaArtist(
                  name: (aMap['name'] ?? artistName).toString(),
                  picture: (aMap['cover'] ?? '').toString(),
                  fans: (aMap['likesCount'] is num) ? (aMap['likesCount'] as num).toInt() : 0,
                )
              : null;
          return (artist: art, tracks: tracks);
        }
      }
    } catch (_) {}
    final fb = await smartSearch(artistName);
    return (artist: fb.artists.isNotEmpty ? fb.artists.first : null, tracks: fb.tracks);
  }

  static const Map<String, String> _enToRu = {
    'q': 'й', 'w': 'ц', 'e': 'у', 'r': 'к', 't': 'е', 'y': 'н', 'u': 'г', 'i': 'ш', 'o': 'щ', 'p': 'з', '[': 'х', ']': 'ъ',
    'a': 'ф', 's': 'ы', 'd': 'в', 'f': 'а', 'g': 'п', 'h': 'р', 'j': 'о', 'k': 'л', 'l': 'д', ';': 'ж', "'": 'э',
    'z': 'я', 'x': 'ч', 'c': 'с', 'v': 'м', 'b': 'и', 'n': 'т', 'm': 'ь', ',': 'б', '.': 'ю', '`': 'ё',
  };

  static final Map<String, String> _ruToEn = {
    for (final e in _enToRu.entries) e.value: e.key,
  };

  static String flipLayout(String raw) {
    final s = raw.trim();
    if (s.isEmpty) return '';
    final cyr = RegExp(r'[а-яё]', caseSensitive: false).allMatches(s).length;
    final lat = RegExp(r'[a-z]', caseSensitive: false).allMatches(s).length;
    if (cyr > lat) {
      return s.split('').map((c) => _ruToEn[c.toLowerCase()] ?? c).join();
    }
    if (lat > cyr) {
      return s.split('').map((c) => _enToRu[c.toLowerCase()] ?? c).join();
    }
    return '';
  }

  Future<KodaSearchResult> smartSearch(String query) async {
    final q = query.trim();
    if (q.isEmpty) return const KodaSearchResult();

    final tracks = <KodaTrack>[];
    final seenT = <String>{};
    final artists = <KodaArtist>[];
    final seenA = <String>{};
    String altQ = flipLayout(q);

    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl/api/import'),
            headers: _headers(),
            body: jsonEncode({
              'action': 'smart_search',
              'query': q,
            }),
          )
          .timeout(const Duration(seconds: 7));
      if (resp.statusCode == 200) {
        final data = jsonDecode(utf8.decode(resp.bodyBytes));
        if (data is Map && data['ok'] == true) {
          if (data['altQuery'] != null && data['altQuery'].toString().isNotEmpty) {
            altQ = data['altQuery'].toString();
          }
          if (data['artists'] is List) {
            for (final a in data['artists'] as List) {
              if (a is Map && a['name'] != null) {
                final name = a['name'].toString().trim();
                if (name.isNotEmpty && seenA.add(name.toLowerCase())) {
                  artists.add(KodaArtist(
                    name: name,
                    picture: (a['picture'] ?? '').toString(),
                    fans: (a['fans'] is num) ? (a['fans'] as num).toInt() : 0,
                  ));
                }
              }
            }
          }
          if (data['tracks'] is List) {
            for (final item in data['tracks'] as List) {
              if (item is Map) {
                final t = KodaTrack.fromJson(Map<String, dynamic>.from(item));
                if (seenT.add(t.trackKey)) tracks.add(t);
              }
            }
          }
        }
      }
    } catch (_) {}

    if (tracks.length < 8) {
      try {
        final qEnc = Uri.encodeQueryComponent(q);
        final dzResp = await _client
            .get(Uri.parse('https://api.deezer.com/search?q=$qEnc&limit=12'))
            .timeout(const Duration(seconds: 5));
        if (dzResp.statusCode == 200) {
          final dz = jsonDecode(utf8.decode(dzResp.bodyBytes));
          if (dz is Map && dz['data'] is List) {
            for (final d in dz['data'] as List) {
              if (d is Map && d['title'] != null) {
                final artObj = d['artist'] is Map ? d['artist'] as Map : null;
                final albObj = d['album'] is Map ? d['album'] as Map : null;
                final artName = (artObj?['name'] ?? 'Unknown').toString();
                final dur = (d['duration'] is num) ? (d['duration'] as num).round() : 180;
                final t = KodaTrack(
                  id: 'dz_${d['id']}',
                  title: KodaTrack.cleanTitle(d['title'].toString()),
                  artist: artName,
                  artists: KodaTrack.splitArtists(artName),
                  album: (albObj?['title'] ?? '').toString(),
                  cover: (albObj?['cover_big'] ?? albObj?['cover_medium'] ?? '').toString(),
                  duration: dur,
                  catalogDuration: dur,
                );
                if (seenT.add(t.trackKey)) tracks.add(t);
              }
            }
          }
        }
      } catch (_) {}
    }

    return KodaSearchResult(
      tracks: tracks.take(24).toList(),
      artists: artists.take(8).toList(),
      altQuery: altQ.toLowerCase() == q.toLowerCase() ? '' : altQ,
    );
  }

  Future<KodaStreamInfo?> resolveStream(
    KodaTrack track, {
    bool refresh = false,
    bool forceCache = false,
  }) async {
    if (track.directAudioUrl != null && track.directAudioUrl!.isNotEmpty) {
      return KodaStreamInfo(
        url: track.directAudioUrl!,
        permanent: true,
        duration: track.duration,
        source: 'direct',
      );
    }

    final supportsHls = Platform.isIOS || Platform.isMacOS;
    final expDur = track.catalogDuration ?? track.duration;

    for (int attempt = 0; attempt < 2; attempt++) {
      try {
        final resp = await _client
            .post(
              Uri.parse('$baseUrl/api/stream'),
              headers: _headers(),
              body: jsonEncode({
                'track_key': track.trackKey,
                'artist': track.primaryArtist,
                'full_artist': track.artistsDisplay,
                'title': KodaTrack.cleanTitle(track.title),
                'album': track.album,
                if (expDur > 20) 'duration': expDur,
                if (expDur > 20) 'expected_duration': expDur,
                'supports_hls': supportsHls && !forceCache,
                'force_cache': forceCache,
                'refresh': refresh,
                'priority': true,
                'uncensored': true,
              }),
            )
            .timeout(Duration(seconds: forceCache ? 28 : 16));

        if (resp.statusCode == 200) {
          final data = jsonDecode(utf8.decode(resp.bodyBytes));
          if (data is Map && data['url'] != null && data['url'].toString().isNotEmpty) {
            return KodaStreamInfo(
              url: data['url'].toString(),
              permanent: data['permanent'] == true,
              duration: (data['duration'] is num) ? (data['duration'] as num).round() : track.duration,
              source: (data['source'] ?? '').toString(),
            );
          }
        }
      } catch (_) {}
      if (attempt == 0) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
    }
    return null;
  }
}
