import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/track.dart';
import '../services/api_service.dart';
import '../services/audio_handler.dart';
import '../services/offline_service.dart';

class KodaMoodPreset {
  final String id;
  final String label;
  final String subtitle;
  const KodaMoodPreset(this.id, this.label, this.subtitle);
}

class KodaAppState extends ChangeNotifier {
  static const _kSessionToken = 'koda_native_session_token_v1';
  static const _kProfileJson = 'koda_native_profile_v1';
  static const _kSettingsJson = 'koda_native_settings_v1';
  static const _kLikesJson = 'koda_native_likes_v1';
  static const _kPlaylistsJson = 'koda_native_playlists_v1';
  static const _kFavArtistsJson = 'koda_native_fav_artists_v1';
  static const _kHistoryJson = 'koda_native_history_v1';
  static const _kDislikedArtists = 'koda_native_disliked_artists_v1';
  static const _kFriendsJson = 'koda_native_friends_v1';
  static const _kSearchHistory = 'koda_native_search_history_v1';
  static const _kCoverCache = 'koda_native_cover_cache_v1';
  static const _kSceneCovers = 'koda_native_scene_covers_v1';

  static const List<KodaMoodPreset> moods = [
    KodaMoodPreset('', 'Чередом', 'Умный поток под ваш вкус'),
    KodaMoodPreset('phonk', 'Фонк', 'Дрифт, бас и агрессия'),
    KodaMoodPreset('night', 'Ночной', 'Ночной город'),
    KodaMoodPreset('drive', 'Драйв', 'Скорость и бас'),
    KodaMoodPreset('under', 'Андер', 'Новая школа и андер'),
    KodaMoodPreset('sad', 'Грусть', 'Меланхолия и лирика'),
    KodaMoodPreset('chill', 'Чилл', 'Мягкий вайб'),
    KodaMoodPreset('energy', 'Бодрый', 'Заряд и ритм'),
  ];

  final ValueNotifier<Duration> positionNotifier = ValueNotifier<Duration>(Duration.zero);
  final ValueNotifier<Duration> durationNotifier = ValueNotifier<Duration>(Duration.zero);

  final KodaApiService api;
  final KodaOfflineService offline;
  final KodaAudioHandler audio;

  String _sessionToken = '';
  KodaUserProfile? _profile;
  KodaSettings _settings = const KodaSettings();
  List<KodaTrack> _likes = [];
  List<KodaPlaylist> _playlists = [];
  List<KodaPlaylist> _communityPlaylists = [];
  List<KodaArtist> _favoriteArtists = [];
  List<KodaFriend> _friends = [];
  bool _isAdmin = false;
  KodaArtistVerification _artistVerification = const KodaArtistVerification();
  List<KodaArtistRelease> _myReleases = [];
  List<KodaArtistRelease> _approvedReleases = [];
  List<String> _searchHistory = [];
  List<KodaTrack> _history = [];

  List<KodaTrack> _waveTracks = [];
  KodaWaveFilters _waveFilters = const KodaWaveFilters();
  bool _loadingWave = true;
  bool _isOfflineMode = false;

  String _sceneRegion = 'RU';
  List<KodaArtist> _ruScene = const [
    KodaArtist(name: 'Скриптонит', genre: 'Хип-хоп'),
    KodaArtist(name: 'ANIKV', genre: 'R&B'),
    KodaArtist(name: 'SALUKI', genre: 'Альтернатива'),
    KodaArtist(name: 'Kai Angel', genre: 'Андерграунд'),
    KodaArtist(name: 'Friendly Thug 52 NGG', genre: 'Хип-хоп'),
    KodaArtist(name: 'madk1d', genre: 'Андерграунд'),
  ];
  List<KodaArtist> _globalScene = const [
    KodaArtist(name: 'The Weeknd', genre: 'R&B / Synth'),
    KodaArtist(name: 'Frank Ocean', genre: 'Neo-Soul'),
    KodaArtist(name: 'Travis Scott', genre: 'Трэп'),
    KodaArtist(name: 'Billie Eilish', genre: 'Альтернатива'),
    KodaArtist(name: 'Playboi Carti', genre: 'Андерграунд'),
    KodaArtist(name: 'Kendrick Lamar', genre: 'Хип-хоп'),
  ];

  List<KodaCollectionPreset> _collections = const [
    KodaCollectionPreset(
      id: 'c_night',
      tag: 'ЭФИР',
      title: 'Ночной город',
      queries: ['Скриптонит', 'SALUKI', 'ANIKV', 'Miyagi'],
      colors: [0xFF1D2434, 0xFF0E1016],
    ),
    KodaCollectionPreset(
      id: 'c_drive',
      tag: 'ЭНЕРГИЯ',
      title: 'Ночной драйв',
      queries: ['The Weeknd', 'Travis Scott', 'Playboi Carti', 'Macan'],
      colors: [0xFF2E1B24, 0xFF110D11],
    ),
    KodaCollectionPreset(
      id: 'c_focus',
      tag: 'АТМОСФЕРА',
      title: 'Глубокий фокус',
      queries: ['Frank Ocean', 'Billie Eilish', 'Joji', 'Три дня дождя'],
      colors: [0xFF15262B, 0xFF0C1013],
    ),
    KodaCollectionPreset(
      id: 'c_under',
      tag: 'RU & GLOBAL',
      title: 'Андерграунд',
      queries: ['Kai Angel', '9mice', 'Friendly Thug 52 NGG', 'madk1d'],
      colors: [0xFF212918, 0xFF0E100E],
    ),
  ];

  // Search charts cache
  String _chartRegion = 'RU';
  final Map<String, List<KodaTrack>> _charts = {'RU': [], 'GLOBAL': []};
  bool _loadingChart = false;

  // Player state
  List<KodaTrack> _queue = [];
  int _queueIndex = 0;
  bool _hasActiveTrack = false;
  bool _loadingTrack = false;
  bool _isPlaying = false;
  bool _shuffle = false;
  bool _repeat = false;
  String _fxMode = 'normal';
  String _playContext = 'Моя волна';
  int _playSeq = 0;
  int _queueRevision = 0;
  Future<void> _audioTail = Future<void>.value();
  bool _trackLoadFailed = false;
  bool _sleepAtEnd = false;
  final Random _random = Random();

  Future<T> _serializeAudio<T>(Future<T> Function() task) {
    final result = _audioTail.then((_) => task());
    _audioTail = result.then<void>((_) {}, onError: (Object _, StackTrace __) {});
    return result;
  }

  Future<void> _loadSelected(int seq, KodaTrack track, {String? localPath, String? url}) async {
    await _serializeAudio(() async {
      if (seq != _playSeq) return;
      final dur = await audio.loadAndPlay(track: track, localFilePath: localPath,
          streamUrl: url, isCurrent: () => seq == _playSeq);
      if (seq == _playSeq) _finishTrackStart(track, dur);
    });
  }

  int _sleepMinutes = 0;
  Timer? _sleepTimer;

  final Map<String, KodaStreamInfo> _streamCache = {};
  final Map<String, List<KodaTrack>> _similarCache = {};
  final Map<String, String> _artistPictureCache = {};
  final Set<String> _downloadingKeys = {};
  final Set<String> _dislikedKeys = {};
  List<String> _dislikedArtists = [];
  bool _extendingWave = false;
  bool _bulkDownloading = false;
  String? _statusMessage;
  Timer? _statusTimer;

