import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/koda_models.dart';

class KodaApiClient {
  static const String baseUrl = 'https://koda-app-otv7.vercel.app';
  final http.Client _http = http.Client();

  static final Map<String, String> _coverCache = {};
  static final Map<String, Future<String?>> _coverInFlight = {};

  static void seedCoverCache(Map<String, String> map) => _coverCache.addAll(map);
  static Map<String, String> exportCoverCache() => Map<String, String>.from(_coverCache);
  static String? cachedCover(String artist, String title) =>
      _coverCache['${artist.trim().toLowerCase()}__${title.trim().toLowerCase()}'];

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
      await _http.get(Uri.parse('$baseUrl/api/stream?ping=1')).timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  // ==================== STREAM RESOLVER (WITH LIVE АНТИБЛЮР!) ====================
  Future<KodaStreamInfo?> resolveStream(
    KodaTrack track, {
    bool uncensored = true,
    bool refresh = false,
    bool forceCache = false,
    String quality = 'high',
  }) async {
    if (track.directAudioUrl != null && track.directAudioUrl!.isNotEmpty) {
      return KodaStreamInfo(
        url: track.directAudioUrl!,
        permanent: true,
        duration: track.duration,
        source: 'direct',
        uncensored: uncensored,
      );
    }

    final supportsHls = Platform.isIOS || Platform.isMacOS;
    final expDur = track.catalogDuration ?? track.duration;

    for (int attempt = 0; attempt < 2; attempt++) {
      try {
        final resp = await _http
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
                'refresh': refresh || attempt > 0,
                'priority': true,
                'uncensored': uncensored,
                'quality': quality,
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
              source: (data['source'] ?? 'stream').toString(),
              uncensored: uncensored,
            );
          }
        }
      } catch (_) {}
    }
    return null;
  }

  // ==================== WAVE CANDIDATE HARVESTERS ====================
  Future<({List<KodaTrack> tracks, bool networkError})> fetchServerWaveCandidates({
    required KodaWaveConfig config,
    String mode = 'wave',
    List<String> seedArtists = const [],
    List<String> likedYmIds = const [],
    List<String> likedQueries = const [],
    List<String> dislikedArtists = const [],
    double? langRatioRu,
    List<String> excludeKeys = const [],
    List<String> excludeTitles = const [],
    int limit = 28,
  }) async {
    try {
      final sc = config.scenario;
      final langLabel = config.languageRotation.length == 1
          ? (config.languageRotation.first == 'ru' ? 'Русский' : 'Иностранный')
          : 'Любой';
      final sceneLabel = config.languageRotation.length == 1
          ? (config.languageRotation.first == 'ru' ? 'RU' : 'Global')
          : 'Всё';
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/import'),
            headers: _headers(),
            body: jsonEncode({
              'action': 'wave',
              'mode': mode,
              'mood': mode == 'likes' ? '' : sc.serverMood,
              'activity': mode == 'likes' ? '' : sc.serverActivity,
              'scene': mode == 'likes' ? 'Всё' : sceneLabel,
              'lang': mode == 'likes' ? 'Любой' : langLabel,
              'era': mode == 'likes' ? 'Любая' : config.era,
              'genres': mode == 'likes' ? const [] : config.genres,
              'no_ai_tracks': config.noAiTracks,
              'vocal_only': config.vocalOnly,
              'no_repeat': true,
              'use_likes': config.useLikes,
              'discovery': (config.novelty * 100).round(),
              'seed_artists': seedArtists.take(8).toList(),
              'liked_ym_ids': likedYmIds.take(8).toList(),
              'liked_queries': likedQueries.take(6).toList(),
              'disliked_artists': dislikedArtists.take(60).toList(),
              if (langRatioRu != null) 'lang_ratio_ru': langRatioRu,
              'exclude_keys': excludeKeys.take(140).toList(),
              'exclude_titles': excludeTitles.take(140).toList(),
              'limit': limit,
            }),
          )
          .timeout(const Duration(seconds: 14));

      if (resp.statusCode == 200) {
        final data = jsonDecode(utf8.decode(resp.bodyBytes));
        if (data is Map && data['ok'] == true && data['tracks'] is List) {
          final tracks = (data['tracks'] as List)
              .whereType<Map>()
              .map((m) => KodaTrack.fromJson(Map<String, dynamic>.from(m)))
              .where((t) => t.title.isNotEmpty)
              .toList();
          return (tracks: tracks, networkError: false);
        }
      }
      return (tracks: const <KodaTrack>[], networkError: false);
    } catch (_) {
      return (tracks: const <KodaTrack>[], networkError: true);
    }
  }

  /// «Вкус по треку» (Dotify / Noverplay Track Radio): harvests similar tracks around a single seed!
  Future<List<KodaTrack>> fetchSeedTrackCandidates(KodaTrack seed) async {
    final res = await Future.wait([
      fetchServerWaveCandidates(
        config: const KodaWaveConfig(mode: KodaWaveMode.radio, novelty: 0.45),
        seedArtists: [seed.primaryArtist, ...seed.artists],
        likedYmIds: [if (seed.ymId != null && seed.ymId!.isNotEmpty) seed.ymId!],
        likedQueries: ['${seed.primaryArtist} - ${KodaTrack.cleanTitle(seed.title)}'],
        excludeKeys: [seed.trackKey],
        limit: 26,
      ),
      searchItunesTracks(seed.primaryArtist, limit: 8),
    ]);
    final out = <KodaTrack>[];
    final seen = <String>{seed.trackKey};
    for (final t in (res[0] as ({List<KodaTrack> tracks, bool networkError})).tracks) {
      if (seen.add(t.trackKey)) out.add(t);
    }
    for (final t in (res[1] as List<KodaTrack>)) {
      if (seen.add(t.trackKey)) out.add(t);
    }
    return out;
  }

  // ==================== MULTI-PROVIDER SEARCH & CHARTS ====================
  Future<KodaSearchResult> search(String query, {KodaSearchProvider provider = KodaSearchProvider.auto}) async {
    final q = query.trim();
    if (q.isEmpty) return const KodaSearchResult();

    if (provider == KodaSearchProvider.itunes) {
      final list = await searchItunesTracks(q, limit: 20);
      return KodaSearchResult(tracks: list);
    }
    if (provider == KodaSearchProvider.deezer) {
      final list = await searchDeezerTracks(q, limit: 20);
      return KodaSearchResult(tracks: list);
    }

    final tracks = <KodaTrack>[];
    final seenT = <String>{};
    final artists = <KodaArtist>[];
    final seenA = <String>{};
    final albums = <KodaAlbum>[];
    final seenAlb = <String>{};
    String altQ = '';

    // 1. Primary Yandex Smart Search via KODA Server
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/import'),
            headers: _headers(),
            body: jsonEncode({'action': 'smart_search', 'query': q}),
          )
          .timeout(const Duration(seconds: 7));
      if (resp.statusCode == 200) {
        final data = jsonDecode(utf8.decode(resp.bodyBytes));
        if (data is Map && data['ok'] == true) {
          if (data['altQuery'] != null) altQ = data['altQuery'].toString().trim();
          if (data['artists'] is List) {
            for (final a in data['artists'] as List) {
              if (a is Map && a['name'] != null) {
                final item = KodaArtist.fromJson(Map<String, dynamic>.from(a));
                if (item.name.isNotEmpty && seenA.add(item.name.toLowerCase())) artists.add(item);
              }
            }
          }
          if (data['albums'] is List) {
            for (final alb in data['albums'] as List) {
              if (alb is Map && alb['title'] != null) {
                final item = KodaAlbum.fromJson(Map<String, dynamic>.from(alb));
                if (item.title.isNotEmpty && seenAlb.add(item.title.toLowerCase())) albums.add(item);
              }
            }
          }
          if (data['tracks'] is List) {
            for (final t in data['tracks'] as List) {
              if (t is Map) {
                final item = KodaTrack.fromJson(Map<String, dynamic>.from(t));
                if (item.title.isNotEmpty && seenT.add(item.trackKey)) tracks.add(item);
              }
            }
          }
        }
      }
    } catch (_) {}

    // 2. If Auto mode and sparse results, enrich from fast Apple iTunes CDN
    if (provider == KodaSearchProvider.auto && tracks.length < 10) {
      final it = await searchItunesTracks(q, limit: 12);
      for (final t in it) {
        if (seenT.add(t.trackKey)) tracks.add(t);
      }
    }

    return KodaSearchResult(tracks: tracks, artists: artists, albums: albums, altQuery: altQ);
  }

  Future<List<KodaTrack>> searchItunesTracks(String query, {int limit = 10, String country = 'RU'}) async {
    try {
      final qEnc = Uri.encodeQueryComponent(query.trim());
      final resp = await _http
          .get(Uri.parse('https://itunes.apple.com/search?term=$qEnc&entity=song&limit=$limit&country=$country'))
          .timeout(const Duration(seconds: 5));
      if (resp.statusCode != 200) return [];
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (d is! Map || d['results'] is! List) return [];
      final out = <KodaTrack>[];
      final seen = <String>{};
      for (final item in d['results'] as List) {
        if (item is Map && item['trackName'] != null && item['artistName'] != null) {
          final art = item['artistName'].toString();
          final rawCov = (item['artworkUrl100'] ?? '').toString();
          final cov = rawCov.startsWith('http') ? rawCov.replaceAll('100x100bb', '600x600bb') : '';
          final dur = ((item['trackTimeMillis'] is num ? (item['trackTimeMillis'] as num).toDouble() : 180000) / 1000).round();
          final t = KodaTrack(
            id: 'it_${item['trackId']}',
            title: KodaTrack.cleanTitle(item['trackName'].toString()),
            artist: art,
            artists: KodaTrack.splitArtists(art),
            album: (item['collectionName'] ?? '').toString(),
            cover: cov,
            duration: dur,
            catalogDuration: dur,
            genre: (item['primaryGenreName'] ?? '').toString(),
            explicit: item['trackExplicitness'] == 'explicit',
            provider: 'itunes',
          );
          if (seen.add(t.trackKey)) out.add(t);
        }
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  Future<List<KodaTrack>> searchDeezerTracks(String query, {int limit = 12}) async {
    try {
      final qEnc = Uri.encodeQueryComponent(query.trim());
      final resp = await _http
          .get(Uri.parse('https://api.deezer.com/search?q=$qEnc&limit=$limit'))
          .timeout(const Duration(seconds: 6));
      if (resp.statusCode != 200) return [];
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (d is! Map || d['data'] is! List) return [];
      final out = <KodaTrack>[];
      final seen = <String>{};
      for (final item in d['data'] as List) {
        if (item is Map && item['title'] != null) {
          final art = item['artist'] is Map ? (item['artist']['name'] ?? '').toString() : '';
          final cov = item['album'] is Map
              ? (item['album']['cover_big'] ?? item['album']['cover_medium'] ?? '').toString()
              : '';
          final dur = (item['duration'] is num) ? (item['duration'] as num).round() : 180;
          final t = KodaTrack(
            id: 'dz_${item['id']}',
            title: KodaTrack.cleanTitle(item['title'].toString()),
            artist: art,
            artists: KodaTrack.splitArtists(art),
            album: item['album'] is Map ? (item['album']['title'] ?? '').toString() : '',
            cover: cov,
            duration: dur,
            catalogDuration: dur,
            explicit: item['explicit_lyrics'] == true,
            provider: 'deezer',
          );
          if (seen.add(t.trackKey)) out.add(t);
        }
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  Future<List<KodaTrack>> fetchChartTracks(String region) async {
    final seeds = region == 'GLOBAL'
        ? ['The Weeknd', 'Travis Scott', 'Billie Eilish', 'Playboi Carti', 'Kendrick Lamar', 'Drake']
        : ['Скриптонит', 'Macan', 'Kai Angel', 'Friendly Thug 52 NGG', 'SALUKI', 'ANIKV', 'madk1d', '9mice'];
    final country = region == 'GLOBAL' ? 'US' : 'RU';
    final batches = await Future.wait(seeds.take(6).map((s) => searchItunesTracks(s, limit: 2, country: country)));
    final out = <KodaTrack>[];
    final seen = <String>{};
    for (int r = 0; r < 2; r++) {
      for (final b in batches) {
        if (r < b.length && seen.add(b[r].trackKey)) out.add(b[r]);
      }
    }
    return out.take(10).toList();
  }

  Future<List<KodaTrack>> fetchCollectionTracks(List<String> seeds) async {
    final batches = await Future.wait(seeds.take(4).map((s) => searchItunesTracks(s, limit: 5)));
    final out = <KodaTrack>[];
    final seen = <String>{};
    for (final b in batches) {
      for (final t in b) {
        if (seen.add(t.trackKey)) out.add(t);
      }
    }
    return out;
  }

  // ==================== COVER RESOLVER (YANDEX FIRST + ITUNES FALLBACK) ====================
  Future<String?> resolveTrackCover(String artist, String title) {
    final key = '${artist.trim().toLowerCase()}__${title.trim().toLowerCase()}';
    if (_coverCache.containsKey(key)) {
      final v = _coverCache[key]!;
      return Future.value(v.isEmpty ? null : v);
    }
    if (_coverInFlight.containsKey(key)) return _coverInFlight[key]!;
    final fut = _lookupCover(artist.split(',').first.trim(), KodaTrack.cleanTitle(title)).then((url) {
      _coverCache[key] = url ?? '';
      _coverInFlight.remove(key);
      return url;
    });
    _coverInFlight[key] = fut;
    return fut;
  }

  Future<String?> _lookupCover(String artist, String title) async {
    final q = '$artist $title'.trim();
    if (q.isEmpty) return null;
    try {
      final resp = await _http
          .post(Uri.parse('$baseUrl/api/import'), headers: _headers(), body: jsonEncode({'action': 'smart_search', 'query': q}))
          .timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['tracks'] is List) {
          for (final item in d['tracks'] as List) {
            if (item is Map && (item['cover'] ?? '').toString().startsWith('http')) {
              return item['cover'].toString();
            }
          }
        }
      }
    } catch (_) {}
    final it = await searchItunesTracks(q, limit: 2);
    for (final t in it) {
      if (t.cover.startsWith('http')) return t.cover;
    }
    return null;
  }

  Future<Map<String, String>> fetchArtistCovers(List<String> names) async {
    if (names.isEmpty) return {};
    final out = <String, String>{};
    try {
      final resp = await _http
          .post(Uri.parse('$baseUrl/api/import'), headers: _headers(), body: jsonEncode({'action': 'artist_covers', 'names': names.take(16).toList()}))
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['covers'] is Map) {
          (d['covers'] as Map).forEach((k, v) {
            if (v != null && v.toString().startsWith('http')) out[k.toString().toLowerCase()] = v.toString();
          });
        }
      }
    } catch (_) {}
    return out;
  }

  // ==================== ARTIST & ALBUM PAGES ====================
  Future<KodaArtistFull> fetchArtistFull(String artistName, {String initialPicture = ''}) async {
    KodaArtist artist = KodaArtist(name: artistName, picture: initialPicture);
    final tracks = <KodaTrack>[];
    final seenT = <String>{};
    final albums = <KodaAlbum>[];
    final seenAlb = <String>{};
    final related = <KodaArtist>[];
    final seenRel = <String>{};

    try {
      final resp = await _http
          .post(Uri.parse('$baseUrl/api/import'), headers: _headers(), body: jsonEncode({'action': 'artist_full', 'artist': artistName}))
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true) {
          if (d['artist'] is Map) {
            final am = Map<String, dynamic>.from(d['artist'] as Map);
            final pic = (am['picture'] ?? am['cover'] ?? '').toString();
            artist = artist.copyWith(
              picture: pic.startsWith('http') ? pic : artist.picture,
              fans: (am['fans'] is num) ? (am['fans'] as num).toInt() : artist.fans,
              genre: (am['genre'] ?? '').toString(),
              ymId: am['ymId']?.toString(),
            );
          }
          if (d['topTracks'] is List) {
            for (final item in d['topTracks'] as List) {
              if (item is Map) {
                final t = KodaTrack.fromJson(Map<String, dynamic>.from(item));
                if (t.title.isNotEmpty && seenT.add(t.trackKey)) tracks.add(t);
              }
            }
          }
          if (d['albums'] is List) {
            for (final item in d['albums'] as List) {
              if (item is Map) {
                final alb = KodaAlbum.fromJson(Map<String, dynamic>.from(item));
                if (alb.title.isNotEmpty && seenAlb.add(alb.title.toLowerCase())) albums.add(alb);
              }
            }
          }
          if (d['related'] is List) {
            for (final item in d['related'] as List) {
              if (item is Map) {
                final r = KodaArtist.fromJson(Map<String, dynamic>.from(item));
                if (r.name.isNotEmpty && seenRel.add(r.name.toLowerCase())) related.add(r);
              }
            }
          }
        }
      }
    } catch (_) {}

    if (tracks.isEmpty) {
      final it = await searchItunesTracks(artistName, limit: 15);
      for (final t in it) {
        if (seenT.add(t.trackKey)) tracks.add(t);
      }
      if (!artist.picture.startsWith('http') && tracks.isNotEmpty && tracks.first.cover.startsWith('http')) {
        artist = artist.copyWith(picture: tracks.first.cover);
      }
    }

    return KodaArtistFull(artist: artist, topTracks: tracks, albums: albums, related: related);
  }

  Future<List<KodaTrack>> fetchAlbumTracks(KodaAlbum album) async {
    if (album.ymId != null && album.ymId!.isNotEmpty) {
      try {
        final r = await _http
            .post(Uri.parse('$baseUrl/api/import'), headers: _headers(), body: jsonEncode({'action': 'ym_album', 'album_id': album.ymId}))
            .timeout(const Duration(seconds: 9));
        if (r.statusCode == 200) {
          final d = jsonDecode(utf8.decode(r.bodyBytes));
          if (d is Map && d['ok'] == true && d['tracks'] is List) {
            return (d['tracks'] as List).whereType<Map>().map((m) => KodaTrack.fromJson(Map<String, dynamic>.from(m))).toList();
          }
        }
      } catch (_) {}
    }
    return searchItunesTracks('${album.artist} ${album.title}', limit: 18);
  }

  // ==================== WORD-BY-WORD KARAOKE LYRICS (LRCLIB) ====================
  Future<KodaLyricsResult> fetchLyrics(KodaTrack track) async {
    try {
      final tEnc = Uri.encodeQueryComponent(KodaTrack.cleanTitle(track.title));
      final aEnc = Uri.encodeQueryComponent(track.primaryArtist);
      final resp = await _http
          .get(Uri.parse('https://lrclib.net/api/search?track_name=$tEnc&artist_name=$aEnc'))
          .timeout(const Duration(seconds: 7));
      if (resp.statusCode != 200) return const KodaLyricsResult();
      final data = jsonDecode(utf8.decode(resp.bodyBytes));
      if (data is! List || data.isEmpty) return const KodaLyricsResult();

      Map? syncedMatch;
      Map? plainMatch;
      for (final item in data) {
        if (item is Map) {
          if (syncedMatch == null && (item['syncedLyrics'] ?? '').toString().trim().isNotEmpty) syncedMatch = item;
          if (plainMatch == null && (item['plainLyrics'] ?? '').toString().trim().isNotEmpty) plainMatch = item;
        }
      }

      if (syncedMatch != null) {
        final rawEntries = <({Duration time, String text})>[];
        final re = RegExp(r'\[(\d+):(\d+(?:\.\d+)?)\]\s*(.*)');
        for (final raw in syncedMatch['syncedLyrics'].toString().split('\n')) {
          final m = re.firstMatch(raw.trim());
          if (m == null) continue;
          final mins = int.tryParse(m.group(1) ?? '0') ?? 0;
          final secs = double.tryParse(m.group(2) ?? '0') ?? 0.0;
          final text = (m.group(3) ?? '').trim();
          if (text.isEmpty) continue;
          rawEntries.add((time: Duration(milliseconds: ((mins * 60 + secs) * 1000).round()), text: text));
        }
        final lines = <KodaLyricLine>[];
        for (int i = 0; i < rawEntries.length; i++) {
          final start = rawEntries[i].time;
          final end = (i + 1 < rawEntries.length)
              ? rawEntries[i + 1].time
              : start + const Duration(seconds: 4);
          final spanMs = (end.inMilliseconds - start.inMilliseconds).clamp(600, 7500);
          final tokens = rawEntries[i].text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
          final totalChars = tokens.fold<int>(0, (a, w) => a + w.length).clamp(1, 500);
          final words = <KodaLyricWord>[];
          int cursorMs = start.inMilliseconds;
          for (final tok in tokens) {
            final wDur = ((tok.length / totalChars) * spanMs).round().clamp(90, spanMs);
            words.add(KodaLyricWord(
              start: Duration(milliseconds: cursorMs),
              end: Duration(milliseconds: cursorMs + wDur),
              text: tok,
            ));
            cursorMs += wDur;
          }
          lines.add(KodaLyricLine(time: start, endTime: end, text: rawEntries[i].text, words: words));
        }
        if (lines.isNotEmpty) return KodaLyricsResult(synced: true, lines: lines);
      }

      if (plainMatch != null) {
        final lines = plainMatch['plainLyrics']
            .toString()
            .split('\n')
            .map((l) => l.trim())
            .where((l) => l.isNotEmpty)
            .map((l) => KodaLyricLine(time: Duration.zero, endTime: Duration.zero, text: l))
            .toList();
        if (lines.isNotEmpty) return KodaLyricsResult(synced: false, lines: lines);
      }
    } catch (_) {}
    return const KodaLyricsResult();
  }

  // ==================== IMPORT (YANDEX / SPOTIFY / SOUNDCLOUD / VK / TEXT) ====================
  Future<({bool ok, String title, String platform, List<KodaTrack> tracks, String? error})> importByUrl(String url) async {
    try {
      final resp = await _http
          .post(Uri.parse('$baseUrl/api/import'), headers: _headers(), body: jsonEncode({'url': url.trim()}))
          .timeout(const Duration(seconds: 24));
      final data = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && data is Map && data['tracks'] is List && (data['tracks'] as List).isNotEmpty) {
        final tracks = (data['tracks'] as List)
            .whereType<Map>()
            .map((m) => KodaTrack.fromJson(Map<String, dynamic>.from(m)))
            .where((t) => t.title.isNotEmpty)
            .toList();
        return (
          ok: true,
          title: (data['title'] ?? 'Импортированный плейлист').toString(),
          platform: data['platform'] == 'yandex' ? 'Яндекс Музыка' : (data['platform'] ?? 'Импорт').toString(),
          tracks: tracks,
          error: null,
        );
      }
      return (
        ok: false,
        title: '',
        platform: '',
        tracks: const <KodaTrack>[],
        error: (data is Map && data['error'] != null) ? data['error'].toString() : 'Не удалось прочитать плейлист',
      );
    } catch (_) {
      return (ok: false, title: '', platform: '', tracks: const <KodaTrack>[], error: 'Нет связи с сервером');
    }
  }

  Future<({bool ok, List<Map<String, dynamic>> playlists, String? error})> lookupYandexUser(String login) async {
    try {
      final resp = await _http
          .post(Uri.parse('$baseUrl/api/import'), headers: _headers(), body: jsonEncode({'action': 'yandex_user', 'login': login.trim()}))
          .timeout(const Duration(seconds: 15));
      final data = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && data is Map && data['ok'] == true && data['playlists'] is List) {
        return (
          ok: true,
          playlists: (data['playlists'] as List).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList(),
          error: null,
        );
      }
      return (
        ok: false,
        playlists: const <Map<String, dynamic>>[],
        error: (data is Map && data['error'] != null) ? data['error'].toString() : 'Плейлисты не найдены',
      );
    } catch (_) {
      return (ok: false, playlists: const <Map<String, dynamic>>[], error: 'Нет связи с сервером');
    }
  }

  Future<List<KodaTrack>> matchTextLinesToTracks(List<String> rawLines) async {
    final clean = rawLines.map((l) => l.replaceAll(RegExp(r'^\s*\d+[\.\)]\s*'), '').trim()).where((l) => l.length >= 3).take(60).toList();
    final out = <KodaTrack>[];
    final seen = <String>{};
    for (int i = 0; i < clean.length; i += 4) {
      final chunk = clean.skip(i).take(4).toList();
      final res = await Future.wait(chunk.map((q) => searchItunesTracks(q, limit: 1)));
      for (final arr in res) {
        if (arr.isNotEmpty && seen.add(arr.first.trackKey)) out.add(arr.first);
      }
    }
    return out;
  }

  // ==================== CLOUD SYNC, TELEGRAM AUTH, FRIENDS, ARTISTS & ADMIN ====================
  Future<({bool ok, String? token, KodaUserProfile? user, String? error})> exchangeLoginCode(String rawCode) async {
    final code = rawCode.replaceAll(RegExp(r'\D+'), '').trim();
    if (code.length != 6) return (ok: false, token: null, user: null, error: 'Введите ровно 6 цифр из бота');
    try {
      final resp = await _http
          .post(Uri.parse('$baseUrl/api/library'), headers: _headers(), body: jsonEncode({'action': 'exchange_login_code', 'payload': {'code': code}}))
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && data is Map && data['ok'] == true && data['session_token'] != null) {
        return (
          ok: true,
          token: data['session_token'].toString(),
          user: data['user'] is Map ? KodaUserProfile.fromJson(Map<String, dynamic>.from(data['user'] as Map)) : null,
          error: null,
        );
      }
      return (
        ok: false,
        token: null,
        user: null,
        error: (data is Map && data['error'] != null) ? data['error'].toString() : 'Неверный или истёкший код',
      );
    } catch (_) {
      return (ok: false, token: null, user: null, error: 'Нет связи с сервером');
    }
  }

  Future<({
    bool isAdmin,
    KodaUserProfile? profile,
    KodaSettings? settings,
    KodaArtistVerification artistVerification,
    List<KodaArtistRelease> myReleases,
    List<KodaArtistRelease> approvedReleases,
    List<KodaTrack> likes,
    List<KodaPlaylist> playlists,
    List<KodaArtist> favoriteArtists,
    List<KodaPlaylist> communityPlaylists,
    List<KodaFriend> friends,
  })?> fetchLibrary(String sessionToken) async {
    if (sessionToken.isEmpty) return null;
    try {
      final resp = await _http
          .get(Uri.parse('$baseUrl/api/library?_t=${DateTime.now().millisecondsSinceEpoch}'), headers: _headers(sessionToken: sessionToken))
          .timeout(const Duration(seconds: 14));
      if (resp.statusCode != 200) return null;
      final data = jsonDecode(utf8.decode(resp.bodyBytes));
      if (data is! Map) return null;

      KodaUserProfile? prof;
      KodaSettings? sets;
      if (data['profile'] is Map) {
        final pm = Map<String, dynamic>.from(data['profile'] as Map);
        prof = KodaUserProfile.fromJson(pm);
        if (pm['settings'] is Map) sets = KodaSettings.fromJson(Map<String, dynamic>.from(pm['settings'] as Map));
      }
      final likes = <KodaTrack>[];
      if (data['likes'] is List) {
        for (final item in data['likes'] as List) {
          if (item is Map) likes.add(KodaTrack.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      final pls = <KodaPlaylist>[];
      if (data['playlists'] is List) {
        for (final item in data['playlists'] as List) {
          if (item is Map) pls.add(KodaPlaylist.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      final commPls = <KodaPlaylist>[];
      if (data['community_playlists'] is List) {
        for (final item in data['community_playlists'] as List) {
          if (item is Map) commPls.add(KodaPlaylist.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      final favArts = <KodaArtist>[];
      if (data['favorite_artists'] is List) {
        for (final item in data['favorite_artists'] as List) {
          if (item is Map) {
            favArts.add(KodaArtist.fromJson(Map<String, dynamic>.from(item)));
          } else if (item is String && item.isNotEmpty) {
            favArts.add(KodaArtist(name: item));
          }
        }
      }
      final friends = <KodaFriend>[];
      if (data['friends'] is List) {
        for (final item in data['friends'] as List) {
          if (item is Map) friends.add(KodaFriend.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      final av = data['artist_verification'] is Map
          ? KodaArtistVerification.fromJson(Map<String, dynamic>.from(data['artist_verification'] as Map))
          : const KodaArtistVerification();
      final myRels = (data['my_releases'] is List)
          ? (data['my_releases'] as List).whereType<Map>().map((m) => KodaArtistRelease.fromJson(Map<String, dynamic>.from(m))).toList()
          : const <KodaArtistRelease>[];
      final appRels = (data['approved_releases'] is List)
          ? (data['approved_releases'] as List).whereType<Map>().map((m) => KodaArtistRelease.fromJson(Map<String, dynamic>.from(m))).toList()
          : const <KodaArtistRelease>[];

      return (
        isAdmin: data['is_admin'] == true,
        profile: prof,
        settings: sets,
        artistVerification: av,
        myReleases: myRels,
        approvedReleases: appRels,
        likes: likes,
        playlists: pls,
        favoriteArtists: favArts,
        communityPlaylists: commPls,
        friends: friends,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> _postLib(String token, String action, Map<String, dynamic>? payload) async {
    if (token.isEmpty) return;
    try {
      await _http
          .post(Uri.parse('$baseUrl/api/library'), headers: _headers(sessionToken: token), body: jsonEncode({'action': action, 'payload': payload}))
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
  }

  Future<void> syncLike(String token, KodaTrack track, bool liked) =>
      _postLib(token, 'toggle_like', {'track_key': track.trackKey, 'track_data': track.toJson(), 'liked': liked});

  Future<void> savePlaylist(String token, KodaPlaylist pl) => _postLib(token, 'save_playlist', pl.toJson());
  Future<void> deletePlaylist(String token, String id) => _postLib(token, 'delete_playlist', {'id': id});
  Future<void> saveFavoriteArtists(String token, List<KodaArtist> arts) =>
      _postLib(token, 'save_favorite_artists', {'artists': arts.map((a) => a.toJson()).toList()});
  Future<void> saveProfile(String token, KodaUserProfile p) => _postLib(token, 'save_profile', {
        'display_name': p.displayName,
        'username': p.username,
        'bio': p.bio,
        'avatar_url': p.avatarUrl,
        'banner_theme': p.bannerTheme,
        'banner_url': p.bannerUrl,
      });
  Future<void> saveSettings(String token, KodaSettings s) => _postLib(token, 'save_settings', {'settings': s.toJson()});
  Future<void> updateNowPlaying(String token, KodaTrack? track, {required bool isPlaying}) => _postLib(
        token,
        'update_now_playing',
        track == null
            ? null
            : {
                'title': track.title,
                'artist': track.artistsDisplay,
                'cover': track.cover,
                'track_key': track.trackKey,
                'duration': track.duration,
                'is_playing': isPlaying,
              },
      );

  Future<({List<KodaFriend> users, String? error})> searchUsers(String token, String q) async {
    try {
      final resp = await _http
          .get(Uri.parse('$baseUrl/api/library?friends_search=1&q=${Uri.encodeQueryComponent(q.trim())}'), headers: _headers(sessionToken: token))
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) return (users: const <KodaFriend>[], error: 'Ошибка поиска');
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      final list = (d is Map && d['users'] is List)
          ? (d['users'] as List).whereType<Map>().map((m) => KodaFriend.fromJson(Map<String, dynamic>.from(m))).toList()
          : const <KodaFriend>[];
      return (users: list, error: null);
    } catch (_) {
      return (users: const <KodaFriend>[], error: 'Нет связи с сервером');
    }
  }

  Future<({bool ok, bool isFriend, List<KodaFriend> friends})> toggleFriend(String token, int friendTgId, {bool? add}) async {
    if (token.isEmpty) return (ok: false, isFriend: false, friends: const <KodaFriend>[]);
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({'action': 'toggle_friend', 'payload': {'friend_tg_id': friendTgId, if (add != null) 'add': add}}),
          )
          .timeout(const Duration(seconds: 10));
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && d is Map && d['ok'] == true) {
        final list = (d['friends'] is List)
            ? (d['friends'] as List).whereType<Map>().map((m) => KodaFriend.fromJson(Map<String, dynamic>.from(m))).toList()
            : const <KodaFriend>[];
        return (ok: true, isFriend: d['is_friend'] == true, friends: list);
      }
    } catch (_) {}
    return (ok: false, isFriend: false, friends: const <KodaFriend>[]);
  }

  Future<KodaFriendProfile?> fetchFriendProfile(String token, int targetTgId) async {
    try {
      final resp = await _http
          .get(Uri.parse('$baseUrl/api/library?friend_profile=$targetTgId&_t=${DateTime.now().millisecondsSinceEpoch}'), headers: _headers(sessionToken: token))
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return null;
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (d is! Map || d['profile'] is! Map) return null;
      final pm = Map<String, dynamic>.from(d['profile'] as Map);
      final priv = d['privacy'] is Map ? Map<String, dynamic>.from(d['privacy'] as Map) : <String, dynamic>{};
      return KodaFriendProfile(
        friend: KodaFriend.fromJson(pm),
        bannerUrl: (pm['banner_url'] ?? '').toString(),
        likesCount: (d['likes_count'] is num) ? (d['likes_count'] as num).toInt() : 0,
        recentLikes: (d['recent_likes'] is List)
            ? (d['recent_likes'] as List).whereType<Map>().map((m) => KodaTrack.fromJson(Map<String, dynamic>.from(m))).toList()
            : const [],
        favoriteArtists: (d['favorite_artists'] is List)
            ? (d['favorite_artists'] as List).map((e) => e is Map ? KodaArtist.fromJson(Map<String, dynamic>.from(e)) : KodaArtist(name: e.toString())).toList()
            : const [],
        playlists: (d['playlists'] is List)
            ? (d['playlists'] as List).whereType<Map>().map((m) => KodaPlaylist.fromJson(Map<String, dynamic>.from(m))).toList()
            : const [],
        isFriend: d['is_friend'] == true,
        tasteMatch: (d['taste_match'] is num) ? (d['taste_match'] as num).round() : null,
        hideLikes: priv['hide_likes'] == true,
        hidePlaylists: priv['hide_playlists'] == true,
        hideFavArtists: priv['hide_fav_artists'] == true,
      );
    } catch (_) {
      return null;
    }
  }

  Future<({bool ok, String? error})> applyArtistVerification(String token, {required String stageName, required String genre, required String socialLink, required String proofNote}) async {
    try {
      final resp = await _http
          .post(Uri.parse('$baseUrl/api/library'), headers: _headers(sessionToken: token), body: jsonEncode({'action': 'apply_artist_verification', 'payload': {'stage_name': stageName.trim(), 'genre': genre.trim(), 'social_link': socialLink.trim(), 'proof_note': proofNote.trim(), 'agreed_rights': true}}))
          .timeout(const Duration(seconds: 12));
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && d is Map && d['ok'] == true) return (ok: true, error: null);
      return (ok: false, error: (d is Map && d['error'] != null) ? d['error'].toString() : 'Ошибка отправки');
    } catch (_) {
      return (ok: false, error: 'Нет связи с сервером');
    }
  }

  Future<({bool ok, String? error})> submitArtistTrack(String token, {required String title, required String artist, String feat = '', String genre = 'Хип-хоп', required String audioUrl, String coverUrl = ''}) async {
    try {
      final resp = await _http
          .post(Uri.parse('$baseUrl/api/library'), headers: _headers(sessionToken: token), body: jsonEncode({'action': 'submit_artist_track', 'payload': {'title': title.trim(), 'artist': artist.trim(), 'feat': feat.trim(), 'genre': genre.trim(), 'audio_url': audioUrl.trim(), 'cover_url': coverUrl.trim(), 'duration': 180}}))
          .timeout(const Duration(seconds: 14));
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && d is Map && d['ok'] == true) return (ok: true, error: null);
      return (ok: false, error: (d is Map && d['error'] != null) ? d['error'].toString() : 'Не удалось загрузить трек');
    } catch (_) {
      return (ok: false, error: 'Нет связи с сервером');
    }
  }

  Future<void> deleteMyArtistTrack(String token, String id) => _postLib(token, 'delete_my_artist_track', {'track_id': id});

  Future<Map<String, dynamic>?> fetchAdminDashboard(String token) async {
    if (token.isEmpty) return null;
    try {
      final resp = await _http
          .get(Uri.parse('$baseUrl/api/library?admin_dashboard=1&_t=${DateTime.now().millisecondsSinceEpoch}'), headers: _headers(sessionToken: token))
          .timeout(const Duration(seconds: 14));
      if (resp.statusCode != 200) return null;
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      return d is Map ? Map<String, dynamic>.from(d) : null;
    } catch (_) {
      return null;
    }
  }

  Future<void> adminSetMaintenance(String token, {required bool maintenance, required String title, required String message, required String eta, required bool autoApproveTracks}) =>
      _postLib(token, 'admin_set_maintenance', {'maintenance': maintenance, 'title': title, 'message': message, 'eta': eta, 'auto_approve_tracks': autoApproveTracks});
  Future<void> adminReviewArtist(String token, int targetTgId, String decision) =>
      _postLib(token, 'admin_review_artist', {'target_tg_id': targetTgId, 'decision': decision});
  Future<void> adminReviewTrack(String token, String trackId, String decision) =>
      _postLib(token, 'admin_review_track', {'track_id': trackId, 'decision': decision});
}
