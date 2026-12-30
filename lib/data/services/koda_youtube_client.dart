import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/koda_models.dart';
import 'koda_gateway.dart';

/// Direct YouTube Music / YouTube Client via resilient Piped / Invidious public JSON nodes.
/// Supports YouTube Music song search, related tracks (`/streams/{id}` -> `relatedStreams`),
/// direct playlist import, and zero-key fallback if a node times out.
class KodaYouTubeClient {
  static const List<String> _pipedNodes = [
    'https://pipedapi.kavin.rocks',
    'https://pipedapi.adminforge.de',
    'https://api.piped.private.coffee',
  ];

  static const Map<String, String> _headers = {
    'User-Agent': 'Mozilla/5.0 (iPhone; CPU iPhone OS 17_6 like Mac OS X) AppleWebKit/605.1.15',
    'Accept': 'application/json',
    KodaGateway.clientHeaderName: KodaGateway.clientHeaderValue,
  };

  final http.Client _http;
  int _activeNodeIdx = 0;

  KodaYouTubeClient(this._http);

  Future<dynamic> _getJson(String path, Map<String, String> query) async {
    final gwPiped = KodaGateway.pipedGatewayBase;
    if (gwPiped != null) {
      final uri = Uri.parse('$gwPiped$path').replace(queryParameters: query.isEmpty ? null : query);
      try {
        final resp = await _http.get(uri, headers: _headers).timeout(const Duration(seconds: 5));
        if (resp.statusCode == 200) {
          return jsonDecode(utf8.decode(resp.bodyBytes));
        }
      } catch (_) {}
    }

    final fallbackTimeout = gwPiped != null ? const Duration(milliseconds: 2800) : const Duration(seconds: 5);
    for (int offset = 0; offset < _pipedNodes.length; offset++) {
      final idx = (_activeNodeIdx + offset) % _pipedNodes.length;
      final base = _pipedNodes[idx];
      final uri = Uri.parse('$base$path').replace(queryParameters: query.isEmpty ? null : query);
      try {
        final resp = await _http.get(uri, headers: _headers).timeout(fallbackTimeout);
        if (resp.statusCode == 200) {
          _activeNodeIdx = idx;
          return jsonDecode(utf8.decode(resp.bodyBytes));
        }
      } catch (_) {}
    }
    return null;
  }

  static String _extractVideoId(String rawUrl) {
    final m = RegExp(r'(?:v=|/watch\?v=|youtu\.be/|/shorts/)([a-zA-Z0-9_-]{11})').firstMatch(rawUrl);
    return m?.group(1) ?? '';
  }

  KodaTrack? _mapItem(Map<String, dynamic> raw) {
    final url = (raw['url'] ?? '').toString();
    final vid = _extractVideoId(url);
    if (vid.isEmpty) return null;

    final rawTitle = (raw['title'] ?? '').toString().trim();
    if (rawTitle.isEmpty) return null;
    final dur = (raw['duration'] is num) ? (raw['duration'] as num).round() : 0;
    if (dur > 0 && (dur < 35 || dur > 15 * 60)) return null;

    String uploader = (raw['uploaderName'] ?? raw['author'] ?? '')
        .toString()
        .replaceAll(RegExp(r'\s*-\s*Topic$', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s*VEVO$', caseSensitive: false), '')
        .trim();

    String artist = uploader;
    String title = rawTitle;
    final split = rawTitle.split(RegExp(r'\s+[—–-]\s+'));
    if (split.length >= 2 && split.first.length >= 2 && split.first.length <= 42) {
      artist = split.first.trim();
      title = split.sublist(1).join(' - ').trim();
    }
    if (artist.isEmpty) artist = 'YouTube Music';

    final thumb = (raw['thumbnail'] ?? '').toString().trim();
    final cover = thumb.startsWith('http') ? thumb : 'https://i.ytimg.com/vi/$vid/hqdefault.jpg';

    return KodaTrack(
      id: 'yt_$vid',
      ytId: vid,
      title: KodaTrack.cleanTitle(title),
      artist: artist,
      artists: KodaTrack.splitArtists(artist),
      cover: cover,
      duration: dur > 0 ? dur : 180,
      catalogDuration: dur > 0 ? dur : null,
      explicit: rawTitle.toLowerCase().contains('explicit'),
      provider: 'youtube',
    );
  }

  Future<List<KodaTrack>> searchTracks(String query, {int limit = 18}) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    // Prefer YouTube Music songs filter (`music_songs`), fallback to `videos` if sparse
    final data = await _getJson('/search', {'q': q, 'filter': 'music_songs'});
    final items = (data is Map && data['items'] is List) ? data['items'] as List : const [];
    final out = <KodaTrack>[];
    final seen = <String>{};
    for (final item in items.whereType<Map>()) {
      final t = _mapItem(Map<String, dynamic>.from(item));
      if (t != null && seen.add(t.trackKey)) {
        out.add(t);
        if (out.length >= limit) break;
      }
    }
    return out;
  }

  Future<List<KodaTrack>> fetchRelated(String ytVideoId, {int limit = 16}) async {
    final cleanId = ytVideoId.replaceFirst('yt_', '').trim();
    if (cleanId.length < 8) return const [];
    final data = await _getJson('/streams/$cleanId', {});
    if (data is! Map || data['relatedStreams'] is! List) return const [];
    final out = <KodaTrack>[];
    final seen = <String>{};
    for (final item in (data['relatedStreams'] as List).whereType<Map>()) {
      final t = _mapItem(Map<String, dynamic>.from(item));
      if (t != null && t.ytId != cleanId && seen.add(t.trackKey)) {
        out.add(t);
        if (out.length >= limit) break;
      }
    }
    return out;
  }

  Future<({bool ok, String title, List<KodaTrack> tracks})> importPlaylistUrl(String url) async {
    final m = RegExp(r'[?&]list=([a-zA-Z0-9_-]+)').firstMatch(url);
    if (m == null || m.group(1) == null) return (ok: false, title: '', tracks: const <KodaTrack>[]);
    final listId = m.group(1)!;
    final data = await _getJson('/playlists/$listId', {});
    if (data is! Map || data['relatedStreams'] is! List) {
      return (ok: false, title: '', tracks: const <KodaTrack>[]);
    }
    final title = (data['name'] ?? 'YouTube плейлист').toString();
    final out = <KodaTrack>[];
    final seen = <String>{};
    for (final item in (data['relatedStreams'] as List).whereType<Map>()) {
      final t = _mapItem(Map<String, dynamic>.from(item));
      if (t != null && seen.add(t.trackKey)) out.add(t);
    }
    return (ok: out.isNotEmpty, title: title, tracks: out);
  }
}