  KodaAppState({
    required this.api,
    required this.offline,
    required this.audio,
  }) {
    _bindAudioCallbacks();
  }

  // Getters
  bool get isLoggedIn => _sessionToken.isNotEmpty;
  KodaUserProfile? get profile => _profile;
  KodaSettings get settings => _settings;
  List<KodaTrack> get likes => List.unmodifiable(_likes);
  List<KodaPlaylist> get playlists => List.unmodifiable(_playlists);
  List<KodaPlaylist> get communityPlaylists => List.unmodifiable(_communityPlaylists);
  List<KodaArtist> get favoriteArtists => List.unmodifiable(_favoriteArtists);
  List<KodaFriend> get friends => List.unmodifiable(_friends);
  bool get isAdmin => _isAdmin;
  KodaArtistVerification get artistVerification => _artistVerification;
  List<KodaArtistRelease> get myReleases => List.unmodifiable(_myReleases);
  List<KodaArtistRelease> get approvedReleases => List.unmodifiable(_approvedReleases);
  List<String> get searchHistory => List.unmodifiable(_searchHistory);
  List<KodaTrack> get history => List.unmodifiable(_history);
  List<KodaTrack> get waveTracks => List.unmodifiable(_waveTracks);
  List<KodaCollectionPreset> get collections => List.unmodifiable(_collections);
  KodaWaveFilters get waveFilters => _waveFilters;
  String get selectedMood => _waveFilters.mood;
  bool get loadingWave => _loadingWave;
  bool get isOfflineMode => _isOfflineMode;
  String get sceneRegion => _sceneRegion;
  List<KodaArtist> get currentScene => _sceneRegion == 'RU' ? _ruScene : _globalScene;

  String get chartRegion => _chartRegion;
  List<KodaTrack> get currentChart => List.unmodifiable(_charts[_chartRegion] ?? const []);
  bool get loadingChart => _loadingChart;

  List<KodaTrack> get queue => List.unmodifiable(_queue);
  int get queueIndex => _queueIndex;
  KodaTrack? get currentTrack => (_hasActiveTrack && _queue.isNotEmpty && _queueIndex < _queue.length) ? _queue[_queueIndex] : null;
  bool get hasActiveTrack => _hasActiveTrack;
  bool get loadingTrack => _loadingTrack;
  bool get isPlaying => _isPlaying;
  bool get shuffle => _shuffle;
  bool get repeat => _repeat;
  String get fxMode => _fxMode;
  String get playContext => _playContext;
  int get sleepMinutes => _sleepMinutes;
  bool get sleepAtEnd => _sleepAtEnd;
  bool get bulkDownloading => _bulkDownloading;
  String? get statusMessage => _statusMessage;

  KodaMoodPreset get currentMoodPreset => moods.firstWhere(
        (m) => m.id == _waveFilters.mood,
        orElse: () => moods.first,
      );

  bool isLiked(KodaTrack t) => _likes.any((x) => x.trackKey == t.trackKey);
  bool isOfflineSaved(KodaTrack t) => offline.keys.contains(t.trackKey);
  bool isDownloading(KodaTrack t) => _downloadingKeys.contains(t.trackKey);
  bool isFavoriteArtist(String name) => _favoriteArtists.any((a) => a.name.toLowerCase() == name.trim().toLowerCase());
  bool isFriendById(int tgId) => _friends.any((f) => f.tgId == tgId);
  String? cachedArtistPicture(String name) => _artistPictureCache[name.trim().toLowerCase()];

  void hapticLight() {
    if (_settings.haptics) HapticFeedback.lightImpact();
  }

  void hapticSelection() {
    if (_settings.haptics) HapticFeedback.selectionClick();
  }

  void _bindAudioCallbacks() {
    audio.onPlayWhenUnavailable = () async {
      if (!_loadingTrack && _hasActiveTrack) await playQueueAt(_queueIndex, forceRefresh: _trackLoadFailed);
    };
    audio.onSkipNext = nextTrack;
    audio.onSkipPrevious = previousTrack;
    audio.onToggleLike = () async {
      final cur = currentTrack;
      if (cur != null) await toggleLike(cur);
    };
    audio.onTrackCompleted = () async {
      if (_loadingTrack) return;
      if (_sleepAtEnd) {
        _sleepAtEnd = false;
        await audio.pause();
        showStatus('Таймер сна: трек закончился');
      } else if (_repeat) {
        await seekTo(Duration.zero);
        await audio.play();
      } else if (_settings.autoplay && (_shuffle && _queue.length > 1 || _queueIndex + 1 < _queue.length)) {
        await nextTrack();
      } else {
        await audio.pause();
        _isPlaying = false;
        notifyListeners();
      }
    };

    audio.player.playerStateStream.listen((st) {
      if (_loadingTrack) return;
      bool changed = false;
      final playing = st.playing && st.processingState != ProcessingState.completed;
      if (_isPlaying != playing) {
        _isPlaying = playing;
        changed = true;
        unawaited(_pushNowPlayingState());
      }
      if (changed) notifyListeners();
    });

    audio.player.positionStream.listen((pos) {
      if (!_loadingTrack) positionNotifier.value = pos;
    });

    audio.player.durationStream.listen((dur) {
      if (!_loadingTrack && dur != null && dur.inSeconds > 1) {
        durationNotifier.value = dur;
        final cur = currentTrack;
        if (cur != null && (dur.inSeconds - cur.duration).abs() > 3) {
          _queue[_queueIndex] = cur.copyWith(duration: dur.inSeconds);
        }
      }
    });
  }

  void showStatus(String msg) {
    _statusTimer?.cancel();
    _statusMessage = msg;
    notifyListeners();
    _statusTimer = Timer(const Duration(seconds: 3), () {
      if (_statusMessage == msg) {
        _statusMessage = null;
        notifyListeners();
      }
    });
  }

  // ==================== BOOT & PERSISTENCE ====================
  Future<void> init() async {
    await offline.loadIndex();
    await _loadLocalState();
    await audio.applyEqPreset(_settings.eq);
    audio.updateAudioPrefs(crossfadeSec: _settings.crossfade, soundCheck: _settings.soundCheck);
    notifyListeners();
    unawaited(_hydrateOnline());
  }

