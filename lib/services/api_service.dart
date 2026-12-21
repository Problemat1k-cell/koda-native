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
          if (item is Map) likes.add(KodaTrack.fromJson(Map<String, dynamic>.from(item)));
        }
      }

      final pls = <KodaPlaylist>[];
      if (data['playlists'] is List) {
        for (final item in data['playlists'] as List) {
          if (item is Map) pls.add(KodaPlaylist.fromJson(Map<String, dynamic>.from(item)));
        }
      }

      final favArts = <KodaArtist>[];
      if (data['favorite_artists'] is List) {
        for (final item in data['favorite_artists'] as List) {
          if (item is Map) {
            final a = KodaArtist.fromJson(Map<String, dynamic>.from(item));
            if (a.name.isNotEmpty) favArts.add(a);
          }
        }
      }

      final commPls = <KodaPlaylist>[];
      if (data['community_playlists'] is List) {
        for (final item in data['community_playlists'] as List) {
          if (item is Map) commPls.add(KodaPlaylist.fromJson(Map<String, dynamic>.from(item)));
        }
      }

      final friends = <KodaFriend>[];
      if (data['friends'] is List) {
        for (final item in data['friends'] as List) {
          if (item is Map) friends.add(KodaFriend.fromJson(Map<String, dynamic>.from(item)));
        }
      }

      final av = (data['artist_verification'] is Map)
          ? KodaArtistVerification.fromJson(Map<String, dynamic>.from(data['artist_verification'] as Map))
          : const KodaArtistVerification();

      final myRels = <KodaArtistRelease>[];
      if (data['my_releases'] is List) {
        for (final item in data['my_releases'] as List) {
          if (item is Map) myRels.add(KodaArtistRelease.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      final appRels = <KodaArtistRelease>[];
      if (data['approved_releases'] is List) {
        for (final item in data['approved_releases'] as List) {
          if (item is Map) appRels.add(KodaArtistRelease.fromJson(Map<String, dynamic>.from(item)));
        }
      }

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

  Future<List<KodaPlaylist>> fetchCommunityPlaylists({String sessionToken = ''}) async {
    try {
      final resp = await _client
          .get(
            Uri.parse('$baseUrl/api/library?community=1'),
            headers: _headers(sessionToken: sessionToken),
          )
          .timeout(const Duration(seconds: 9));
      if (resp.statusCode != 200) return [];
      final data = jsonDecode(utf8.decode(resp.bodyBytes));
      if (data is Map && data['community_playlists'] is List) {
        return (data['community_playlists'] as List)
            .whereType<Map>()
            .map((m) => KodaPlaylist.fromJson(Map<String, dynamic>.from(m)))
            .toList();
      }
    } catch (_) {}
    return [];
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

  Future<void> savePlaylist(String sessionToken, KodaPlaylist pl) async {
    if (sessionToken.isEmpty) return;
    try {
      await _client
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({
              'action': 'save_playlist',
              'payload': pl.toJson(),
            }),
          )
          .timeout(const Duration(seconds: 10));
    } catch (_) {}
  }

  Future<void> deletePlaylist(String sessionToken, String playlistId) async {
    if (sessionToken.isEmpty) return;
    try {
      await _client
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({
              'action': 'delete_playlist',
              'payload': {'id': playlistId},
            }),
          )
          .timeout(const Duration(seconds: 8));
    } catch (_) {}
  }

  Future<void> saveFavoriteArtists(String sessionToken, List<KodaArtist> artists) async {
    if (sessionToken.isEmpty) return;
    try {
      await _client
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({
              'action': 'save_favorite_artists',
              'payload': {'artists': artists.map((a) => a.toJson()).toList()},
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


  // ==================== FRIENDS & LIVE NOW PLAYING ====================
  Future<void> updateNowPlaying(String sessionToken, KodaTrack? track, {required bool isPlaying}) async {
    if (sessionToken.isEmpty) return;
    try {
      await _client
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({
              'action': 'update_now_playing',
              'payload': track == null
                  ? null
                  : {
                      'title': track.title,
                      'artist': track.artistsDisplay,
                      'cover': track.cover,
                      'track_key': track.trackKey,
                      'duration': track.duration,
                      'is_playing': isPlaying,
                    },
            }),
          )
          .timeout(const Duration(seconds: 7));
    } catch (_) {}
  }

  Future<({List<KodaFriend> users, String? error})> searchUsers(String sessionToken, String query) async {
    try {
      final qEnc = Uri.encodeQueryComponent(query.trim());
      final resp = await _client
          .get(
            Uri.parse('$baseUrl/api/library?friends_search=1&q=$qEnc'),
            headers: _headers(sessionToken: sessionToken),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode != 200) return (users: const <KodaFriend>[], error: 'Ошибка поиска');
      final data = jsonDecode(utf8.decode(resp.bodyBytes));
      if (data is Map && data['users'] is List) {
        final list = (data['users'] as List)
            .whereType<Map>()
            .map((m) => KodaFriend.fromJson(Map<String, dynamic>.from(m)))
            .toList();
        return (users: list, error: null);
      }
      return (users: const <KodaFriend>[], error: null);
    } catch (_) {
      return (users: const <KodaFriend>[], error: 'Нет связи с сервером');
    }
  }

  Future<({bool ok, bool isFriend, List<KodaFriend> friends})> toggleFriend(String sessionToken, int friendTgId, {bool? add}) async {
    if (sessionToken.isEmpty) return (ok: false, isFriend: false, friends: const <KodaFriend>[]);
    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({
              'action': 'toggle_friend',
              'payload': {
                'friend_tg_id': friendTgId,
                if (add != null) 'add': add,
              },
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final data = jsonDecode(utf8.decode(resp.bodyBytes));
        if (data is Map && data['ok'] == true) {
          final list = (data['friends'] is List)
              ? (data['friends'] as List).whereType<Map>().map((m) => KodaFriend.fromJson(Map<String, dynamic>.from(m))).toList()
              : const <KodaFriend>[];
          return (ok: true, isFriend: data['is_friend'] == true, friends: list);
        }
      }
    } catch (_) {}
    return (ok: false, isFriend: false, friends: const <KodaFriend>[]);
  }

  Future<KodaFriendProfileData?> fetchFriendProfile(String sessionToken, int targetTgId) async {
    try {
      final resp = await _client
          .get(
            Uri.parse('$baseUrl/api/library?friend_profile=$targetTgId&_t=${DateTime.now().millisecondsSinceEpoch}'),
            headers: _headers(sessionToken: sessionToken),
          )
          .timeout(const Duration(seconds: 12));
      if (resp.statusCode != 200) return null;
      final data = jsonDecode(utf8.decode(resp.bodyBytes));
      if (data is! Map || data['profile'] is! Map) return null;

      final pMap = Map<String, dynamic>.from(data['profile'] as Map);
      final friend = KodaFriend.fromJson(pMap);
      final priv = data['privacy'] is Map ? Map<String, dynamic>.from(data['privacy'] as Map) : <String, dynamic>{};

      final likes = <KodaTrack>[];
      if (data['recent_likes'] is List) {
        for (final item in data['recent_likes'] as List) {
          if (item is Map) likes.add(KodaTrack.fromJson(Map<String, dynamic>.from(item)));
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
      final pls = <KodaPlaylist>[];
      if (data['playlists'] is List) {
        for (final item in data['playlists'] as List) {
          if (item is Map) pls.add(KodaPlaylist.fromJson(Map<String, dynamic>.from(item)));
        }
      }

      return KodaFriendProfileData(
        friend: friend,
        bannerUrl: (pMap['banner_url'] ?? '').toString(),
        likesCount: (data['likes_count'] is num) ? (data['likes_count'] as num).toInt() : likes.length,
        recentLikes: likes,
        favoriteArtists: favArts,
        playlists: pls,
        isFriend: data['is_friend'] == true,
        tasteMatch: (data['taste_match'] is num) ? (data['taste_match'] as num).round() : null,
        hideLikes: priv['hide_likes'] == true,
        hidePlaylists: priv['hide_playlists'] == true,
        hideFavArtists: priv['hide_fav_artists'] == true,
      );
    } catch (_) {
      return null;
    }
  }


  // ==================== KODA FOR ARTISTS & ADMIN PANEL ====================
  Future<({bool ok, String? error})> applyArtistVerification(
    String sessionToken, {
    required String stageName,
    required String genre,
    required String socialLink,
    required String proofNote,
  }) async {
    if (sessionToken.isEmpty) return (ok: false, error: 'Сначала войдите через Telegram');
    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({
              'action': 'apply_artist_verification',
              'payload': {
                'stage_name': stageName.trim(),
                'genre': genre.trim(),
                'social_link': socialLink.trim(),
                'proof_note': proofNote.trim(),
                'agreed_rights': true,
              },
            }),
          )
          .timeout(const Duration(seconds: 12));
      final data = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && data is Map && data['ok'] == true) {
        return (ok: true, error: null);
      }
      return (ok: false, error: (data is Map && data['error'] != null) ? data['error'].toString() : 'Ошибка отправки заявки');
    } catch (_) {
      return (ok: false, error: 'Нет связи с сервером');
    }
  }

  Future<({bool ok, String? error})> submitArtistTrack(
    String sessionToken, {
    required String title,
    required String artist,
    String feat = '',
    String genre = 'Хип-хоп',
    required String audioUrl,
    String coverUrl = '',
    int duration = 180,
  }) async {
    if (sessionToken.isEmpty) return (ok: false, error: 'Сначала войдите через Telegram');
    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({
              'action': 'submit_artist_track',
              'payload': {
                'title': title.trim(),
                'artist': artist.trim(),
                'feat': feat.trim(),
                'genre': genre.trim(),
                'audio_url': audioUrl.trim(),
                'cover_url': coverUrl.trim(),
                'duration': duration,
              },
            }),
          )
          .timeout(const Duration(seconds: 14));
      final data = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && data is Map && data['ok'] == true) {
        return (ok: true, error: null);
      }
      return (ok: false, error: (data is Map && data['error'] != null) ? data['error'].toString() : 'Не удалось загрузить релиз');
    } catch (_) {
      return (ok: false, error: 'Нет связи с сервером');
    }
  }

  Future<bool> deleteMyArtistTrack(String sessionToken, String trackId) async {
    if (sessionToken.isEmpty) return false;
    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({
              'action': 'delete_my_artist_track',
              'payload': {'track_id': trackId},
            }),
          )
          .timeout(const Duration(seconds: 10));
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<Map<String, dynamic>?> fetchAdminDashboard(String sessionToken) async {
    if (sessionToken.isEmpty) return null;
    try {
      final resp = await _client
          .get(
            Uri.parse('$baseUrl/api/library?admin_dashboard=1&_t=${DateTime.now().millisecondsSinceEpoch}'),
            headers: _headers(sessionToken: sessionToken),
          )
          .timeout(const Duration(seconds: 14));
      if (resp.statusCode != 200) return null;
      final data = jsonDecode(utf8.decode(resp.bodyBytes));
      return data is Map ? Map<String, dynamic>.from(data) : null;
    } catch (_) {
      return null;
    }
  }

  Future<bool> adminSetMaintenance(
    String sessionToken, {
    required bool maintenance,
    required String title,
    required String message,
    required String eta,
    required bool autoApproveTracks,
  }) async {
    if (sessionToken.isEmpty) return false;
    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({
              'action': 'admin_set_maintenance',
              'payload': {
                'maintenance': maintenance,
                'title': title,
                'message': message,
                'eta': eta,
                'auto_approve_tracks': autoApproveTracks,
              },
            }),
          )
          .timeout(const Duration(seconds: 10));
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<bool> adminReviewArtist(String sessionToken, int targetTgId, String decision, {String reason = ''}) async {
    if (sessionToken.isEmpty) return false;
    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({
              'action': 'admin_review_artist',
              'payload': {
                'target_tg_id': targetTgId,
                'decision': decision,
                'reason': reason,
              },
            }),
          )
          .timeout(const Duration(seconds: 10));
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  Future<bool> adminReviewTrack(String sessionToken, String trackId, String decision, {String reason = ''}) async {
    if (sessionToken.isEmpty) return false;
    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({
              'action': 'admin_review_track',
              'payload': {
                'track_id': trackId,
                'decision': decision,
                'reason': reason,
              },
            }),
          )
          .timeout(const Duration(seconds: 10));
      return resp.statusCode == 200;
    } catch (_) {
      return false;
    }
  }

  // ==================== FAST ITUNES SEARCH (mzstatic.com CDN — INSTANT IN RUSSIA!) ====================
  Future<List<KodaTrack>> searchItunesTracks(String query, {int limit = 8, String country = 'RU'}) async {
    try {
      final qEnc = Uri.encodeQueryComponent(query.trim());
      final resp = await _client
          .get(Uri.parse('https://itunes.apple.com/search?term=$qEnc&entity=song&limit=$limit&country=$country'))
          .timeout(const Duration(seconds: 5));
      if (resp.statusCode != 200) return [];
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (d is! Map || d['results'] is! List) return [];
      final out = <KodaTrack>[];
      final seen = <String>{};
      for (final item in d['results'] as List) {
        if (item is Map && item['trackName'] != null && item['artistName'] != null) {
          final artName = item['artistName'].toString();
          final rawCov = (item['artworkUrl100'] ?? '').toString();
          final cov = rawCov.startsWith('http') ? rawCov.replaceAll('100x100bb', '600x600bb') : '';
          final durMs = (item['trackTimeMillis'] is num) ? (item['trackTimeMillis'] as num).round() : 180000;
          final dur = (durMs / 1000).round();
          final t = KodaTrack(
            id: 'it_${item['trackId']}',
            title: KodaTrack.cleanTitle(item['trackName'].toString()),
            artist: artName,
            artists: KodaTrack.splitArtists(artName),
            album: (item['collectionName'] ?? '').toString(),
            cover: cov,
            duration: dur,
            catalogDuration: dur,
            genre: (item['primaryGenreName'] ?? '').toString(),
          );
          if (seen.add(t.trackKey)) out.add(t);
        }
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  // ==================== DEEZER DIRECT HELPERS ====================
  static bool _isPlaceholderPic(String url) {
    final u = url.toLowerCase();
    return u.isEmpty ||
        u.contains('/artist//') ||
        u.contains('d41d8cd98f00b204e9800998ecf8427e') ||
        u.contains('/artist/default');
  }

  KodaTrack _mapDeezerTrack(Map d, {String fallbackAlbum = '', String fallbackCover = ''}) {
    final artObj = d['artist'] is Map ? d['artist'] as Map : null;
    final albObj = d['album'] is Map ? d['album'] as Map : null;
    final artName = (artObj?['name'] ?? 'Unknown').toString();
    final dur = (d['duration'] is num) ? (d['duration'] as num).round() : 180;
    final cov = (albObj?['cover_big'] ?? albObj?['cover_xl'] ?? albObj?['cover_medium'] ?? fallbackCover).toString();
    final contrib = (d['contributors'] is List && (d['contributors'] as List).isNotEmpty)
        ? (d['contributors'] as List).whereType<Map>().map((c) => (c['name'] ?? '').toString()).where((s) => s.isNotEmpty).toList()
        : KodaTrack.splitArtists(artName);
    return KodaTrack(
      id: 'dz_${d['id']}',
      title: KodaTrack.cleanTitle(d['title'].toString()),
      artist: contrib.join(', '),
      artists: contrib,
      album: (albObj?['title'] ?? fallbackAlbum).toString(),
      cover: cov,
      duration: dur,
      catalogDuration: dur,
    );
  }

  Future<List<KodaTrack>> searchDeezerTracks(String query, {int limit = 10}) async {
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
          final t = _mapDeezerTrack(d);
          if (seen.add(t.trackKey)) out.add(t);
        }
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  Future<List<KodaAlbum>> searchDeezerAlbums(String query, {int limit = 8}) async {
    try {
      final qEnc = Uri.encodeQueryComponent(query.trim());
      final resp = await _client
          .get(Uri.parse('https://api.deezer.com/search/album?q=$qEnc&limit=$limit'))
          .timeout(const Duration(seconds: 6));
      if (resp.statusCode != 200) return [];
      final dz = jsonDecode(utf8.decode(resp.bodyBytes));
      if (dz is! Map || dz['data'] is! List) return [];
      final out = <KodaAlbum>[];
      final seen = <String>{};
      for (final a in dz['data'] as List) {
        if (a is Map && a['title'] != null) {
          final title = a['title'].toString();
          if (seen.add(title.toLowerCase())) {
            final art = a['artist'] is Map ? (a['artist']['name'] ?? '').toString() : '';
            out.add(KodaAlbum(
              id: 'dz_alb_${a['id']}',
              dzId: (a['id'] is num) ? (a['id'] as num).toInt() : null,
              title: title,
              artist: art,
              cover: (a['cover_big'] ?? a['cover_xl'] ?? a['cover_medium'] ?? '').toString(),
            ));
          }
        }
      }
      return out;
    } catch (_) {
      return [];
    }
  }

  Future<List<KodaTrack>> fetchChartTracks(String region) async {
    final seen = <String>{};
    final out = <KodaTrack>[];
    void addUnique(KodaTrack t) {
      if (t.title.isNotEmpty && t.cover.isNotEmpty && seen.add(t.trackKey)) out.add(t);
    }

    final seeds = region == 'GLOBAL'
        ? ['The Weeknd', 'Travis Scott', 'Billie Eilish', 'Playboi Carti', 'Kendrick Lamar', 'Drake']
        : ['Скриптонит', 'Macan', 'Kai Angel', 'Friendly Thug 52 NGG', 'SALUKI', 'ANIKV', 'madk1d', 'Три дня дождя'];
    final country = region == 'GLOBAL' ? 'US' : 'RU';

    // Use Apple iTunes CDN (is1-ssl.mzstatic.com) -> loads instantaneously everywhere including RU!
    final batches = await Future.wait(seeds.take(6).map((s) => searchItunesTracks(s, limit: 2, country: country)));
    for (int round = 0; round < 2; round++) {
      for (final b in batches) {
        if (round < b.length) addUnique(b[round]);
      }
    }
    if (out.length < 6) {
      final fb = await Future.wait(seeds.take(4).map((s) => searchDeezerTracks(s, limit: 2)));
      for (final b in fb) {
        for (final t in b) {
          addUnique(t);
        }
      }
    }
    return out.take(10).toList();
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

  // ==================== HD COVER RESOLVER (iTunes 600x600 + Deezer Fallback) ====================
  static final Map<String, String> _resolvedCoverCache = {};
  static final Map<String, Future<String?>> _coverInFlight = {};

  static void seedResolvedCovers(Map<String, String> map) {
    _resolvedCoverCache.addAll(map);
  }

  static Map<String, String> exportResolvedCovers() => Map<String, String>.from(_resolvedCoverCache);

  static String? cachedResolvedCover(String artist, String title) {
    final k = '${artist.trim().toLowerCase()}__${title.trim().toLowerCase()}';
    return _resolvedCoverCache[k];
  }

  Future<String?> resolveTrackCover(String artist, String title) {
    final cleanA = artist.split(',').first.trim();
    final cleanT = KodaTrack.cleanTitle(title);
    final key = '${artist.trim().toLowerCase()}__${title.trim().toLowerCase()}';
    if (_resolvedCoverCache.containsKey(key)) {
      final v = _resolvedCoverCache[key]!;
      return Future.value(v.isEmpty ? null : v);
    }
    if (_coverInFlight.containsKey(key)) return _coverInFlight[key]!;

    final fut = _fetchCoverFromCatalogs(cleanA, cleanT).then((url) {
      _resolvedCoverCache[key] = url ?? '';
      _coverInFlight.remove(key);
      return url;
    });
    _coverInFlight[key] = fut;
    return fut;
  }

  Future<String?> _fetchCoverFromCatalogs(String artist, String title) async {
    final q = '$artist $title'.trim();
    if (q.isEmpty) return null;
    // 1. Primary: KODA Server Yandex Smart Search (instant avatars.yandex.net + covers ALL Russian underground!)
    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl/api/import'),
            headers: _headers(),
            body: jsonEncode({'action': 'smart_search', 'query': q}),
          )
          .timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        final data = jsonDecode(utf8.decode(resp.bodyBytes));
        if (data is Map && data['tracks'] is List) {
          for (final item in data['tracks'] as List) {
            if (item is Map) {
              final cov = (item['cover'] ?? '').toString();
              if (cov.startsWith('http')) return cov;
            }
          }
        }
      }
    } catch (_) {}

    // 2. Secondary: Apple iTunes RU (mzstatic.com)
    try {
      final qEnc = Uri.encodeQueryComponent(q);
      final r = await _client
          .get(Uri.parse('https://itunes.apple.com/search?term=$qEnc&entity=song&limit=3&country=RU'))
          .timeout(const Duration(seconds: 5));
      if (r.statusCode == 200) {
        final d = jsonDecode(utf8.decode(r.bodyBytes));
        if (d is Map && d['results'] is List) {
          for (final item in d['results'] as List) {
            if (item is Map && item['artworkUrl100'] != null) {
              final raw = item['artworkUrl100'].toString();
              if (raw.startsWith('http')) return raw.replaceAll('100x100bb', '600x600bb');
            }
          }
        }
      }
    } catch (_) {}
    return null;
  }

  // ==================== IMPORT PLAYLISTS (URL / YANDEX LOGIN / TEXT) ====================
  Future<({bool ok, String title, String platform, List<KodaTrack> tracks, String? error})> importByUrl(String url) async {
    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl/api/import'),
            headers: _headers(),
            body: jsonEncode({'url': url.trim()}),
          )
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
      final err = (data is Map && data['error'] != null)
          ? data['error'].toString()
          : 'Не удалось прочитать плейлист. Проверьте, что ссылка открыта.';
      return (ok: false, title: '', platform: '', tracks: const <KodaTrack>[], error: err);
    } catch (_) {
      return (ok: false, title: '', platform: '', tracks: const <KodaTrack>[], error: 'Таймаут или нет связи с сервером');
    }
  }

  Future<({bool ok, List<Map<String, dynamic>> playlists, String? error})> lookupYandexUser(String login) async {
    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl/api/import'),
            headers: _headers(),
            body: jsonEncode({'action': 'yandex_user', 'login': login.trim()}),
          )
          .timeout(const Duration(seconds: 15));
      final data = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && data is Map && data['ok'] == true && data['playlists'] is List) {
        final pls = (data['playlists'] as List).whereType<Map>().map((m) => Map<String, dynamic>.from(m)).toList();
        return (ok: true, playlists: pls, error: null);
      }
      final err = (data is Map && data['error'] != null)
          ? data['error'].toString()
          : 'Открытые плейлисты по этому логину не найдены';
      return (ok: false, playlists: const <Map<String, dynamic>>[], error: err);
    } catch (_) {
      return (ok: false, playlists: const <Map<String, dynamic>>[], error: 'Нет связи с сервером');
    }
  }

  Future<List<KodaTrack>> matchTextLinesToTracks(List<String> rawLines) async {
    final cleanLines = rawLines
        .map((l) => l.replaceAll(RegExp(r'^\s*\d+[\.\)]\s*'), '').trim())
        .where((l) => l.length >= 3)
        .take(60)
        .toList();
    final out = <KodaTrack>[];
    final seen = <String>{};
    for (int i = 0; i < cleanLines.length; i += 4) {
      final chunk = cleanLines.skip(i).take(4).toList();
      final res = await Future.wait(chunk.map((q) => searchDeezerTracks(q, limit: 1)));
      for (final arr in res) {
        if (arr.isNotEmpty && seen.add(arr.first.trackKey)) {
          out.add(arr.first);
        }
      }
    }
    return out;
  }

  // ==================== WAVE & COLLECTIONS (100% Web Parity!) ====================
  Future<({List<KodaTrack> tracks, bool networkError})> fetchWave({
    KodaWaveFilters filters = const KodaWaveFilters(),
    String mode = 'wave',
    List<String> seedArtists = const [],
    List<String> likedYmIds = const [],
    List<String> likedQueries = const [],
    List<String> dislikedArtists = const [],
    double? langRatioRu,
    List<String> excludeKeys = const [],
    List<String> excludeTitles = const [],
    int limit = 22,
  }) async {
    bool serverOk = false;
    final isLikesMode = mode == 'likes';
    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl/api/import'),
            headers: _headers(),
            body: jsonEncode({
              'action': 'wave',
              'mode': mode,
              'mood': isLikesMode ? '' : filters.mood,
              'activity': isLikesMode ? '' : filters.activity,
              'scene': isLikesMode ? 'Всё' : filters.scene,
              'character': isLikesMode ? '' : filters.character,
              'lang': isLikesMode ? 'Любой' : filters.lang,
              'era': isLikesMode ? 'Любая' : filters.era,
              'genres': isLikesMode ? const [] : filters.genres,
              'no_ai_tracks': filters.noAiTracks,
              'vocal_only': filters.vocalOnly,
              'no_repeat': filters.noRepeat,
              'use_likes': filters.useLikes,
              'pro_enabled': filters.proEnabled,
              'bpm': filters.bpm,
              'discovery': filters.discovery,
              'bass': filters.bass,
              'popularity': filters.popularity,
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

    final baseSeeds = List<String>.of(_moodFallbackSeeds[filters.mood] ?? _moodFallbackSeeds['']!);
    if (filters.mood.isEmpty && seedArtists.isNotEmpty) {
      baseSeeds.insertAll(0, seedArtists.take(3));
    }
    final picked = baseSeeds.toSet().toList()..shuffle(Random());
    final queries = picked.take(5).toList();
    final batches = await Future.wait(queries.map((q) => searchItunesTracks(q, limit: 5)));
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
    final batches = await Future.wait(queries.take(4).map((q) => searchItunesTracks(q, limit: 5)));
    final seen = <String>{};
    final out = <KodaTrack>[];
    for (int r = 0; r < 5; r++) {
      for (final b in batches) {
        if (r < b.length && seen.add(b[r].trackKey)) out.add(b[r]);
      }
    }
    return out;
  }

  Future<List<KodaTrack>> fetchSimilarTracks(KodaTrack track) async {
    final res = await fetchWave(
      seedArtists: track.artists.take(3).toList(),
      excludeKeys: [track.trackKey],
      limit: 12,
    );
    if (res.tracks.isNotEmpty) {
      return res.tracks.where((t) => t.trackKey != track.trackKey).take(8).toList();
    }
    final dz = await searchDeezerTracks(track.primaryArtist, limit: 10);
    return dz.where((t) => t.trackKey != track.trackKey).take(8).toList();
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

  // ==================== FULL ARTIST DISCOGRAPHY (Yandex + Deezer Merged!) ====================
  Future<KodaArtistFullData> fetchArtistFull(String artistName, {String initialPicture = ''}) async {
    final lowName = artistName.trim().toLowerCase();

    // Run Yandex artist_full and Deezer artist search in parallel!
    final ymFuture = _client
        .post(
          Uri.parse('$baseUrl/api/import'),
          headers: _headers(),
          body: jsonEncode({'action': 'artist_full', 'artist': artistName}),
        )
        .timeout(const Duration(seconds: 11))
        .then((r) => r.statusCode == 200 ? jsonDecode(utf8.decode(r.bodyBytes)) : null)
        .catchError((_) => null);

    final dzSearchFuture = _client
        .get(Uri.parse('https://api.deezer.com/search/artist?q=${Uri.encodeQueryComponent(artistName)}&limit=3'))
        .timeout(const Duration(seconds: 6))
        .then((r) => r.statusCode == 200 ? jsonDecode(utf8.decode(r.bodyBytes)) : null)
        .catchError((_) => null);

    final results = await Future.wait([ymFuture, dzSearchFuture]);
    final ymData = results[0] is Map ? results[0] as Map : null;
    final dzSearch = results[1] is Map ? results[1] as Map : null;

    // Fetch Deezer full top tracks (50), albums (25), and related artists (12) if artist found on Deezer
    Map? dzArtistObj;
    if (dzSearch != null && dzSearch['data'] is List && (dzSearch['data'] as List).isNotEmpty) {
      final list = (dzSearch['data'] as List).whereType<Map>().toList();
      dzArtistObj = list.firstWhere(
        (a) => (a['name'] ?? '').toString().toLowerCase() == lowName,
        orElse: () => list.first,
      );
    }

    final dzTracks = <KodaTrack>[];
    final dzAlbums = <KodaAlbum>[];
    final dzRelated = <KodaArtist>[];

    if (dzArtistObj != null && dzArtistObj['id'] != null) {
      final dzId = dzArtistObj['id'];
      final dzBatch = await Future.wait([
        _client.get(Uri.parse('https://api.deezer.com/artist/$dzId/top?limit=50')).timeout(const Duration(seconds: 6)).then((r) => r.statusCode == 200 ? jsonDecode(utf8.decode(r.bodyBytes)) : null).catchError((_) => null),
        _client.get(Uri.parse('https://api.deezer.com/artist/$dzId/albums?limit=25')).timeout(const Duration(seconds: 6)).then((r) => r.statusCode == 200 ? jsonDecode(utf8.decode(r.bodyBytes)) : null).catchError((_) => null),
        _client.get(Uri.parse('https://api.deezer.com/artist/$dzId/related?limit=12')).timeout(const Duration(seconds: 6)).then((r) => r.statusCode == 200 ? jsonDecode(utf8.decode(r.bodyBytes)) : null).catchError((_) => null),
      ]);
      if (dzBatch[0] is Map && (dzBatch[0] as Map)['data'] is List) {
        for (final item in (dzBatch[0] as Map)['data'] as List) {
          if (item is Map && item['title'] != null) dzTracks.add(_mapDeezerTrack(item));
        }
      }
      if (dzBatch[1] is Map && (dzBatch[1] as Map)['data'] is List) {
        for (final a in (dzBatch[1] as Map)['data'] as List) {
          if (a is Map && a['title'] != null) {
            dzAlbums.add(KodaAlbum(
              id: 'dz_alb_${a['id']}',
              dzId: (a['id'] is num) ? (a['id'] as num).toInt() : null,
              title: a['title'].toString(),
              artist: (dzArtistObj['name'] ?? artistName).toString(),
              cover: (a['cover_xl'] ?? a['cover_big'] ?? a['cover_medium'] ?? '').toString(),
              year: (a['release_date'] ?? '').toString().length >= 4 ? a['release_date'].toString().substring(0, 4) : '',
            ));
          }
        }
      }
      if (dzBatch[2] is Map && (dzBatch[2] as Map)['data'] is List) {
        for (final r in (dzBatch[2] as Map)['data'] as List) {
          if (r is Map && r['name'] != null) {
            final pic = (r['picture_big'] ?? r['picture_medium'] ?? '').toString();
            dzRelated.add(KodaArtist(
              name: r['name'].toString(),
              picture: _isPlaceholderPic(pic) ? '' : pic,
            ));
          }
        }
      }
    }

    // Merge tracks (Popular first -> Deezer top -> Full Yandex discography)
    final seenT = <String>{};
    final allTracks = <KodaTrack>[];
    void pushTrack(KodaTrack t) {
      if (t.title.isEmpty) return;
      final normKey = KodaTrack.cleanTitle(t.title).toLowerCase().replaceAll(RegExp(r'[^a-zа-яё0-9]'), '');
      final key = normKey.length >= 2 ? normKey : t.trackKey;
      if (seenT.add(key)) allTracks.add(t);
    }

    if (ymData != null && ymData['ok'] == true) {
      if (ymData['popularTracks'] is List) {
        for (final item in ymData['popularTracks'] as List) {
          if (item is Map) pushTrack(KodaTrack.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    for (final t in dzTracks) {
      pushTrack(t);
    }
    if (ymData != null && ymData['ok'] == true && ymData['allTracks'] is List) {
      for (final item in ymData['allTracks'] as List) {
        if (item is Map) pushTrack(KodaTrack.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    if (allTracks.isEmpty) {
      final fb = await searchDeezerTracks(artistName, limit: 25);
      for (final t in fb) {
        pushTrack(t);
      }
    }

    // Merge albums
    final seenAlb = <String>{};
    final albums = <KodaAlbum>[];
    void pushAlbum(KodaAlbum a) {
      final k = a.title.toLowerCase().replaceAll(RegExp(r'[^a-zа-яё0-9]'), '');
      if (k.isNotEmpty && seenAlb.add(k)) albums.add(a);
    }
    if (ymData != null && ymData['ok'] == true && ymData['albums'] is List) {
      for (final item in ymData['albums'] as List) {
        if (item is Map) pushAlbum(KodaAlbum.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    for (final a in dzAlbums) {
      pushAlbum(a);
    }
    albums.sort((a, b) => (int.tryParse(b.year) ?? 0).compareTo(int.tryParse(a.year) ?? 0));

    // Merge similar artists
    final seenRel = <String>{lowName};
    final similar = <KodaArtist>[];
    void pushSim(KodaArtist a) {
      if (a.name.isNotEmpty && seenRel.add(a.name.toLowerCase())) similar.add(a);
    }
    if (ymData != null && ymData['ok'] == true && ymData['similarArtists'] is List) {
      for (final item in ymData['similarArtists'] as List) {
        if (item is Map) pushSim(KodaArtist.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    for (final a in dzRelated) {
      pushSim(a);
    }

    // Best artist portrait & listener count
    final ymArtMap = (ymData != null && ymData['artist'] is Map) ? ymData['artist'] as Map : null;
    final ymPic = (ymArtMap?['cover'] ?? '').toString();
    final dzPicRaw = (dzArtistObj?['picture_xl'] ?? dzArtistObj?['picture_big'] ?? '').toString();
    final dzPic = _isPlaceholderPic(dzPicRaw) ? '' : dzPicRaw;
    String bestPic = ymPic.isNotEmpty ? ymPic : (dzPic.isNotEmpty ? dzPic : initialPicture);
    if (bestPic.isEmpty) {
      if (albums.isNotEmpty && albums.first.cover.isNotEmpty) {
        bestPic = albums.first.cover;
      } else if (allTracks.isNotEmpty && allTracks.first.cover.isNotEmpty) {
        bestPic = allTracks.first.cover;
      }
    }

    final dzFans = (dzArtistObj?['nb_fan'] is num) ? (dzArtistObj!['nb_fan'] as num).toInt() : 0;
    final ymFans = (ymArtMap?['likesCount'] is num) ? (ymArtMap!['likesCount'] as num).toInt() : 0;

    return KodaArtistFullData(
      artist: KodaArtist(
        name: (ymArtMap?['name'] ?? dzArtistObj?['name'] ?? artistName).toString(),
        picture: bestPic,
        fans: dzFans > 0 ? dzFans : ymFans,
      ),
      allTracks: allTracks,
      albums: albums,
      similarArtists: similar.take(12).toList(),
    );
  }

  Future<List<KodaTrack>> fetchAlbumTracks(KodaAlbum album) async {
    if (album.ymId != null && album.ymId!.isNotEmpty) {
      try {
        final r = await _client
            .post(
              Uri.parse('$baseUrl/api/import'),
              headers: _headers(),
              body: jsonEncode({'action': 'ym_album', 'album_id': album.ymId}),
            )
            .timeout(const Duration(seconds: 9));
        if (r.statusCode == 200) {
          final d = jsonDecode(utf8.decode(r.bodyBytes));
          if (d is Map && d['ok'] == true && d['tracks'] is List) {
            final list = (d['tracks'] as List)
                .whereType<Map>()
                .map((m) => KodaTrack.fromJson(Map<String, dynamic>.from(m)))
                .toList();
            if (list.isNotEmpty) return list;
          }
        }
      } catch (_) {}
    }
    if (album.dzId != null) {
      try {
        final r = await _client
            .get(Uri.parse('https://api.deezer.com/album/${album.dzId}/tracks?limit=50'))
            .timeout(const Duration(seconds: 7));
        if (r.statusCode == 200) {
          final d = jsonDecode(utf8.decode(r.bodyBytes));
          if (d is Map && d['data'] is List) {
            final list = (d['data'] as List)
                .whereType<Map>()
                .where((m) => m['title'] != null)
                .map((m) => _mapDeezerTrack(m, fallbackAlbum: album.title, fallbackCover: album.cover))
                .toList();
            if (list.isNotEmpty) return list;
          }
        }
      } catch (_) {}
    }
    return searchDeezerTracks('${album.artist} ${album.title}', limit: 14);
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
    final albums = <KodaAlbum>[];
    final seenAlb = <String>{};
    String serverAlt = '';

    try {
      final resp = await _client
          .post(
            Uri.parse('$baseUrl/api/import'),
            headers: _headers(),
            body: jsonEncode({'action': 'smart_search', 'query': q}),
          )
          .timeout(const Duration(seconds: 7));
      if (resp.statusCode == 200) {
        final data = jsonDecode(utf8.decode(resp.bodyBytes));
        if (data is Map && data['ok'] == true) {
          if (data['altQuery'] != null) serverAlt = data['altQuery'].toString().trim();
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
          if (data['albums'] is List) {
            for (final al in data['albums'] as List) {
              if (al is Map && al['title'] != null) {
                final alb = KodaAlbum.fromJson(Map<String, dynamic>.from(al));
                if (seenAlb.add(alb.title.toLowerCase())) albums.add(alb);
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
    if (albums.length < 4) {
      final dzAlb = await searchDeezerAlbums(q, limit: 6);
      for (final a in dzAlb) {
        if (seenAlb.add(a.title.toLowerCase())) albums.add(a);
      }
    }

    // ONLY display altQuery banner if the original query did NOT match top artist/track AND flipped query DID match!
    String displayAlt = '';
    final qLow = q.toLowerCase();
    final altLow = serverAlt.toLowerCase();
    if (altLow.isNotEmpty && altLow != qLow) {
      final origMatched = artists.any((a) => a.name.toLowerCase().contains(qLow)) ||
          tracks.any((t) => t.title.toLowerCase().contains(qLow) || t.artist.toLowerCase().contains(qLow));
      final altMatched = artists.any((a) => a.name.toLowerCase().contains(altLow)) ||
          tracks.any((t) => t.title.toLowerCase().contains(altLow) || t.artist.toLowerCase().contains(altLow));
      if (!origMatched && altMatched) {
        displayAlt = serverAlt;
      }
    }

    return KodaSearchResult(
      tracks: tracks.take(24).toList(),
      artists: artists.take(8).toList(),
      albums: albums.take(8).toList(),
      altQuery: displayAlt,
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
