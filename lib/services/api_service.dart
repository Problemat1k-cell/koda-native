import 'dart:convert';
import 'dart:io';
import 'dart:math';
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

  // ==================== AUTH & CLOUD SYNC ====================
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

  Future<({KodaUserProfile? profile, KodaSettings? settings, List<KodaTrack> likes, List<KodaPlaylist> playlists})?> fetchLibrary(String sessionToken) async {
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
      KodaSettings? sets;
      if (data['profile'] is Map) {
        final pMap = Map<String, dynamic>.from(data['profile'] as Map);
        prof = KodaUserProfile.fromJson(pMap);
        if (pMap['settings'] is Map) {
          sets = KodaSettings.fromJson(Map<String, dynamic>.from(pMap['settings'] as Map));
        }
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
      return (profile: prof, settings: sets, likes: likes, playlists: pls);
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

  Future<bool> saveProfile(String sessionToken, KodaUserProfile p) async {
    if (sessionToken.isEmpty) return false;
    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({
              'action': 'save_profile',
              'payload': {
                'display_name': p.displayName,
                'username': p.username,
                'bio': p.bio,
                'avatar_url': p.avatarUrl,
                'banner_theme': p.bannerTheme,
                'banner_url': p.bannerUrl,
              },
            }),
          )
          .timeout(const Duration(seconds: 10));
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<void> saveSettings(String sessionToken, KodaSettings s) async {
    if (sessionToken.isEmpty) return;
    try {
      await _client
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({
              'action': 'save_settings',
              'payload': {'settings': s.toJson()},
            }),
          )
          .timeout(const Duration(seconds: 8));
    } catch (_) {}
  }

  // ==================== DEEZER DIRECT FALLBACK ====================
  Future<List<KodaTrack>> searchDeezerTracks(String query, {int limit = 8}) async {
    try {
      final qEnc = Uri.encodeQueryComponent(query.trim());
      final resp = await _client
          .get(Uri.parse('https://api.deezer.com/search?q=$qEnc&limit=$limit'))
          .timeout(const Duration(seconds: 6));
      if (resp.statusCode != 200) return [];
      final dz = jsonDecode(utf8.decode(resp.bodyBytes));
      if (dz is! Map || dz['data'] is! List) return [];
      final out = <KodaTrack>[];
      final seen = <String>{};
      for (final d in dz['data'] as List) {
        if (d is Map && d['title'] != null) {
          final artObj = d['artist'] is Map ? d['artist'] as Map : null;
          final albObj = d['album'] is Map ? d['album'] as Map : null;
          final artName = (artObj?['name'] ?? 'Unknown').toString();
          final dur = (d['duration'] is num) ? (d['duration'] as num).round() : 180;
          final cov = (albObj?['cover_big'] ?? albObj?['cover_xl'] ?? albObj?['cover_medium'] ?? '').toString();
          final t = KodaTrack(
            id: 'dz_${d['id']}',
            title: KodaTrack.cleanTitle(d['title'].toString()),
            artist: artName,
            artists: KodaTrack.splitArtists(artName),
            album: (albObj?['title'] ?? '').toString(),
            cover: cov,
            duration: dur,
            catalogDuration: dur,
          );
          if (seen.add(t.trackKey)) out.add(t);
        }
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  static const Map<String, List<String>> _moodFallbackSeeds = {
    '': ['Скриптонит', 'SALUKI', 'ANIKV', 'Macan', 'Kai Angel', 'The Weeknd'],
    'phonk': ['DVRST', 'Kordhell', 'LXST CXNTURY', 'INTERWORLD', 'Hensonn', 'Pharmacist'],
    'night': ['Скриптонит', 'SALUKI', 'ANIKV', 'Miyagi', 'The Weeknd', 'Markul'],
    'drive': ['Macan', 'OG Buda', 'Big Baby Tape', 'Travis Scott', 'Playboi Carti', 'Kizaru'],
    'under': ['Kai Angel', '9mice', 'Friendly Thug 52 NGG', 'madk1d', 'ALBLAK 52', 'Yeat'],
    'sad': ['Три дня дождя', 'Pyrokinesis', 'Монеточка', 'Joji', 'Lana Del Rey', 'Billie Eilish'],
    'chill': ['ANIKV', 'Feduk', 'Сироткин', 'Frank Ocean', 'Daniel Caesar', 'Kali Uchis'],
    'energy': ['Баста', 'Хаски', 'Zivert', 'Kendrick Lamar', 'Fred again', 'SQWOZ BAB'],
  };

  // ==================== WAVE & COLLECTIONS ====================
  Future<({List<KodaTrack> tracks, bool networkError})> fetchWave({
    String mood = '',
    List<String> seedArtists = const [],
    List<String> excludeKeys = const [],
    int limit = 22,
  }) async {
    bool serverOk = false;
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
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        serverOk = true;
        final data = jsonDecode(utf8.decode(resp.bodyBytes));
        if (data is Map && data['ok'] == true && data['tracks'] is List) {
          final list = (data['tracks'] as List)
              .whereType<Map>()
              .map((m) => KodaTrack.fromJson(Map<String, dynamic>.from(m)))
              .where((t) => t.title.isNotEmpty)
              .toList();
          if (list.length >= 6) {
            return (tracks: list, networkError: false);
          }
        }
      }
    } catch (_) {}

    // Guaranteed Deezer multi-artist fallback -> ALWAYS crisp HD covers & zero false offline!
    final baseSeeds = List<String>.of(_moodFallbackSeeds[mood] ?? _moodFallbackSeeds['']!);
    if (mood.isEmpty && seedArtists.isNotEmpty) {
      baseSeeds.insertAll(0, seedArtists.take(3));
    }
    final picked = baseSeeds.toSet().toList()..shuffle(Random());
    final queries = picked.take(5).toList();
    final batches = await Future.wait(queries.map((q) => searchDeezerTracks(q, limit: 5)));
    final exclSet = excludeKeys.toSet();
    final seen = <String>{};
    final merged = <KodaTrack>[];

    for (int round = 0; round < 5 && merged.length < limit; round++) {
      for (final b in batches) {
        if (round < b.length) {
          final t = b[round];
          if (t.cover.isNotEmpty && !exclSet.contains(t.trackKey) && seen.add(t.trackKey)) {
            merged.add(t);
          }
        }
      }
    }
    return (tracks: merged, networkError: !serverOk && merged.isEmpty);
  }

  Future<List<KodaTrack>> fetchCollectionTracks(List<String> queries) async {
    final batches = await Future.wait(queries.take(4).map((q) => searchDeezerTracks(q, limit: 5)));
    final seen = <String>{};
    final out = <KodaTrack>[];
    for (int r = 0; r < 5; r++) {
      for (final b in batches) {
        if (r < b.length && seen.add(b[r].trackKey)) {
          out.add(b[r]);
        }
      }
    }
    return out;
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
          if (tracks.isNotEmpty) return (artist: art, tracks: tracks);
        }
      }
    } catch (_) {}
    final fb = await smartSearch(artistName);
    return (artist: fb.artists.isNotEmpty ? fb.artists.first : null, tracks: fb.tracks);
  }

  // ==================== SYNCED LYRICS (LRCLIB) ====================
  Future<KodaLyricsResult> fetchLyrics(KodaTrack track) async {
    try {
      final tEnc = Uri.encodeQueryComponent(KodaTrack.cleanTitle(track.title));
      final aEnc = Uri.encodeQueryComponent(track.primaryArtist);
      final resp = await _client
          .get(Uri.parse('https://lrclib.net/api/search?track_name=$tEnc&artist_name=$aEnc'))
          .timeout(const Duration(seconds: 7));
      if (resp.statusCode != 200) return const KodaLyricsResult();
      final data = jsonDecode(utf8.decode(resp.bodyBytes));
      if (data is! List || data.isEmpty) return const KodaLyricsResult();

      Map? syncedMatch;
      Map? plainMatch;
      for (final item in data) {
        if (item is Map) {
          if (syncedMatch == null && item['syncedLyrics'] is String && (item['syncedLyrics'] as String).trim().isNotEmpty) {
            syncedMatch = item;
          }
          if (plainMatch == null && item['plainLyrics'] is String && (item['plainLyrics'] as String).trim().isNotEmpty) {
            plainMatch = item;
          }
        }
      }

      if (syncedMatch != null) {
        final lines = <KodaLyricLine>[];
        final re = RegExp(r'\[(\d+):(\d+(?:\.\d+)?)\]\s*(.*)');
        for (final raw in (syncedMatch['syncedLyrics'] as String).split('\n')) {
          final m = re.firstMatch(raw);
          if (m != null) {
            final txt = (m.group(3) ?? '').trim();
            if (txt.isEmpty) continue;
            final min = int.tryParse(m.group(1) ?? '0') ?? 0;
            final sec = double.tryParse(m.group(2) ?? '0') ?? 0;
            lines.add(KodaLyricLine(Duration(milliseconds: ((min * 60 + sec) * 1000).round()), txt));
          }
        }
        if (lines.isNotEmpty) return KodaLyricsResult(lines: lines, synced: true);
      }

      if (plainMatch != null) {
        final lines = (plainMatch['plainLyrics'] as String)
            .split('\n')
            .map((e) => e.trim())
            .where((e) => e.isNotEmpty)
            .map((e) => KodaLyricLine(Duration.zero, e))
            .toList();
        return KodaLyricsResult(lines: lines, synced: false);
      }
    } catch (_) {}
    return const KodaLyricsResult();
  }

  // ==================== SMART RU/EN SEARCH ====================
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
      final dz = await searchDeezerTracks(q, limit: 12);
      for (final t in dz) {
        if (seenT.add(t.trackKey)) tracks.add(t);
      }
    }

    return KodaSearchResult(
      tracks: tracks.take(24).toList(),
      artists: artists.take(8).toList(),
      altQuery: altQ.toLowerCase() == q.toLowerCase() ? '' : altQ,
    );
  }

  // ==================== AUDIO STREAM RESOLVER ====================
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