  Future<void> _loadLocalState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _sessionToken = prefs.getString(_kSessionToken) ?? '';
      final pRaw = prefs.getString(_kProfileJson);
      if (pRaw != null && pRaw.isNotEmpty) {
        _profile = KodaUserProfile.fromJson(Map<String, dynamic>.from(jsonDecode(pRaw) as Map));
      }
      final sRaw = prefs.getString(_kSettingsJson);
      if (sRaw != null && sRaw.isNotEmpty) {
        _settings = KodaSettings.fromJson(Map<String, dynamic>.from(jsonDecode(sRaw) as Map));
      }
      final lRaw = prefs.getString(_kLikesJson);
      if (lRaw != null && lRaw.isNotEmpty) {
        _likes = (jsonDecode(lRaw) as List).whereType<Map>().map((m) => KodaTrack.fromJson(Map<String, dynamic>.from(m))).toList();
      }
      final plRaw = prefs.getString(_kPlaylistsJson);
      if (plRaw != null && plRaw.isNotEmpty) {
        _playlists = (jsonDecode(plRaw) as List).whereType<Map>().map((m) => KodaPlaylist.fromJson(Map<String, dynamic>.from(m))).toList();
      }
      final faRaw = prefs.getString(_kFavArtistsJson);
      if (faRaw != null && faRaw.isNotEmpty) {
        _favoriteArtists = (jsonDecode(faRaw) as List).whereType<Map>().map((m) => KodaArtist.fromJson(Map<String, dynamic>.from(m))).toList();
      }
      _dislikedArtists = prefs.getStringList(_kDislikedArtists) ?? [];
      _searchHistory = prefs.getStringList(_kSearchHistory) ?? [];
      final frRaw = prefs.getString(_kFriendsJson);
      if (frRaw != null && frRaw.isNotEmpty) {
        _friends = (jsonDecode(frRaw) as List).whereType<Map>().map((m) => KodaFriend.fromJson(Map<String, dynamic>.from(m))).toList();
      }
      final covRaw = prefs.getString(_kCoverCache);
      if (covRaw != null && covRaw.isNotEmpty) {
        final m = Map<String, dynamic>.from(jsonDecode(covRaw) as Map);
        KodaApiService.seedResolvedCovers(m.map((k, v) => MapEntry(k, v.toString())));
      }
      final scRaw = prefs.getString(_kSceneCovers);
      if (scRaw != null && scRaw.isNotEmpty) {
        final scMap = Map<String, dynamic>.from(jsonDecode(scRaw) as Map);
        scMap.forEach((k, v) {
          if (v != null && v.toString().startsWith('http')) {
            _artistPictureCache[k.toLowerCase()] = v.toString();
          }
        });
        _ruScene = _ruScene.map((a) {
          final p = _artistPictureCache[a.name.toLowerCase()];
          return (p != null && p.isNotEmpty) ? a.copyWith(picture: p) : a;
        }).toList();
        _globalScene = _globalScene.map((a) {
          final p = _artistPictureCache[a.name.toLowerCase()];
          return (p != null && p.isNotEmpty) ? a.copyWith(picture: p) : a;
        }).toList();
      }
      final hRaw = prefs.getString(_kHistoryJson);
      if (hRaw != null && hRaw.isNotEmpty) {
        _history = (jsonDecode(hRaw) as List).whereType<Map>().map((m) => KodaTrack.fromJson(Map<String, dynamic>.from(m))).toList();
      }
    } catch (_) {}
  }

  Future<void> _persistLocalState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kSessionToken, _sessionToken);
      await prefs.setString(_kSettingsJson, jsonEncode(_settings.toJson()));
      if (_profile != null) {
        await prefs.setString(_kProfileJson, jsonEncode(_profile!.toJson()));
      } else {
        await prefs.remove(_kProfileJson);
      }
      await prefs.setString(_kLikesJson, jsonEncode(_likes.map((t) => t.toJson()).toList()));
      await prefs.setString(_kPlaylistsJson, jsonEncode(_playlists.map((p) => p.toJson()).toList()));
      await prefs.setString(_kFavArtistsJson, jsonEncode(_favoriteArtists.map((a) => a.toJson()).toList()));
      await prefs.setString(_kHistoryJson, jsonEncode(_history.take(50).map((t) => t.toJson()).toList()));
      await prefs.setStringList(_kDislikedArtists, _dislikedArtists.take(60).toList());
      await prefs.setStringList(_kSearchHistory, _searchHistory.take(15).toList());
      await prefs.setString(_kFriendsJson, jsonEncode(_friends.take(80).map((f) => f.toJson()).toList()));
      final covExport = KodaApiService.exportResolvedCovers();
      if (_artistPictureCache.isNotEmpty) {
        await prefs.setString(_kSceneCovers, jsonEncode(_artistPictureCache));
      }
      if (covExport.isNotEmpty) {
        final trimmed = Map<String, String>.fromEntries(covExport.entries.where((e) => e.value.startsWith('http')).take(250));
        await prefs.setString(_kCoverCache, jsonEncode(trimmed));
      }
    } catch (_) {}
  }

  Future<void> _hydrateOnline() async {
    try {
      unawaited(api.pingWorker());
      final futures = <Future<void>>[
        refreshWave(startPlayback: false),
        _refreshSceneCovers(),
        _refreshCollectionCovers(),
        loadChart(_chartRegion),
        refreshCommunityPlaylists(),
      ];
      if (_sessionToken.isNotEmpty) {
        futures.add(syncCloudLibrary());
      }
      await Future.wait(futures);
    } catch (_) {}
  }

  Future<void> _refreshCollectionCovers() async {
    final updated = List<KodaCollectionPreset>.of(_collections);
    bool changed = false;
    await Future.wait(List.generate(updated.length, (i) async {
      if (updated[i].cover.isNotEmpty) return;
      final res = await api.searchItunesTracks(updated[i].queries.first, limit: 2);
      if (res.isNotEmpty && res.first.cover.isNotEmpty) {
        updated[i] = updated[i].copyWith(cover: res.first.cover);
        changed = true;
      }
    }));
    if (changed) {
      _collections = updated;
      notifyListeners();
    }
  }

  Future<void> loadChart(String region) async {
    _chartRegion = region;
    if ((_charts[region] ?? []).isNotEmpty) {
      notifyListeners();
      return;
    }
    _loadingChart = true;
    notifyListeners();
    final tracks = await api.fetchChartTracks(region);
    _charts[region] = tracks;
    _loadingChart = false;
    notifyListeners();
  }

  Future<void> refreshCommunityPlaylists() async {
    final list = await api.fetchCommunityPlaylists(sessionToken: _sessionToken);
    if (list.isNotEmpty) {
      _communityPlaylists = list;
      notifyListeners();
    }
  }

  Future<void> syncCloudLibrary() async {
    if (_sessionToken.isEmpty) return;
    final token = _sessionToken;
    final res = await api.fetchLibrary(token);
    if (res == null || token != _sessionToken) return;
    if (res.profile != null) _profile = res.profile;
    if (res.settings != null) {
      _settings = res.settings!;
      unawaited(audio.applyEqPreset(_settings.eq));
      audio.updateAudioPrefs(crossfadeSec: _settings.crossfade, soundCheck: _settings.soundCheck);
    }
    if (res.likes.isNotEmpty || _likes.isEmpty) {
      _likes = res.likes;
      unawaited(_prewarmTrackCovers(_likes));
    }
    if (res.playlists.isNotEmpty || _playlists.isEmpty) _playlists = res.playlists;
    if (res.favoriteArtists.isNotEmpty) _favoriteArtists = res.favoriteArtists;
    if (res.communityPlaylists.isNotEmpty) _communityPlaylists = res.communityPlaylists;
    _friends = res.friends;
    _isAdmin = res.isAdmin;
    _artistVerification = res.artistVerification;
    _myReleases = res.myReleases;
    _approvedReleases = res.approvedReleases;
    _isOfflineMode = false;
    await _persistLocalState();
    notifyListeners();
  }

  Future<String?> loginWithCode(String code) async {
    final res = await api.exchangeLoginCode(code);
    if (!res.ok || res.token == null) {
      return res.error ?? 'Не удалось войти';
    }
    _sessionToken = res.token!;
    _profile = res.user;
    await _persistLocalState();
    notifyListeners();
    await syncCloudLibrary();
    showStatus('Аккаунт Telegram синхронизирован');
    return null;
  }

  Future<void> updateProfile({
    required String displayName,
    required String username,
    required String bio,
    required String bannerTheme,
    String? avatarUrl,
    String? bannerUrl,
  }) async {
    final base = _profile ?? const KodaUserProfile(id: 0, displayName: 'Слушатель KODA');
    final cleanHandle = username.trim().isEmpty
        ? ''
        : (username.trim().startsWith('@') ? username.trim() : '@${username.trim()}');
    _profile = base.copyWith(
      displayName: displayName.trim().isEmpty ? base.displayName : displayName.trim(),
      username: cleanHandle,
      bio: bio.trim(),
      bannerTheme: bannerTheme,
      avatarUrl: avatarUrl,
      bannerUrl: bannerUrl,
    );
    notifyListeners();
    await _persistLocalState();
    if (_sessionToken.isNotEmpty) {
      final ok = await api.saveProfile(_sessionToken, _profile!);
      showStatus(ok ? 'Профиль сохранён и синхронизирован' : 'Профиль сохранён локально');
    } else {
      showStatus('Профиль обновлён');
    }
  }

  Future<void> updateSettings(KodaSettings next) async {
    hapticSelection();
    final eqChanged = next.eq != _settings.eq;
    final limitChanged = next.offlineLimitGb != _settings.offlineLimitGb;
    _settings = next;
    audio.updateAudioPrefs(crossfadeSec: _settings.crossfade, soundCheck: _settings.soundCheck);
    notifyListeners();
    if (eqChanged) {
      unawaited(audio.applyEqPreset(_settings.eq));
    }
    if (limitChanged && _settings.offlineLimitGb > 0) {
      final capBytes = (_settings.offlineLimitGb * 1024 * 1024 * 1024).round();
      if (offline.totalBytes > capBytes) {
        await offline.enforceLimitBytes(capBytes);
        notifyListeners();
      }
    }
    await _persistLocalState();
    if (_sessionToken.isNotEmpty) {
      unawaited(api.saveSettings(_sessionToken, _settings));
    }
  }

  void setSleepTimer(int minutes) {
    hapticSelection();
    _sleepTimer?.cancel();
    _sleepAtEnd = false;
    _sleepMinutes = minutes;
    if (minutes > 0) {
      _sleepTimer = Timer(Duration(minutes: minutes), () {
        _sleepMinutes = 0;
        if (_isPlaying) audio.pause();
        showStatus('Таймер сна: пауза');
        notifyListeners();
      });
      showStatus('Таймер сна: $minutes мин');
    } else {
      showStatus('Таймер сна выключен');
    }
    notifyListeners();
  }

  void sleepAfterTrack() {
    _sleepTimer?.cancel();
    _sleepMinutes = 0;
    _sleepAtEnd = true;
    showStatus('Таймер сна: до конца трека');
  }

  Future<void> logout() async {
    _sessionToken = '';
    _profile = null;
    _isAdmin = false;
    await _persistLocalState();
    notifyListeners();
    showStatus('Вы вышли из аккаунта');
  }

  // ==================== PLAYLISTS & FAVORITE ARTISTS ====================
  Future<void> createPlaylist(String title, {bool isPublic = true, KodaTrack? initialTrack}) async {
    final clean = title.trim();
    if (clean.isEmpty) return;
    hapticLight();
    final pl = KodaPlaylist(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      title: clean,
      source: 'KODA',
      cover: initialTrack?.cover ?? '',
      tracks: initialTrack != null ? [initialTrack] : [],
      isPublic: isPublic,
    );
    _playlists.insert(0, pl);
    notifyListeners();
    await _persistLocalState();
    unawaited(api.savePlaylist(_sessionToken, pl));
    showStatus('Плейлист «$clean» создан');
  }

  Future<void> addTrackToPlaylist(String playlistId, KodaTrack track) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx == -1) return;
    final pl = _playlists[idx];
    if (pl.tracks.any((t) => t.trackKey == track.trackKey)) {
      showStatus('Трек уже в «${pl.title}»');
      return;
    }
    hapticLight();
    final nextTracks = [track, ...pl.tracks];
    final updated = pl.copyWith(
      tracks: nextTracks,
      cover: pl.cover.isNotEmpty ? pl.cover : track.cover,
    );
    _playlists[idx] = updated;
    notifyListeners();
    await _persistLocalState();
    unawaited(api.savePlaylist(_sessionToken, updated));
    showStatus('Добавлено в «${pl.title}»');
  }

  Future<void> deletePlaylist(String playlistId) async {
    _playlists.removeWhere((p) => p.id == playlistId);
    notifyListeners();
    await _persistLocalState();
    unawaited(api.deletePlaylist(_sessionToken, playlistId));
    showStatus('Плейлист удалён');
  }

  Future<void> toggleFavoriteArtist(KodaArtist artist) async {
    hapticLight();
    final exists = isFavoriteArtist(artist.name);
    if (exists) {
      _favoriteArtists.removeWhere((a) => a.name.toLowerCase() == artist.name.toLowerCase());
      showStatus('${artist.name} удалён из любимых');
    } else {
      _favoriteArtists.insert(0, artist);
      showStatus('${artist.name} в любимых исполнителях');
    }
    notifyListeners();
    await _persistLocalState();
    unawaited(api.saveFavoriteArtists(_sessionToken, _favoriteArtists));
  }

  // ==================== WAVE, SIMILAR & SCENE ====================
  Future<void> setMood(String moodId, {bool playNow = false}) async {
    hapticSelection();
    _waveFilters = _waveFilters.copyWith(mood: moodId);
    notifyListeners();
    await refreshWave(startPlayback: playNow);
  }

  Future<void> updateWaveFilters(KodaWaveFilters next, {bool launchNow = false}) async {
    hapticSelection();
    _waveFilters = next;
    notifyListeners();
    await refreshWave(startPlayback: launchNow);
  }

  void setSceneRegion(String region) {
    if (_sceneRegion == region) return;
    hapticSelection();
    _sceneRegion = region;
    notifyListeners();
    unawaited(_refreshSceneCovers());
  }

  Future<void> _refreshSceneCovers() async {
    final list = currentScene;
    final missing = list.where((a) => a.picture.isEmpty).map((a) => a.name).toList();
    if (missing.isEmpty) return;
    final covers = Map<String, String>.from(await api.fetchArtistCovers(missing));

    // Immediate iTunes fallback for any artist Yandex missed (e.g., Скриптонит)
    final stillMissing = missing.where((n) => !covers.containsKey(n.toLowerCase())).toList();
    if (stillMissing.isNotEmpty) {
      await Future.wait(stillMissing.map((name) async {
        final tracks = await api.searchItunesTracks(name, limit: 1);
        if (tracks.isNotEmpty && tracks.first.cover.startsWith('http')) {
          covers[name.toLowerCase()] = tracks.first.cover;
        }
      }));
    }
    if (covers.isEmpty) return;
    covers.forEach((k, v) => _artistPictureCache[k] = v);
    final updated = list
        .map((a) => covers.containsKey(a.name.toLowerCase()) ? a.copyWith(picture: covers[a.name.toLowerCase()]) : a)
        .toList();
    if (_sceneRegion == 'RU') {
      _ruScene = updated;
    } else {
      _globalScene = updated;
    }
    unawaited(_persistLocalState());
    notifyListeners();
  }

  Future<Map<String, String>> ensureArtistPictures(List<String> names) async {
    final missing = names.where((n) => !_artistPictureCache.containsKey(n.trim().toLowerCase())).toList();
    if (missing.isNotEmpty) {
      final fetched = await api.fetchArtistCovers(missing);
      fetched.forEach((k, v) => _artistPictureCache[k] = v);
    }
    return {
      for (final n in names)
        if (_artistPictureCache[n.trim().toLowerCase()] != null)
          n.trim().toLowerCase(): _artistPictureCache[n.trim().toLowerCase()]!,
    };
  }

  Future<List<KodaTrack>> getSimilarTracksFor(KodaTrack track) async {
    final cached = _similarCache[track.trackKey];
    if (cached != null && cached.isNotEmpty) return cached;
    final found = await api.fetchSimilarTracks(track);
    if (found.isNotEmpty) _similarCache[track.trackKey] = found;
    return found;
  }

  static final RegExp _cyrRe = RegExp(r'[а-яё]', caseSensitive: false);

  double? _computeRuRatio() {
    final sample = _likes.take(50).toList();
    if (sample.length < 4) return null;
    final ruCnt = sample.where((t) => _cyrRe.hasMatch('${t.title} ${t.artist}')).length;
    return double.parse((ruCnt / sample.length).toStringAsFixed(2));
  }

  List<String> _collectSeedArtists() {
    final pool = <String>[];
    for (final a in _favoriteArtists) {
      if (a.name.isNotEmpty) pool.add(a.name);
    }
    for (final t in _likes.take(30)) {
      if (t.primaryArtist.isNotEmpty) pool.add(t.primaryArtist);
    }
    for (final t in _history.take(10)) {
      if (t.primaryArtist.isNotEmpty) pool.add(t.primaryArtist);
    }
    final unique = pool.toSet().toList()..shuffle(Random());
    return unique.take(8).toList();
  }

  List<String> _collectLikedYmIds() {
    final ids = _likes
        .where((t) => t.ymId != null && t.ymId!.isNotEmpty)
        .map((t) => t.ymId!)
        .toSet()
        .toList()
      ..shuffle(Random());
    return ids.take(8).toList();
  }

  List<String> _collectLikedQueries() {
    final qs = _likes
        .take(30)
        .map((t) => '${t.primaryArtist} - ${KodaTrack.cleanTitle(t.title)}')
        .toList()
      ..shuffle(Random());
    return qs.take(6).toList();
  }

  Future<void> refreshWave({bool startPlayback = false}) async {
    _loadingWave = true;
    notifyListeners();
    try {
      final seeds = _collectSeedArtists();
      final excludeKeys = <String>{
        ..._dislikedKeys,
        if (_waveFilters.noRepeat) ..._history.take(35).map((t) => t.trackKey),
      }.toList();
      final excludeTitles = _waveFilters.noRepeat
          ? _history.take(30).map((t) => KodaTrack.cleanTitle(t.title).toLowerCase()).toList()
          : const <String>[];

      final res = await api.fetchWave(
        filters: _waveFilters,
        mode: 'wave',
        seedArtists: seeds,
        likedYmIds: _collectLikedYmIds(),
        likedQueries: _collectLikedQueries(),
        dislikedArtists: _dislikedArtists,
        langRatioRu: _computeRuRatio(),
        excludeKeys: excludeKeys,
        excludeTitles: excludeTitles,
        limit: 22,
      );
      if (res.tracks.isNotEmpty) {
        _waveTracks = res.tracks.where((t) => !_dislikedKeys.contains(t.trackKey)).toList();
        unawaited(_prewarmTrackCovers(_waveTracks));
        _isOfflineMode = false;
        if (startPlayback) {
          await playTracks(_waveTracks, 0, contextLabel: 'Моя волна • ${currentMoodPreset.label}');
        } else if (!_hasActiveTrack) {
          _queue = List.of(_waveTracks);
        }
      } else if (res.networkError) {
        _isOfflineMode = true;
      }
    } catch (_) {
      _isOfflineMode = true;
    } finally {
      _loadingWave = false;
      notifyListeners();
    }
  }

  Future<void> _appendMoreWaveIfNeeded() async {
    if (_extendingWave) return;
    if (!_playContext.startsWith('Моя волна') && !_playContext.startsWith('Волна')) return;
    if (_queue.length - _queueIndex > 4) return;
    _extendingWave = true;
    final revision = _queueRevision;
    try {
      final exclKeys = <String>{
        ..._dislikedKeys,
        ..._queue.map((t) => t.trackKey),
        ..._history.take(30).map((t) => t.trackKey),
      }.toList();
      final res = await api.fetchWave(
        filters: _waveFilters,
        mode: _playContext.contains('Мне нравится') ? 'likes' : 'wave',
        seedArtists: _collectSeedArtists(),
        likedYmIds: _collectLikedYmIds(),
        likedQueries: _collectLikedQueries(),
        dislikedArtists: _dislikedArtists,
        langRatioRu: _computeRuRatio(),
        excludeKeys: exclKeys,
        limit: 16,
      );
      if (revision == _queueRevision && res.tracks.isNotEmpty) {
        final existing = _queue.map((t) => t.trackKey).toSet();
        final fresh = res.tracks.where((t) => !_dislikedKeys.contains(t.trackKey) && existing.add(t.trackKey)).toList();
        if (fresh.isNotEmpty) {
          _queue.addAll(fresh);
          notifyListeners();
        }
      }
    } catch (_) {
    } finally {
      _extendingWave = false;
    }
  }

  Future<void> launchLikesWave() async {
    hapticLight();
    if (_likes.isEmpty) {
      showStatus('Лайкните пару треков для волны «Мне нравится»');
      return;
    }
    showStatus('Подбираем волну под ваш вкус...');
    final res = await api.fetchWave(
      mode: 'likes',
      seedArtists: _collectSeedArtists(),
      likedYmIds: _collectLikedYmIds(),
      likedQueries: _collectLikedQueries(),
      dislikedArtists: _dislikedArtists,
      langRatioRu: _computeRuRatio(),
      limit: 22,
    );
    if (res.tracks.isNotEmpty) {
      await playTracks(res.tracks, 0, contextLabel: 'Волна • Мне нравится');
    } else {
      final shuffled = List<KodaTrack>.of(_likes)..shuffle(Random());
      await playTracks(shuffled, 0, contextLabel: 'Мне нравится');
    }
  }

  Future<void> dislikeCurrentTrack() async {
    final cur = currentTrack;
    if (cur == null) return;
    hapticLight();
    _dislikedKeys.add(cur.trackKey);
    final art = cur.primaryArtist.trim();
    if (art.isNotEmpty && !_dislikedArtists.any((a) => a.toLowerCase() == art.toLowerCase())) {
      _dislikedArtists.insert(0, art);
    }
    unawaited(_persistLocalState());
    if (art.isNotEmpty && _queueIndex + 1 < _queue.length) {
      final head = _queue.sublist(0, _queueIndex + 1);
      final tail = _queue.sublist(_queueIndex + 1).where((t) => t.primaryArtist.toLowerCase() != art.toLowerCase()).toList();
      _queueRevision++;
      _queue = [...head, ...tail];
    }
    showStatus('Мимо • больше не попадётся');
    await nextTrack();
  }

  Future<void> importTracksToApp({
    required String title,
    required String source,
    required List<KodaTrack> tracks,
    required bool toLikes,
  }) async {
    if (tracks.isEmpty) return;
    hapticLight();
    if (toLikes) {
      final existing = _likes.map((t) => t.trackKey).toSet();
      int added = 0;
      for (final t in tracks.reversed) {
        if (existing.add(t.trackKey)) {
          _likes.insert(0, t);
          added++;
          if (_sessionToken.isNotEmpty) {
            unawaited(api.syncLike(_sessionToken, t, true));
          }
        }
      }
      notifyListeners();
      await _persistLocalState();
      showStatus('Импортировано в «Мне нравится»: $added');
    } else {
      final pl = KodaPlaylist(
        id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
        title: title.trim().isEmpty ? 'Импорт ($source)' : title.trim(),
        source: source,
        cover: tracks.firstWhere((t) => t.cover.startsWith('http'), orElse: () => tracks.first).cover,
        tracks: tracks,
        isPublic: true,
      );
      _playlists.insert(0, pl);
      notifyListeners();
      await _persistLocalState();
      unawaited(api.savePlaylist(_sessionToken, pl));
      showStatus('Плейлист «${pl.title}» (${tracks.length}) импортирован');
    }
  }

  Future<void> launchArtistWave(String artistName) async {
    hapticLight();
    showStatus('Собираем волну • $artistName...');
    final res = await api.fetchWave(seedArtists: [artistName], limit: 22);
    if (res.tracks.isNotEmpty) {
      await playTracks(res.tracks, 0, contextLabel: 'Волна • $artistName');
    } else {
      showStatus('Не удалось собрать волну');
    }
  }

  // ==================== PLAYBACK ENGINE ====================
  Future<void> playTracks(List<KodaTrack> tracks, int index, {String contextLabel = 'KODA Music'}) async {
    if (tracks.isEmpty) return;
    hapticLight();
    final safeIdx = index.clamp(0, tracks.length - 1);
    _queueRevision++;
    _queue = List.of(tracks);
    _playContext = contextLabel;
    await playQueueAt(safeIdx);
  }

  Future<void> playQueueAt(int index, {bool forceRefresh = false}) async {
    if (_queue.isEmpty || index < 0 || index >= _queue.length) return;
    final mySeq = ++_playSeq;
    _queueIndex = index;
    _hasActiveTrack = true;
    _loadingTrack = true;
    _trackLoadFailed = false;
    _isPlaying = false;
    positionNotifier.value = Duration.zero;
    final track = _queue[index];
    durationNotifier.value = Duration(seconds: max(0, track.duration));
    unawaited(audio.setLockScreenLiked(isLiked(track)));
    notifyListeners();

    try {
      await _serializeAudio(() async {
        if (mySeq == _playSeq) await audio.stopForSelection();
      });
      if (mySeq != _playSeq) return;
      final localPath = forceRefresh ? null : await offline.getLocalFilePath(track.trackKey);
      if (mySeq != _playSeq) return;
      if (localPath != null) {
        try {
          await _loadSelected(mySeq, track, localPath: localPath);
          return;
        } catch (_) {
          if (mySeq != _playSeq) return;
        }
      }
      KodaStreamInfo? info = forceRefresh ? null : _streamCache[track.trackKey];
      info ??= await api.resolveStream(track, refresh: forceRefresh);
      if (mySeq != _playSeq) return;
      if (info == null) throw StateError('Stream unavailable');
      _streamCache[track.trackKey] = info;
      try {
        await _loadSelected(mySeq, track, url: info.url);
      } catch (_) {
        if (mySeq != _playSeq) return;
        _streamCache.remove(track.trackKey);
        final fallback = await api.resolveStream(track, refresh: true, forceCache: true);
        if (mySeq != _playSeq) return;
        if (fallback == null) rethrow;
        _streamCache[track.trackKey] = fallback;
        await _loadSelected(mySeq, track, url: fallback.url);
      }
    } catch (_) {
      if (mySeq != _playSeq) return;
      _loadingTrack = false;
      _trackLoadFailed = true;
      _isPlaying = false;
      showStatus('Не удалось воспроизвести «${track.title}». Нажмите ▶ для повтора.');
    }
  }

  void _finishTrackStart(KodaTrack track, Duration? realDur) {
    _loadingTrack = false;
    _isPlaying = audio.player.playing;
    if (realDur != null && realDur.inMilliseconds > 0) {
      durationNotifier.value = realDur;
      _queue[_queueIndex] = track.copyWith(duration: realDur.inSeconds);
    }
    if (!_settings.privateSession) {
      _history.removeWhere((t) => t.trackKey == track.trackKey);
      _history.insert(0, _queue[_queueIndex]);
      if (_history.length > 50) _history = _history.sublist(0, 50);
      unawaited(_persistLocalState());
    }
    unawaited(_prefetchNextTrack());
    unawaited(_appendMoreWaveIfNeeded());
    unawaited(_pushNowPlayingState());
    if (!track.cover.startsWith('http') && !track.cover.startsWith('data:image')) {
      unawaited(_hydrateActiveTrackCover(_queueIndex, track));
    }
    if (_settings.autoDownloadPlayed && !isOfflineSaved(_queue[_queueIndex])) {
      final playedTrack = _queue[_queueIndex];
      unawaited(toggleOfflineDownload(playedTrack, silent: true));
    }
    notifyListeners();
  }



  Future<void> _prewarmTrackCovers(List<KodaTrack> tracks) async {
    final need = tracks
        .take(10)
        .where((t) => !t.cover.startsWith('http'))
        .toList();
    if (need.isEmpty) return;
    bool resolvedAny = false;
    for (int i = 0; i < need.length; i += 4) {
      final chunk = need.skip(i).take(4).toList();
      final res = await Future.wait(chunk.map((t) => api.resolveTrackCover(t.primaryArtist, t.title)));
      if (res.any((u) => u != null && u.startsWith('http'))) resolvedAny = true;
    }
    if (resolvedAny) {
      unawaited(_persistLocalState());
      notifyListeners();
    }
  }

  Future<void> _hydrateActiveTrackCover(int idx, KodaTrack track) async {
    final url = await api.resolveTrackCover(track.primaryArtist, track.title);
    if (url != null && url.startsWith('http') && idx < _queue.length && _queue[idx].trackKey == track.trackKey) {
      final updated = _queue[idx].copyWith(cover: url);
      _queue[idx] = updated;
      if (idx == _queueIndex) {
        audio.updateNowPlayingMeta(updated);
      }
      notifyListeners();
    }
  }

  Future<void> _prefetchNextTrack() async {
    if (_queue.length < 2) return;
    final nextIdx = (_queueIndex + 1) % _queue.length;
    final next = _queue[nextIdx];
    if (_streamCache.containsKey(next.trackKey) || offline.keys.contains(next.trackKey)) return;
    final info = await api.resolveStream(next);
    if (info != null) {
      _streamCache[next.trackKey] = info;
    }
  }

  Future<void> togglePlayPause() async {
    hapticLight();
    if (!_hasActiveTrack) {
      if (_waveTracks.isNotEmpty) {
        await playTracks(_waveTracks, 0, contextLabel: 'Моя волна • ${currentMoodPreset.label}');
      }
      return;
    }
    if (_loadingTrack) return;
    if (_trackLoadFailed) {
      await playQueueAt(_queueIndex, forceRefresh: true);
    } else if (_isPlaying) {
      await audio.pause();
    } else {
      if (audio.player.processingState == ProcessingState.completed) await audio.seek(Duration.zero);
      await audio.play();
    }
  }

  void addToQueue(KodaTrack track, {bool next = false}) {
    if (!_hasActiveTrack || _queue.isEmpty) {
      unawaited(playTracks([track], 0, contextLabel: 'Очередь'));
      return;
    }
    _queueRevision++;
    _queue.insert(next ? _queueIndex + 1 : _queue.length, track);
    showStatus(next ? 'Следующий: ${track.title}' : 'Добавлено в очередь');
  }

  void moveUpcoming(int index, int delta) {
    final dest = index + delta;
    if (index <= _queueIndex || dest <= _queueIndex || index >= _queue.length || dest >= _queue.length) return;
    _queueRevision++;
    final track = _queue.removeAt(index);
    _queue.insert(dest, track);
    notifyListeners();
  }

  void removeUpcoming(int index) {
    if (index <= _queueIndex || index >= _queue.length) return;
    _queueRevision++;
    _queue.removeAt(index);
    notifyListeners();
  }

  void clearUpcoming() {
    if (_queueIndex + 1 >= _queue.length) return;
    _queueRevision++;
    _queue.removeRange(_queueIndex + 1, _queue.length);
    notifyListeners();
  }

  Future<void> nextTrack() async {
    if (_queue.isEmpty) return;
    hapticLight();
    final nextIdx = _shuffle && _queue.length > 1
        ? (_queueIndex + 1 + _random.nextInt(_queue.length - 1)) % _queue.length
        : (_queueIndex + 1) % _queue.length;
    await playQueueAt(nextIdx);
  }

  Future<void> previousTrack() async {
    if (_queue.isEmpty) return;
    hapticLight();
    if (positionNotifier.value.inSeconds > 3) {
      await seekTo(Duration.zero);
      return;
    }
    final prevIdx = (_queueIndex - 1 + _queue.length) % _queue.length;
    await playQueueAt(prevIdx);
  }

  Future<void> seekTo(Duration pos) async {
    if (_loadingTrack || _trackLoadFailed) return;
    final maxMs = durationNotifier.value.inMilliseconds;
    final safe = Duration(milliseconds: pos.inMilliseconds.clamp(0, max(0, maxMs)));
    positionNotifier.value = safe;
    await audio.seek(safe);
  }

  void toggleShuffle() {
    hapticSelection();
    _shuffle = !_shuffle;
    notifyListeners();
  }

  void toggleRepeat() {
    hapticSelection();
    _repeat = !_repeat;
    notifyListeners();
  }

  Future<void> cycleFx() async {
    hapticSelection();
    const modes = ['normal', 'slowed', 'sped'];
    final next = modes[(modes.indexOf(_fxMode) + 1) % modes.length];
    await setFx(next);
    final lbl = next == 'normal' ? 'Обычный (1.0×)' : (next == 'slowed' ? 'Slowed (0.84×)' : 'Sped Up (1.22×)');
    showStatus('Audio FX: $lbl');
  }

  Future<void> setFx(String mode) async {
    _fxMode = mode;
    await audio.applyFx(mode);
    notifyListeners();
  }

  // ==================== LIKES & OFFLINE ====================
  Future<void> toggleLike(KodaTrack track) async {
    hapticLight();
    final liked = isLiked(track);
    if (liked) {
      _likes.removeWhere((t) => t.trackKey == track.trackKey);
      showStatus('Удалено из «Мне нравится»');
    } else {
      _likes.insert(0, track);
      showStatus('Добавлено в «Мне нравится»');
      if (_settings.autoDownloadLikes && !isOfflineSaved(track)) {
        unawaited(toggleOfflineDownload(track, silent: true));
      }
    }
    notifyListeners();
    final cur = currentTrack;
    if (cur != null && cur.trackKey == track.trackKey) {
      unawaited(audio.setLockScreenLiked(!liked));
    }
    unawaited(_persistLocalState());
    if (_sessionToken.isNotEmpty) {
      unawaited(api.syncLike(_sessionToken, track, !liked));
    }
  }

  Future<void> toggleOfflineDownload(KodaTrack track, {bool silent = false}) async {
    if (isOfflineSaved(track)) {
      if (silent) return;
      hapticSelection();
      await offline.deleteTrack(track.trackKey);
      showStatus('Удалено из памяти устройства');
      notifyListeners();
      return;
    }
    if (_downloadingKeys.contains(track.trackKey)) return;
    if (!silent) hapticLight();
    _downloadingKeys.add(track.trackKey);
    if (!silent) showStatus('Скачиваю: ${track.title}...');
    notifyListeners();
    try {
      final info = await api.resolveStream(track, forceCache: true);
      if (info == null) {
        if (!silent) showStatus('Не удалось скачать трек');
        return;
      }
      final ok = await offline.downloadTrack(track, info.url);
      if (ok && _settings.offlineLimitGb > 0) {
        final capBytes = (_settings.offlineLimitGb * 1024 * 1024 * 1024).round();
        if (offline.totalBytes > capBytes) {
          await offline.enforceLimitBytes(capBytes);
        }
      }
      if (!silent) showStatus(ok ? 'Скачано офлайн: ${track.title}' : 'Ошибка сохранения файла');
    } finally {
      _downloadingKeys.remove(track.trackKey);
      notifyListeners();
    }
  }

  Future<void> downloadAllTracks(List<KodaTrack> tracks, String label) async {
    if (_bulkDownloading) {
      _bulkDownloading = false;
      showStatus('Загрузка остановлена');
      notifyListeners();
      return;
    }
    final todo = tracks.where((t) => !isOfflineSaved(t)).toList();
    if (todo.isEmpty) {
      showStatus('Все треки уже скачаны офлайн');
      return;
    }
    _bulkDownloading = true;
    notifyListeners();
    int done = 0;
    showStatus('Скачиваю «$label» (0/${todo.length})...');
    for (int i = 0; i < todo.length; i++) {
      if (!_bulkDownloading) break;
      await toggleOfflineDownload(todo[i], silent: true);
      if (isOfflineSaved(todo[i])) done++;
      if ((i + 1) % 2 == 0 || i == todo.length - 1) {
        showStatus('Скачано $done из ${todo.length}...');
      }
    }
    _bulkDownloading = false;
    notifyListeners();
    showStatus('Готово! Сохранено офлайн: $done');
  }


  // ==================== LIVE NOW PLAYING & FRIENDS ====================
  Future<void> _pushNowPlayingState() async {
    if (_sessionToken.isEmpty) return;
    if (_settings.hideNowPlaying || _settings.privateSession) {
      await api.updateNowPlaying(_sessionToken, null, isPlaying: false);
      return;
    }
    final cur = currentTrack;
    if (cur == null) return;
    await api.updateNowPlaying(_sessionToken, cur, isPlaying: _isPlaying);
  }

  Future<({List<KodaFriend> users, String? error})> searchUsers(String query) {
    return api.searchUsers(_sessionToken, query);
  }

  Future<KodaFriendProfileData?> fetchFriendProfile(int targetTgId) {
    return api.fetchFriendProfile(_sessionToken, targetTgId);
  }

  Future<void> toggleFriend(int friendTgId, {bool? add}) async {
    if (_sessionToken.isEmpty) {
      showStatus('Войдите через Telegram, чтобы добавлять друзей');
      return;
    }
    hapticLight();
    final res = await api.toggleFriend(_sessionToken, friendTgId, add: add);
    if (res.ok) {
      _friends = res.friends;
      notifyListeners();
      unawaited(_persistLocalState());
      showStatus(res.isFriend ? 'Добавлено в друзья' : 'Удалено из друзей');
    } else {
      showStatus('Не удалось обновить список друзей');
    }
  }

  // ==================== SEARCH HISTORY ====================
  void addSearchHistory(String rawQuery) {
    final q = rawQuery.trim();
    if (q.length < 2) return;
    _searchHistory.removeWhere((x) => x.toLowerCase() == q.toLowerCase());
    _searchHistory.insert(0, q);
    if (_searchHistory.length > 12) _searchHistory = _searchHistory.sublist(0, 12);
    notifyListeners();
    unawaited(_persistLocalState());
  }

  void removeSearchHistory(String query) {
    _searchHistory.removeWhere((x) => x.toLowerCase() == query.toLowerCase());
    notifyListeners();
    unawaited(_persistLocalState());
  }

  void clearSearchHistory() {
    _searchHistory = [];
    notifyListeners();
    unawaited(_persistLocalState());
  }

  // ==================== JSON BACKUP EXPORT / IMPORT ====================
  String exportBackupJson() {
    final payload = {
      'app': 'KODA Music',
      'version': '2.3.0',
      'exported_at': DateTime.now().toIso8601String(),
      'likes': _likes.map((t) => t.toJson()).toList(),
      'playlists': _playlists.map((p) => p.toJson()).toList(),
      'favorite_artists': _favoriteArtists.map((a) => a.toJson()).toList(),
      'settings': _settings.toJson(),
    };
    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  Future<({bool ok, String message})> importBackupJson(String rawJson) async {
    try {
      final data = jsonDecode(rawJson.trim());
      if (data is! Map) return (ok: false, message: 'Неверный формат JSON');
      int addedLikes = 0;
      int addedPls = 0;

      if (data['likes'] is List) {
        final existing = _likes.map((t) => t.trackKey).toSet();
        for (final item in (data['likes'] as List).reversed) {
          if (item is Map) {
            final t = KodaTrack.fromJson(Map<String, dynamic>.from(item));
            if (existing.add(t.trackKey)) {
              _likes.insert(0, t);
              addedLikes++;
              if (_sessionToken.isNotEmpty) unawaited(api.syncLike(_sessionToken, t, true));
            }
          }
        }
      }
      if (data['playlists'] is List) {
        final existingIds = _playlists.map((p) => p.id).toSet();
        for (final item in data['playlists'] as List) {
          if (item is Map) {
            final pl = KodaPlaylist.fromJson(Map<String, dynamic>.from(item));
            if (existingIds.add(pl.id)) {
              _playlists.insert(0, pl);
              addedPls++;
              unawaited(api.savePlaylist(_sessionToken, pl));
            }
          }
        }
      }
      if (data['favorite_artists'] is List) {
        final existingA = _favoriteArtists.map((a) => a.name.toLowerCase()).toSet();
        for (final item in data['favorite_artists'] as List) {
          if (item is Map) {
            final a = KodaArtist.fromJson(Map<String, dynamic>.from(item));
            if (a.name.isNotEmpty && existingA.add(a.name.toLowerCase())) {
              _favoriteArtists.add(a);
            }
          }
        }
        unawaited(api.saveFavoriteArtists(_sessionToken, _favoriteArtists));
      }
      notifyListeners();
      await _persistLocalState();
      final msg = 'Восстановлено: $addedLikes лайков, $addedPls плейлистов';
      showStatus(msg);
      return (ok: true, message: msg);
    } catch (_) {
      return (ok: false, message: 'Ошибка чтения JSON бэкапа');
    }
  }

  // ==================== KODA FOR ARTISTS & ADMIN HELPERS ====================
  Future<({bool ok, String? error})> applyArtistVerification({
    required String stageName,
    required String genre,
    required String socialLink,
    required String proofNote,
  }) async {
    final res = await api.applyArtistVerification(
      _sessionToken,
      stageName: stageName,
      genre: genre,
      socialLink: socialLink,
      proofNote: proofNote,
    );
    if (res.ok) {
      await syncCloudLibrary();
      showStatus('Заявка на верификацию отправлена');
    }
    return res;
  }

  Future<({bool ok, String? error})> submitArtistTrack({
    required String title,
    required String artist,
    String feat = '',
    String genre = 'Хип-хоп',
    required String audioUrl,
    String coverUrl = '',
    int duration = 180,
  }) async {
    final res = await api.submitArtistTrack(
      _sessionToken,
      title: title,
      artist: artist,
      feat: feat,
      genre: genre,
      audioUrl: audioUrl,
      coverUrl: coverUrl,
      duration: duration,
    );
    if (res.ok) {
      await syncCloudLibrary();
      showStatus('Трек отправлен на модерацию');
    }
    return res;
  }

  Future<void> deleteMyArtistTrack(String trackId) async {
    final ok = await api.deleteMyArtistTrack(_sessionToken, trackId);
    if (ok) {
      _myReleases.removeWhere((r) => r.id == trackId);
      _approvedReleases.removeWhere((r) => r.id == trackId);
      notifyListeners();
      showStatus('Релиз удалён');
    }
  }

  Future<Map<String, dynamic>?> fetchAdminDashboard() => api.fetchAdminDashboard(_sessionToken);

  Future<bool> adminSetMaintenance({
    required bool maintenance,
    required String title,
    required String message,
    required String eta,
    required bool autoApproveTracks,
  }) async {
    final ok = await api.adminSetMaintenance(
      _sessionToken,
      maintenance: maintenance,
      title: title,
      message: message,
      eta: eta,
      autoApproveTracks: autoApproveTracks,
    );
    if (ok) showStatus('Системные настройки обновлены');
    return ok;
  }

  Future<bool> adminReviewArtist(int targetTgId, String decision, {String reason = ''}) async {
    final ok = await api.adminReviewArtist(_sessionToken, targetTgId, decision, reason: reason);
    if (ok) showStatus(decision == 'approved' ? 'Артист одобрен' : 'Заявка отклонена');
    return ok;
  }

  Future<bool> adminReviewTrack(String trackId, String decision, {String reason = ''}) async {
    final ok = await api.adminReviewTrack(_sessionToken, trackId, decision, reason: reason);
    if (ok) {
      showStatus(decision == 'approved' ? 'Трек опубликован' : (decision == 'delete' ? 'Трек удалён' : 'Трек отклонён'));
      unawaited(syncCloudLibrary());
    }
    return ok;
  }

  Future<void> clearOfflineStorage() async {
    hapticLight();
    await offline.clearAll();
    showStatus('Офлайн-кэш очищен');
    notifyListeners();
  }
}
