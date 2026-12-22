import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/koda_models.dart';

/// Direct SoundCloud API v2 Client with automatic client_id discovery,
/// underground track search, `/tracks/{id}/related` recommendation engine,
/// playlist import, and direct progressive/HLS playback resolution.
class KodaSoundCloudClient {
  static const String _apiBase = 'https://api-v2.soundcloud.com';
  static const Map<String, String> _webHeaders = {
    'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Safari/537.36',
    'Accept': 'application/json, text/plain, */*',
    'Accept-Language': 'ru-RU,ru;q=0.9,en-US;q=0.8',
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

  bool get isAvailable => (_overrideClientId.isNotEmpty || (_clientId != null && _clientId!.isNotEmpty));

  /// Automatically scrapes a fresh public SoundCloud web client_id from soundcloud.com JS bundles.
  Future<String?> ensureClientId({bool forceRefresh = false}) async {
    if (_overrideClientId.isNotEmpty) return _overrideClientId;
    if (!forceRefresh && _clientId != null && _clientId!.isNotEmpty) return _clientId;
    final now = DateTime.now().millisecondsSinceEpoch;
    if (!forceRefresh && now - _lastFailMs < 45000) return null;
    if (_discoverFuture != null) return _discoverFuture!;

    _discoverFuture = _discoverClientId().whenComplete(() => _discoverFuture = null);
    return _discoverFuture!;
  }

  Future<String?> _discoverClientId() async {
    try {
      final homeResp = await _http
          .get(Uri.parse('https://soundcloud.com/discover'), headers: _webHeaders)
          .timeout(const Duration(seconds: 7));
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
          final jsResp = await _http.get(Uri.parse(jsUrl), headers: _webHeaders).timeout(const Duration(seconds: 6));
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
        final resp = await _http.get(uri, headers: _webHeaders).timeout(const Duration(seconds: 7));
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

  KodaTrack? _mapTrack(Map<String, dynamic> raw) {
    final id = raw['id']?.toString().trim() ?? '';
    if (id.isEmpty) return null;
    if (raw['policy'] == 'BLOCK' || raw['access'] == 'blocked' || raw['streamable'] == false) return null;

    final rawTitle = (raw['title'] ?? '').toString().trim();
    if (rawTitle.isEmpty) return null;
    final user = raw['user'] is Map ? Map<String, dynamic>.from(raw['user'] as Map) : <String, dynamic>{};
    final uploader = (user['username'] ?? '').toString().trim();

    // SoundCloud tracks frequently embed "Artist - Title" inside title!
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
      'access': 'playable,preview',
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
      'access': 'playable,preview',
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

  /// Resolves a direct playable progressive/HLS stream URL for a SoundCloud track ID.
  Future<KodaStreamInfo?> resolveStreamUrl(String scTrackId) async {
    final cleanId = scTrackId.replaceFirst('sc_', '').trim();
    if (cleanId.isEmpty) return null;
    final trackData = await _getJson('/tracks/$cleanId', {});
    if (trackData == null || trackData['media'] is! Map) return null;
    final transcodings = (trackData['media'] as Map)['transcodings'];
    if (transcodings is! List || transcodings.isEmpty) return null;

    // Prefer non-snipped progressive MP3, then non-snipped HLS AAC/MP3
    Map<String, dynamic>? chosen;
    for (final item in transcodings.whereType<Map>()) {
      final m = Map<String, dynamic>.from(item);
      if (m['snipped'] == true) continue;
      final fmt = m['format'] is Map ? Map<String, dynamic>.from(m['format'] as Map) : <String, dynamic>{};
      if (fmt['protocol'] == 'progressive') {
        chosen = m;
        break;
      }
      chosen ??= m;
    }
    if (chosen == null || chosen['url'] == null) return null;

    final cid = await ensureClientId();
    if (cid == null || cid.isEmpty) return null;
    try {
      final transUri = Uri.parse(chosen['url'].toString()).replace(queryParameters: {'client_id': cid});
      final resp = await _http.get(transUri, headers: _webHeaders).timeout(const Duration(seconds: 7));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['url'] != null && d['url'].toString().startsWith('http')) {
          final durMs = (trackData['duration'] is num) ? (trackData['duration'] as num).toInt() : 0;
          return KodaStreamInfo(
            url: d['url'].toString(),
            permanent: false,
            duration: (durMs / 1000).round(),
            source: 'soundcloud_direct',
            uncensored: true,
          );
        }
      }
    } catch (_) {}
    return null;
  }

  /// Direct SoundCloud playlist/set import via `/resolve`.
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

    // SoundCloud often returns stub `{id}` entries after track #5 — hydrate them in chunks!
    for (int i = 0; i < missingIds.length && out.length < 80; i += 25) {
      final chunk = missingIds.skip(i).take(25).join(',');
      final cid = await ensureClientId();
      if (cid == null) break;
      try {
        final uri = Uri.parse('$_apiBase/tracks').replace(queryParameters: {'ids': chunk, 'client_id': cid});
        final resp = await _http.get(uri, headers: _webHeaders).timeout(const Duration(seconds: 7));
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
}
