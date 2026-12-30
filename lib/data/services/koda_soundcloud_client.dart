import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/koda_models.dart';
import 'koda_gateway.dart';

/// Direct SoundCloud API v2 Client with automatic client_id discovery,
/// instant transcoding URL capture (cuts playback start latency in half),
/// multi-seed `/tracks/{id}/related` engine, and playlist import.
class KodaSoundCloudClient {
  String get _apiBase => KodaGateway.soundcloudApiBase;
  static const Map<String, String> _webHeaders = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
    'Accept': 'application/json, text/plain, */*',
    'Accept-Language': 'ru-RU,ru;q=0.9,en-US;q=0.8',
    KodaGateway.clientHeaderName: KodaGateway.clientHeaderValue,
  };

  final http.Client _http;
  String? _clientId;
  String _overrideClientId = '';
  Future<String?>? _discoverFuture;
  int _lastFailMs = 0;

  KodaSoundCloudClient(this._http);

  void setOverrideClientId(String id) {
    _overrideClientId = id.trim();
    if (_overrideClientId.isNotEmpty) _clientId = _overrideClientId;
  }

  void resetFailureCooldown() {
    _lastFailMs = 0;
  }

  bool get isAvailable => (_overrideClientId.isNotEmpty || (_clientId != null && _clientId!.isNotEmpty));

  Future<String?> ensureClientId({bool forceRefresh = false}) async {
    if (_overrideClientId.isNotEmpty) return _overrideClientId;
    if (!forceRefresh && _clientId != null && _clientId!.isNotEmpty) return _clientId;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!forceRefresh && now - _lastFailMs < 35000) return null;
    if (_discoverFuture != null) return _discoverFuture!;

    _discoverFuture = _discoverClientId().whenComplete(() => _discoverFuture = null);
    return _discoverFuture!;
  }

  Future<String?> _discoverClientId() async {
    try {
      final homeResp = await _http
          .get(Uri.parse('${KodaGateway.soundcloudWebBase}/discover'), headers: _webHeaders)
          .timeout(const Duration(seconds: 6));
      if (homeResp.statusCode != 200) {
        _lastFailMs = DateTime.now().millisecondsSinceEpoch;
        return null;
      }
      final html = utf8.decode(homeResp.bodyBytes, allowMalformed: true);
      final scriptUrls = RegExp(r'https://a-v2\.sndcdn\.com/assets/[^\s"<>]+\.js')
          .allMatches(html)
          .map((m) => m.group(0)!)
          .toList()
          .reversed
          .take(6)
          .toList();

      final idRe = RegExp(r'client_id\s*[:=]\s*["\x27]([a-zA-Z0-9]{24,40})["\x27]');
      for (final jsUrl in scriptUrls) {
        try {
          final fetchUrl = KodaGateway.rewriteSoundCloudAssetUrl(jsUrl);
          final jsResp = await _http.get(Uri.parse(fetchUrl), headers: _webHeaders).timeout(const Duration(seconds: 5));
          if (jsResp.statusCode != 200) continue;
          final js = utf8.decode(jsResp.bodyBytes, allowMalformed: true);
          final m = idRe.firstMatch(js);
          if (m != null && m.group(1) != null) {
            _clientId = m.group(1)!;
            return _clientId;
          }
        } catch (_) {}
      }
    } catch (_) {}
    _lastFailMs = DateTime.now().millisecondsSinceEpoch;
    return null;
  }

  Future<Map<String, dynamic>?> _getJson(String path, Map<String, String> query) async {
    for (int attempt = 0; attempt < 2; attempt++) {
      final cid = await ensureClientId(forceRefresh: attempt > 0);
      if (cid == null || cid.isEmpty) return null;
      final uri = Uri.parse('$_apiBase$path').replace(queryParameters: {...query, 'client_id': cid});
      try {
        final resp = await _http.get(uri, headers: _webHeaders).timeout(const Duration(seconds: 6));
        if (resp.statusCode == 200) {
          final d = jsonDecode(utf8.decode(resp.bodyBytes));
          if (d is Map) return Map<String, dynamic>.from(d);
        } else if (resp.statusCode == 401 || resp.statusCode == 403) {
          _clientId = null;
          continue;
        }
        return null;
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  static String? _extractBestTranscodingUrl(Map<String, dynamic> raw) {
    final media = raw['media'];
    if (media is! Map || media['transcodings'] is! List) return null;
    String? fallbackHls;
    for (final item in (media['transcodings'] as List).whereType<Map>()) {
      final m = Map<String, dynamic>.from(item);
      if (m['snipped'] == true) continue;
      final url = m['url']?.toString() ?? '';
      if (!url.startsWith('http')) continue;
      final fmt = m['format'] is Map ? Map<String, dynamic>.from(m['format'] as Map) : <String, dynamic>{};
      // Prefer progressive MP3/AAC so iOS MTAudioProcessingTap DSP (EQ + Reverb + 8D) works cleanly!
      if (fmt['protocol'] == 'progressive') return url;
      fallbackHls ??= url;
    }
    return fallbackHls;
  }

  KodaTrack? _mapTrack(Map<String, dynamic> raw) {
    final id = raw['id']?.toString().trim() ?? '';
    if (id.isEmpty) return null;
    if (raw['policy'] == 'BLOCK' || raw['access'] == 'blocked' || raw['streamable'] == false) return null;
    if (raw['access'] == 'preview') return null; // Skip 30s Go+ previews in wave/search!

    final rawTitle = (raw['title'] ?? '').toString().trim();
    if (rawTitle.isEmpty) return null;
    final user = raw['user'] is Map ? Map<String, dynamic>.from(raw['user'] as Map) : <String, dynamic>{};
    final uploader = (user['username'] ?? '').toString().trim();

    String artist = uploader;
    String title = rawTitle;
    final dashSplit = rawTitle.split(RegExp(r'\s+[—–-]\s+'));
    if (dashSplit.length >= 2 && dashSplit.first.length >= 2 && dashSplit.first.length <= 42) {
      artist = dashSplit.first.trim();
      title = dashSplit.sublist(1).join(' - ').trim();
    }
    if (artist.isEmpty) artist = 'SoundCloud Artist';

    final durMs = (raw['duration'] is num) ? (raw['duration'] as num).toInt() : 0;
    final durSec = (durMs / 1000).round();

    String cover = (raw['artwork_url'] ?? user['avatar_url'] ?? '').toString().trim();
    if (cover.contains('-large.')) {
      cover = cover.replaceAll('-large.', '-t500x500.');
    }

    return KodaTrack(
      id: 'sc_$id',
      scId: id,
      scTranscodingUrl: _extractBestTranscodingUrl(raw),
      title: KodaTrack.cleanTitle(title),
      artist: artist,
      artists: KodaTrack.splitArtists(artist),
      cover: cover,
      duration: durSec,
      catalogDuration: durSec > 0 ? durSec : null,
      genre: (raw['genre'] ?? '').toString().trim(),
      explicit: rawTitle.toLowerCase().contains('explicit') ||
          (raw['tag_list'] ?? '').toString().toLowerCase().contains('explicit'),
      provider: 'soundcloud',
    );
  }

  Future<List<KodaTrack>> searchTracks(String query, {int limit = 20}) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final data = await _getJson('/search/tracks', {
      'q': q,
      'limit': limit.clamp(1, 40).toString(),
      'linked_partitioning': 'true',
      'access': 'playable',
    });
    if (data == null || data['collection'] is! List) return const [];
    final out = <KodaTrack>[];
    final seen = <String>{};
    for (final item in data['collection'] as List) {
      if (item is Map) {
        final t = _mapTrack(Map<String, dynamic>.from(item));
        if (t != null && seen.add(t.trackKey)) out.add(t);
      }
    }
    return out;
  }

  /// Fetches native SoundCloud `/tracks/{id}/related` recommendations (skips seed track).
  Future<List<KodaTrack>> fetchRelated(String scTrackId, {int limit = 24}) async {
    final cleanId = scTrackId.replaceFirst('sc_', '').trim();
    if (cleanId.isEmpty) return const [];
    final data = await _getJson('/tracks/$cleanId/related', {
      'limit': limit.clamp(1, 50).toString(),
      'linked_partitioning': 'true',
      'access': 'playable',
    });
    if (data == null || data['collection'] is! List) return const [];
    final out = <KodaTrack>[];
    final seen = <String>{};
    for (final item in data['collection'] as List) {
      if (item is Map) {
        final t = _mapTrack(Map<String, dynamic>.from(item));
        if (t != null && t.scId != cleanId && seen.add(t.trackKey)) out.add(t);
      }
    }
    return out;
  }

  /// Fast 1-step direct stream resolution using pre-captured `scTranscodingUrl` (~150ms!)
  Future<KodaStreamInfo?> resolveFromTranscodingUrl(String transcodingUrl, {int fallbackDuration = 0}) async {
    if (!transcodingUrl.startsWith('http')) return null;
    for (int attempt = 0; attempt < 2; attempt++) {
      final cid = await ensureClientId(forceRefresh: attempt > 0);
      if (cid == null || cid.isEmpty) return null;
      try {
        final transUri = Uri.parse(KodaGateway.rewriteSoundCloudApiUrl(transcodingUrl)).replace(queryParameters: {'client_id': cid});
        final resp = await _http.get(transUri, headers: _webHeaders).timeout(const Duration(seconds: 5));
        if (resp.statusCode == 200) {
          final d = jsonDecode(utf8.decode(resp.bodyBytes));
          if (d is Map && d['url'] != null && d['url'].toString().startsWith('http')) {
            return KodaStreamInfo(
              url: d['url'].toString(),
              permanent: false,
              duration: fallbackDuration,
              source: 'soundcloud_fast',
              uncensored: true,
            );
          }
        } else if (resp.statusCode == 401 || resp.statusCode == 403) {
          _clientId = null;
          continue;
        }
        return null;
      } catch (_) {
        return null;
      }
    }
    return null;
  }

  /// Full 2-step stream resolution fallback when only `scId` is known.
  Future<KodaStreamInfo?> resolveStreamUrl(String scTrackId) async {
    final cleanId = scTrackId.replaceFirst('sc_', '').trim();
    if (cleanId.isEmpty) return null;
    final trackData = await _getJson('/tracks/$cleanId', {});
    if (trackData == null) return null;
    final transUrl = _extractBestTranscodingUrl(trackData);
    if (transUrl == null) return null;
    final durMs = (trackData['duration'] is num) ? (trackData['duration'] as num).toInt() : 0;
    return resolveFromTranscodingUrl(transUrl, fallbackDuration: (durMs / 1000).round());
  }

  Future<({bool ok, String title, List<KodaTrack> tracks})> importPlaylistUrl(String url) async {
    final data = await _getJson('/resolve', {'url': url.trim()});
    if (data == null) return (ok: false, title: '', tracks: const <KodaTrack>[]);
    final title = (data['title'] ?? 'SoundCloud плейлист').toString();
    final rawTracks = data['tracks'];
    if (rawTracks is! List || rawTracks.isEmpty) {
      if (data['kind'] == 'track') {
        final single = _mapTrack(data);
        if (single != null) return (ok: true, title: single.title, tracks: [single]);
      }
      return (ok: false, title: '', tracks: const <KodaTrack>[]);
    }

    final out = <KodaTrack>[];
    final missingIds = <String>[];
    for (final item in rawTracks.whereType<Map>()) {
      final m = Map<String, dynamic>.from(item);
      if (m['title'] != null) {
        final t = _mapTrack(m);
        if (t != null) out.add(t);
      } else if (m['id'] != null) {
        missingIds.add(m['id'].toString());
      }
    }

    for (int i = 0; i < missingIds.length && out.length < 80; i += 25) {
      final chunk = missingIds.skip(i).take(25).join(',');
      final cid = await ensureClientId();
      if (cid == null) break;
      try {
        final uri = Uri.parse('$_apiBase/tracks').replace(queryParameters: {'ids': chunk, 'client_id': cid});
        final resp = await _http.get(uri, headers: _webHeaders).timeout(const Duration(seconds: 6));
        if (resp.statusCode == 200) {
          final arr = jsonDecode(utf8.decode(resp.bodyBytes));
          if (arr is List) {
            for (final item in arr.whereType<Map>()) {
              final t = _mapTrack(Map<String, dynamic>.from(item));
              if (t != null) out.add(t);
            }
          }
        }
      } catch (_) {}
    }

    return (ok: out.isNotEmpty, title: title, tracks: out);
  }

  /// Resolves an underground/indie artist's real profile avatar directly from SoundCloud `/search/users`.
  Future<String?> searchArtistAvatar(String artistName) async {
    final clean = artistName.trim();
    if (clean.isEmpty) return null;
    try {
      final data = await _getJson('/search/users', {'q': clean, 'limit': '5'});
      if (data == null || data['collection'] is! List) return null;
      final normTarget = KodaTrack.normalizeSearchText(clean);
      String? fallbackUrl;
      for (final raw in data['collection'] as List) {
        if (raw is! Map) continue;
        final av = (raw['avatar_url'] ?? '').toString().trim();
        if (!av.startsWith('http') || av.contains('default_avatar')) continue;
        final hiRes = av.replaceAll('-large.', '-t500x500.');
        final uname = KodaTrack.normalizeSearchText((raw['username'] ?? '').toString());
        final full = KodaTrack.normalizeSearchText((raw['full_name'] ?? '').toString());
        if (uname == normTarget || full == normTarget || uname.contains(normTarget) || normTarget.contains(uname)) {
          return hiRes;
        }
        fallbackUrl ??= hiRes;
      }
      return fallbackUrl;
    } catch (_) {
      return null;
    }
  }


  /// Searches SoundCloud artist profiles with real follower counts and HD avatars.
  Future<List<KodaArtist>> searchUsers(String query, {int limit = 10}) async {
    final clean = query.trim();
    if (clean.isEmpty) return const [];
    final data = await _getJson('/search/users', {'q': clean, 'limit': '$limit'});
    if (data == null || data['collection'] is! List) return const [];
    final out = <KodaArtist>[];
    final seen = <String>{};
    for (final raw in data['collection'] as List) {
      if (raw is! Map) continue;
      final name = (raw['username'] ?? raw['full_name'] ?? '').toString().trim();
      if (name.isEmpty || !seen.add(name.toLowerCase())) continue;
      final avRaw = (raw['avatar_url'] ?? '').toString().trim();
      final pic = (avRaw.startsWith('http') && !avRaw.contains('default_avatar'))
          ? avRaw.replaceAll('-large.', '-t500x500.')
          : '';
      final fans = (raw['followers_count'] is num) ? (raw['followers_count'] as num).toInt() : 0;
      out.add(KodaArtist(name: name, picture: pic, fans: fans, genre: 'SoundCloud'));
    }
    return out;
  }

  /// Searches SoundCloud albums (`/search/albums`).
  Future<List<KodaAlbum>> searchAlbums(String query, {int limit = 10}) async {
    final clean = query.trim();
    if (clean.isEmpty) return const [];
    final data = await _getJson('/search/albums', {'q': clean, 'limit': '$limit'});
    if (data == null || data['collection'] is! List) return const [];
    final out = <KodaAlbum>[];
    final seen = <String>{};
    for (final raw in data['collection'] as List) {
      if (raw is! Map) continue;
      final title = (raw['title'] ?? '').toString().trim();
      if (title.isEmpty) continue;
      final user = raw['user'] is Map ? Map<String, dynamic>.from(raw['user'] as Map) : const <String, dynamic>{};
      final artist = (user['username'] ?? '').toString().trim();
      if (!seen.add('${artist.toLowerCase()}::${title.toLowerCase()}')) continue;
      String cov = (raw['artwork_url'] ?? '').toString().trim();
      if (cov.isEmpty && raw['tracks'] is List && (raw['tracks'] as List).isNotEmpty) {
        final first = (raw['tracks'] as List).first;
        if (first is Map) cov = (first['artwork_url'] ?? '').toString().trim();
      }
      if (cov.isEmpty) cov = (user['avatar_url'] ?? '').toString().trim();
      if (cov.contains('-large.')) cov = cov.replaceAll('-large.', '-t500x500.');
      final id = (raw['id'] ?? '').toString();
      out.add(KodaAlbum(
        title: title,
        artist: artist.isNotEmpty ? artist : query,
        cover: cov.startsWith('http') ? cov : '',
        dzId: id.isNotEmpty ? 'sc_pl_$id' : null,
      ));
    }
    return out;
  }

  /// Searches SoundCloud user playlists (`/search/playlists_without_albums`) containing/matching the artist!
  Future<List<KodaSearchPlaylist>> searchPlaylists(String query, {int limit = 12}) async {
    final clean = query.trim();
    if (clean.isEmpty) return const [];
    final data = await _getJson('/search/playlists_without_albums', {'q': clean, 'limit': '$limit'});
    if (data == null || data['collection'] is! List) return const [];
    final out = <KodaSearchPlaylist>[];
    final seen = <String>{};
    for (final raw in data['collection'] as List) {
      if (raw is! Map) continue;
      final id = (raw['id'] ?? '').toString();
      final title = (raw['title'] ?? '').toString().trim();
      if (id.isEmpty || title.isEmpty || !seen.add(id)) continue;
      final user = raw['user'] is Map ? Map<String, dynamic>.from(raw['user'] as Map) : const <String, dynamic>{};
      final author = (user['username'] ?? '').toString().trim();
      String cov = (raw['artwork_url'] ?? '').toString().trim();
      final embeddedTracks = <KodaTrack>[];
      if (raw['tracks'] is List) {
        for (final tr in raw['tracks'] as List) {
          if (tr is Map) {
            final parsed = _mapTrack(Map<String, dynamic>.from(tr));
            if (parsed != null) {
              embeddedTracks.add(parsed);
              if (cov.isEmpty && parsed.cover.startsWith('http')) cov = parsed.cover;
            }
          }
        }
      }
      if (cov.isEmpty) cov = (user['avatar_url'] ?? '').toString().trim();
      if (cov.contains('-large.')) cov = cov.replaceAll('-large.', '-t500x500.');
      final count = (raw['track_count'] is num) ? (raw['track_count'] as num).toInt() : embeddedTracks.length;
      out.add(KodaSearchPlaylist(
        id: id,
        title: title,
        author: author.isNotEmpty ? author : 'SoundCloud',
        cover: cov.startsWith('http') ? cov : '',
        provider: 'soundcloud',
        trackCount: count,
        tracks: embeddedTracks,
      ));
    }
    return out;
  }

  /// Fetches full tracks of a SoundCloud playlist or album by its numeric ID (hydrates stub track IDs!).
  Future<List<KodaTrack>> fetchPlaylistTracks(String playlistId) async {
    final cleanId = playlistId.replaceFirst('sc_pl_', '').trim();
    if (cleanId.isEmpty) return const [];
    final data = await _getJson('/playlists/$cleanId', {'representation': 'full'});
    if (data == null || data['tracks'] is! List) return const [];
    final out = <KodaTrack>[];
    final missingIds = <String>[];
    for (final raw in data['tracks'] as List) {
      if (raw is! Map) continue;
      final m = Map<String, dynamic>.from(raw);
      final parsed = _mapTrack(m);
      if (parsed != null) {
        out.add(parsed);
      } else if (m['id'] != null) {
        missingIds.add(m['id'].toString());
      }
    }
    if (missingIds.isNotEmpty && out.length < 30) {
      try {
        final cid = await ensureClientId();
        if (cid != null && cid.isNotEmpty) {
          final batch = missingIds.take(30).join(',');
          final uri = Uri.parse('$_apiBase/tracks?ids=$batch&client_id=$cid');
          final r = await _http.get(uri, headers: _webHeaders).timeout(const Duration(seconds: 7));
          if (r.statusCode == 200) {
            final list = jsonDecode(utf8.decode(r.bodyBytes));
            if (list is List) {
              for (final item in list) {
                if (item is Map) {
                  final t = _mapTrack(Map<String, dynamic>.from(item));
                  if (t != null) out.add(t);
                }
              }
            }
          }
        }
      } catch (_) {}
    }
    return out;
  }

}
