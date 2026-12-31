import 'dart:io';
import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';
import '../core/theme/koda_theme.dart';
import '../core/ui/koda_color_extractor.dart';
import '../data/models/koda_models.dart';
import '../data/services/koda_api.dart';
import '../data/services/koda_gateway.dart';
import '../data/services/koda_audio_engine.dart';
import '../data/services/koda_offline.dart';
import '../data/services/koda_secure_storage.dart';
import '../data/wave/wave_engine_v3.dart';

class KodaStore extends ChangeNotifier {
  static const _kToken = 'koda_v5_token';
  static const _kProfile = 'koda_v5_profile';
  static const _kSettings = 'koda_v5_settings';
  static const _kLikes = 'koda_v5_likes';
  static const _kPlaylists = 'koda_v5_playlists';
  static const _kFavArtists = 'koda_v5_fav_artists';
  static const _kStarterArtists = 'koda_v5_starter_artists';
  static const _kHistory = 'koda_v5_history';
  static const _kFriends = 'koda_v5_friends';
  static const _kDislikedArtists = 'koda_v5_disliked_artists';
  static const _kDislikedTracks = 'koda_v5_disliked_tracks';
  static const _kShadeWeights = 'koda_v5_shade_weights';
  static const _kSearchHistory = 'koda_v5_search_history';
  static const _kQueueSnapshot = 'koda_v5_queue_snapshot';
  static const _kFxState = 'koda_v5_fx_state';
  static const _kSavedFxProfiles = 'koda_v5_saved_fx';
  static const _kLyricOffsets = 'koda_v5_lyric_offsets';
  static const _kCoverCache = 'koda_v5_cover_cache';
  static const _kArtistPics = 'koda_v5_artist_pics';
  static const _kServedWaveKeys = 'koda_v5_served_wave_keys';
  static const _kStreamUrlCache = 'koda_v5_stream_url_cache';
  static const _kPendingLikeKeys = 'koda_v5_pending_like_keys';
  static const _kPendingUnlikeKeys = 'koda_v5_pending_unlike_keys';
  static const _kSyncedAccountToken = 'koda_v5_synced_account_token';
  static const _kLastUpdateCheckMs = 'koda_v5_last_update_check_ms';
  static const _kDismissedUpdateTag = 'koda_v5_dismissed_update_tag';
  static const _kDeviceId = 'koda_v5_device_id';
  static const _kDismissedRecapMonth = 'koda_v6_dismissed_recap_month';
  static const _kMomentBookmarks = 'koda_v6_moment_bookmarks';
  static const _kLocalChatThemes = 'koda_v65_chat_themes';

  final KodaApiClient api;
  final KodaAudioEngine audio;
  final KodaOfflineService offline;

  KodaStore({
    required this.api,
    required this.audio,
    required this.offline,
  });

  // --- Auth & Account ---
  String _sessionToken = '';
  bool _isAdmin = false;
  KodaUserProfile? _profile;
  KodaArtistVerification _artistVerification = const KodaArtistVerification();
  List<KodaArtistRelease> _myReleases = [];
  List<KodaArtistRelease> _approvedReleases = [];

  // --- Preferences, FX & Dynamic Tint ---
  KodaSettings _settings = const KodaSettings();
  KodaAudioFxState _fx = const KodaAudioFxState();
  List<KodaSavedFxProfile> _savedFxProfiles = [];
  Color _dynamicTrackTint = const Color(0xFF6E8BFF);
  final Map<String, int> _lyricOffsetsMs = {};

  // --- Library, Taste Shades & Social ---
  List<KodaTrack> _likes = [];
  List<KodaPlaylist> _playlists = [];
  List<KodaPlaylist> _communityPlaylists = [];
  List<KodaArtist> _favoriteArtists = [];
  List<String> _starterArtists = [];
  List<KodaFriend> _friends = [];
  List<KodaFriendRequest> _incomingFriendRequests = [];
  List<int> _outgoingFriendRequests = [];
  List<KodaNotificationItem> _notifications = [];
  List<KodaHistoryEntry> _history = [];
  List<String> _searchHistory = [];
  List<KodaTrack> _dislikedTracks = [];
  List<String> _dislikedArtists = [];
  final Map<String, KodaTasteWeight> _shadeWeights = {};

  // --- Live Session Adaptation (Wave 4.0) ---
  final List<KodaTrack> _sessionCompleted = [];
  final List<KodaTrack> _sessionSkipped = [];
  final Map<String, int> _skipTrackCounts = {};
  final Map<String, int> _skipArtistCounts = {};
  int _lastRefillDelta = 0;

  // --- Wave 3.0 & Discovery ---
  KodaWaveConfig _waveConfig = const KodaWaveConfig();
  List<KodaTrack> _waveTracks = [];
  bool _loadingWave = false;
  bool _extendingWave = false;
  Future<void>? _extendingWaveFuture;
  bool _adaptingWave = false;
  int _consecutiveFastSkips = 0;
  final List<String> _servedWaveKeys = [];
  final Set<String> _servedWaveTaKeys = {};
  String _chartRegion = 'RU';
  bool _loadingChart = false;
  final Map<String, List<KodaTrack>> _charts = {};
  final Map<String, KodaChartBundle> _chartBundles = {};
  KodaSimilarFeed? _similarFeed;
  List<KodaTrack> _nicheTracks = [];
  bool _loadingHomeDiscovery = false;
  String _sceneRegion = 'RU';
  final Map<String, String> _artistPics = {};
  final Set<String> _artistPicInFlight = {};
  final Set<String> _artistPicTried = {};

  List<KodaArtist> _ruScene = const [
    KodaArtist(name: 'Kai Angel', genre: 'Андерграунд'),
    KodaArtist(name: 'madk1d', genre: 'Новая школа'),
    KodaArtist(name: '9mice', genre: 'Андерграунд'),
    KodaArtist(name: 'Скриптонит', genre: 'Хип-хоп'),
    KodaArtist(name: 'SALUKI', genre: 'Альтернатива'),
    KodaArtist(name: 'ANIKV', genre: 'R&B'),
    KodaArtist(name: 'Friendly Thug 52 NGG', genre: 'Трэп'),
    KodaArtist(name: 'FORTUNA 812', genre: 'Андерграунд'),
  ];

  List<KodaArtist> _globalScene = const [
    KodaArtist(name: 'Playboi Carti', genre: 'Trap'),
    KodaArtist(name: 'The Weeknd', genre: 'R&B'),
    KodaArtist(name: 'Travis Scott', genre: 'Hip-Hop'),
    KodaArtist(name: 'Ken Carson', genre: 'Opium'),
    KodaArtist(name: 'Billie Eilish', genre: 'Alternative'),
    KodaArtist(name: 'Frank Ocean', genre: 'Soul'),
  ];

  // --- Playback & Persistent Queue ---
  List<KodaTrack> _queue = [];
  int _queueIndex = 0;
  String _playContext = 'Моя волна';
  bool _isPlaying = false;
  bool _loadingTrack = false;
  bool _shuffle = false;
  KodaRepeatMode _repeatMode = KodaRepeatMode.off;
  bool _currentTrackUncensored = true;
  bool _isOfflineMode = false;
  int _playSeq = 0;
  int _lastQueueSaveSec = -10;
  int _waveRefillAttempts = 0;
  bool _hasRestoredPosition = false;
  Timer? _stallWatchdogTimer;
  Timer? _prefetchTimer;
  Timer? _autoCacheTimer;
  Timer? _nextPreCacheTimer;
  Timer? _cloudStateBackupTimer;
  bool _flushingLikes = false;
  bool _cloudStateDirty = false;
  bool _profileDirty = false;
  final Set<String> _pendingLikeKeys = {};
  final Set<String> _pendingUnlikeKeys = {};
  String _syncedAccountToken = '';
  int _googleAuthPendingUntilMs = 0;
  final Map<String, int> _chartFetchedAtMs = {};
  List<String> _livePopularQueries = const [];
  KodaAppUpdate? _availableUpdate;
  String _dismissedUpdateTag = '';
  int _lastUpdateCheckMs = 0;
  bool _checkingUpdate = false;

  // --- Unified KODA ID (Telegram <-> Google), Cross-Device Handoff, Smart Wi-Fi Offline & Dual-Deck Crossfade ---
  bool _linkedGoogle = false;
  bool _linkedTelegram = false;
  String _linkedGoogleEmail = '';
  String _deviceId = '';
  KodaHandoffSnapshot? _remoteHandoff;
  int _dismissedHandoffTs = 0;
  int _lastHandoffPushMs = 0;
  int _lastResumeSyncMs = 0;
  bool _wifiOfflineRunning = false;
  int _crossfadeTriggeredSeq = -1;

  // --- Jam (Shared Listening Room) ---
  KodaJamRoom? _activeJam;
  Timer? _jamPollTimer;
  int _jamLastAppliedRev = 0;
  String _jamLastReactionId = '';
  bool _applyingRemoteJam = false;
  final ValueNotifier<KodaJamReaction?> jamReactionNotifier = ValueNotifier<KodaJamReaction?>(null);
  final Map<String, List<KodaMomentBookmark>> _momentBookmarks = {};
  final Map<int, KodaChatTheme> _localChatThemes = {};

  // --- Smart Release Radar & End-of-Month Recap Banner ---
  List<KodaReleaseRadarItem> _releaseRadar = [];
  bool _loadingReleaseRadar = false;
  String _dismissedRecapMonthKey = '';
  final Map<String, bool> _preferredUncensoredByTrack = {};
  String _lastNowPlayingSig = '';
  int _lastNowPlayingMs = 0;
  int _lastActiveAudioMs = 0;

  final ValueNotifier<Duration> positionNotifier = ValueNotifier(Duration.zero);
  final ValueNotifier<Duration> durationNotifier = ValueNotifier(Duration.zero);
  final ValueNotifier<int> themeRevision = ValueNotifier<int>(0);
  String _lastThemeSig = '';

  void _bumpThemeIfChanged() {
    final s = _settings;
    final tintVal = (s.colorPreset == 'track' || s.accentColorId == 'adaptive')
        ? _dynamicTrackTint.toARGB32()
        : 0;
    final sig = '${s.themeMode}|${s.colorPreset}|${s.accentColorId}|${s.customAccentHex}|'
        '${s.trackTintIntensity.toStringAsFixed(2)}|${s.appFontFamily}|'
        '${s.appFontSize.toStringAsFixed(1)}|${s.customCoverFallback}|${s.customCoverMode}|$tintVal';
    if (sig != _lastThemeSig) {
      _lastThemeSig = sig;
      themeRevision.value++;
    }
  }

  // --- Stream Cache, Downloads, Syncing, Sleep Timer & Toasts ---
  final Map<String, KodaStreamInfo> _streamCache = {};
  final Set<String> _downloadingKeys = {};
  final Set<String> _syncingPlaylistIds = {};
  bool _bulkDownloading = false;
  Timer? _sleepTimer;
  DateTime? _sleepEndTime;
  Timer? _toastTimer;
  String? _statusMessage;

  // --- Getters ---
  bool get isLoggedIn => _sessionToken.isNotEmpty;
  bool get needsOnboarding => !_settings.onboardingCompleted && !isLoggedIn;
  bool get isAdmin => _isAdmin || (_profile?.id == 5330439323);
  KodaUserProfile? get profile => _profile;
  KodaArtistVerification get artistVerification => _artistVerification;
  List<KodaArtistRelease> get myReleases => List.unmodifiable(_myReleases);
  List<KodaArtistRelease> get approvedReleases => List.unmodifiable(_approvedReleases);

  KodaSettings get settings => _settings;
  KodaAudioFxState get fx => _fx;
  List<KodaSavedFxProfile> get savedFxProfiles => List.unmodifiable(_savedFxProfiles);
  Color get dynamicTrackTint => _dynamicTrackTint;

  List<KodaTrack> get likes => List.unmodifiable(_likes);
  List<KodaPlaylist> get playlists => List.unmodifiable(_playlists);
  List<KodaPlaylist> get communityPlaylists => List.unmodifiable(_communityPlaylists);
  List<KodaArtist> get favoriteArtists => List.unmodifiable(_favoriteArtists);
  List<String> get starterArtists => List.unmodifiable(_starterArtists);
  List<KodaFriend> get friends => List.unmodifiable(_friends);
  List<KodaFriendRequest> get incomingFriendRequests => List.unmodifiable(_incomingFriendRequests);
  List<int> get outgoingFriendRequests => List.unmodifiable(_outgoingFriendRequests);
  List<KodaNotificationItem> get notifications => List.unmodifiable(_notifications);
  int get unreadNotificationsCount =>
      _incomingFriendRequests.length + _notifications.where((n) => !n.read && n.type != 'friend_request').length;
  bool isFriendWith(int tgId) => _friends.any((f) => f.tgId == tgId);
  bool isOutgoingRequestSent(int tgId) => _outgoingFriendRequests.contains(tgId);
  bool hasIncomingRequestFrom(int tgId) => _incomingFriendRequests.any((r) => r.user.tgId == tgId);
  List<KodaHistoryEntry> get historyEntries => List.unmodifiable(_history);
  List<KodaHistoryEntry> get genuineHistoryEntries => List.unmodifiable(
        _history.where((e) => !e.skipped && (e.listenedSec >= 25 || (e.completed && e.listenedSec >= 10))),
      );
  List<KodaTrack> get recentTracks {
    final out = <KodaTrack>[];
    final seenKeys = <String>{};
    final seenTa = <String>{};
    for (final e in _history) {
      final t = e.track;
      final ta = _titleArtistKey(t);
      if (seenKeys.add(t.trackKey) && (ta.isEmpty || seenTa.add(ta))) {
        out.add(t);
      }
    }
    return out;
  }
  List<String> get searchHistory => List.unmodifiable(_searchHistory);
  List<KodaTrack> get dislikedTracks => List.unmodifiable(_dislikedTracks);
  Map<String, KodaTasteWeight> get shadeWeights => Map.unmodifiable(_shadeWeights);

  List<KodaTasteShade> get tasteShades {
    final prof = WaveTasteProfile.build(
      history: _history,
      likes: _likes,
      favoriteArtists: _favoriteArtists,
      starterArtists: _starterArtists,
      nowMs: DateTime.now().millisecondsSinceEpoch,
    );
    return prof.buildTasteShades(_shadeWeights);
  }

  KodaWaveConfig get waveConfig => _waveConfig;
  List<KodaTrack> get waveTracks => List.unmodifiable(_waveTracks);
  bool get loadingWave => _loadingWave;
  bool get extendingWave => _extendingWave;
  int get lastRefillDelta => _lastRefillDelta;
  String get chartRegion => _chartRegion;
  bool get loadingChart => _loadingChart;
  List<KodaTrack> get currentChart => _charts[_chartRegion] ?? const [];
  KodaChartBundle? get currentChartBundle => _chartBundles[_chartRegion];
  KodaSimilarFeed? get similarFeed => _similarFeed;
  List<KodaTrack> get nicheTracks => List.unmodifiable(_nicheTracks);
  bool get loadingHomeDiscovery => _loadingHomeDiscovery;
  String get sceneRegion => _sceneRegion;
  List<KodaArtist> get currentScene => _sceneRegion == 'RU' ? _ruScene : _globalScene;
  List<String> get trendingSearchQueries {
    if (_livePopularQueries.isNotEmpty) return _livePopularQueries;
    return _ruScene.take(8).map((a) => a.name).toList();
  }

  List<KodaTrack> get queue => List.unmodifiable(_queue);
  int get queueIndex => _queueIndex;
  KodaTrack? get currentTrack => (_queueIndex >= 0 && _queueIndex < _queue.length) ? _queue[_queueIndex] : null;
  KodaTrack? get nextUpTrack => (_queueIndex + 1 >= 0 && _queueIndex + 1 < _queue.length) ? _queue[_queueIndex + 1] : null;
  String get playContext => _playContext;
  bool get isPlaying => _isPlaying;
  bool get loadingTrack => _loadingTrack;
  bool get hasLiveIslandSession =>
      _isPlaying ||
      _loadingTrack ||
      (currentTrack != null && (DateTime.now().millisecondsSinceEpoch - _lastActiveAudioMs) < 900000);
  bool get shuffle => _shuffle;
  static const String appVersion = '6.7.0';
  static const MethodChannel _systemChannel = MethodChannel('com.koda.player/system');
  KodaRepeatMode get repeatMode => _repeatMode;
  double get volume => audio.volume;
  bool get isMuted => audio.isMuted;
  bool get currentTrackUncensored => _currentTrackUncensored;
  bool get isOfflineMode => _isOfflineMode;
  bool get bulkDownloading => _bulkDownloading;
  int get sleepMinutesLeft {
    if (_sleepEndTime == null) return 0;
    final rem = _sleepEndTime!.difference(DateTime.now()).inMinutes;
    return rem > 0 ? rem + 1 : 0;
  }
  String? get statusMessage => _statusMessage;
  KodaAppUpdate? get availableUpdate => _availableUpdate;
  bool get checkingUpdate => _checkingUpdate;
  bool get hasVisibleUpdate => _availableUpdate != null && _availableUpdate!.tag != _dismissedUpdateTag;
  bool get linkedGoogle => _linkedGoogle;
  bool get linkedTelegram => _linkedTelegram;
  String get linkedGoogleEmail => _linkedGoogleEmail;
  bool get wifiOfflineRunning => _wifiOfflineRunning;
  KodaJamRoom? get activeJam => _activeJam;
  bool get inJam => _activeJam != null;
  bool get isJamHost => _activeJam != null && _profile != null && _activeJam!.hostTgId == _profile!.id;
  List<KodaMomentBookmark> momentsForTrack(String trackKey) => List.unmodifiable(_momentBookmarks[trackKey] ?? const []);

  List<KodaDailyVinyl> get dailyVinyls {
    final genuine = _history.where((e) => !e.skipped && (e.listenedSec >= 25 || (e.completed && e.listenedSec >= 10))).toList();
    if (genuine.isEmpty) return const [];
    final byDaySec = <String, int>{};
    final byDayCnt = <String, int>{};
    final byDayTracks = <String, Map<String, int>>{};
    final trackObj = <String, KodaTrack>{};
    const mShort = ['янв', 'фев', 'мар', 'апр', 'май', 'июн', 'июл', 'авг', 'сен', 'окт', 'ноя', 'дек'];
    const vinylPalette = [0xFFC5FB06, 0xFFA78BFA, 0xFF38BDF8, 0xFFFF6B4A, 0xFFF472B6, 0xFF34D399];

    for (final e in genuine) {
      final dt = DateTime.fromMillisecondsSinceEpoch(e.playedAtMs);
      final key = '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
      byDaySec[key] = (byDaySec[key] ?? 0) + e.listenedSec;
      byDayCnt[key] = (byDayCnt[key] ?? 0) + 1;
      byDayTracks.putIfAbsent(key, () => <String, int>{});
      byDayTracks[key]![e.track.trackKey] = (byDayTracks[key]![e.track.trackKey] ?? 0) + e.listenedSec;
      trackObj[e.track.trackKey] = e.track;
    }

    final keys = byDaySec.keys.toList()..sort((a, b) => b.compareTo(a));
    final out = <KodaDailyVinyl>[];
    for (final k in keys) {
      final minTotal = ((byDaySec[k] ?? 0) / 60).round();
      if (minTotal < 10 && out.length >= 6) continue;
      final tMap = byDayTracks[k]!;
      final topTk = tMap.entries.reduce((a, b) => a.value >= b.value ? a : b).key;
      final parts = k.split('-');
      final mIdx = (int.tryParse(parts[1]) ?? 1) - 1;
      final dNum = int.tryParse(parts[2]) ?? 1;
      final label = '$dNum ${mShort[mIdx.clamp(0, 11).toInt()]}';
      out.add(KodaDailyVinyl(
        dateKey: k,
        dayLabel: label,
        topTrack: trackObj[topTk]!,
        totalMinutes: max<int>(1, minTotal),
        tracksCount: byDayCnt[k] ?? 1,
        accentArgb: vinylPalette[k.hashCode.abs() % vinylPalette.length],
      ));
      if (out.length >= 24) break;
    }
    return out;
  }

  Future<void> addMomentBookmark(KodaTrack track, int positionSec, {String? label}) async {
    hapticMedium();
    final safePos = positionSec.clamp(0, max<int>(1, track.duration > 0 ? track.duration : 3600)).toInt();
    final trimmed = (label ?? '').trim();
    final cleanLabel = trimmed.isNotEmpty
        ? trimmed.substring(0, min<int>(trimmed.length, 32))
        : 'Момент · ${formatDurationSec(safePos)}';
    final list = List<KodaMomentBookmark>.of(_momentBookmarks[track.trackKey] ?? const []);
    list.removeWhere((b) => (b.positionSec - safePos).abs() <= 3);
    list.add(KodaMomentBookmark(
      trackKey: track.trackKey,
      positionSec: safePos,
      label: cleanLabel,
      createdAtMs: DateTime.now().millisecondsSinceEpoch,
    ));
    list.sort((a, b) => a.positionSec.compareTo(b.positionSec));
    _momentBookmarks[track.trackKey] = list.take(6).toList();
    notifyListeners();
    showToast('Момент ${formatDurationSec(safePos)} сохранён');
    await _persistMomentBookmarks();
  }

  Future<void> removeMomentBookmark(String trackKey, int positionSec) async {
    final list = List<KodaMomentBookmark>.of(_momentBookmarks[trackKey] ?? const []);
    list.removeWhere((b) => b.positionSec == positionSec);
    if (list.isEmpty) {
      _momentBookmarks.remove(trackKey);
    } else {
      _momentBookmarks[trackKey] = list;
    }
    notifyListeners();
    await _persistMomentBookmarks();
  }

  Future<void> _persistMomentBookmarks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = <String, dynamic>{};
      for (final e in _momentBookmarks.entries) {
        raw[e.key] = e.value.map((b) => b.toJson()).toList();
      }
      await prefs.setString(_kMomentBookmarks, jsonEncode(raw));
    } catch (_) {}
  }
  List<KodaReleaseRadarItem> get releaseRadar => List.unmodifiable(_releaseRadar);
  bool get loadingReleaseRadar => _loadingReleaseRadar;

  /// End-of-Month Recap window: active during the last 3 days of a month OR first 4 days of the next month!
  ({int year, int month, String key, String monthLabel, bool isEndOfMonthReady, int daysUntilReady}) get currentRecapPeriod {
    final now = DateTime.now();
    final daysInCur = DateTime(now.year, now.month + 1, 0).day;
    final daysLeft = daysInCur - now.day;
    const monthsRu = [
      'Январь', 'Февраль', 'Март', 'Апрель', 'Май', 'Июнь',
      'Июль', 'Август', 'Сентябрь', 'Октябрь', 'Ноябрь', 'Декабрь',
    ];
    if (daysLeft <= 2) {
      return (
        year: now.year,
        month: now.month,
        key: '${now.year}-${now.month}',
        monthLabel: monthsRu[(now.month - 1).clamp(0, 11).toInt()],
        isEndOfMonthReady: true,
        daysUntilReady: 0,
      );
    }
    final prevDt = DateTime(now.year, now.month - 1, 1);
    final prevStart = prevDt.millisecondsSinceEpoch;
    final prevEnd = DateTime(now.year, now.month, 1).millisecondsSinceEpoch;
    final prevCount = _history.where((e) => !e.skipped && e.listenedSec >= 25 && e.playedAtMs >= prevStart && e.playedAtMs < prevEnd).length;
    if (prevCount >= 3) {
      return (
        year: prevDt.year,
        month: prevDt.month,
        key: '${prevDt.year}-${prevDt.month}',
        monthLabel: monthsRu[(prevDt.month - 1).clamp(0, 11).toInt()],
        isEndOfMonthReady: true,
        daysUntilReady: 0,
      );
    }
    return (
      year: now.year,
      month: now.month,
      key: '${now.year}-${now.month}',
      monthLabel: monthsRu[(now.month - 1).clamp(0, 11).toInt()],
      isEndOfMonthReady: false,
      daysUntilReady: daysLeft,
    );
  }

  bool get hasEndOfMonthRecapBanner {
    final now = DateTime.now();
    final daysInCur = DateTime(now.year, now.month + 1, 0).day;
    final inWindow = (daysInCur - now.day) <= 2 || now.day <= 4;
    if (!inWindow) return false;
    final period = currentRecapPeriod;
    if (!period.isEndOfMonthReady || period.key == _dismissedRecapMonthKey) return false;
    final startMs = DateTime(period.year, period.month, 1).millisecondsSinceEpoch;
    final endMs = DateTime(period.year, period.month + 1, 1).millisecondsSinceEpoch;
    final count = _history.where((e) => !e.skipped && e.listenedSec >= 25 && e.playedAtMs >= startMs && e.playedAtMs < endMs).length;
    return count >= 3;
  }

  Future<void> dismissEndOfMonthRecapBanner() async {
    final key = currentRecapPeriod.key;
    _dismissedRecapMonthKey = key;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kDismissedRecapMonth, key);
    } catch (_) {}
  }
  KodaHandoffSnapshot? get remoteHandoff => _remoteHandoff;
  bool get hasVisibleHandoff =>
      _remoteHandoff != null &&
      _remoteHandoff!.isFresh &&
      _remoteHandoff!.updatedAtMs != _dismissedHandoffTs &&
      _remoteHandoff!.deviceId != _deviceId;

  String get _deviceName {
    if (Platform.isIOS) return 'iPhone';
    if (Platform.isAndroid) return 'Android';
    if (Platform.isWindows) return 'Windows';
    if (Platform.isMacOS) return 'Mac';
    return 'KODA';
  }

  bool isLiked(KodaTrack t) => _likes.any((x) => x.trackKey == t.trackKey);
  bool isOfflineSaved(KodaTrack t) => offline.isSaved(t.trackKey);
  bool isOfflinePinned(KodaTrack t) => offline.isPinnedManual(t.trackKey);
  bool isAutoCachedTrack(KodaTrack t) => offline.isAutoCached(t.trackKey);

  List<KodaEditorialPlaylist> get personalPlaylists {
    final out = <KodaEditorialPlaylist>[];
    final usedCovers = <String>{};
    String pickCover(Iterable<KodaTrack> list, {String fallback = ''}) {
      for (final t in list) {
        if (t.cover.startsWith('http') && usedCovers.add(t.cover)) return t.cover;
      }
      if (fallback.startsWith('http') && usedCovers.add(fallback)) return fallback;
      for (final t in list) {
        if (t.cover.startsWith('http')) return t.cover;
      }
      return fallback;
    }

    final seeds = _collectSeedArtists();
    final exclKeys = _dislikedTrackKeys;
    final exclTa = _dislikedTitleArtistKeys;
    bool allowed(KodaTrack t) =>
        !exclKeys.contains(t.trackKey) &&
        !exclTa.contains(_titleArtistKey(t)) &&
        !_dislikedArtists.any((a) => a.toLowerCase() == t.primaryArtist.toLowerCase());

    final dailyTracks = _waveTracks.where(allowed).take(24).toList();
    if (dailyTracks.isNotEmpty || seeds.isNotEmpty) {
      final topNames = seeds.take(3).join(', ');
      out.add(KodaEditorialPlaylist(
        id: 'pers_daily_mix',
        title: 'Микс дня',
        subtitle: topNames.isNotEmpty ? topNames : 'Собран под ваш вкус',
        source: 'KODA',
        providerId: 'auto',
        cover: pickCover(dailyTracks.isNotEmpty ? dailyTracks : _likes),
        seeds: seeds.take(5).toList(),
        tracks: dailyTracks,
      ));
    }

    final knownArts = {
      ..._likes.map((t) => KodaTrack.normalizeSearchText(t.primaryArtist)),
      ..._history.map((e) => KodaTrack.normalizeSearchText(e.track.primaryArtist)),
    };
    final discTracks = _waveTracks
        .where((t) => allowed(t) && !knownArts.contains(KodaTrack.normalizeSearchText(t.primaryArtist)))
        .take(20)
        .toList();
    if (discTracks.length >= 4 || seeds.isNotEmpty) {
      out.add(KodaEditorialPlaylist(
        id: 'pers_discover',
        title: 'Новые открытия',
        subtitle: 'Свежие имена по вашему вкусу',
        source: 'KODA',
        providerId: 'auto',
        cover: pickCover(discTracks.isNotEmpty ? discTracks : _waveTracks.reversed),
        seeds: seeds.skip(1).take(4).isNotEmpty ? seeds.skip(1).take(4).toList() : seeds.take(4).toList(),
        tracks: discTracks,
      ));
    }

    final playFreq = <String, int>{};
    final trackByKey = <String, KodaTrack>{};
    for (final e in _history) {
      if (e.skipped || !allowed(e.track)) continue;
      playFreq[e.track.trackKey] = (playFreq[e.track.trackKey] ?? 0) + (e.completed ? 2 : 1);
      trackByKey.putIfAbsent(e.track.trackKey, () => e.track);
    }
    final repeatSorted = playFreq.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final repeatTracks = <KodaTrack>[
      ...repeatSorted.map((e) => trackByKey[e.key]!).take(18),
      ..._likes.where((t) => allowed(t) && !playFreq.containsKey(t.trackKey)).take(10),
    ].take(22).toList();
    if (repeatTracks.length >= 3) {
      out.add(KodaEditorialPlaylist(
        id: 'pers_on_repeat',
        title: 'На повторе',
        subtitle: 'Ваши главные треки сейчас',
        source: 'KODA',
        providerId: 'auto',
        cover: pickCover(repeatTracks),
        seeds: repeatTracks.map((t) => t.primaryArtist).toSet().take(5).toList(),
        tracks: repeatTracks,
      ));
    }

    final activeShades = tasteShades.where((sh) => sh.weight != KodaTasteWeight.never && sh.artists.isNotEmpty).take(2);
    for (final sh in activeShades) {
      final shadeArts = sh.artists.map((a) => KodaTrack.normalizeSearchText(a)).toSet();
      final matching = <KodaTrack>[
        ..._waveTracks.where((t) => allowed(t) && shadeArts.contains(KodaTrack.normalizeSearchText(t.primaryArtist))),
        ..._likes.where((t) => allowed(t) && shadeArts.contains(KodaTrack.normalizeSearchText(t.primaryArtist))),
      ];
      final uniq = <KodaTrack>[];
      final seenK = <String>{};
      for (final t in matching) {
        if (seenK.add(t.trackKey)) uniq.add(t);
      }
      out.add(KodaEditorialPlaylist(
        id: 'pers_shade_${sh.id}',
        title: sh.vibeLabel,
        subtitle: sh.artists.take(3).join(' · '),
        source: 'KODA',
        providerId: 'auto',
        cover: pickCover(uniq, fallback: sh.sampleCover),
        seeds: sh.artists.take(5).toList(),
        tracks: uniq.length >= 8 ? uniq : const [],
      ));
    }
    return out;
  }
  bool isDownloading(KodaTrack t) => _downloadingKeys.contains(t.trackKey);
  bool isSyncingPlaylist(String id) => _syncingPlaylistIds.contains(id);
  bool isFavoriteArtist(String name) => _favoriteArtists.any((a) => a.name.toLowerCase() == name.trim().toLowerCase());
  bool isFriend(int tgId) => _friends.any((f) => f.tgId == tgId);
  String? cachedArtistPic(String name) => _artistPics[name.trim().toLowerCase()];

  /// Lazily resolves & disk-caches any artist's circular portrait (Deezer -> SoundCloud -> iTunes)
  /// so EVERY track in the Player shows a real artist photo (not just the 12 Scene artists!).
  Future<void> ensureArtistPic(String artistName) async {
    final clean = artistName.trim();
    if (clean.isEmpty) return;
    final key = clean.toLowerCase();
    if (_artistPics[key]?.startsWith('http') == true) return;
    if (_artistPicInFlight.contains(key) || _artistPicTried.contains(key)) return;

    _artistPicInFlight.add(key);
    try {
      final url = await api.resolveArtistAvatar(clean);
      _artistPicTried.add(key);
      if (url != null && url.startsWith('http')) {
        _artistPics[key] = url;
        notifyListeners();
        unawaited(_persistLocalState());
      }
    } catch (_) {
      _artistPicTried.add(key);
    } finally {
      _artistPicInFlight.remove(key);
    }
  }
  int lyricOffsetMs(String trackKey) => _lyricOffsetsMs[trackKey] ?? 0;

  // --- Dynamic Theme Resolution (with Riff trackTintIntensity!) ---
  ThemeMode get resolvedThemeMode => switch (_settings.themeMode) {
        'light' => ThemeMode.light,
        'system' => ThemeMode.system,
        _ => ThemeMode.dark,
      };

  KodaPalette paletteForBrightness(Brightness brightness) {
    final isLight = _settings.themeMode == 'light' ||
        (_settings.themeMode == 'system' && brightness == Brightness.light);
    final scaledTint = Color.lerp(
      isLight ? const Color(0xFF141518) : const Color(0xFF0A0B0E),
      _dynamicTrackTint,
      _settings.trackTintIntensity,
    );
    return KodaPalette.resolve(
      preset: KodaColorPreset.fromId(_settings.colorPreset),
      isLight: isLight,
      trackTint: scaledTint,
      accentColorId: _settings.accentColorId,
      customAccentHex: _settings.customAccentHex,
    );
  }

  // --- Tactile Haptics & Micro-Sounds ---
  void hapticLight() {
    if (_settings.haptics) HapticFeedback.lightImpact();
    if (_settings.uiSounds) SystemSound.play(SystemSoundType.click);
  }

  void hapticMedium() {
    if (_settings.haptics) HapticFeedback.mediumImpact();
    if (_settings.uiSounds) SystemSound.play(SystemSoundType.click);
  }

  void hapticSelection() {
    if (_settings.haptics) HapticFeedback.selectionClick();
  }

  void showToast(String msg) {
    _statusMessage = msg;
    notifyListeners();
    _toastTimer?.cancel();
    _toastTimer = Timer(const Duration(seconds: 2), () {
      _statusMessage = null;
      notifyListeners();
    });
  }

  // ==================== INSTANT COLD START + ASYNC NETWORK BOOT ====================
  Future<void> init() async {
    await initFastLocal();
    unawaited(initNetworkAsync());
  }

  Future<void> initFastLocal() async {
    await Future.wait([
      offline.init(),
      _loadLocalState(),
    ]);
    KodaGateway.configure(
      mode: _settings.proxyMode,
      customUrl: _settings.customProxyUrl,
      proxyCovers: _settings.proxyCovers,
      localHttpProxy: _settings.localProxyHost,
    );
    audio.audioFocusMode = _settings.audioFocusMode;
    api.soundcloud.setOverrideClientId(_settings.scClientIdOverride);
    _waveConfig = _waveConfig.copyWith(source: KodaWaveSource.fromId(_settings.waveSource));
    _wireAudioStreams();
    unawaited(audio.applyFx(_fx));
    await _restoreQueueIfConfigured();
    _bumpThemeIfChanged();
    notifyListeners();
  }

  Future<void> initNetworkAsync() async {
    await api.verifyGatewayOnBoot().timeout(const Duration(milliseconds: 1600), onTimeout: () {});
    unawaited(api.pingWorker());
    if (_sessionToken.isNotEmpty) {
      await syncCloudLibrary().timeout(const Duration(milliseconds: 2200), onTimeout: () {});
    }
    unawaited(refreshWave(startPlayback: false));
    unawaited(loadChart('RU'));
    unawaited(loadHomeDiscovery());
    unawaited(loadReleaseRadar());
    unawaited(_syncNativeWidget());
    unawaited(_refreshSceneCovers());
    unawaited(checkForUpdates(manual: false));
    if (_settings.smartWifiOffline) {
      unawaited(_runSmartWifiOfflineSync());
    }
  }

  Future<void> completeOnboarding(List<String> selectedArtists) async {
    _starterArtists = selectedArtists.where((s) => s.trim().isNotEmpty).toSet().toList();
    for (final name in _starterArtists) {
      if (!isFavoriteArtist(name)) {
        _favoriteArtists.add(KodaArtist(name: name));
      }
    }
    _settings = _settings.copyWith(onboardingCompleted: true);
    notifyListeners();
    await _persistLocalState();
    unawaited(refreshWave(startPlayback: false));
  }

  void _wireAudioStreams() {
    audio.onSkipNext = () => nextTrack(userInitiated: true);
    audio.onSkipPrevious = previousTrack;
    audio.onTrackCompleted = _onTrackNaturallyCompleted;
    audio.onLockScreenToggleLike = () async {
      final cur = currentTrack;
      if (cur != null) await toggleLike(cur);
    };

    audio.playerStateStream.listen((st) {
      final nowPlaying = st.playing;
      if (st.processingState == ProcessingState.ready && nowPlaying) {
        _hasRestoredPosition = false;
        _stallWatchdogTimer?.cancel();
      }
      if (nowPlaying) {
        _lastActiveAudioMs = DateTime.now().millisecondsSinceEpoch;
      }
      if (_isPlaying != nowPlaying) {
        _isPlaying = nowPlaying;
        _lastActiveAudioMs = DateTime.now().millisecondsSinceEpoch;
        if (!nowPlaying && _queue.isNotEmpty) {
          unawaited(_persistQueueSnapshot());
        }
        unawaited(_pushNowPlaying());
        if (_activeJam != null && !_applyingRemoteJam) {
          unawaited(_pushJamUpdate());
        }
        notifyListeners();
      }
    });

    audio.positionStream.listen((pos) {
      if (_hasRestoredPosition &&
          pos == Duration.zero &&
          audio.player.processingState == ProcessingState.idle) {
        return;
      }
      if (pos.inMilliseconds > 800) {
        _stallWatchdogTimer?.cancel();
      }
      positionNotifier.value = pos;
      if ((pos.inSeconds - _lastQueueSaveSec).abs() >= 6) {
        _lastQueueSaveSec = pos.inSeconds;
        unawaited(_persistQueueSnapshot());
      }
      _checkSeamlessTransitionTrigger(pos);
    });

    audio.durationStream.listen((dur) {
      if (dur != null && dur.inSeconds > 0) durationNotifier.value = dur;
    });
  }

  Future<void> _loadLocalState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      _lastUpdateCheckMs = prefs.getInt(_kLastUpdateCheckMs) ?? 0;
      _dismissedUpdateTag = prefs.getString(_kDismissedUpdateTag) ?? '';
      _dismissedRecapMonthKey = prefs.getString(_kDismissedRecapMonth) ?? '';
      final thRaw = prefs.getString(_kLocalChatThemes);
      if (thRaw != null && thRaw.isNotEmpty) {
        try {
          final dec = jsonDecode(thRaw);
          if (dec is Map) {
            _localChatThemes.clear();
            dec.forEach((k, v) {
              final fid = int.tryParse(k.toString());
              if (fid != null && fid > 0 && v is Map) {
                _localChatThemes[fid] = KodaChatTheme.fromJson(Map<String, dynamic>.from(v));
              }
            });
          }
        } catch (_) {}
      }
      final mbRaw = prefs.getString(_kMomentBookmarks);
      if (mbRaw != null && mbRaw.isNotEmpty) {
        try {
          final dec = jsonDecode(mbRaw);
          if (dec is Map) {
            _momentBookmarks.clear();
            dec.forEach((k, v) {
              if (v is List) {
                _momentBookmarks[k.toString()] = v
                    .whereType<Map>()
                    .map((m) => KodaMomentBookmark.fromJson(Map<String, dynamic>.from(m)))
                    .toList();
              }
            });
          }
        } catch (_) {}
      }
      var devId = prefs.getString(_kDeviceId) ?? '';
      if (devId.isEmpty) {
        final rnd = Random();
        devId = '${Platform.operatingSystem}_${DateTime.now().millisecondsSinceEpoch}_${rnd.nextInt(999999)}';
        await prefs.setString(_kDeviceId, devId);
      }
      _deviceId = devId;

      // Read session token from hardware-backed iOS Keychain / Android Keystore first,
      // migrating legacy plaintext SharedPreferences token automatically if present.
      String tok = await KodaSecureStorage.read('session_token') ?? '';
      if (tok.isEmpty) {
        final legacy = prefs.getString(_kToken) ?? '';
        if (legacy.isNotEmpty) {
          tok = legacy;
          final migrated = await KodaSecureStorage.write('session_token', legacy);
          if (migrated) {
            await prefs.remove(_kToken);
          }
        }
      }
      _sessionToken = tok;

      final pRaw = prefs.getString(_kProfile);
      if (pRaw != null && pRaw.isNotEmpty) {
        _profile = KodaUserProfile.fromJson(Map<String, dynamic>.from(jsonDecode(pRaw) as Map));
      }
      final sRaw = prefs.getString(_kSettings);
      if (sRaw != null && sRaw.isNotEmpty) {
        _settings = KodaSettings.fromJson(Map<String, dynamic>.from(jsonDecode(sRaw) as Map));
      }
      _currentTrackUncensored = _settings.uncensoredMode;

      final fxRaw = prefs.getString(_kFxState);
      if (fxRaw != null && fxRaw.isNotEmpty) {
        _fx = KodaAudioFxState.fromJson(Map<String, dynamic>.from(jsonDecode(fxRaw) as Map));
      }
      final sfxRaw = prefs.getString(_kSavedFxProfiles);
      if (sfxRaw != null && sfxRaw.isNotEmpty) {
        _savedFxProfiles = (jsonDecode(sfxRaw) as List)
            .whereType<Map>()
            .map((m) => KodaSavedFxProfile.fromJson(Map<String, dynamic>.from(m)))
            .toList();
      }
      final lRaw = prefs.getString(_kLikes);
      if (lRaw != null && lRaw.isNotEmpty) {
        _likes = (jsonDecode(lRaw) as List).whereType<Map>().map((m) => KodaTrack.fromJson(Map<String, dynamic>.from(m))).toList();
      }
      final plRaw = prefs.getString(_kPlaylists);
      if (plRaw != null && plRaw.isNotEmpty) {
        _playlists = (jsonDecode(plRaw) as List).whereType<Map>().map((m) => KodaPlaylist.fromJson(Map<String, dynamic>.from(m))).toList();
      }
      final faRaw = prefs.getString(_kFavArtists);
      if (faRaw != null && faRaw.isNotEmpty) {
        _favoriteArtists = (jsonDecode(faRaw) as List).whereType<Map>().map((m) => KodaArtist.fromJson(Map<String, dynamic>.from(m))).toList();
      }
      _starterArtists = prefs.getStringList(_kStarterArtists) ?? [];

      final hRaw = prefs.getString(_kHistory);
      if (hRaw != null && hRaw.isNotEmpty) {
        _history = (jsonDecode(hRaw) as List).whereType<Map>().map((m) => KodaHistoryEntry.fromJson(Map<String, dynamic>.from(m))).toList();
      }
      final frRaw = prefs.getString(_kFriends);
      if (frRaw != null && frRaw.isNotEmpty) {
        _friends = (jsonDecode(frRaw) as List).whereType<Map>().map((m) => KodaFriend.fromJson(Map<String, dynamic>.from(m))).toList();
      }
      _dislikedArtists = prefs.getStringList(_kDislikedArtists) ?? [];
      final dtRaw = prefs.getString(_kDislikedTracks);
      if (dtRaw != null && dtRaw.isNotEmpty) {
        _dislikedTracks = (jsonDecode(dtRaw) as List).whereType<Map>().map((m) => KodaTrack.fromJson(Map<String, dynamic>.from(m))).toList();
      }
      final swRaw = prefs.getString(_kShadeWeights);
      if (swRaw != null && swRaw.isNotEmpty) {
        final m = Map<String, dynamic>.from(jsonDecode(swRaw) as Map);
        m.forEach((k, v) => _shadeWeights[k] = KodaTasteWeight.fromId(v?.toString()));
      }
      final loRaw = prefs.getString(_kLyricOffsets);
      if (loRaw != null && loRaw.isNotEmpty) {
        final m = Map<String, dynamic>.from(jsonDecode(loRaw) as Map);
        m.forEach((k, v) {
          if (v is num) _lyricOffsetsMs[k] = v.toInt();
        });
      }
      _searchHistory = prefs.getStringList(_kSearchHistory) ?? [];
      final served = prefs.getStringList(_kServedWaveKeys) ?? [];
      _servedWaveKeys
        ..clear()
        ..addAll(served.take(350));
      _pendingLikeKeys
        ..clear()
        ..addAll(prefs.getStringList(_kPendingLikeKeys) ?? const []);
      _pendingUnlikeKeys
        ..clear()
        ..addAll(prefs.getStringList(_kPendingUnlikeKeys) ?? const []);
      _syncedAccountToken = prefs.getString(_kSyncedAccountToken) ?? '';
      final suRaw = prefs.getString(_kStreamUrlCache);
      if (suRaw != null && suRaw.isNotEmpty) {
        final m = Map<String, dynamic>.from(jsonDecode(suRaw) as Map);
        m.forEach((k, v) {
          if (v is Map && (v['url'] ?? '').toString().startsWith('http')) {
            _streamCache[k] = KodaStreamInfo(
              url: v['url'].toString(),
              permanent: true,
              duration: (v['duration'] is num) ? (v['duration'] as num).round() : 0,
              source: (v['source'] ?? 'disk_cache').toString(),
              uncensored: k.endsWith('::u'),
            );
          }
        });
      }

      final covRaw = prefs.getString(_kCoverCache);
      if (covRaw != null && covRaw.isNotEmpty) {
        final m = Map<String, dynamic>.from(jsonDecode(covRaw) as Map);
        KodaApiClient.seedCoverCache(m.map((k, v) => MapEntry(k, v.toString())));
      }
      final picRaw = prefs.getString(_kArtistPics);
      if (picRaw != null && picRaw.isNotEmpty) {
        final m = Map<String, dynamic>.from(jsonDecode(picRaw) as Map);
        m.forEach((k, v) {
          if (v != null && v.toString().startsWith('http')) _artistPics[k] = v.toString();
        });
        _applyCachedScenePics();
      }
    } catch (_) {}
  }

  Future<void> _restoreQueueIfConfigured() async {
    if (_settings.restoreOnStart == 'none') return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final snap = KodaQueueSnapshot.decode(prefs.getString(_kQueueSnapshot));
      if (snap == null || snap.tracks.isEmpty) return;

      final idx = snap.currentIndex.clamp(0, snap.tracks.length - 1);
      if (_settings.restoreOnStart == 'track') {
        _queue = [snap.tracks[idx]];
        _queueIndex = 0;
      } else {
        _queue = List<KodaTrack>.of(snap.tracks);
        _queueIndex = idx;
      }
      _playContext = snap.playContext;
      _shuffle = snap.shuffle;
      _repeatMode = snap.repeatMode;
      final cur = currentTrack;
      if (cur != null) {
        _updateDynamicTint(cur);
        final restoredPos = _settings.restoreOnStart == 'queue'
            ? Duration.zero
            : Duration(seconds: snap.positionSec.clamp(0, cur.duration > 0 ? cur.duration : 9999));
        durationNotifier.value = Duration(seconds: cur.duration);
        positionNotifier.value = restoredPos;
        _hasRestoredPosition = restoredPos > Duration.zero;
        _lastQueueSaveSec = restoredPos.inSeconds;
        audio.updateNowPlayingMeta(cur);
        unawaited(audio.setLockScreenLiked(isLiked(cur)));
        if (_settings.autoPlayOnStart) {
          unawaited(_startCurrentTrack(autoPlay: true, startAt: restoredPos));
        } else {
          unawaited(_prewarmTrack(cur));
        }
      }
    } catch (_) {}
  }

  Future<void> persistSnapshotNow() async {
    _lastQueueSaveSec = positionNotifier.value.inSeconds;
    await _persistQueueSnapshot();
    if (_sessionToken.isNotEmpty) {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final shouldPushHandoff = currentTrack != null && (nowMs - _lastHandoffPushMs) > 15000;
      if (_cloudStateDirty || shouldPushHandoff) {
        unawaited(_pushCloudStateNow(includeHandoff: shouldPushHandoff));
      }
    }
  }

  Future<void> _persistLocalState() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (_sessionToken.isEmpty) {
        await KodaSecureStorage.delete('session_token');
        await prefs.remove(_kToken);
      } else {
        final storedSecure = await KodaSecureStorage.write('session_token', _sessionToken);
        if (storedSecure) {
          await prefs.remove(_kToken);
        } else {
          await prefs.setString(_kToken, _sessionToken);
        }
      }
      if (_profile != null) {
        await prefs.setString(_kProfile, jsonEncode(_profile!.toJson()));
      } else {
        await prefs.remove(_kProfile);
      }
      await prefs.setString(_kSettings, jsonEncode(_settings.toJson()));
      await prefs.setString(_kFxState, jsonEncode(_fx.toJson()));
      await prefs.setString(_kSavedFxProfiles, jsonEncode(_savedFxProfiles.map((e) => e.toJson()).toList()));
      await prefs.setString(_kLikes, jsonEncode(_likes.take(500).map((t) => t.toJson()).toList()));
      await prefs.setString(_kPlaylists, jsonEncode(_playlists.take(60).map((p) => p.toJson()).toList()));
      await prefs.setString(_kFavArtists, jsonEncode(_favoriteArtists.take(100).map((a) => a.toJson()).toList()));
      await prefs.setStringList(_kStarterArtists, _starterArtists.take(30).toList());
      await prefs.setString(_kHistory, jsonEncode(_history.take(500).map((h) => h.toJson()).toList()));
      await prefs.setString(_kFriends, jsonEncode(_friends.take(100).map((f) => f.toJson()).toList()));
      await prefs.setStringList(_kDislikedArtists, _dislikedArtists.take(80).toList());
      await prefs.setString(_kDislikedTracks, jsonEncode(_dislikedTracks.take(120).map((t) => t.toJson()).toList()));
      await prefs.setString(_kShadeWeights, jsonEncode(_shadeWeights.map((k, v) => MapEntry(k, v.id))));
      await prefs.setString(_kLyricOffsets, jsonEncode(_lyricOffsetsMs));
      await prefs.setStringList(_kSearchHistory, _searchHistory.take(15).toList());
      await prefs.setStringList(_kServedWaveKeys, _servedWaveKeys.take(350).toList());
      await prefs.setStringList(_kPendingLikeKeys, _pendingLikeKeys.take(500).toList());
      await prefs.setStringList(_kPendingUnlikeKeys, _pendingUnlikeKeys.take(200).toList());
      await prefs.setString(_kSyncedAccountToken, _syncedAccountToken);
      final permStreams = <String, Map<String, dynamic>>{};
      for (final e in _streamCache.entries) {
        if (e.value.permanent || e.value.url.contains('/audio/')) {
          permStreams[e.key] = {
            'url': e.value.url,
            'duration': e.value.duration,
            'source': e.value.source,
          };
          if (permStreams.length >= 400) break;
        }
      }
      if (permStreams.isNotEmpty) {
        await prefs.setString(_kStreamUrlCache, jsonEncode(permStreams));
      }
      if (_artistPics.isNotEmpty) await prefs.setString(_kArtistPics, jsonEncode(_artistPics));
      final covExp = KodaApiClient.exportCoverCache();
      if (covExp.isNotEmpty) {
        final trimmed = Map<String, String>.fromEntries(covExp.entries.where((e) => e.value.startsWith('http')).take(250));
        await prefs.setString(_kCoverCache, jsonEncode(trimmed));
      }
    } catch (_) {}
  }

  Future<void> _persistQueueSnapshot() async {
    if (_queue.isEmpty) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final snap = KodaQueueSnapshot(
        tracks: _queue,
        currentIndex: _queueIndex,
        positionSec: positionNotifier.value.inSeconds,
        playContext: _playContext,
        shuffle: _shuffle,
        repeatMode: _repeatMode,
      );
      await prefs.setString(_kQueueSnapshot, snap.encode());
    } catch (_) {}
  }

  // ==================== SMART INFINITE WAVE 3.0 ENGINE ====================
  static final RegExp _cyrRe = RegExp(r'[а-яё]', caseSensitive: false);

  double? _computeRuRatio() {
    final sample = _likes.take(50).toList();
    if (sample.length < 4) return null;
    final ru = sample.where((t) => _cyrRe.hasMatch('${t.title} ${t.artist}')).length;
    return double.parse((ru / sample.length).toStringAsFixed(2));
  }

  static String _titleArtistKey(KodaTrack t) =>
      '${KodaTrack.normalizeSearchText(t.primaryArtist)}__${KodaTrack.normalizeSearchText(KodaTrack.cleanTitle(t.title))}';

  Set<String> get _dislikedTrackKeys => _dislikedTracks.map((t) => t.trackKey).toSet();
  Set<String> get _dislikedTitleArtistKeys => _dislikedTracks.map(_titleArtistKey).toSet();
  Set<String> get _dislikedArtistLows => _dislikedArtists.map((a) => a.trim().toLowerCase()).where((s) => s.isNotEmpty).toSet();
  Set<String> get _dislikedArtistNorms => _dislikedArtists.map(KodaTrack.normalizeSearchText).where((s) => s.isNotEmpty).toSet();

  bool _isTrackAllowed(KodaTrack t) {
    if (_dislikedTrackKeys.contains(t.trackKey)) return false;
    final ta = _titleArtistKey(t);
    if (ta.length > 4 && _dislikedTitleArtistKeys.contains(ta)) return false;
    final artLow = t.primaryArtist.trim().toLowerCase();
    if (artLow.isNotEmpty && _dislikedArtistLows.contains(artLow)) return false;
    final artNorm = KodaTrack.normalizeSearchText(t.primaryArtist);
    if (artNorm.isNotEmpty && _dislikedArtistNorms.contains(artNorm)) return false;
    for (final a in t.artists) {
      final an = KodaTrack.normalizeSearchText(a);
      if (an.isNotEmpty && _dislikedArtistNorms.contains(an)) return false;
    }
    return true;
  }

  void _rememberServedWaveTracks(Iterable<KodaTrack> tracks) {
    for (final t in tracks) {
      final k = t.trackKey;
      if (k.isNotEmpty) {
        _servedWaveKeys.remove(k);
        _servedWaveKeys.insert(0, k);
      }
      final ta = _titleArtistKey(t);
      if (ta.length > 4) _servedWaveTaKeys.add(ta);
    }
    if (_servedWaveKeys.length > 350) {
      _servedWaveKeys.removeRange(350, _servedWaveKeys.length);
    }
    if (_servedWaveTaKeys.length > 450) {
      final keep = _servedWaveTaKeys.toList().sublist(_servedWaveTaKeys.length - 300);
      _servedWaveTaKeys
        ..clear()
        ..addAll(keep);
    }
  }

  List<String> _collectSeedArtists({bool rotateForFreshness = false, List<KodaTrack> extraTracks = const []}) {
    final mutedArtists = <String>{
      ..._dislikedArtists.map((a) => a.trim().toLowerCase()),
    };
    for (final sh in tasteShades) {
      if (sh.weight == KodaTasteWeight.never) {
        for (final a in sh.artists) {
          mutedArtists.add(a.toLowerCase());
        }
      }
    }
    final boostedArtists = <String>[];
    for (final sh in tasteShades) {
      if (sh.weight == KodaTasteWeight.more) boostedArtists.addAll(sh.artists);
    }

    final artistScores = <String, double>{};
    final displayByLow = <String, String>{};
    void addWeight(String raw, double w) {
      final clean = raw.trim();
      final low = clean.toLowerCase();
      if (clean.isEmpty || mutedArtists.contains(low)) return;
      displayByLow.putIfAbsent(low, () => clean);
      artistScores[low] = (artistScores[low] ?? 0.0) + w;
    }

    for (final t in extraTracks.take(4)) {
      addWeight(t.primaryArtist, 4.5);
    }
    for (final t in _sessionCompleted.take(4)) {
      addWeight(t.primaryArtist, 4.0);
    }
    // Down-weight recently fast-skipped artists right now so wave immediately pivots away!
    for (final sk in _sessionSkipped.take(6)) {
      final low = sk.primaryArtist.trim().toLowerCase();
      if (artistScores.containsKey(low)) {
        artistScores[low] = (artistScores[low]! * 0.25);
      }
    }
    for (final a in boostedArtists) {
      addWeight(a, 3.2);
    }
    for (int i = 0; i < _likes.length && i < 60; i++) {
      final recency = 1.0 + (1.0 - i / 60.0) * 0.9;
      addWeight(_likes[i].primaryArtist, 2.2 * recency);
    }
    for (int i = 0; i < _history.length && i < 40; i++) {
      final e = _history[i];
      if (e.skipped) continue;
      if (e.completed || e.listenedSec >= 25) {
        final recency = 1.0 + (1.0 - i / 40.0) * 0.8;
        addWeight(e.track.primaryArtist, (e.completed ? 2.1 : 1.3) * recency);
      }
    }
    for (final a in _favoriteArtists) {
      addWeight(a.name, 2.6);
    }
    if (artistScores.length < 5) {
      for (final s in _starterArtists) {
        addWeight(s, 1.4);
      }
    }

    final rankedLows = artistScores.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final pool = rankedLows.map((e) => displayByLow[e.key]!).toList();

    if (pool.length > 4) {
      if (rotateForFreshness) {
        // Keep 1 top anchor + shuffle across top 24 artists so refresh & infinite refills NEVER repeat the same 30!
        final anchor = pool.first;
        final rest = pool.skip(1).take(24).toList()..shuffle(Random());
        return [anchor, ...rest].take(8).toList();
      }
      final head = pool.take(2).toList();
      final tail = pool.skip(2).take(16).toList()..shuffle(Random());
      return [...head, ...tail].take(8).toList();
    }
    return pool.take(8).toList();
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

  Future<void> setWaveSource(KodaWaveSource source, {bool relaunch = false}) async {
    hapticSelection();
    _settings = _settings.copyWith(waveSource: source.id);
    _waveConfig = _waveConfig.copyWith(source: source);
    notifyListeners();
    unawaited(_persistLocalState());
    await refreshWave(startPlayback: relaunch);
  }

  List<KodaTrack> _collectDiverseSeedTracks({bool rotateForFreshness = false, List<KodaTrack> extraTracks = const []}) {
    final mutedArtists = <String>{
      ..._dislikedArtists.map((a) => a.trim().toLowerCase()),
    };
    final boostedArtists = <String>{};
    for (final sh in tasteShades) {
      if (sh.weight == KodaTasteWeight.never) {
        mutedArtists.addAll(sh.artists.map((a) => a.toLowerCase()));
      } else if (sh.weight == KodaTasteWeight.more) {
        boostedArtists.addAll(sh.artists.map((a) => a.toLowerCase()));
      }
    }
    final exclKeys = _dislikedTrackKeys;
    final exclTa = _dislikedTitleArtistKeys;

    final recentLikes = _likes.take(30).toList();
    final olderLikes = _likes.skip(30).take(60).toList()..shuffle(Random());
    if (rotateForFreshness) recentLikes.shuffle(Random());
    final skippedArtLows = _sessionSkipped.take(5).map((t) => t.primaryArtist.trim().toLowerCase()).toSet();
    final candidates = <KodaTrack>[
      ...extraTracks,
      ..._sessionCompleted,
      ..._likes.where((t) => boostedArtists.contains(t.primaryArtist.toLowerCase())),
      ...recentLikes,
      ..._history.where((e) => !e.skipped && e.listenedSec >= 25).map((e) => e.track),
      ...olderLikes,
    ].where((t) => !skippedArtLows.contains(t.primaryArtist.trim().toLowerCase())).toList();
    final out = <KodaTrack>[];
    final seenArts = <String>{};
    for (final t in candidates) {
      final low = t.primaryArtist.toLowerCase();
      if (low.isEmpty || mutedArtists.contains(low)) continue;
      if (exclKeys.contains(t.trackKey) || exclTa.contains(_titleArtistKey(t))) continue;
      if (seenArts.add(low)) {
        out.add(t);
        if (out.length >= 6) break;
      }
    }
    return out;
  }

  Future<void> setTasteShadeWeight(String shadeId, KodaTasteWeight weight) async {
    hapticSelection();
    _shadeWeights[shadeId] = weight;

    // Immediately mutate the LIVE upcoming queue when muting or down-weighting a shade!
    if (weight == KodaTasteWeight.never && _queue.isNotEmpty) {
      final targetShade = tasteShades.where((s) => s.id == shadeId).toList();
      if (targetShade.isNotEmpty) {
        final mutedArts = targetShade.first.artists.map((a) => a.toLowerCase()).toSet();
        if (_queueIndex + 1 < _queue.length) {
          final head = _queue.sublist(0, _queueIndex + 1);
          final tail = _queue.sublist(_queueIndex + 1).where((t) => !mutedArts.contains(t.primaryArtist.toLowerCase())).toList();
          _queue = [...head, ...tail];
        }
      }
    }

    notifyListeners();
    unawaited(_persistLocalState());
    _scheduleCloudStateBackup();
    showToast('Вкус обновлён: ${weight.label}');
    // Immediately rebuild upcoming wave with new shade weights!
    unawaited(refreshWave(startPlayback: false, syncActiveWaveQueue: true));
  }

  Future<void> restoreDislikedTrack(String trackKey) async {
    hapticLight();
    String? restoredArtist;
    for (final t in _dislikedTracks) {
      if (t.trackKey == trackKey) {
        restoredArtist = t.primaryArtist.trim();
        break;
      }
    }
    _dislikedTracks.removeWhere((t) => t.trackKey == trackKey);
    if (restoredArtist != null && restoredArtist.isNotEmpty) {
      final low = restoredArtist.toLowerCase();
      final stillHasDisliked = _dislikedTracks.any((t) => t.primaryArtist.trim().toLowerCase() == low);
      if (!stillHasDisliked) {
        _dislikedArtists.removeWhere((a) => a.trim().toLowerCase() == low);
      }
    }
    notifyListeners();
    await _persistLocalState();
    _scheduleCloudStateBackup();
    showToast('Трек возвращён в рекомендации');
    unawaited(refreshWave(startPlayback: false, syncActiveWaveQueue: true));
  }

  Future<void> updateWaveConfig(KodaWaveConfig next, {bool relaunch = false}) async {
    hapticSelection();
    _waveConfig = next;
    _settings = _settings.copyWith(waveSource: next.source.id);
    notifyListeners();
    unawaited(_persistLocalState());
    await refreshWave(startPlayback: relaunch);
  }

  Future<void> refreshWave({bool startPlayback = false, bool syncActiveWaveQueue = false}) async {
    _loadingWave = true;
    notifyListeners();
    try {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final profile = WaveTasteProfile.build(
        history: _history,
        likes: _likes,
        favoriteArtists: _favoriteArtists,
        starterArtists: _starterArtists,
        sessionCompleted: _sessionCompleted,
        sessionSkipped: _sessionSkipped,
        extraSkipTrackCounts: _skipTrackCounts,
        extraSkipArtistCounts: _skipArtistCounts,
        nowMs: nowMs,
      );
      final prevWaveKeys = _waveTracks.map((t) => t.trackKey).toSet();
      final prevWaveTa = _waveTracks.map(_titleArtistKey).toSet();
      final isExplicitRefresh = _waveTracks.isNotEmpty;
      final strictExclKeys = <String>{
        ..._dislikedTrackKeys,
        ...prevWaveKeys,
        ..._servedWaveKeys.take(180),
        ...profile.cooldownKeys(nowMs, _settings.waveNoRepeatsWeek ? 168 : _waveConfig.antiRepeatHours).take(_settings.waveNoRepeatsWeek ? 240 : 90),
      };
      final strictExclTa = <String>{
        ..._dislikedTitleArtistKeys,
        ...prevWaveTa,
        ..._servedWaveTaKeys,
      };

      final harvested = await api.harvestWaveCandidates(
        config: _waveConfig,
        seedArtists: _collectSeedArtists(rotateForFreshness: isExplicitRefresh),
        seedTracks: _collectDiverseSeedTracks(rotateForFreshness: isExplicitRefresh),
        likedYmIds: _collectLikedYmIds(),
        likedQueries: (_likes.toList()..shuffle(Random())).take(12).map((t) => '${t.primaryArtist} - ${KodaTrack.cleanTitle(t.title)}').toList(),
        sessionSeeds: _sessionCompleted.take(3).toList(),
        comfortLikes: _likes.where(_isTrackAllowed).toList(),
        dislikedArtists: _dislikedArtists,
        excludeKeys: strictExclKeys.take(140).toList(),
        langRatioRu: _computeRuRatio(),
      );

      final cleanPool = harvested.pool.toList().where((c) => _isTrackAllowed(c.track)).toList();

      // Pass 1: Strictly exclude all recently served wave tracks + previous wave so Refresh NEVER repeats!
      var ranked = KodaWaveEngineV3.rankAndSelect(
        candidates: cleanPool,
        profile: profile,
        config: _waveConfig,
        nowMs: nowMs,
        shadeWeights: _shadeWeights,
        excludeTrackKeys: strictExclKeys,
        excludeArtistIds: _dislikedArtistNorms,
        excludeTitleArtistKeys: strictExclTa,
        tasteGenreTracks: _likes,
        langRatioRu: _computeRuRatio(),
        targetSize: 30,
      );

      // Pass 2 (only if pool was heavily exhausted): relax older served memory, STILL strictly banning prevWave + ALL dislikes!
      if (ranked.length < 10) {
        ranked = KodaWaveEngineV3.rankAndSelect(
          candidates: cleanPool,
          profile: profile,
          config: _waveConfig,
          nowMs: nowMs,
          shadeWeights: _shadeWeights,
          excludeTrackKeys: {..._dislikedTrackKeys, ...prevWaveKeys},
          excludeArtistIds: _dislikedArtistNorms,
          excludeTitleArtistKeys: {..._dislikedTitleArtistKeys, ...prevWaveTa},
          tasteGenreTracks: _likes,
          langRatioRu: _computeRuRatio(),
          targetSize: 30,
        );
      }

      // Final ironclad filter: NEVER allow any disliked track or artist to sneak into wave!
      final finalList = (ranked.isNotEmpty
              ? ranked
              : cleanPool.map((c) => c.track).where((t) => !prevWaveKeys.contains(t.trackKey)).take(24).toList())
          .where(_isTrackAllowed)
          .toList();

      if (finalList.isNotEmpty) {
        _waveTracks = finalList;
        _rememberServedWaveTracks(finalList);
        _isOfflineMode = false;
        _waveRefillAttempts = 0;
        unawaited(_persistLocalState());
        unawaited(_syncNativeWidget());
        if (startPlayback) {
          await playTracks(_waveTracks, 0, contextLabel: 'Моя волна · ${_waveConfig.scenario.label}');
        } else if (_queue.isEmpty) {
          _queue = List.of(_waveTracks);
          _prewarmTrackList(_waveTracks.take(5).toList());
        } else if (syncActiveWaveQueue && _playContext.startsWith('Моя волна') && _queueIndex < _queue.length) {
          // Live-update upcoming wave tail without interrupting the currently playing track!
          final playedAndCur = _queue.sublist(0, _queueIndex + 1);
          final usedKeys = playedAndCur.map((t) => t.trackKey).toSet();
          final freshTail = _waveTracks.where((t) => !usedKeys.contains(t.trackKey)).toList();
          _queue = [...playedAndCur, ...freshTail];
          unawaited(_prefetchNextTrack());
        } else if (_waveTracks.isNotEmpty) {
          _prewarmTrackList(_waveTracks.take(5).toList());
        }
      } else if (harvested.networkError) {
        _isOfflineMode = true;
      }
    } catch (_) {
      _isOfflineMode = true;
    } finally {
      _loadingWave = false;
      notifyListeners();
    }
  }

  /// «Вкус по треку» (Multi-Provider Track Radio!)
  Future<void> startTrackTasteWave(KodaTrack seed) async {
    hapticMedium();
    showToast('Собираем бесконечный поток по «${seed.title}»...');
    final candidates = await api.fetchSeedTrackCandidates(seed);
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final profile = WaveTasteProfile.build(
      history: _history,
      likes: _likes,
      favoriteArtists: _favoriteArtists,
      starterArtists: _starterArtists,
      sessionCompleted: [seed, ..._sessionCompleted],
      nowMs: nowMs,
    );
    final pool = WaveCandidatePool()..extend(candidates, WaveCandidateOrigin.related, maxPerOrigin: 100);
    final ranked = KodaWaveEngineV3.rankAndSelect(
      candidates: pool.toList(),
      profile: profile,
      config: _waveConfig.copyWith(mode: KodaWaveMode.radio),
      nowMs: nowMs,
      shadeWeights: _shadeWeights,
      excludeTrackKeys: {..._dislikedTrackKeys, seed.trackKey},
      excludeArtistIds: _dislikedArtists.map(KodaTrack.normalizeSearchText).toSet(),
      excludeTitleArtistKeys: _dislikedTitleArtistKeys,
      tasteGenreTracks: _likes,
      langRatioRu: _computeRuRatio(),
      targetSize: 26,
      isSeedTrackRadio: true,
    );
    final list = [seed, ...(ranked.isNotEmpty ? ranked : candidates.where(_isTrackAllowed).toList())];
    await playTracks(list, 0, contextLabel: 'Вкус · ${seed.title}');
  }

  bool get _isWaveContext => _playContext.startsWith('Моя волна') || _playContext.startsWith('Вкус ·');

  /// Truly Infinite Wave 5.0 Tail Refill:
  /// - Triggers proactively at <= 8 tracks remaining (or forced when hitting tail).
  /// - Awaits in-flight Future if user reaches the last track while refilling (NEVER stalls or loops to 0!).
  /// - Multi-hop seed rotation (session completed + recent queue tail + shuffled likes) discovers fresh music endlessly!
  Future<void> _ensureInfiniteWaveTail({bool force = false}) async {
    if (!_settings.continueQueue && !_isWaveContext) return;
    if (!force && _queue.length - _queueIndex > 8) return;
    if (_extendingWave && _extendingWaveFuture != null) {
      await _extendingWaveFuture;
      return;
    }
    _extendingWave = true;
    notifyListeners();
    final completer = Completer<void>();
    _extendingWaveFuture = completer.future;
    try {
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      final profile = WaveTasteProfile.build(
        history: _history,
        likes: _likes,
        favoriteArtists: _favoriteArtists,
        starterArtists: _starterArtists,
        sessionCompleted: _sessionCompleted,
        sessionSkipped: _sessionSkipped,
        extraSkipTrackCounts: _skipTrackCounts,
        extraSkipArtistCounts: _skipArtistCounts,
        nowMs: nowMs,
      );
      final existingKeys = _queue.map((t) => t.trackKey).toSet();
      final existingTa = _queue.map(_titleArtistKey).toSet();

      // Multi-hop chaining: blend live session winners + recent tail artists so wave evolves endlessly!
      final tailHopSeeds = <KodaTrack>[
        ..._sessionCompleted.take(3),
        if (currentTrack != null && !_sessionSkipped.any((s) => s.trackKey == currentTrack!.trackKey)) currentTrack!,
        ..._queue.reversed.take(6).where((t) => _isTrackAllowed(t) && !_sessionSkipped.any((s) => s.trackKey == t.trackKey)),
      ];

      final strictExclKeys = <String>{
        ..._dislikedTrackKeys,
        ...existingKeys,
        ..._servedWaveKeys.take(220),
      };
      final strictExclTa = <String>{
        ..._dislikedTitleArtistKeys,
        ...existingTa,
        ..._servedWaveTaKeys,
      };

      final harvested = await api.harvestWaveCandidates(
        config: _waveConfig,
        seedArtists: _collectSeedArtists(rotateForFreshness: true, extraTracks: tailHopSeeds),
        seedTracks: _collectDiverseSeedTracks(rotateForFreshness: true, extraTracks: tailHopSeeds),
        likedYmIds: _collectLikedYmIds(),
        likedQueries: (_likes.toList()..shuffle(Random())).take(10).map((t) => '${t.primaryArtist} - ${KodaTrack.cleanTitle(t.title)}').toList(),
        sessionSeeds: tailHopSeeds.take(4).toList(),
        comfortLikes: _likes.where(_isTrackAllowed).toList(),
        dislikedArtists: _dislikedArtists,
        excludeKeys: strictExclKeys.take(140).toList(),
        langRatioRu: _computeRuRatio(),
      );

      final cleanPool = harvested.pool.toList().where((c) => _isTrackAllowed(c.track)).toList();

      var fresh = KodaWaveEngineV3.rankAndSelect(
        candidates: cleanPool,
        profile: profile,
        config: _waveConfig,
        nowMs: nowMs,
        shadeWeights: _shadeWeights,
        excludeTrackKeys: strictExclKeys,
        excludeArtistIds: _dislikedArtistNorms,
        excludeTitleArtistKeys: strictExclTa,
        tasteGenreTracks: _likes,
        langRatioRu: _computeRuRatio(),
        targetSize: 22,
      );

      // If strict served-memory filter ran dry after many dozens of tracks, relax older served keys (NEVER dislikes or current queue!)
      if (fresh.length < 6) {
        fresh = KodaWaveEngineV3.rankAndSelect(
          candidates: cleanPool,
          profile: profile,
          config: _waveConfig,
          nowMs: nowMs,
          shadeWeights: _shadeWeights,
          excludeTrackKeys: {..._dislikedTrackKeys, ...existingKeys},
          excludeArtistIds: _dislikedArtistNorms,
          excludeTitleArtistKeys: {..._dislikedTitleArtistKeys, ...existingTa},
          tasteGenreTracks: _likes,
          langRatioRu: _computeRuRatio(),
          targetSize: 22,
        );
      }

      // Emergency discovery net via related SoundCloud/Deezer on a random tail artist so infinite wave NEVER stalls!
      if (fresh.isEmpty && tailHopSeeds.isNotEmpty) {
        final seed = tailHopSeeds[Random().nextInt(tailHopSeeds.length)];
        final extra = await api.fetchSeedTrackCandidates(seed);
        fresh = extra
            .where((t) => _isTrackAllowed(t) && !existingKeys.contains(t.trackKey) && !existingTa.contains(_titleArtistKey(t)))
            .take(16)
            .toList();
      }

      final cleanFresh = fresh.where(_isTrackAllowed).toList();
      if (cleanFresh.isNotEmpty) {
        _queue.addAll(cleanFresh);
        if (_isWaveContext) {
          _waveTracks = [..._waveTracks, ...cleanFresh];
          if (_waveTracks.length > 80) {
            _waveTracks = _waveTracks.sublist(_waveTracks.length - 60);
          }
        }
        _rememberServedWaveTracks(cleanFresh);
        _lastRefillDelta = cleanFresh.length;
        _waveRefillAttempts = 0;
        if (_queue.length > 160 && _queueIndex > 70) {
          final trim = _queueIndex - 35;
          _queue = _queue.sublist(trim);
          _queueIndex -= trim;
        }
        unawaited(_persistQueueSnapshot());
        unawaited(_persistLocalState());
      } else if (_waveRefillAttempts < 3 && _likes.isNotEmpty) {
        _waveRefillAttempts++;
        final backup = (_likes.where((t) => _isTrackAllowed(t) && !existingKeys.contains(t.trackKey)).toList()..shuffle(Random()))
            .take(10)
            .toList();
        if (backup.isNotEmpty) {
          _queue.addAll(backup);
          unawaited(_persistQueueSnapshot());
        }
      }
    } catch (_) {
    } finally {
      _extendingWave = false;
      _extendingWaveFuture = null;
      if (!completer.isCompleted) completer.complete();
      notifyListeners();
    }
  }

  /// Real-time Wave 5.0 Adaptation:
  /// - On Like / Complete: weaves 3–4 closely related tracks into the upcoming tail right after the next prefetched track.
  /// - On 2+ consecutive fast skips: immediately pivots the remaining tail away from the skipped artists/vibe!
  Future<void> _adaptActiveWaveTail({KodaTrack? boostSeed, bool pivotAway = false}) async {
    if (_adaptingWave || !_isWaveContext || _queue.isEmpty) return;
    _adaptingWave = true;
    try {
      final keepUntil = (_queueIndex + 2).clamp(0, _queue.length);
      final head = _queue.sublist(0, keepUntil);
      final existingKeys = _queue.map((t) => t.trackKey).toSet();
      final existingTa = _queue.map(_titleArtistKey).toSet();

      if (boostSeed != null) {
        final rel = await api.fetchSeedTrackCandidates(boostSeed);
        final picked = <KodaTrack>[];
        final seenArts = <String>{};
        for (final t in rel) {
          if (!_isTrackAllowed(t)) continue;
          if (existingKeys.contains(t.trackKey) || existingTa.contains(_titleArtistKey(t))) continue;
          if (_servedWaveKeys.take(120).contains(t.trackKey)) continue;
          final aNorm = KodaTrack.normalizeSearchText(t.primaryArtist);
          if (!seenArts.add(aNorm)) continue;
          picked.add(t.copyWith(waveReason: KodaWaveReason.sessionMatch));
          if (picked.length >= 4) break;
        }
        if (picked.isNotEmpty && _queueIndex + 2 <= _queue.length) {
          final currentTail = _queue.sublist((_queueIndex + 2).clamp(0, _queue.length));
          _queue = [..._queue.sublist(0, (_queueIndex + 2).clamp(0, _queue.length)), ...picked, ...currentTail];
          _rememberServedWaveTracks(picked);
          unawaited(_persistQueueSnapshot());
          notifyListeners();
        }
      } else if (pivotAway) {
        final skippedArts = _sessionSkipped.take(5).map((t) => KodaTrack.normalizeSearchText(t.primaryArtist)).toSet();
        final currentTail = _queue.sublist(keepUntil).where((t) => !skippedArts.contains(KodaTrack.normalizeSearchText(t.primaryArtist))).toList();
        _queue = [...head, ...currentTail];
        notifyListeners();
        await _ensureInfiniteWaveTail(force: true);
      }
    } catch (_) {
    } finally {
      _adaptingWave = false;
    }
  }

  // ==================== PLAYBACK ENGINE, LIVE АНТИБЛЮР & LYRIC OFFSET ====================
  void _updateDynamicTint(KodaTrack track) {
    final cached = KodaColorExtractor.peek(track.cover);
    if (cached != null) {
      _dynamicTrackTint = cached;
      _bumpThemeIfChanged();
      return;
    }
    final hash = track.trackKey.hashCode.abs();
    const palette = [
      Color(0xFF5D7CFF),
      Color(0xFF9E6BFF),
      Color(0xFF39C4A8),
      Color(0xFFE06377),
      Color(0xFFE59B4C),
      Color(0xFF52A8E8),
      kKodaLime,
    ];
    _dynamicTrackTint = palette[hash % palette.length];
    _bumpThemeIfChanged();
    if (track.cover.startsWith('http')) {
      final keySnap = track.trackKey;
      unawaited(KodaColorExtractor.extract(track.cover).then((extracted) {
        if (extracted != null && currentTrack?.trackKey == keySnap) {
          _dynamicTrackTint = extracted;
          notifyListeners();
        }
      }));
    }
  }

  Future<void> playTracks(List<KodaTrack> tracks, int index, {String contextLabel = 'Моя волна', Duration? startAt}) async {
    if (tracks.isEmpty) return;
    _recordCurrentOutcome(skipped: false);
    _queue = List<KodaTrack>.of(tracks);
    _queueIndex = index.clamp(0, _queue.length - 1);
    _playContext = contextLabel;
    await _startCurrentTrack(autoPlay: true, startAt: startAt);
  }

  Future<void> playQueueAt(int index) async {
    if (index < 0 || index >= _queue.length) return;
    _recordCurrentOutcome(skipped: true);
    _queueIndex = index;
    await _startCurrentTrack(autoPlay: true);
  }

  void addToQueueNext(KodaTrack track) {
    hapticLight();
    if (_queue.isEmpty) {
      playTracks([track], 0, contextLabel: 'Очередь');
      return;
    }
    _queue.insert((_queueIndex + 1).clamp(0, _queue.length), track);
    unawaited(_persistQueueSnapshot());
    showToast('Следующим: ${track.title}');
    notifyListeners();
  }

  Future<void> setVolume(double v) async {
    await audio.setVolume(v);
    notifyListeners();
  }

  Future<void> toggleMute() async {
    await audio.toggleMute();
    notifyListeners();
  }

  void clearUpcomingQueue() {
    if (_queue.isEmpty) return;
    final cur = currentTrack;
    if (cur == null) {
      _queue.clear();
      _queueIndex = 0;
    } else {
      _queue = [cur];
      _queueIndex = 0;
    }
    unawaited(_persistQueueSnapshot());
    showToast('Очередь очищена');
    notifyListeners();
  }

  void removeFromQueue(int index) {
    if (index < 0 || index >= _queue.length || index == _queueIndex) return;
    _queue.removeAt(index);
    if (index < _queueIndex) _queueIndex--;
    unawaited(_persistQueueSnapshot());
    notifyListeners();
  }

  Future<void> _startCurrentTrack({
    required bool autoPlay,
    bool forceRefresh = false,
    Duration? startAt,
    bool? uncensoredOverride,
    bool isAutoFallback = false,
  }) async {
    final track = currentTrack;
    if (track == null) return;

    final seq = ++_playSeq;
    _stallWatchdogTimer?.cancel();
    _prefetchTimer?.cancel();
    _autoCacheTimer?.cancel();
    _nextPreCacheTimer?.cancel();
    _hasRestoredPosition = false;
    _loadingTrack = true;
    _currentTrackUncensored = uncensoredOverride ?? _preferredUncensoredByTrack[track.trackKey] ?? _settings.uncensoredMode;
    _updateDynamicTint(track);
    unawaited(ensureArtistPic(track.primaryArtist));
    final nextTr = nextUpTrack;
    if (nextTr != null) unawaited(ensureArtistPic(nextTr.primaryArtist));
    positionNotifier.value = startAt ?? Duration.zero;
    durationNotifier.value = Duration(seconds: track.duration);
    unawaited(audio.setLockScreenLiked(isLiked(track)));
    unawaited(_syncNativeWidget());
    _prewarmUpcomingWindow(count: 4);
    notifyListeners();

    String? resolvedStreamUrl;
    bool usedCachedUrl = false;

    try {
      final localPath = offline.localFilePath(track.trackKey);
      if (localPath != null && uncensoredOverride == null && !forceRefresh) {
        await audio.loadAndPlay(
          track: track,
          localFilePath: localPath,
          autoPlay: autoPlay,
          crossfadeSec: _settings.crossfadeSec,
          startPosition: startAt,
        );
      } else {
        final cacheKey = '${track.trackKey}::${_currentTrackUncensored ? 'u' : 'c'}';
        KodaStreamInfo? info = forceRefresh ? null : _streamCache[cacheKey];
        usedCachedUrl = info != null;
        info ??= await api.resolveStream(
          track,
          uncensored: _currentTrackUncensored,
          refresh: forceRefresh,
          quality: _settings.audioQuality,
        );
        if (seq != _playSeq) return;

        if (info == null && !isAutoFallback && uncensoredOverride == null) {
          final altUncensored = !_currentTrackUncensored;
          final altKey = '${track.trackKey}::${altUncensored ? 'u' : 'c'}';
          final altInfo = _streamCache[altKey] ??
              await api.resolveStream(
                track,
                uncensored: altUncensored,
                refresh: true,
                quality: _settings.audioQuality,
              );
          if (seq != _playSeq) return;
          if (altInfo != null) {
            _currentTrackUncensored = altUncensored;
            _preferredUncensoredByTrack[track.trackKey] = altUncensored;
            info = altInfo;
            _streamCache[altKey] = altInfo;
            showToast(altUncensored ? 'Переключено на Оригинал' : 'Переключено на Стандарт');
          }
        }

        if (info == null) {
          _loadingTrack = false;
          notifyListeners();
          showToast('Не удалось загрузить поток трека');
          return;
        }
        final finalStreamUrl = KodaGateway.rewriteStreamUrl(info.url);
        final finalInfo = KodaStreamInfo(
          url: finalStreamUrl,
          permanent: info.permanent || finalStreamUrl.contains('/audio/'),
          duration: info.duration,
          source: info.source,
          uncensored: info.uncensored,
        );
        final activeKey = '${track.trackKey}::${_currentTrackUncensored ? 'u' : 'c'}';
        final wasNewPerm = finalInfo.permanent && !_streamCache.containsKey(activeKey);
        _streamCache[activeKey] = finalInfo;
        if (wasNewPerm) unawaited(_persistLocalState());
        resolvedStreamUrl = finalStreamUrl;
        if (finalInfo.duration > 0 && track.duration <= 0) {
          _queue[_queueIndex] = track.copyWith(duration: finalInfo.duration);
        }
        await audio.loadAndPlay(
          track: _queue[_queueIndex],
          streamUrl: finalStreamUrl,
          autoPlay: autoPlay,
          crossfadeSec: _settings.crossfadeSec,
          startPosition: startAt,
        );

        if (autoPlay && !isAutoFallback && uncensoredOverride == null) {
          _stallWatchdogTimer = Timer(const Duration(milliseconds: 6500), () {
            if (seq != _playSeq) return;
            final stalled = positionNotifier.value.inMilliseconds < 900 &&
                (audio.isBufferingOrLoading || !_isPlaying);
            if (stalled) {
              final altMode = !_currentTrackUncensored;
              _preferredUncensoredByTrack[track.trackKey] = altMode;
              showToast(altMode ? 'Зависло — переключаем на Оригинал...' : 'Зависло — переключаем на Стандарт...');
              unawaited(_startCurrentTrack(
                autoPlay: true,
                forceRefresh: true,
                startAt: startAt,
                uncensoredOverride: altMode,
                isAutoFallback: true,
              ));
            }
          });
        }
      }

      if (seq != _playSeq) return;
      _loadingTrack = false;
      unawaited(_persistQueueSnapshot());
      unawaited(_pushNowPlaying());
      if (_activeJam != null && !_applyingRemoteJam) {
        unawaited(_pushJamUpdate(positionOverrideSec: startAt?.inSeconds ?? 0));
      }
      unawaited(_ensureInfiniteWaveTail());
      _schedulePrefetchNextTrack(seq);
      if (!track.cover.startsWith('http')) unawaited(_hydrateCoverAt(_queueIndex, track));

      if (_settings.autoDownloadOnPlay && !isOfflineSaved(track) && resolvedStreamUrl != null) {
        final urlToCache = resolvedStreamUrl;
        _autoCacheTimer = Timer(const Duration(seconds: 5), () {
          if (seq != _playSeq || currentTrack?.trackKey != track.trackKey) return;
          if (isOfflineSaved(track)) return;
          unawaited(_autoCacheTrackWithUrl(track, urlToCache));
        });
      }
      notifyListeners();
    } catch (_) {
      if (seq != _playSeq) return;
      final staleKey = '${track.trackKey}::${_currentTrackUncensored ? 'u' : 'c'}';
      final removed = _streamCache.remove(staleKey);
      if (removed != null && removed.permanent) {
        unawaited(_persistLocalState());
      }
      // If a persisted cached URL went stale (e.g. VPS pruned old file), silently refresh same mode first!
      if (usedCachedUrl && !forceRefresh && !isAutoFallback) {
        await _startCurrentTrack(
          autoPlay: autoPlay,
          forceRefresh: true,
          startAt: startAt,
          uncensoredOverride: uncensoredOverride,
          isAutoFallback: false,
        );
        return;
      }
      if (!isAutoFallback && uncensoredOverride == null) {
        final altMode = !_currentTrackUncensored;
        _preferredUncensoredByTrack[track.trackKey] = altMode;
        showToast(altMode ? 'Повтор в режиме Оригинал...' : 'Повтор в режиме Стандарт...');
        await _startCurrentTrack(
          autoPlay: autoPlay,
          forceRefresh: true,
          startAt: startAt,
          uncensoredOverride: altMode,
          isAutoFallback: true,
        );
        return;
      }
      _loadingTrack = false;
      notifyListeners();
      showToast('Ошибка воспроизведения');
    }
  }

  Future<void> _autoCacheTrackWithUrl(KodaTrack track, String streamUrl) async {
    if (isOfflineSaved(track) || _downloadingKeys.contains(track.trackKey)) return;
    if (streamUrl.contains('.m3u8')) return;
    final ok = await offline.saveTrack(
      track,
      streamUrl,
      limitGb: _settings.offlineLimitGb,
      isAutoCache: true,
    );
    if (ok) notifyListeners();
  }

  Future<void> toggleUncensoredCurrentTrack() async {
    final cur = currentTrack;
    if (cur == null) return;
    hapticMedium();
    final nextUncensored = !_currentTrackUncensored;
    _preferredUncensoredByTrack[cur.trackKey] = nextUncensored;
    final resumePos = positionNotifier.value;
    showToast(nextUncensored ? 'Ищем оригинал без цензуры...' : 'Переключаем на стандарт...');
    await _startCurrentTrack(
      autoPlay: _isPlaying,
      forceRefresh: true,
      startAt: resumePos,
      uncensoredOverride: nextUncensored,
    );
  }

  /// Riff-inspired Lyric Timing Offset (`±500ms`) persisted per track!
  void adjustLyricOffset(String trackKey, int deltaMs) {
    hapticSelection();
    final next = ((_lyricOffsetsMs[trackKey] ?? 0) + deltaMs).clamp(-10000, 10000);
    if (next == 0) {
      _lyricOffsetsMs.remove(trackKey);
    } else {
      _lyricOffsetsMs[trackKey] = next;
    }
    notifyListeners();
    unawaited(_persistLocalState());
  }

  Future<void> _hydrateCoverAt(int idx, KodaTrack track) async {
    final url = await api.resolveTrackCover(track.primaryArtist, track.title);
    if (url != null && url.startsWith('http') && idx < _queue.length && _queue[idx].trackKey == track.trackKey) {
      final updated = _queue[idx].copyWith(cover: url);
      _queue[idx] = updated;
      if (idx == _queueIndex) {
        audio.updateNowPlayingMeta(updated);
        _updateDynamicTint(updated);
        unawaited(_syncNativeWidget());
      }
      notifyListeners();
    }
  }

  void _prewarmTrackList(List<KodaTrack> tracks) {
    for (final tr in tracks.take(5)) {
      if (!isOfflineSaved(tr)) {
        unawaited(_prewarmTrack(tr));
      }
    }
  }

  void _prewarmUpcomingWindow({int count = 4}) {
    if (_queue.isEmpty) return;
    final targets = <KodaTrack>[];
    for (int offset = 1; offset <= count; offset++) {
      final idx = _queueIndex + offset;
      if (idx >= _queue.length) break;
      final tr = _queue[idx];
      if (!isOfflineSaved(tr)) targets.add(tr);
    }
    _prewarmTrackList(targets);
  }

  Future<KodaStreamInfo?> _prewarmTrack(KodaTrack track) async {
    if (isOfflineSaved(track)) return null;
    final mode = _preferredUncensoredByTrack[track.trackKey] ?? _settings.uncensoredMode;
    final key = '${track.trackKey}::${mode ? 'u' : 'c'}';
    final cached = _streamCache[key];
    if (cached != null) return cached;
    final info = await api.resolveStream(track, uncensored: mode, quality: _settings.audioQuality);
    if (info != null) {
      _streamCache[key] = info;
      if (info.permanent || info.url.contains('/audio/')) {
        unawaited(_persistLocalState());
      }
    }
    return info;
  }

  /// Spotify-style Instant Next: resolves next track URL at 1.2s, and silently pre-caches its audio file
  /// to local disk at 3.2s so tapping Next or auto-advancing starts in ~50ms with zero buffering!
  void _schedulePrefetchNextTrack(int seq, {int delayMs = 350}) {
    _prefetchTimer?.cancel();
    _nextPreCacheTimer?.cancel();
    _prefetchTimer = Timer(Duration(milliseconds: delayMs.clamp(300, 15000).toInt()), () async {
      if (seq != _playSeq) return;
      if (_queueIndex + 1 >= _queue.length) return;
      final nextTr = _queue[_queueIndex + 1];
      final wantDualDeck = _settings.gaplessPlayback || _settings.crossfadeSec > 0;
      final localPath = offline.localFilePath(nextTr.trackKey);
      if (localPath != null) {
        if (wantDualDeck && seq == _playSeq) {
          unawaited(audio.prepareNextDeck(trackKey: nextTr.trackKey, localFilePath: localPath));
        }
        return;
      }
      final info = await _prewarmTrack(nextTr);
      if (seq != _playSeq || info == null) return;
      if (_queueIndex + 2 < _queue.length) {
        unawaited(_prewarmTrack(_queue[_queueIndex + 2]));
      }
      final preUrl = KodaGateway.rewriteStreamUrl(info.url);
      if (wantDualDeck) {
        unawaited(audio.prepareNextDeck(trackKey: nextTr.trackKey, streamUrl: preUrl));
      }
      if (!_settings.autoDownloadOnPlay || isOfflineSaved(nextTr)) return;
      _nextPreCacheTimer = Timer(const Duration(seconds: 2), () {
        if (seq != _playSeq) return;
        if (!isOfflineSaved(nextTr)) {
          unawaited(_autoCacheTrackWithUrl(nextTr, preUrl));
        }
      });
    });
  }

  void _checkSeamlessTransitionTrigger(Duration pos) {
    if (!_isPlaying || _loadingTrack || _repeatMode == KodaRepeatMode.one) return;
    if (_playSeq == _crossfadeTriggeredSeq) return;
    if (_queueIndex + 1 >= _queue.length) return;
    if (_shuffle && _queue.length > 2 && !_isWaveContext) return;
    final dur = durationNotifier.value;
    if (dur.inSeconds < 12) return;
    final remMs = dur.inMilliseconds - pos.inMilliseconds;
    if (remMs <= 20) return;

    final cfSec = _settings.crossfadeSec;
    if (cfSec > 0 && dur.inSeconds >= (cfSec + 8) && remMs <= cfSec * 1000 && remMs > 250) {
      if (audio.preparedTrackKey == _queue[_queueIndex + 1].trackKey && audio.isStandbyReady) {
        _crossfadeTriggeredSeq = _playSeq;
        unawaited(_performSeamlessDeckAdvance(crossfadeSec: cfSec));
      }
    } else if (cfSec == 0 && _settings.gaplessPlayback && remMs <= 240) {
      if (audio.preparedTrackKey == _queue[_queueIndex + 1].trackKey && audio.isStandbyReady) {
        _crossfadeTriggeredSeq = _playSeq;
        unawaited(_performSeamlessDeckAdvance(crossfadeSec: 0));
      }
    }
  }

  Future<bool> _performSeamlessDeckAdvance({required int crossfadeSec}) async {
    if (_queueIndex + 1 >= _queue.length) return false;
    final nextIdx = _queueIndex + 1;
    final nextTr = _queue[nextIdx];
    // AUDIT FIX: Capture completed track's listening stats BEFORE transitionToPreparedDeck resets positionNotifier to 0!
    final prevPosSec = positionNotifier.value.inSeconds;
    final switched = await audio.transitionToPreparedDeck(track: nextTr, crossfadeSec: crossfadeSec);
    if (!switched) return false;

    positionNotifier.value = Duration(seconds: prevPosSec);
    _recordCurrentOutcome(skipped: false);

    _playSeq++;
    final seq = _playSeq;
    _queueIndex = nextIdx;
    _loadingTrack = false;
    _hasRestoredPosition = false;
    _currentTrackUncensored = _preferredUncensoredByTrack[nextTr.trackKey] ?? _settings.uncensoredMode;
    positionNotifier.value = Duration.zero;
    durationNotifier.value = Duration(seconds: nextTr.duration);
    _updateDynamicTint(nextTr);
    unawaited(audio.setLockScreenLiked(isLiked(nextTr)));
    unawaited(_persistQueueSnapshot());
    unawaited(_pushNowPlaying());
    if (_activeJam != null && !_applyingRemoteJam) {
      unawaited(_pushJamUpdate(positionOverrideSec: 0));
    }
    if (_isWaveContext && _queue.length - _queueIndex <= 8) {
      unawaited(_ensureInfiniteWaveTail());
    }
    // AUDIT FIX: Wait until outgoing deck finishes fading out before staging the next standby track!
    final nextPrefetchDelayMs = crossfadeSec > 0 ? (crossfadeSec + 1) * 1000 : 1200;
    _schedulePrefetchNextTrack(seq, delayMs: nextPrefetchDelayMs);
    if (!nextTr.cover.startsWith('http')) unawaited(_hydrateCoverAt(_queueIndex, nextTr));
    notifyListeners();
    return true;
  }

  Future<void> _prefetchNextTrack() async {
    if (_queueIndex + 1 >= _queue.length) return;
    await _prewarmTrack(_queue[_queueIndex + 1]);
  }

  void _recordCurrentOutcome({required bool skipped}) {
    if (_settings.privateSession) return;
    final cur = currentTrack;
    if (cur == null) return;
    final playedSec = positionNotifier.value.inSeconds;
    final totalSec = durationNotifier.value.inSeconds > 0 ? durationNotifier.value.inSeconds : cur.duration;

    // Genuine listen threshold: >= 25 seconds (or >= 50% of short tracks < 50s).
    final minListenSec = (totalSec > 0 && totalSec < 50) ? (totalSec * 0.5).round().clamp(10, 25) : 25;
    final isGenuineListen = playedSec >= minListenSec;
    final wasEarlySkip = skipped && !isGenuineListen;
    final wasCompleted = isGenuineListen && (totalSec <= 0 ? playedSec >= 45 : playedSec >= (totalSec * 0.70));

    // Feed live session signals & skip penalties to Wave 5.0 WITHOUT polluting Statistics!
    if (wasCompleted) {
      _consecutiveFastSkips = 0;
      _sessionCompleted.removeWhere((t) => t.trackKey == cur.trackKey);
      _sessionCompleted.insert(0, cur);
      if (_sessionCompleted.length > 8) _sessionCompleted.removeLast();
      if (_isWaveContext) {
        unawaited(_adaptActiveWaveTail(boostSeed: cur));
      }
    } else if (wasEarlySkip) {
      _sessionSkipped.removeWhere((t) => t.trackKey == cur.trackKey);
      _sessionSkipped.insert(0, cur);
      if (_sessionSkipped.length > 12) _sessionSkipped.removeLast();
      _skipTrackCounts[cur.trackKey] = (_skipTrackCounts[cur.trackKey] ?? 0) + 1;
      final aid = KodaTrack.normalizeSearchText(cur.primaryArtist);
      if (aid.isNotEmpty) {
        _skipArtistCounts[aid] = (_skipArtistCounts[aid] ?? 0) + 1;
        // Immediately scrub same-artist tracks from upcoming wave tail when user skips fast!
        if (_isWaveContext && _queueIndex + 1 < _queue.length) {
          final head = _queue.sublist(0, _queueIndex + 1);
          final tail = _queue.sublist(_queueIndex + 1).where((t) => KodaTrack.normalizeSearchText(t.primaryArtist) != aid).toList();
          _queue = [...head, ...tail];
        }
      }
      if (playedSec < 15) {
        _consecutiveFastSkips++;
        if (_consecutiveFastSkips >= 2 && _isWaveContext) {
          _consecutiveFastSkips = 0;
          unawaited(_adaptActiveWaveTail(pivotAway: true));
        }
      }
      return;
    } else {
      _consecutiveFastSkips = 0;
    }

    if (!isGenuineListen) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final curTa = _titleArtistKey(cur);
    _history.removeWhere((e) {
      final sameTrack = e.track.trackKey == cur.trackKey || (curTa.isNotEmpty && _titleArtistKey(e.track) == curTa);
      return sameTrack && (nowMs - e.playedAtMs).abs() < 90000;
    });
    _history.insert(
      0,
      KodaHistoryEntry(
        track: cur,
        playedAtMs: DateTime.now().millisecondsSinceEpoch,
        listenedSec: playedSec.clamp(minListenSec, totalSec > 0 ? max<int>(minListenSec, totalSec) : 1200).toInt(),
        completed: wasCompleted,
        skipped: false,
      ),
    );
    if (_history.length > 500) _history = _history.sublist(0, 500);
    unawaited(_persistLocalState());
    _scheduleCloudStateBackup();
  }

  Future<void> _onTrackNaturallyCompleted() async {
    if (_repeatMode == KodaRepeatMode.one) {
      _recordCurrentOutcome(skipped: false);
      await seekTo(Duration.zero);
      await audio.play();
      return;
    }
    if ((_settings.gaplessPlayback || _settings.crossfadeSec > 0) &&
        !(_shuffle && _queue.length > 2 && !_isWaveContext) &&
        _queueIndex + 1 < _queue.length) {
      final ok = await _performSeamlessDeckAdvance(crossfadeSec: 0);
      if (ok) return;
    }
    _recordCurrentOutcome(skipped: false);
    await nextTrack(userInitiated: false);
  }

  Future<void> togglePlayPause() async {
    hapticMedium();
    if (currentTrack == null) {
      if (_waveTracks.isNotEmpty) {
        await playTracks(_waveTracks, 0, contextLabel: 'Моя волна · ${_waveConfig.scenario.label}');
      } else {
        await refreshWave(startPlayback: true);
      }
      return;
    }
    if (_isPlaying) {
      await audio.pause();
    } else if (audio.player.processingState == ProcessingState.idle) {
      await _startCurrentTrack(autoPlay: true, startAt: positionNotifier.value);
    } else {
      await audio.play();
    }
  }

  Future<void> nextTrack({bool userInitiated = true}) async {
    if (_queue.isEmpty) return;
    if (userInitiated) {
      hapticLight();
      _recordCurrentOutcome(skipped: true);
      if (_isPlaying) unawaited(audio.pause());
    }
    if (_shuffle && _queue.length > 2 && !_isWaveContext) {
      int nextIdx = Random().nextInt(_queue.length);
      if (nextIdx == _queueIndex) nextIdx = (_queueIndex + 1) % _queue.length;
      _queueIndex = nextIdx;
    } else if (_queueIndex + 1 < _queue.length) {
      _queueIndex++;
      if (_isWaveContext && _queue.length - _queueIndex <= 8) {
        unawaited(_ensureInfiniteWaveTail());
      }
    } else if (_isWaveContext || _settings.continueQueue) {
      // Infinite Wave ALWAYS extends forward — NEVER wraps back to track #1!
      await _ensureInfiniteWaveTail(force: true);
      if (_queueIndex + 1 < _queue.length) {
        _queueIndex++;
      } else if (!_isWaveContext && _repeatMode == KodaRepeatMode.all) {
        _queueIndex = 0;
      } else {
        return;
      }
    } else if (_repeatMode == KodaRepeatMode.all) {
      _queueIndex = 0;
    } else {
      return;
    }
    await _startCurrentTrack(autoPlay: true);
  }

  Future<void> previousTrack() async {
    if (_queue.isEmpty) return;
    hapticLight();
    if (positionNotifier.value.inSeconds > 3) {
      await seekTo(Duration.zero);
      return;
    }
    if (_queueIndex > 0) {
      _queueIndex--;
    } else if (_repeatMode == KodaRepeatMode.all) {
      _queueIndex = _queue.length - 1;
    }
    await _startCurrentTrack(autoPlay: true);
  }

  Future<void> seekTo(Duration position) async {
    _hasRestoredPosition = false;
    _crossfadeTriggeredSeq = -1;
    positionNotifier.value = position;
    await audio.seek(position);
    _lastQueueSaveSec = position.inSeconds;
    unawaited(_persistQueueSnapshot());
    if (_activeJam != null && !_applyingRemoteJam) {
      unawaited(_pushJamUpdate(positionOverrideSec: position.inSeconds));
    }
  }

  void toggleShuffle() {
    hapticSelection();
    _shuffle = !_shuffle;
    audio.invalidateStandby();
    unawaited(_persistQueueSnapshot());
    notifyListeners();
  }

  void cycleRepeatMode() {
    hapticSelection();
    _repeatMode = switch (_repeatMode) {
      KodaRepeatMode.off => KodaRepeatMode.all,
      KodaRepeatMode.all => KodaRepeatMode.one,
      KodaRepeatMode.one => KodaRepeatMode.off,
    };
    unawaited(_persistQueueSnapshot());
    notifyListeners();
  }

  Future<void> dislikeCurrentTrack() async {
    final cur = currentTrack;
    if (cur == null) return;
    await dislikeTrack(cur);
  }

  Future<void> dislikeTrack(KodaTrack target, {bool hideArtist = false}) async {
    hapticMedium();
    final targetTa = _titleArtistKey(target);
    final isCur = currentTrack?.trackKey == target.trackKey;

    if (!_dislikedTracks.any((t) => t.trackKey == target.trackKey || _titleArtistKey(t) == targetTa)) {
      _dislikedTracks.insert(0, target);
    }
    _sessionSkipped.insert(0, target);
    if (_sessionSkipped.length > 20) _sessionSkipped.removeLast();
    _skipTrackCounts[target.trackKey] = (_skipTrackCounts[target.trackKey] ?? 0) + 3;

    final art = target.primaryArtist.trim();
    final artLow = art.toLowerCase();
    bool artistNowHidden = false;
    if (art.isNotEmpty) {
      _skipArtistCounts[KodaTrack.normalizeSearchText(art)] =
          (_skipArtistCounts[KodaTrack.normalizeSearchText(art)] ?? 0) + 2;
      final artistDislikeCount = _dislikedTracks.where((t) => t.primaryArtist.trim().toLowerCase() == artLow).length;
      if (hideArtist || artistDislikeCount >= 2) {
        if (!_dislikedArtists.any((a) => a.toLowerCase() == artLow)) {
          _dislikedArtists.insert(0, art);
        }
        artistNowHidden = true;
      }
    }

    bool shouldRemove(KodaTrack t) {
      if (t.trackKey == target.trackKey || _titleArtistKey(t) == targetTa) return true;
      if (artistNowHidden && artLow.isNotEmpty && t.primaryArtist.trim().toLowerCase() == artLow) return true;
      return false;
    }

    if (_queueIndex + 1 < _queue.length) {
      final head = _queue.sublist(0, _queueIndex + 1);
      final tail = _queue.sublist(_queueIndex + 1).where((t) => !shouldRemove(t)).toList();
      _queue = [...head, ...tail];
    }
    _waveTracks = _waveTracks.where((t) => !shouldRemove(t)).toList();
    _nicheTracks = _nicheTracks.where((t) => !shouldRemove(t)).toList();
    if (_similarFeed != null) {
      _similarFeed = KodaSimilarFeed(
        seedArtistName: _similarFeed!.seedArtistName,
        seedArtistPic: _similarFeed!.seedArtistPic,
        tracks: _similarFeed!.tracks.where((t) => !shouldRemove(t)).toList(),
        relatedArtists: _similarFeed!.relatedArtists,
      );
    }

    unawaited(_persistLocalState());
    unawaited(_persistQueueSnapshot());
    _scheduleCloudStateBackup();
    notifyListeners();

    showToast(
      artistNowHidden
          ? 'Скрыт исполнитель «$art» (вернуть во «Вкусе»)'
          : 'Трек скрыт из рекомендаций (вернуть во «Вкусе»)',
    );

    if (isCur) {
      await nextTrack(userInitiated: true);
    }
    if (_isWaveContext) {
      unawaited(_ensureInfiniteWaveTail(force: _queue.length - _queueIndex <= 10));
    }
  }

  // ==================== AUDIO FX & OFFICIAL COMBO PRESETS ====================
  Future<void> updateFx(KodaAudioFxState next) async {
    _fx = next;
    notifyListeners();
    await audio.applyFx(_fx);
    unawaited(_persistLocalState());
  }

  Future<void> applyFxCombo(KodaFxComboPreset combo) async {
    hapticMedium();
    await updateFx(combo.state);
    showToast('Пресет: ${combo.label}');
  }

  void applyEqPreset(KodaEqPreset preset) {
    hapticSelection();
    unawaited(updateFx(_fx.copyWith(eqPreset: preset.id, eqBands: List<double>.of(preset.bands))));
  }

  void setEqBand(int index, double db) {
    if (index < 0 || index >= 6) return;
    final nextBands = List<double>.of(_fx.eqBands);
    nextBands[index] = db.clamp(-12.0, 12.0);
    unawaited(updateFx(_fx.copyWith(eqPreset: 'custom', eqBands: nextBands)));
  }

  Future<void> saveCurrentFxPreset(String name) async {
    final clean = name.trim().isEmpty ? 'Мой пресет ${_savedFxProfiles.length + 1}' : name.trim();
    _savedFxProfiles.insert(
      0,
      KodaSavedFxProfile(
        id: 'fx_${DateTime.now().millisecondsSinceEpoch}',
        name: clean,
        speedMode: _fx.speedMode,
        customSpeed: _fx.customSpeed,
        eqPreset: _fx.eqPreset,
        eqBands: List<double>.of(_fx.eqBands),
        spaceMode: _fx.spaceMode,
        reverbMix: _fx.reverbMix,
      ),
    );
    await _persistLocalState();
    showToast('Звук «$clean» сохранён');
    notifyListeners();
  }

  Future<void> applySavedFxProfile(KodaSavedFxProfile prof) async {
    hapticSelection();
    await updateFx(KodaAudioFxState(
      speedMode: prof.speedMode,
      customSpeed: prof.customSpeed,
      eqPreset: prof.eqPreset,
      eqBands: List<double>.of(prof.eqBands),
      spaceMode: prof.spaceMode,
      reverbMix: prof.reverbMix,
    ));
    showToast('Применён пресет «${prof.name}»');
  }

  Future<void> deleteSavedFxProfile(String id) async {
    _savedFxProfiles.removeWhere((e) => e.id == id);
    await _persistLocalState();
    notifyListeners();
  }

  // ==================== LIKES, PLAYLISTS, RIFF SYNC & OFFLINE ====================
  Future<void> toggleLike(KodaTrack track) async {
    hapticMedium();
    final existed = isLiked(track);
    if (existed) {
      _likes.removeWhere((t) => t.trackKey == track.trackKey);
      _pendingLikeKeys.remove(track.trackKey);
      if (_sessionToken.isNotEmpty) _pendingUnlikeKeys.add(track.trackKey);
    } else {
      _likes.insert(0, track);
      _pendingUnlikeKeys.remove(track.trackKey);
      _pendingLikeKeys.add(track.trackKey);
      if (_settings.autoDownloadLikes && !isOfflineSaved(track)) {
        unawaited(toggleOfflineDownload(track, silent: true));
      }
      _sessionCompleted.removeWhere((t) => t.trackKey == track.trackKey);
      _sessionCompleted.insert(0, track);
      if (_sessionCompleted.length > 8) _sessionCompleted.removeLast();
      if (_isWaveContext) {
        unawaited(_adaptActiveWaveTail(boostSeed: track));
      }
    }
    if (currentTrack?.trackKey == track.trackKey) {
      unawaited(audio.setLockScreenLiked(!existed));
    }
    notifyListeners();
    unawaited(_persistLocalState());
    if (_sessionToken.isNotEmpty) {
      unawaited(api.syncLike(_sessionToken, track, !existed).then((ok) {
        if (ok) {
          _pendingLikeKeys.remove(track.trackKey);
          _pendingUnlikeKeys.remove(track.trackKey);
          unawaited(_persistLocalState());
        }
      }));
    }
  }

  Future<void> toggleOfflineDownload(KodaTrack track, {bool silent = false}) async {
    if (offline.isPinnedManual(track.trackKey)) {
      await offline.removeTrack(track.trackKey);
      if (!silent) showToast('Удалено из скачанного');
      notifyListeners();
      return;
    }
    if (offline.isAutoCached(track.trackKey)) {
      await offline.promoteToManual(track.trackKey);
      if (!silent) showToast('Закреплено в скачанном');
      notifyListeners();
      return;
    }
    if (_downloadingKeys.contains(track.trackKey)) return;
    _downloadingKeys.add(track.trackKey);
    notifyListeners();
    try {
      final mode = _preferredUncensoredByTrack[track.trackKey] ?? _settings.uncensoredMode;
      final info = await api.resolveStream(track, uncensored: mode, forceCache: true);
      if (info != null) {
        final ok = await offline.saveTrack(
          track,
          info.url,
          limitGb: _settings.offlineLimitGb,
          isAutoCache: false,
        );
        if (!silent) showToast(ok ? 'Сохранено офлайн' : 'Не удалось сохранить трек');
      } else if (!silent) {
        showToast('Поток недоступен для скачивания');
      }
    } finally {
      _downloadingKeys.remove(track.trackKey);
      notifyListeners();
    }
  }

  Future<void> clearAutoCacheOnly() async {
    await offline.clearAutoCacheOnly();
    showToast('Автокэш треков очищен');
    notifyListeners();
  }

  Future<void> downloadAllTracks(List<KodaTrack> list, String label) async {
    if (_bulkDownloading) {
      _bulkDownloading = false;
      notifyListeners();
      showToast('Загрузка остановлена');
      return;
    }
    _bulkDownloading = true;
    notifyListeners();
    showToast('Скачиваем «$label»...');
    int saved = 0;
    for (final t in list) {
      if (!_bulkDownloading) break;
      if (isOfflineSaved(t)) continue;
      await toggleOfflineDownload(t, silent: true);
      if (isOfflineSaved(t)) saved++;
    }
    _bulkDownloading = false;
    notifyListeners();
    showToast('Сохранено треков: $saved');
  }

  Future<void> clearOfflineStorage() async {
    await offline.clearAll();
    showToast('Сохранённые треки очищены');
    notifyListeners();
  }

  void clearCoversAndLyricsCache() {
    KodaApiClient.clearCoverCache();
    KodaApiClient.clearLyricsCache();
    showToast('Кэш обложек и текстов очищен');
    notifyListeners();
  }

  void createPlaylist(String title, {bool isPublic = true, KodaTrack? initialTrack}) {
    final clean = title.trim();
    if (clean.isEmpty) return;
    final pl = KodaPlaylist(
      id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
      title: clean,
      cover: initialTrack?.cover ?? '',
      tracks: initialTrack != null ? [initialTrack] : const [],
      isPublic: isPublic,
      authorName: _profile?.displayName ?? '',
      authorTgId: _profile?.id ?? 0,
    );
    _playlists.insert(0, pl);
    notifyListeners();
    unawaited(_persistLocalState());
    unawaited(api.savePlaylist(_sessionToken, pl));
    showToast('Плейлист «$clean» создан');
  }

  void addTrackToPlaylist(String playlistId, KodaTrack track) {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx == -1) return;
    final pl = _playlists[idx];
    if (pl.tracks.any((t) => t.trackKey == track.trackKey)) {
      showToast('Трек уже есть в плейлисте');
      return;
    }
    final updated = pl.copyWith(
      cover: pl.cover.isEmpty ? track.cover : pl.cover,
      tracks: _settings.playlistInsertTop ? [track, ...pl.tracks] : [...pl.tracks, track],
    );
    _playlists[idx] = updated;
    notifyListeners();
    unawaited(_persistLocalState());
    unawaited(api.savePlaylist(_sessionToken, updated));
    showToast('Добавлено в «${pl.title}»');
  }

  void deletePlaylist(String id) {
    _playlists.removeWhere((p) => p.id == id);
    notifyListeners();
    unawaited(_persistLocalState());
    unawaited(api.deletePlaylist(_sessionToken, id));
    showToast('Плейлист удалён');
  }

  /// Riff-inspired Live Playlist Sync: re-imports from `sourceUrl` and appends new tracks without duplicates!
  Future<int> syncPlaylist(String playlistId) async {
    final idx = _playlists.indexWhere((p) => p.id == playlistId);
    if (idx == -1) return 0;
    final pl = _playlists[idx];
    if (!pl.canSync || _syncingPlaylistIds.contains(playlistId)) return 0;

    _syncingPlaylistIds.add(playlistId);
    notifyListeners();
    try {
      final res = await api.importByUrl(pl.sourceUrl);
      if (!res.ok || res.tracks.isEmpty) {
        showToast('Не удалось обновить плейлист');
        return 0;
      }
      final existing = pl.tracks.map((t) => t.trackKey).toSet();
      final fresh = res.tracks.where((t) => existing.add(t.trackKey)).toList();
      final updated = pl.copyWith(
        tracks: [...fresh, ...pl.tracks],
        lastSyncedAtMs: DateTime.now().millisecondsSinceEpoch,
      );
      _playlists[idx] = updated;
      await _persistLocalState();
      unawaited(api.savePlaylist(_sessionToken, updated));
      showToast(fresh.isEmpty ? 'Плейлист уже актуален' : 'Добавлено новых треков: ${fresh.length}');
      return fresh.length;
    } finally {
      _syncingPlaylistIds.remove(playlistId);
      notifyListeners();
    }
  }

  Future<void> toggleFavoriteArtist(KodaArtist artist) async {
    hapticMedium();
    if (isFavoriteArtist(artist.name)) {
      _favoriteArtists.removeWhere((a) => a.name.toLowerCase() == artist.name.toLowerCase());
    } else {
      _favoriteArtists.insert(0, artist);
    }
    notifyListeners();
    unawaited(_persistLocalState());
    unawaited(api.saveFavoriteArtists(_sessionToken, _favoriteArtists));
  }

  Future<void> importTracksToApp({
    required String title,
    required String source,
    String sourceUrl = '',
    required List<KodaTrack> tracks,
    required bool toLikes,
  }) async {
    if (tracks.isEmpty) return;
    if (toLikes) {
      final seen = _likes.map((t) => t.trackKey).toSet();
      int added = 0;
      for (final t in tracks.reversed) {
        if (seen.add(t.trackKey)) {
          _likes.insert(0, t);
          _pendingUnlikeKeys.remove(t.trackKey);
          _pendingLikeKeys.add(t.trackKey);
          added++;
        }
      }
      notifyListeners();
      await _persistLocalState();
      if (_sessionToken.isNotEmpty && added > 0) {
        showToast('Сохраняем $added треков в облако...');
        unawaited(_flushPendingLikesToCloud(showDoneToast: true));
      } else {
        showToast('Импортировано в любимое: $added');
      }
    } else {
      final pl = KodaPlaylist(
        id: 'pl_${DateTime.now().millisecondsSinceEpoch}',
        title: title.trim().isEmpty ? 'Импорт ($source)' : title.trim(),
        source: source,
        sourceUrl: sourceUrl,
        lastSyncedAtMs: sourceUrl.isNotEmpty ? DateTime.now().millisecondsSinceEpoch : 0,
        cover: tracks.firstWhere((t) => t.cover.startsWith('http'), orElse: () => tracks.first).cover,
        tracks: tracks,
      );
      _playlists.insert(0, pl);
      unawaited(api.savePlaylist(_sessionToken, pl));
      showToast('Плейлист «${pl.title}» импортирован');
    }
    notifyListeners();
    await _persistLocalState();
    unawaited(_syncNativeWidget());
  }

  // ==================== CHARTS, LIVE SCENE, LIVE POPULAR SEARCH & SLEEP TIMER ====================
  void _syncLiveSceneAndPopular(String region, KodaChartBundle bundle) {
    if (bundle.artists.isNotEmpty) {
      final nextScene = bundle.artists.take(12).map((a) {
        final low = a.name.trim().toLowerCase();
        if (a.picture.startsWith('http')) {
          _artistPics.putIfAbsent(low, () => a.picture);
          return a;
        }
        final cached = _artistPics[low];
        return (cached != null && cached.startsWith('http')) ? a.copyWith(picture: cached) : a;
      }).toList();
      if (region == 'GLOBAL') {
        _globalScene = nextScene;
      } else {
        _ruScene = nextScene;
      }
    }

    if (region == 'RU' && (bundle.artists.isNotEmpty || bundle.tracks.isNotEmpty)) {
      final queries = <String>[];
      final seen = <String>{};
      for (final a in bundle.artists.take(6)) {
        final name = a.name.trim();
        if (name.length >= 2 && seen.add(name.toLowerCase())) {
          queries.add(name);
        }
      }
      for (final t in bundle.tracks.take(10)) {
        if (queries.length >= 10) break;
        final title = t.title.trim();
        if (title.length >= 3 && title.length <= 26 && seen.add(title.toLowerCase())) {
          queries.add(title);
        }
      }
      if (queries.length >= 4) {
        _livePopularQueries = queries;
      }
    }
  }

  Future<void> loadChart(String region, {bool force = false}) async {
    _chartRegion = region;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final lastMs = _chartFetchedAtMs[region] ?? 0;
    final isFresh = (nowMs - lastMs) < 30 * 60 * 1000;
    if (!force && isFresh && _chartBundles[region] != null && !_chartBundles[region]!.isEmpty) {
      notifyListeners();
      return;
    }
    _loadingChart = true;
    notifyListeners();
    try {
      final bundle = await api.fetchChartBundle(region);
      if (!bundle.isEmpty) {
        _chartBundles[region] = bundle;
        _charts[region] = bundle.tracks;
        _chartFetchedAtMs[region] = DateTime.now().millisecondsSinceEpoch;
        _syncLiveSceneAndPopular(region, bundle);
        unawaited(_refreshSceneCovers());
      }
    } catch (_) {
      try {
        final fallback = await api.fetchChartTracks(region);
        if (fallback.isNotEmpty) {
          _charts[region] = fallback;
          _chartFetchedAtMs[region] = DateTime.now().millisecondsSinceEpoch;
        }
      } catch (_) {}
    }
    _loadingChart = false;
    notifyListeners();
  }

  Future<void> loadReleaseRadar({bool force = false}) async {
    if (_loadingReleaseRadar) return;
    if (!force && _releaseRadar.isNotEmpty) return;
    _loadingReleaseRadar = true;
    try {
      final seeds = <String>[];
      final seen = <String>{};
      void addSeed(String raw) {
        final clean = raw.trim();
        if (clean.length >= 2 && seen.add(clean.toLowerCase())) seeds.add(clean);
      }
      // Priority 1: most-listened artists from genuine history
      final histCount = <String, int>{};
      for (final e in _history.where((h) => !h.skipped && h.listenedSec >= 25)) {
        final a = e.track.primaryArtist.trim();
        if (a.isNotEmpty) histCount[a] = (histCount[a] ?? 0) + 1;
      }
      final topHist = histCount.keys.toList()..sort((a, b) => (histCount[b] ?? 0).compareTo(histCount[a] ?? 0));
      for (final a in topHist.take(5)) {
        addSeed(a);
      }
      // Priority 2: favorite artists & recent likes
      for (final fa in _favoriteArtists.take(5)) {
        addSeed(fa.name);
      }
      for (final t in _likes.take(8)) {
        addSeed(t.primaryArtist);
      }
      if (seeds.isEmpty) {
        for (final a in _ruScene.take(5)) {
          addSeed(a.name);
        }
      }
      final items = await api.fetchArtistReleaseRadar(seeds.take(8).toList());
      if (items.isNotEmpty) {
        _releaseRadar = items;
      }
    } catch (_) {
    } finally {
      _loadingReleaseRadar = false;
      notifyListeners();
    }
  }

  Future<void> loadHomeDiscovery({bool force = false}) async {
    if (_loadingHomeDiscovery) return;
    if (!force && _similarFeed != null && _nicheTracks.isNotEmpty) return;
    _loadingHomeDiscovery = true;
    try {
      final seeds = _collectSeedArtists();
      final anchorArtist = seeds.isNotEmpty ? seeds.first : 'Kai Angel';
      final anchorPic = cachedArtistPic(anchorArtist) ?? '';
      final nicheSeeds = seeds.skip(1).take(3).toList();
      if (nicheSeeds.isEmpty) nicheSeeds.add(anchorArtist);

      final simFut = api.fetchSimilarFeedForArtist(anchorArtist, initialPic: anchorPic);
      final nicheFuts = nicheSeeds.map((s) => api.soundcloud.searchTracks('$s underground', limit: 8));
      final results = await Future.wait<dynamic>([simFut, ...nicheFuts]);

      final sim = results[0] as KodaSimilarFeed;
      final exclKeys = _dislikedTrackKeys;
      final exclTa = _dislikedTitleArtistKeys;
      final exclArts = _dislikedArtists.map((a) => a.trim().toLowerCase()).toSet();

      if (!sim.isEmpty) {
        _similarFeed = KodaSimilarFeed(
          seedArtistName: sim.seedArtistName,
          seedArtistPic: sim.seedArtistPic,
          tracks: sim.tracks
              .where((t) =>
                  !exclKeys.contains(t.trackKey) &&
                  !exclTa.contains(_titleArtistKey(t)) &&
                  !exclArts.contains(t.primaryArtist.trim().toLowerCase()))
              .toList(),
          relatedArtists: sim.relatedArtists,
        );
      }

      final rawNiche = <KodaTrack>[];
      for (int i = 1; i < results.length; i++) {
        rawNiche.addAll(results[i] as List<KodaTrack>);
      }
      rawNiche.shuffle(Random());
      final dedupNiche = <KodaTrack>[];
      final seenArtists = <String>{};
      final seenTitles = <String>{};
      final seenCovers = <String>{};
      for (final t in rawNiche) {
        if (!t.cover.startsWith('http') || !isTracklikeTrack(t)) continue;
        final artKey = KodaTrack.normalizeSearchText(t.primaryArtist);
        final titKey = KodaTrack.normalizeSearchText(KodaTrack.cleanTitle(t.title));
        if (artKey.isEmpty || exclKeys.contains(t.trackKey) || exclTa.contains(_titleArtistKey(t))) continue;
        if (exclArts.contains(t.primaryArtist.trim().toLowerCase())) continue;
        if (!seenArtists.add(artKey)) continue;
        if (titKey.length >= 3 && !seenTitles.add(titKey)) continue;
        if (!seenCovers.add(t.cover)) continue;
        dedupNiche.add(t);
        if (dedupNiche.length >= 10) break;
      }
      if (dedupNiche.isNotEmpty) {
        _nicheTracks = dedupNiche;
      }
    } catch (_) {}
    _loadingHomeDiscovery = false;
    notifyListeners();
  }

  void setSceneRegion(String region) {
    if (_sceneRegion == region) return;
    hapticSelection();
    _sceneRegion = region;
    notifyListeners();
    if (_chartBundles[region] == null || _chartBundles[region]!.isEmpty) {
      unawaited(api.fetchChartBundle(region).then((bundle) {
        if (!bundle.isEmpty) {
          _chartBundles[region] = bundle;
          _charts[region] = bundle.tracks;
          _chartFetchedAtMs[region] = DateTime.now().millisecondsSinceEpoch;
          _syncLiveSceneAndPopular(region, bundle);
          unawaited(_refreshSceneCovers());
          notifyListeners();
        }
      }));
    } else {
      unawaited(_refreshSceneCovers());
    }
  }

  void _applyCachedScenePics() {
    _ruScene = _ruScene.map((a) => _artistPics.containsKey(a.name.toLowerCase()) ? a.copyWith(picture: _artistPics[a.name.toLowerCase()]) : a).toList();
    _globalScene = _globalScene.map((a) => _artistPics.containsKey(a.name.toLowerCase()) ? a.copyWith(picture: _artistPics[a.name.toLowerCase()]) : a).toList();
  }

  Future<void> _refreshSceneCovers() async {
    final list = currentScene;
    final missing = list.where((a) => !a.picture.startsWith('http')).map((a) => a.name).toList();
    if (missing.isEmpty) return;
    final found = Map<String, String>.from(await api.fetchArtistCovers(missing));
    final still = missing.where((n) => !found.containsKey(n.toLowerCase())).toList();
    if (still.isNotEmpty) {
      await Future.wait(still.map((name) async {
        final ts = await api.searchItunesTracks(name, limit: 1);
        if (ts.isNotEmpty && ts.first.cover.startsWith('http')) found[name.toLowerCase()] = ts.first.cover;
      }));
    }
    if (found.isEmpty) return;
    _artistPics.addAll(found);
    _applyCachedScenePics();
    unawaited(_persistLocalState());
    notifyListeners();
  }

  void addSearchHistory(String q) {
    final clean = q.trim();
    if (clean.length < 2) return;
    _searchHistory.removeWhere((x) => x.toLowerCase() == clean.toLowerCase());
    _searchHistory.insert(0, clean);
    if (_searchHistory.length > 12) _searchHistory = _searchHistory.sublist(0, 12);
    notifyListeners();
    unawaited(_persistLocalState());
  }

  void removeSearchHistory(String q) {
    _searchHistory.removeWhere((x) => x.toLowerCase() == q.toLowerCase());
    notifyListeners();
    unawaited(_persistLocalState());
  }

  Future<void> clearListeningHistory() async {
    hapticLight();
    _history = [];
    _sessionCompleted.clear();
    _sessionSkipped.clear();
    _skipTrackCounts.clear();
    _skipArtistCounts.clear();
    notifyListeners();
    await _persistLocalState();
    _scheduleCloudStateBackup();
    showToast('История и статистика очищены');
  }

  void clearSearchHistory() {
    _searchHistory = [];
    notifyListeners();
    unawaited(_persistLocalState());
  }

  void setSleepTimer(int minutes) {
    _sleepTimer?.cancel();
    if (minutes <= 0) {
      _sleepEndTime = null;
      showToast('Таймер сна выключен');
      notifyListeners();
      return;
    }
    _sleepEndTime = DateTime.now().add(Duration(minutes: minutes));
    _sleepTimer = Timer(Duration(minutes: minutes), () {
      _sleepEndTime = null;
      audio.pause();
      notifyListeners();
    });
    showToast('Таймер сна: $minutes мин');
    notifyListeners();
  }

  // ==================== CLOUD BACKUP (STATS + DISLIKES + BATCHED LIKES) ====================
  Map<String, dynamic> _compactTrack(KodaTrack t) => {
        'id': t.id,
        'title': t.title,
        'artist': t.primaryArtist,
        if (t.artists.length > 1) 'artists': t.artists,
        if (t.cover.startsWith('http')) 'cover': t.cover,
        if (t.duration > 0) 'duration': t.duration,
        if (t.provider.isNotEmpty) 'provider': t.provider,
        if (t.ymId != null && t.ymId!.isNotEmpty) 'ym_id': t.ymId,
        if (t.scId != null && t.scId!.isNotEmpty) 'sc_id': t.scId,
        if (t.ytId != null && t.ytId!.isNotEmpty) 'yt_id': t.ytId,
      };

  Map<String, dynamic> _buildCloudStatePayload() => {
        'v': 1,
        'updated_at': DateTime.now().millisecondsSinceEpoch,
        'history': _history.take(220).map((e) => {
              'track': _compactTrack(e.track),
              'playedAtMs': e.playedAtMs,
              'listenedSec': e.listenedSec,
              'completed': e.completed,
            }).toList(),
        'disliked_tracks': _dislikedTracks.take(100).map(_compactTrack).toList(),
        'disliked_artists': _dislikedArtists.take(80).toList(),
        'shade_weights': _shadeWeights.map((k, v) => MapEntry(k, v.id)),
        'starter_artists': _starterArtists.take(30).toList(),
      };

  void _scheduleCloudStateBackup() {
    if (_sessionToken.isEmpty) return;
    _cloudStateDirty = true;
    _cloudStateBackupTimer?.cancel();
    _cloudStateBackupTimer = Timer(const Duration(seconds: 4), () {
      unawaited(_pushCloudStateNow());
    });
  }

  Map<String, dynamic>? _buildHandoffPayload() {
    final cur = currentTrack;
    if (cur == null || _deviceId.isEmpty || _settings.privateSession) return null;
    final start = (_queueIndex - 2).clamp(0, _queue.length);
    final end = (start + 15).clamp(start, _queue.length);
    final slice = _queue.sublist(start, end);
    final relIdx = (_queueIndex - start).clamp(0, slice.isEmpty ? 0 : slice.length - 1);
    return {
      'device_id': _deviceId,
      'device_name': _deviceName,
      'context_label': _playContext,
      'position_sec': positionNotifier.value.inSeconds,
      'queue_index': relIdx,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
      'track': _compactTrack(cur),
      'queue': slice.map(_compactTrack).toList(),
    };
  }

  Future<void> _pushCloudStateNow({bool includeHandoff = true}) async {
    if (_sessionToken.isEmpty) return;
    _cloudStateBackupTimer?.cancel();
    final handoff = includeHandoff ? _buildHandoffPayload() : null;
    final ok = await api.saveSettings(
      _sessionToken,
      _settings,
      cloudState: _buildCloudStatePayload(),
      handoff: handoff,
    );
    if (ok) {
      _cloudStateDirty = false;
      if (handoff != null) _lastHandoffPushMs = DateTime.now().millisecondsSinceEpoch;
    }
  }

  Future<void> resumeFromHandoff() async {
    final h = _remoteHandoff;
    if (h == null) return;
    hapticMedium();
    _dismissedHandoffTs = h.updatedAtMs;
    _remoteHandoff = null;
    _queue = List<KodaTrack>.from(h.queue);
    _queueIndex = h.queueIndex.clamp(0, _queue.length - 1);
    _playContext = h.contextLabel.isNotEmpty ? h.contextLabel : 'Продолжить с ${h.deviceName}';
    notifyListeners();
    await _startCurrentTrack(
      autoPlay: true,
      startAt: Duration(seconds: h.positionSec),
    );
    showToast('Продолжено с ${h.deviceName}');
  }

  void dismissHandoff() {
    if (_remoteHandoff != null) {
      _dismissedHandoffTs = _remoteHandoff!.updatedAtMs;
      _remoteHandoff = null;
      notifyListeners();
    }
  }

  Future<void> refreshHandoffOnResume() async {
    if (_sessionToken.isEmpty) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if ((nowMs - _lastResumeSyncMs) < 180000) return;
    _lastResumeSyncMs = nowMs;
    await syncCloudLibrary();
  }

  /// Smart Wi-Fi Auto-Offline: quietly caches up to 25 recent + liked tracks ONLY while on Wi-Fi!
  Future<void> _runSmartWifiOfflineSync() async {
    if (!_settings.smartWifiOffline || _wifiOfflineRunning) return;
    final onWifi = await KodaSecureStorage.isOnWifi();
    if (!onWifi) return;

    _wifiOfflineRunning = true;
    notifyListeners();
    try {
      final candidates = <KodaTrack>[];
      final seen = <String>{};
      for (final t in [...recentTracks.take(15), ..._likes.take(20)]) {
        if (candidates.length >= 25) break;
        if (isOfflineSaved(t)) continue;
        if (seen.add(t.trackKey)) candidates.add(t);
      }
      int cachedNow = 0;
      for (final tr in candidates) {
        if (!_settings.smartWifiOffline) break;
        if (cachedNow > 0 && cachedNow % 4 == 0) {
          final stillWifi = await KodaSecureStorage.isOnWifi();
          if (!stillWifi) break;
        }
        if (isOfflineSaved(tr)) continue;
        final mode = _preferredUncensoredByTrack[tr.trackKey] ?? _settings.uncensoredMode;
        final info = await api.resolveStream(tr, uncensored: mode, quality: _settings.audioQuality);
        if (info == null || info.url.contains('.m3u8')) continue;
        final ok = await offline.saveTrack(
          tr,
          KodaGateway.rewriteStreamUrl(info.url),
          limitGb: _settings.offlineLimitGb,
          isAutoCache: true,
        );
        if (ok) {
          cachedNow++;
          notifyListeners();
        }
        await Future.delayed(const Duration(milliseconds: 900));
      }
    } catch (_) {
    } finally {
      _wifiOfflineRunning = false;
      notifyListeners();
    }
  }

  void _mergeCloudState(Map<String, dynamic> cs) {
    bool localHadExtra = false;

    // 1. Merge listening history (Statistics!) without duplicates
    if (cs['history'] is List) {
      final merged = <KodaHistoryEntry>[];
      final seenBuckets = <String>{};
      void addEntry(KodaHistoryEntry e) {
        final bucket = '${e.track.trackKey}::${e.playedAtMs ~/ 5000}';
        if (seenBuckets.add(bucket)) merged.add(e);
      }
      for (final raw in cs['history'] as List) {
        if (raw is Map) {
          addEntry(KodaHistoryEntry.fromJson(Map<String, dynamic>.from(raw)));
        }
      }
      final cloudCount = merged.length;
      for (final local in _history) {
        addEntry(local);
      }
      if (merged.length > cloudCount) localHadExtra = true;
      merged.sort((a, b) => b.playedAtMs.compareTo(a.playedAtMs));
      _history = merged.take(500).toList();
    }

    // 2. Merge disliked tracks
    if (cs['disliked_tracks'] is List) {
      final seenDt = _dislikedTracks.map((t) => t.trackKey).toSet();
      for (final raw in cs['disliked_tracks'] as List) {
        if (raw is Map) {
          final t = KodaTrack.fromJson(Map<String, dynamic>.from(raw));
          if (seenDt.add(t.trackKey)) _dislikedTracks.add(t);
        }
      }
      if (_dislikedTracks.length > 150) _dislikedTracks = _dislikedTracks.sublist(0, 150);
    }

    // 3. Merge disliked artists
    if (cs['disliked_artists'] is List) {
      final seenDa = _dislikedArtists.map((a) => a.trim().toLowerCase()).toSet();
      for (final raw in cs['disliked_artists'] as List) {
        final a = raw.toString().trim();
        if (a.isNotEmpty && seenDa.add(a.toLowerCase())) _dislikedArtists.add(a);
      }
    }

    // 4. Merge Taste Shades weights
    if (cs['shade_weights'] is Map) {
      final sw = Map<String, dynamic>.from(cs['shade_weights'] as Map);
      sw.forEach((k, v) {
        _shadeWeights.putIfAbsent(k, () => KodaTasteWeight.fromId(v?.toString()));
      });
    }

    // 5. Merge starter artists
    if (cs['starter_artists'] is List) {
      final seenSa = _starterArtists.map((a) => a.toLowerCase()).toSet();
      for (final raw in cs['starter_artists'] as List) {
        final a = raw.toString().trim();
        if (a.isNotEmpty && seenSa.add(a.toLowerCase())) _starterArtists.add(a);
      }
    }

    if (localHadExtra) _scheduleCloudStateBackup();
  }

  Future<void> _flushPendingLikesToCloud({bool showDoneToast = false}) async {
    if (_sessionToken.isEmpty || _flushingLikes) return;
    if (_pendingLikeKeys.isEmpty && _pendingUnlikeKeys.isEmpty) return;
    _flushingLikes = true;
    int syncedCount = 0;
    try {
      final likeMap = <String, KodaTrack>{for (final t in _likes) t.trackKey: t};
      final toAdd = _pendingLikeKeys.where(likeMap.containsKey).toList();
      // Remove orphan pending keys no longer in _likes
      _pendingLikeKeys.removeWhere((k) => !likeMap.containsKey(k));

      // Use api/library.js native `bulk_add_likes` (150 tracks in 1 atomic POST -> <0.5s for full Yandex Music import!),
      // with automatic per-track retry fallback if a bulk chunk ever fails.
      for (int i = 0; i < toAdd.length; i += 150) {
        if (_sessionToken.isEmpty) break;
        final chunkKeys = toAdd.skip(i).take(150).toList();
        final chunkTracks = chunkKeys.map((k) => likeMap[k]).whereType<KodaTrack>().toList();
        if (chunkTracks.isEmpty) continue;

        bool bulkOk = chunkTracks.length > 1 ? await api.bulkAddLikes(_sessionToken, chunkTracks) : false;
        if (!bulkOk && chunkTracks.length > 1 && _sessionToken.isNotEmpty) {
          await Future.delayed(const Duration(milliseconds: 350));
          bulkOk = await api.bulkAddLikes(_sessionToken, chunkTracks);
        }

        if (bulkOk) {
          for (final k in chunkKeys) {
            _pendingLikeKeys.remove(k);
          }
          syncedCount += chunkTracks.length;
        } else {
          for (int j = 0; j < chunkKeys.length; j += 3) {
            if (_sessionToken.isEmpty) break;
            final mini = chunkKeys.skip(j).take(3).toList();
            await Future.wait(mini.map((k) async {
              final tr = likeMap[k];
              if (tr == null) return;
              final ok = await api.syncLike(_sessionToken, tr, true);
              if (ok) {
                _pendingLikeKeys.remove(k);
                syncedCount++;
              }
            }));
          }
        }
      }

      final toRemove = _pendingUnlikeKeys.toList();
      for (final k in toRemove) {
        if (_sessionToken.isEmpty) break;
        final ok = await api.removeLikeByKey(_sessionToken, k);
        if (ok) _pendingUnlikeKeys.remove(k);
      }

      await _persistLocalState();
      if (showDoneToast && syncedCount > 0) {
        showToast('Сохранено в облако: $syncedCount');
      }
    } finally {
      _flushingLikes = false;
    }
  }

  // ==================== AUTH (TELEGRAM + GOOGLE), CLOUD SYNC, FRIENDS, ARTISTS & ADMIN ====================
  static final RegExp _sessionTokenRe = RegExp(r'^[A-Za-z0-9_-]{16,}\.[A-Za-z0-9_-]{32,}$');

  Future<void> startGoogleLogin() async {
    hapticLight();
    final url = Uri.tryParse(api.googleAuthUrl);
    if (url == null || url.scheme.toLowerCase() != 'https') return;
    _googleAuthPendingUntilMs = DateTime.now().millisecondsSinceEpoch + 5 * 60 * 1000;
    final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!ok) {
      _googleAuthPendingUntilMs = 0;
      showToast('Не удалось открыть браузер для входа через Google');
    }
  }

  Future<void> startLinkGoogle() async {
    if (_sessionToken.isEmpty) {
      showToast('Сначала войдите в аккаунт');
      return;
    }
    hapticLight();
    showToast('Подготавливаем привязку Google...');
    final res = await api.createAccountLinkToken(_sessionToken);
    if (!res.ok || res.linkToken == null) {
      showToast(res.error ?? 'Не удалось создать ссылку привязки');
      return;
    }
    final url = Uri.tryParse(api.googleLinkUrl(res.linkToken!));
    if (url == null || url.scheme.toLowerCase() != 'https') return;
    _googleAuthPendingUntilMs = DateTime.now().millisecondsSinceEpoch + 5 * 60 * 1000;
    final ok = await launchUrl(url, mode: LaunchMode.externalApplication);
    if (!ok) {
      _googleAuthPendingUntilMs = 0;
      showToast('Не удалось открыть браузер для привязки Google');
    }
  }

  Future<String?> linkTelegramWithCode(String code) async {
    if (_sessionToken.isEmpty) return 'Сначала войдите в аккаунт';
    final res = await api.linkTelegramCode(_sessionToken, code);
    if (!res.ok || res.token == null) return res.error ?? 'Не удалось привязать Telegram';
    _sessionToken = res.token!;
    if (res.user != null) _profile = res.user;
    _linkedTelegram = true;
    _linkedGoogle = true;
    await _persistLocalState();
    await syncCloudLibrary();
    showToast('Telegram и Google объединены в единый KODA ID');
    return null;
  }

  Future<String?> loginWithSessionToken(String rawToken, {String providerLabel = 'Google', bool linked = false}) async {
    final token = rawToken.trim();
    if (!_sessionTokenRe.hasMatch(token)) {
      const msg = 'Недействительный токен авторизации';
      showToast(msg);
      return msg;
    }
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (_sessionToken.isNotEmpty && nowMs > _googleAuthPendingUntilMs) {
      showToast('Вход по внешней ссылке отклонён: сначала выйдите из текущего аккаунта');
      return 'Account swap blocked';
    }
    _googleAuthPendingUntilMs = 0;
    showToast('Подтверждаем вход через $providerLabel...');
    final check = await api.fetchLibrary(token);
    if (check == null) {
      final msg = 'Не удалось подтвердить вход через $providerLabel';
      showToast(msg);
      return msg;
    }

    _sessionToken = token;
    if (check.profile != null) _profile = check.profile;
    _settings = _settings.copyWith(onboardingCompleted: true);
    await _persistLocalState();
    await syncCloudLibrary(prefetched: check);
    unawaited(refreshWave(startPlayback: false));
    showToast(linked ? '$providerLabel привязан к вашему KODA ID' : 'Вход через $providerLabel выполнен');
    return null;
  }

  Future<String?> loginWithCode(String code) async {
    final res = await api.exchangeLoginCode(code);
    if (!res.ok || res.token == null) return res.error ?? 'Не удалось войти';
    _sessionToken = res.token!;
    if (res.user != null) _profile = res.user;
    _settings = _settings.copyWith(onboardingCompleted: true);
    await _persistLocalState();
    await syncCloudLibrary();
    unawaited(refreshWave(startPlayback: false));
    showToast('Аккаунт синхронизирован');
    return null;
  }

  Future<void> syncCloudLibrary({KodaCloudLibraryData? prefetched}) async {
    if (_sessionToken.isEmpty) return;
    final res = prefetched ?? await api.fetchLibrary(_sessionToken);
    if (res == null) return;

    final bool firstLoginForAccount = _syncedAccountToken != _sessionToken;
    _isAdmin = res.isAdmin;
    _linkedGoogle = res.linkedGoogle;
    _linkedTelegram = res.linkedTelegram;
    _linkedGoogleEmail = res.linkedGoogleEmail;
    if (res.profile != null) {
      final cloudP = res.profile!;
      final localP = _profile;
      final sameAccount = localP != null && (localP.id == 0 || localP.id == cloudP.id);
      if (sameAccount && _profileDirty) {
        // Local edit hasn't been confirmed by server yet — keep local customizations & re-push!
        _profile = KodaUserProfile(
          id: cloudP.id,
          displayName: localP.displayName,
          username: localP.username,
          bio: localP.bio,
          statusText: localP.statusText,
          avatarUrl: localP.avatarUrl.isNotEmpty ? localP.avatarUrl : cloudP.avatarUrl,
          bannerTheme: localP.bannerTheme,
          bannerUrl: localP.bannerUrl,
          profileBgUrl: localP.profileBgUrl,
          headerStyle: localP.headerStyle,
          nickFont: localP.nickFont,
          nickEffect: localP.nickEffect,
          profileAccentHex: localP.profileAccentHex,
          tgLink: localP.tgLink,
          discordHandle: localP.discordHandle,
          customLink: localP.customLink,
          showcaseItems: localP.showcaseItems,
          pinnedQuote: localP.pinnedQuote,
        );
        unawaited(api.saveProfile(_sessionToken, _profile!).then((ok) {
          if (ok) _profileDirty = false;
        }));
      } else if (sameAccount) {
        // Non-destructive merge: preserve local custom styling & picked base64 photos if cloud lacks them!
        _profile = cloudP.copyWith(
          statusText: cloudP.statusText.isNotEmpty ? cloudP.statusText : localP.statusText,
          avatarUrl: cloudP.avatarUrl.isNotEmpty ? cloudP.avatarUrl : localP.avatarUrl,
          bannerUrl: cloudP.bannerUrl.isNotEmpty ? cloudP.bannerUrl : localP.bannerUrl,
          profileBgUrl: cloudP.profileBgUrl.isNotEmpty ? cloudP.profileBgUrl : localP.profileBgUrl,
          headerStyle: cloudP.headerStyle != 'avatar' ? cloudP.headerStyle : localP.headerStyle,
          nickFont: cloudP.nickFont != 'default' ? cloudP.nickFont : localP.nickFont,
          nickEffect: cloudP.nickEffect != 'none' ? cloudP.nickEffect : localP.nickEffect,
          profileAccentHex: cloudP.profileAccentHex.isNotEmpty ? cloudP.profileAccentHex : localP.profileAccentHex,
          tgLink: cloudP.tgLink.isNotEmpty ? cloudP.tgLink : localP.tgLink,
          discordHandle: cloudP.discordHandle.isNotEmpty ? cloudP.discordHandle : localP.discordHandle,
          customLink: cloudP.customLink.isNotEmpty ? cloudP.customLink : localP.customLink,
          showcaseItems: cloudP.showcaseItems.isNotEmpty ? cloudP.showcaseItems : localP.showcaseItems,
          pinnedQuote: cloudP.pinnedQuote ?? localP.pinnedQuote,
        );
      } else {
        _profile = cloudP;
      }
    }
    final h = res.handoff;
    if (h != null && h.isFresh && h.deviceId != _deviceId && h.updatedAtMs != _dismissedHandoffTs) {
      final sameTrackNow = currentTrack != null &&
          currentTrack!.trackKey == h.track.trackKey &&
          (positionNotifier.value.inSeconds - h.positionSec).abs() < 12;
      if (!sameTrackNow) {
        _remoteHandoff = h;
      }
    }
    _artistVerification = res.artistVerification;
    _myReleases = res.myReleases;
    _approvedReleases = res.approvedReleases;

    // 1. Non-destructive Likes merge: preserves pending/imported Yandex Music likes & uploads them to cloud!
    final cloudLikes = List<KodaTrack>.from(res.likes);
    final cloudLikeKeys = cloudLikes.map((t) => t.trackKey).toSet();
    final localOnlyLikes = <KodaTrack>[];
    for (final lt in _likes) {
      if (cloudLikeKeys.contains(lt.trackKey)) {
        _pendingLikeKeys.remove(lt.trackKey);
      } else if (_pendingLikeKeys.contains(lt.trackKey) || firstLoginForAccount) {
        localOnlyLikes.add(lt);
        _pendingLikeKeys.add(lt.trackKey);
      }
    }
    final filteredCloudLikes = cloudLikes.where((t) => !_pendingUnlikeKeys.contains(t.trackKey)).toList();
    if (filteredCloudLikes.isNotEmpty || localOnlyLikes.isNotEmpty || _likes.isEmpty) {
      _likes = [...localOnlyLikes, ...filteredCloudLikes];
    }

    // 2. Non-destructive Playlists merge (preserves guest-imported playlists too!)
    final cloudPls = List<KodaPlaylist>.from(res.playlists);
    final cloudPlIds = cloudPls.map((p) => p.id).toSet();
    final localOnlyPls = firstLoginForAccount
        ? _playlists.where((p) => !cloudPlIds.contains(p.id)).toList()
        : const <KodaPlaylist>[];
    if (cloudPls.isNotEmpty || localOnlyPls.isNotEmpty || _playlists.isEmpty) {
      _playlists = [...localOnlyPls, ...cloudPls];
    }
    for (final pl in localOnlyPls) {
      unawaited(api.savePlaylist(_sessionToken, pl));
    }

    // 3. Favorite artists merge
    final cloudArts = List<KodaArtist>.from(res.favoriteArtists);
    if (firstLoginForAccount && _favoriteArtists.isNotEmpty) {
      final seenA = cloudArts.map((a) => a.name.toLowerCase()).toSet();
      final extraArts = _favoriteArtists.where((a) => seenA.add(a.name.toLowerCase())).toList();
      _favoriteArtists = [...extraArts, ...cloudArts];
      if (extraArts.isNotEmpty) unawaited(api.saveFavoriteArtists(_sessionToken, _favoriteArtists));
    } else if (cloudArts.isNotEmpty || _favoriteArtists.isEmpty) {
      _favoriteArtists = cloudArts;
    }

    if (res.communityPlaylists.isNotEmpty) _communityPlaylists = res.communityPlaylists;
    _friends = res.friends;
    _incomingFriendRequests = res.incomingFriendRequests;
    _outgoingFriendRequests = res.outgoingFriendRequests;
    _notifications = res.notifications;

    // 4. Restore & merge Statistics (_history), Dislikes & Taste Shades from cloud backup!
    if (res.cloudState != null) {
      _mergeCloudState(res.cloudState!);
    } else if (_history.isNotEmpty || _dislikedTracks.isNotEmpty || _dislikedArtists.isNotEmpty) {
      _scheduleCloudStateBackup();
    }

    _syncedAccountToken = _sessionToken;
    notifyListeners();
    await _persistLocalState();
    unawaited(_syncNativeWidget());
    if (_pendingLikeKeys.isNotEmpty || _pendingUnlikeKeys.isNotEmpty) {
      unawaited(_flushPendingLikesToCloud());
    }
  }

  Future<void> updateSettings(KodaSettings next) async {
    final prevWifiOffline = _settings.smartWifiOffline;
    final proxyChanged = _settings.proxyMode != next.proxyMode ||
        _settings.customProxyUrl != next.customProxyUrl ||
        _settings.localProxyHost != next.localProxyHost ||
        _settings.proxyCovers != next.proxyCovers;
    _settings = next;
    _currentTrackUncensored = next.uncensoredMode;
    KodaGateway.configure(
      mode: next.proxyMode,
      customUrl: next.customProxyUrl,
      proxyCovers: next.proxyCovers,
      localHttpProxy: next.localProxyHost,
    );
    if (proxyChanged) {
      api.soundcloud.resetFailureCooldown();
      _streamCache.removeWhere((_, v) => !v.permanent);
    }
    _bumpThemeIfChanged();
    audio.audioFocusMode = next.audioFocusMode;
    api.soundcloud.setOverrideClientId(next.scClientIdOverride);
    _waveConfig = _waveConfig.copyWith(source: KodaWaveSource.fromId(next.waveSource));
    notifyListeners();
    unawaited(_persistLocalState());
    final justEnabledWifiOffline = !prevWifiOffline && next.smartWifiOffline;
    unawaited(api.saveSettings(
      _sessionToken,
      next,
      cloudState: _buildCloudStatePayload(),
      handoff: _buildHandoffPayload(),
    ));
    if (next.offlineLimitGb > 0) unawaited(offline.enforceLimit(next.offlineLimitGb));
    if (justEnabledWifiOffline) unawaited(_runSmartWifiOfflineSync());
  }

  Future<void> updateProfile({
    required String displayName,
    required String username,
    required String bio,
    String? statusText,
    required String bannerTheme,
    String? avatarUrl,
    String? bannerUrl,
    String? profileBgUrl,
    String? headerStyle,
    String? nickFont,
    String? nickEffect,
    String? profileAccentHex,
    String? tgLink,
    String? discordHandle,
    String? customLink,
    List<KodaShowcaseItem>? showcaseItems,
  }) async {
    final base = _profile ?? const KodaUserProfile(id: 0, displayName: 'Слушатель KODA');
    final cleanU = username.trim().isEmpty
        ? ''
        : (username.trim().startsWith('@') ? username.trim() : '@${username.trim()}');
    _profile = base.copyWith(
      displayName: displayName.trim().isEmpty ? base.displayName : displayName.trim(),
      username: cleanU,
      bio: bio.trim(),
      statusText: statusText?.trim(),
      bannerTheme: bannerTheme,
      avatarUrl: avatarUrl,
      bannerUrl: bannerUrl,
      profileBgUrl: profileBgUrl,
      headerStyle: headerStyle,
      nickFont: nickFont,
      nickEffect: nickEffect,
      profileAccentHex: profileAccentHex,
      tgLink: tgLink?.trim(),
      discordHandle: discordHandle?.trim(),
      customLink: customLink?.trim(),
      showcaseItems: showcaseItems,
    );
    _profileDirty = true;
    notifyListeners();
    await _persistLocalState();
    final savedRemote = await api.saveProfile(_sessionToken, _profile!);
    if (savedRemote) _profileDirty = false;
    showToast('Профиль обновлён');
  }

  Future<void> _syncNativeWidget() async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    final cur = currentTrack;
    final durSec = durationNotifier.value.inSeconds > 0
        ? durationNotifier.value.inSeconds
        : (cur?.duration ?? 0);
    final prog = durSec > 0 ? (positionNotifier.value.inSeconds / durSec).clamp(0.0, 1.0) : 0.0;

    // Collect up to 4 recent unique tracks (falling back to likes/wave if history is empty)
    final recentPayload = <Map<String, String>>[];
    final seenRecent = <String>{};
    final pool = <KodaTrack>[
      ...recentTracks,
      if (cur != null) cur,
      ..._likes,
      ..._waveTracks,
    ];
    // Prefer tracks with real cover URLs so iOS/Android 4-cover Recent widget never shows blank tiles
    for (final t in pool) {
      if (recentPayload.length >= 4) break;
      if (!t.cover.startsWith('http')) continue;
      if (!seenRecent.add(t.trackKey)) continue;
      recentPayload.add({
        'title': t.title,
        'artist': t.artistsDisplay,
        'cover': KodaGateway.rewriteCoverUrl(t.cover),
      });
    }
    if (recentPayload.length < 4) {
      for (final t in pool) {
        if (recentPayload.length >= 4) break;
        if (!seenRecent.add(t.trackKey)) continue;
        recentPayload.add({
          'title': t.title,
          'artist': t.artistsDisplay,
          'cover': t.cover,
        });
      }
    }

    try {
      await _systemChannel.invokeMethod<void>('updateWidget', {
        'title': cur?.title ?? 'Моя волна',
        'artist': cur?.artistsDisplay ?? 'KODA Music',
        'cover': KodaGateway.rewriteCoverUrl(cur?.cover ?? ''),
        'isPlaying': _isPlaying,
        'hasTrack': cur != null,
        'progress': prog,
        'recent': recentPayload,
      });
    } catch (_) {}
  }

  Future<void> _pushNowPlaying() async {
    unawaited(_syncNativeWidget());
    if (_sessionToken.isEmpty) return;
    if (_settings.hideNowPlaying || _settings.privateSession) {
      if (_lastNowPlayingSig != 'hidden') {
        _lastNowPlayingSig = 'hidden';
        await api.updateNowPlaying(_sessionToken, null, isPlaying: false);
      }
      return;
    }
    final cur = currentTrack;
    if (cur == null) return;
    final sig = '${cur.trackKey}|$_isPlaying';
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (sig == _lastNowPlayingSig && (nowMs - _lastNowPlayingMs) < 12000) return;
    _lastNowPlayingSig = sig;
    _lastNowPlayingMs = nowMs;
    await api.updateNowPlaying(_sessionToken, cur, isPlaying: _isPlaying);
  }

  Future<({List<KodaFriend> users, String? error})> searchUsers(String q) => api.searchUsers(_sessionToken, q);
  Future<KodaFriendProfile?> fetchFriendProfile(int tgId) => api.fetchFriendProfile(_sessionToken, tgId);

  Future<void> toggleFriend(int friendTgId, {bool? add}) async {
    if (_sessionToken.isEmpty) {
      showToast('Войдите через KODA ID для добавления друзей');
      return;
    }
    hapticLight();
    final res = await api.toggleFriend(_sessionToken, friendTgId, add: add);
    if (res.ok) {
      _friends = res.friends;
      _outgoingFriendRequests = res.outgoingRequests;
      _incomingFriendRequests = res.incomingRequests;
      notifyListeners();
      unawaited(_persistLocalState());
      if (res.status == 'pending') {
        showToast('Заявка в друзья отправлена');
      } else if (res.status == 'friends') {
        showToast('Теперь вы друзья!');
      } else {
        showToast('Удалено из друзей');
      }
    }
  }

  Future<void> respondFriendRequest(int requesterTgId, {required bool accept}) async {
    if (_sessionToken.isEmpty) return;
    hapticMedium();
    final res = await api.respondFriendRequest(_sessionToken, requesterTgId, accept: accept);
    if (res.ok) {
      _friends = res.friends;
      _incomingFriendRequests = res.incomingRequests;
      _notifications = res.notifications;
      notifyListeners();
      unawaited(_persistLocalState());
      showToast(accept ? 'Заявка принята — теперь вы друзья' : 'Заявка отклонена');
    }
  }

  Future<void> markNotificationsRead() async {
    if (_sessionToken.isEmpty) return;
    _notifications = _notifications.map((n) => n.copyWith(read: true)).toList();
    notifyListeners();
    final updated = await api.markNotificationsRead(_sessionToken);
    if (updated != null) {
      _notifications = updated;
      notifyListeners();
    }
  }

  Future<({bool ok, String? error})> applyArtistVerification({required String stageName, required String genre, required String socialLink, required String proofNote}) async {
    final res = await api.applyArtistVerification(_sessionToken, stageName: stageName, genre: genre, socialLink: socialLink, proofNote: proofNote);
    if (res.ok) {
      await syncCloudLibrary();
      showToast('Заявка отправлена');
    }
    return res;
  }

  Future<({bool ok, String? error})> submitArtistTrack({required String title, required String artist, String feat = '', String genre = 'Хип-хоп', required String audioUrl, String coverUrl = ''}) async {
    final res = await api.submitArtistTrack(_sessionToken, title: title, artist: artist, feat: feat, genre: genre, audioUrl: audioUrl, coverUrl: coverUrl);
    if (res.ok) {
      await syncCloudLibrary();
      showToast('Релиз отправлен на модерацию');
    }
    return res;
  }

  Future<void> deleteMyArtistTrack(String id) async {
    await api.deleteMyArtistTrack(_sessionToken, id);
    _myReleases.removeWhere((r) => r.id == id);
    notifyListeners();
  }

  Future<({List<KodaJamRoom> publicJams, List<KodaNewsPost> news, List<KodaChatMessage> chat})> fetchCommunityFeed() =>
      api.fetchCommunityFeed(sessionToken: _sessionToken);
  Future<List<KodaNewsPost>?> adminPostNews({required String title, required String text, String tag = 'KODA', KodaTrack? track}) =>
      api.adminPostNews(_sessionToken, title: title, text: text, tag: tag, track: track);
  Future<List<KodaNewsPost>?> adminDeleteNews(String id) => api.adminDeleteNews(_sessionToken, id);
  KodaChatTheme? localChatThemeFor(int friendTgId) => _localChatThemes[friendTgId];

  Future<void> saveLocalChatTheme(int friendTgId, KodaChatTheme theme) async {
    _localChatThemes[friendTgId] = theme;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = {for (final e in _localChatThemes.entries) '${e.key}': e.value.toJson()};
      await prefs.setString(_kLocalChatThemes, jsonEncode(map));
    } catch (_) {}
  }

  Future<void> clearLocalChatTheme(int friendTgId) async {
    _localChatThemes.remove(friendTgId);
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      final map = {for (final e in _localChatThemes.entries) '${e.key}': e.value.toJson()};
      await prefs.setString(_kLocalChatThemes, jsonEncode(map));
    } catch (_) {}
  }

  Future<KodaChatTheme?> setSharedDmTheme(
    int friendTgId, {
    KodaChatTheme theme = const KodaChatTheme(),
    bool reset = false,
  }) async {
    if (_sessionToken.isEmpty) return null;
    if (reset) await clearLocalChatTheme(friendTgId);
    return api.setSharedDmTheme(
      _sessionToken,
      friendTgId,
      theme: theme,
      reset: reset,
    );
  }

  Future<void> pinQuoteToProfile(KodaTrack track, List<String> lines) async {
    final clean = lines.map((e) => e.trim()).where((s) => s.isNotEmpty).take(4).toList();
    if (clean.isEmpty) return;
    final quote = KodaPinnedQuote(
      lines: clean,
      trackTitle: track.title,
      trackArtist: track.artistsDisplay,
      trackCover: track.cover,
    );
    final base = _profile ?? const KodaUserProfile(id: 0, displayName: 'Слушатель KODA');
    _profile = base.copyWith(pinnedQuote: quote);
    _profileDirty = true;
    notifyListeners();
    await _persistLocalState();
    if (_sessionToken.isNotEmpty) {
      final savedRemote = await api.saveProfile(_sessionToken, _profile!);
      if (savedRemote) _profileDirty = false;
    }
    showToast('Цитата закреплена в профиле');
  }

  Future<void> clearPinnedQuote() async {
    final base = _profile;
    if (base == null) return;
    _profile = base.copyWith(clearPinnedQuote: true);
    _profileDirty = true;
    notifyListeners();
    await _persistLocalState();
    if (_sessionToken.isNotEmpty) {
      final savedRemote = await api.saveProfile(_sessionToken, _profile!);
      if (savedRemote) _profileDirty = false;
    }
    showToast('Цитата убрана из профиля');
  }

  Future<({String? url, String? error})> uploadChatMedia({
    required String kind,
    required String base64Data,
    String ext = '',
  }) =>
      _sessionToken.isEmpty
          ? Future.value((url: null, error: 'Войдите в KODA ID'))
          : api.uploadChatMedia(_sessionToken, kind: kind, base64Data: base64Data, ext: ext);

  Future<List<KodaGifItem>> searchChatMedia({String query = '', bool stickers = false}) =>
      api.searchChatMedia(query: query, stickers: stickers, sessionToken: _sessionToken.isEmpty ? null : _sessionToken);

  Future<List<KodaCustomSticker>> fetchCustomStickers() =>
      _sessionToken.isEmpty ? Future.value(const []) : api.fetchCustomStickers(_sessionToken);

  Future<List<KodaCustomSticker>?> addCustomSticker(String url, {bool isAnimated = false}) =>
      _sessionToken.isEmpty ? Future.value(null) : api.addCustomSticker(_sessionToken, url, isAnimated: isAnimated);

  Future<List<KodaCustomSticker>?> deleteCustomSticker(String id) =>
      _sessionToken.isEmpty ? Future.value(null) : api.deleteCustomSticker(_sessionToken, id);

  /// Telegram-style Voice-to-Text: tries native iOS SFSpeechRecognizer first, falls back to server Whisper,
  /// and saves the transcript onto the message so both users see it permanently!
  Future<({String? text, String? error})> transcribeVoiceMessage(
    String voiceUrl, {
    int? friendTgId,
    String? msgId,
    bool isCommunity = false,
  }) async {
    String? text;
    String? err;
    final native = await KodaSecureStorage.transcribeVoiceUrl(voiceUrl);
    if (!native.unsupported) {
      text = native.text;
      err = native.error;
    } else {
      final remote = await api.transcribeVoiceRemote(voiceUrl, sessionToken: _sessionToken.isEmpty ? null : _sessionToken);
      text = remote.text;
      err = remote.error;
    }
    if (text != null && text.isNotEmpty && _sessionToken.isNotEmpty && msgId != null && msgId.isNotEmpty) {
      if (isCommunity) {
        unawaited(api.saveCommunityTranscript(_sessionToken, msgId, text));
      } else if (friendTgId != null && friendTgId > 0) {
        unawaited(api.saveDmTranscript(_sessionToken, friendTgId, msgId, text));
      }
    }
    return (text: text, error: err);
  }

  Future<List<KodaChatMessage>?> sendCommunityChat({
    required String text,
    KodaTrack? track,
    String stickerUrl = '',
    String gifUrl = '',
    String imageUrl = '',
    String voiceUrl = '',
    int voiceDuration = 0,
    String replyToSender = '',
    String replyToText = '',
  }) =>
      api.sendCommunityChat(
        _sessionToken,
        text: text,
        track: track,
        stickerUrl: stickerUrl,
        gifUrl: gifUrl,
        imageUrl: imageUrl,
        voiceUrl: voiceUrl,
        voiceDuration: voiceDuration,
        replyToSender: replyToSender,
        replyToText: replyToText,
      );
  Future<List<KodaChatMessage>?> toggleCommunityReaction(String msgId, String reaction) =>
      api.toggleCommunityReaction(_sessionToken, msgId, reaction);
  Future<List<KodaChatMessage>?> deleteCommunityChat(String id) => api.deleteCommunityChat(_sessionToken, id);
  Future<List<KodaDmThread>> fetchDmThreads() => _sessionToken.isEmpty ? Future.value(const []) : api.fetchDmThreads(_sessionToken);
  Future<({List<KodaChatMessage> messages, KodaChatTheme? sharedTheme})> fetchDmBundle(int friendTgId) =>
      _sessionToken.isEmpty
          ? Future.value((messages: const <KodaChatMessage>[], sharedTheme: null))
          : api.fetchDmBundle(_sessionToken, friendTgId);
  Future<List<KodaChatMessage>> fetchDmMessages(int friendTgId) =>
      _sessionToken.isEmpty ? Future.value(const []) : api.fetchDmMessages(_sessionToken, friendTgId);
  Future<List<KodaChatMessage>?> toggleDmReaction(int friendTgId, String msgId, String reaction) =>
      api.toggleDmReaction(_sessionToken, friendTgId, msgId, reaction);
  Future<List<KodaChatMessage>?> sendDmMessage(
    int friendTgId, {
    required String text,
    KodaTrack? track,
    String stickerUrl = '',
    String gifUrl = '',
    String imageUrl = '',
    String voiceUrl = '',
    int voiceDuration = 0,
    String replyToSender = '',
    String replyToText = '',
  }) =>
      api.sendDmMessage(
        _sessionToken,
        friendTgId,
        text: text,
        track: track,
        stickerUrl: stickerUrl,
        gifUrl: gifUrl,
        imageUrl: imageUrl,
        voiceUrl: voiceUrl,
        voiceDuration: voiceDuration,
        replyToSender: replyToSender,
        replyToText: replyToText,
      );
  Future<List<KodaChatMessage>?> deleteDmMessage(int friendTgId, String msgId) =>
      api.deleteDmMessage(_sessionToken, friendTgId, msgId);
  Future<KodaPlaylist?> fetchSharedPlaylist(String id) =>
      api.fetchSharedPlaylist(id, sessionToken: _sessionToken.isEmpty ? null : _sessionToken);
  Future<({String authorName, List<KodaTrack> tracks})?> fetchSharedLikes(int targetId) =>
      api.fetchSharedLikes(targetId, sessionToken: _sessionToken.isEmpty ? null : _sessionToken);

  Future<Map<String, dynamic>?> fetchAdminDashboard() => api.fetchAdminDashboard(_sessionToken);
  Future<void> adminSetMaintenance({required bool maintenance, required String title, required String message, required String eta, required bool autoApproveTracks}) async {
    await api.adminSetMaintenance(_sessionToken, maintenance: maintenance, title: title, message: message, eta: eta, autoApproveTracks: autoApproveTracks);
    showToast('Параметры сохранены');
  }
  Future<void> adminReviewArtist(int tgId, String decision) => api.adminReviewArtist(_sessionToken, tgId, decision);
  Future<void> adminReviewTrack(String id, String decision) => api.adminReviewTrack(_sessionToken, id, decision);

  String exportBackupJson() => const JsonEncoder.withIndent('  ').convert({
        'app': 'KODA Music',
        'version': '6.7.0',
        'exported_at': DateTime.now().toIso8601String(),
        'likes': _likes.map((t) => t.toJson()).toList(),
        'playlists': _playlists.map((p) => p.toJson()).toList(),
        'favorite_artists': _favoriteArtists.map((a) => a.toJson()).toList(),
        'starter_artists': _starterArtists,
        'settings': _settings.toJson(),
      });

  Future<bool> importBackupJson(String raw) async {
    try {
      final d = jsonDecode(raw.trim());
      if (d is! Map) return false;
      int cnt = 0;
      if (d['likes'] is List) {
        final seen = _likes.map((t) => t.trackKey).toSet();
        for (final item in (d['likes'] as List).reversed) {
          if (item is Map) {
            final t = KodaTrack.fromJson(Map<String, dynamic>.from(item));
            if (seen.add(t.trackKey)) {
              _likes.insert(0, t);
              cnt++;
            }
          }
        }
      }
      if (d['playlists'] is List) {
        final seenP = _playlists.map((p) => p.id).toSet();
        for (final item in d['playlists'] as List) {
          if (item is Map) {
            final pl = KodaPlaylist.fromJson(Map<String, dynamic>.from(item));
            if (seenP.add(pl.id)) _playlists.insert(0, pl);
          }
        }
      }
      await _persistLocalState();
      notifyListeners();
      showToast('Восстановлено треков: $cnt');
      return true;
    } catch (_) {
      showToast('Неверный формат JSON');
      return false;
    }
  }

  Future<void> checkForUpdates({bool manual = false}) async {
    if (_checkingUpdate) return;
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (!manual && (nowMs - _lastUpdateCheckMs) < 12 * 60 * 60 * 1000) return;
    _checkingUpdate = true;
    if (manual) notifyListeners();
    try {
      final upd = await api.checkAppUpdate(appVersion);
      _lastUpdateCheckMs = DateTime.now().millisecondsSinceEpoch;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_kLastUpdateCheckMs, _lastUpdateCheckMs);
      _availableUpdate = upd;
      if (manual) {
        if (upd != null) {
          _dismissedUpdateTag = '';
          await prefs.remove(_kDismissedUpdateTag);
          showToast('Доступна KODA ${upd.version}');
        } else {
          showToast('Установлена актуальная версия ($appVersion)');
        }
      }
    } catch (_) {
      if (manual) showToast('Не удалось проверить обновления');
    } finally {
      _checkingUpdate = false;
      notifyListeners();
    }
  }

  Future<void> dismissAvailableUpdate() async {
    final upd = _availableUpdate;
    if (upd == null) return;
    _dismissedUpdateTag = upd.tag;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_kDismissedUpdateTag, upd.tag);
    } catch (_) {}
  }

  Future<void> openUpdateDownload() async {
    final upd = _availableUpdate;
    if (upd == null) return;
    hapticLight();
    final uri = KodaGateway.safeExternalUri(upd.downloadUrl) ?? KodaGateway.safeExternalUri(upd.releaseUrl);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  // ==================== BLEND & JAM (SHARED LISTENING WITH FRIENDS) ====================
  Future<void> savePlaylistToLibrary(KodaPlaylist pl) async {
    hapticMedium();
    _playlists.removeWhere((p) => p.id == pl.id);
    _playlists.insert(0, pl);
    notifyListeners();
    await _persistLocalState();
    if (_sessionToken.isNotEmpty) {
      unawaited(api.savePlaylist(_sessionToken, pl));
    }
    showToast('Сохранено в «Мои плейлисты»');
  }

  Future<KodaPlaylist> createBlendWithFriend(KodaFriendProfile fp, {bool saveImmediately = false}) async {
    hapticMedium();
    final myPool = <KodaTrack>[..._likes.take(20), ...recentTracks.take(12)];
    final friendPool = <KodaTrack>[...fp.recentLikes.take(20)];
    for (final pl in fp.playlists.take(2)) {
      friendPool.addAll(pl.tracks.take(8));
    }

    if (friendPool.length < 8 && fp.favoriteArtists.isNotEmpty) {
      final seeds = fp.favoriteArtists.take(3).map((a) => a.name).toList();
      final fetched = await api.fetchCollectionTracks(seeds);
      friendPool.addAll(fetched);
    }
    if (myPool.length < 8 && _favoriteArtists.isNotEmpty) {
      final seeds = _favoriteArtists.take(3).map((a) => a.name).toList();
      final fetched = await api.fetchCollectionTracks(seeds);
      myPool.addAll(fetched);
    }

    final blended = <KodaTrack>[];
    final seen = <String>{};
    final maxLen = max(myPool.length, friendPool.length);
    for (int i = 0; i < maxLen && blended.length < 28; i++) {
      if (i < myPool.length && seen.add(myPool[i].trackKey)) blended.add(myPool[i]);
      if (i < friendPool.length && seen.add(friendPool[i].trackKey)) blended.add(friendPool[i]);
    }
    if (blended.isEmpty && _waveTracks.isNotEmpty) {
      blended.addAll(_waveTracks.take(18));
    }

    final friendFirst = fp.friend.displayName.trim().split(' ').first;
    final blendId = 'blend_${fp.friend.tgId}';
    final cover = blended.isEmpty
        ? ''
        : blended.firstWhere((t) => t.cover.startsWith('http'), orElse: () => blended.first).cover;
    final pl = KodaPlaylist(
      id: blendId,
      title: 'Blend · Вы и $friendFirst',
      source: 'Blend',
      cover: cover,
      tracks: blended,
      isPublic: true,
    );
    if (saveImmediately) {
      await savePlaylistToLibrary(pl);
    } else {
      showToast('Blend собран (${blended.length} треков)');
    }
    return pl;
  }

  Future<({KodaJamRoom? room, String? error})> startJam({
    String? title,
    bool isPublic = false,
    int maxMembers = 8,
  }) async {
    if (_sessionToken.isEmpty) {
      return (room: null, error: 'Войдите в KODA ID для запуска Jam');
    }
    hapticMedium();
    final cur = currentTrack;
    final qSlice = _queue.isNotEmpty
        ? _queue.skip((_queueIndex - 1).clamp(0, _queue.length)).take(20).toList()
        : (cur != null ? [cur] : const <KodaTrack>[]);
    final int relIdx = cur != null ? qSlice.indexWhere((t) => t.trackKey == cur.trackKey).clamp(0, max<int>(0, qSlice.length - 1)).toInt() : 0;
    final res = await api.jamCreate(
      _sessionToken,
      title: title,
      isPublic: isPublic,
      maxMembers: maxMembers,
      track: cur,
      queue: qSlice,
      queueIndex: relIdx,
      positionSec: positionNotifier.value.inSeconds,
      isPlaying: _isPlaying,
    );
    if (res.room != null) {
      _activeJam = res.room;
      _jamLastAppliedRev = res.room!.rev;
      _jamLastReactionId = res.room!.lastReaction?.id ?? '';
      _startJamPolling();
      notifyListeners();
      showToast('Эфир Jam запущен · Код ${res.room!.code}');
    }
    return res;
  }

  Future<void> setJamPublic(bool isPublic) async {
    final jam = _activeJam;
    if (jam == null || _sessionToken.isEmpty || !isJamHost) return;
    hapticSelection();
    final updated = await api.jamTogglePublic(_sessionToken, jam.code, isPublic);
    if (updated != null && _activeJam?.code == jam.code) {
      _activeJam = updated;
      notifyListeners();
      showToast(isPublic ? 'Эфир виден в Сообществе' : 'Эфир скрыт — вход только по коду');
    }
  }

  Future<void> sendJamReaction({String colorHex = '#C5FB06', String lyricLine = ''}) async {
    final jam = _activeJam;
    if (jam == null || _sessionToken.isEmpty) return;
    hapticLight();
    final updated = await api.jamReact(_sessionToken, code: jam.code, colorHex: colorHex, lyricLine: lyricLine);
    if (updated != null && _activeJam?.code == jam.code) {
      _activeJam = updated;
      final rx = updated.lastReaction;
      if (rx != null && rx.id.isNotEmpty) {
        _jamLastReactionId = rx.id;
        jamReactionNotifier.value = rx;
      }
      notifyListeners();
    }
  }

  Future<({KodaJamRoom? room, String? error})> joinJam({String? code, int? hostTgId}) async {
    if (_sessionToken.isEmpty) {
      return (room: null, error: 'Войдите в KODA ID для подключения к Jam');
    }
    hapticMedium();
    final res = await api.jamJoin(_sessionToken, code: code, hostTgId: hostTgId);
    if (res.room != null) {
      _activeJam = res.room;
      _jamLastAppliedRev = 0;
      _startJamPolling();
      await _applyRemoteJamState(res.room!);
      notifyListeners();
      showToast('Подключено к Jam · ${res.room!.hostName}');
    }
    return res;
  }

  Future<void> leaveJam() async {
    final jam = _activeJam;
    _jamPollTimer?.cancel();
    _jamPollTimer = null;
    _activeJam = null;
    _jamLastAppliedRev = 0;
    notifyListeners();
    if (jam != null && _sessionToken.isNotEmpty) {
      unawaited(api.jamLeave(_sessionToken, jam.code));
      showToast('Вы вышли из Jam');
    }
  }

  void _startJamPolling() {
    _jamPollTimer?.cancel();
    _jamPollTimer = Timer.periodic(const Duration(milliseconds: 1800), (_) {
      unawaited(_pollJamOnce());
    });
  }

  Future<void> _pushJamUpdate({int? positionOverrideSec}) async {
    final jam = _activeJam;
    if (jam == null || _sessionToken.isEmpty || _applyingRemoteJam) return;
    final cur = currentTrack;
    final start = (_queueIndex - 1).clamp(0, _queue.length);
    final slice = _queue.skip(start).take(20).toList();
    final int relIdx = (_queueIndex - start).clamp(0, max<int>(0, slice.length - 1)).toInt();
    final updated = await api.jamSync(
      _sessionToken,
      code: jam.code,
      track: cur,
      queue: slice,
      queueIndex: relIdx,
      positionSec: positionOverrideSec ?? positionNotifier.value.inSeconds,
      isPlaying: _isPlaying,
    );
    if (updated != null && _activeJam?.code == jam.code) {
      _activeJam = updated;
      _jamLastAppliedRev = updated.rev;
      notifyListeners();
    }
  }

  Future<void> _pollJamOnce() async {
    final jam = _activeJam;
    if (jam == null || _sessionToken.isEmpty) return;
    final res = await api.jamState(_sessionToken, jam.code);
    if (res.closed) {
      _jamPollTimer?.cancel();
      _jamPollTimer = null;
      _activeJam = null;
      notifyListeners();
      showToast('Эфир Jam завершён');
      return;
    }
    if (res.room != null && _activeJam?.code == jam.code) {
      _activeJam = res.room;
      final rx = res.room!.lastReaction;
      if (rx != null && rx.id.isNotEmpty && rx.id != _jamLastReactionId) {
        final ageMs = DateTime.now().millisecondsSinceEpoch - rx.ts;
        _jamLastReactionId = rx.id;
        if (ageMs >= -5000 && ageMs < 15000) {
          jamReactionNotifier.value = rx;
          hapticLight();
        }
      }
      if (res.room!.rev > _jamLastAppliedRev) {
        await _applyRemoteJamState(res.room!);
      }
      notifyListeners();
    }
  }

  Future<void> _applyRemoteJamState(KodaJamRoom room) async {
    _jamLastAppliedRev = room.rev;
    final targetTrack = room.track ?? (room.queue.isNotEmpty ? room.queue[room.queueIndex.clamp(0, room.queue.length - 1)] : null);
    if (targetTrack == null) return;
    _applyingRemoteJam = true;
    try {
      final elapsedSinceUpdateSec = room.isPlaying
          ? ((DateTime.now().millisecondsSinceEpoch - room.updatedAtMs) / 1000).round().clamp(0, 12)
          : 0;
      final targetPosSec = (room.positionSec + elapsedSinceUpdateSec).clamp(0, 86400);
      final sameTrack = currentTrack != null && currentTrack!.trackKey == targetTrack.trackKey;

      if (!sameTrack) {
        final list = room.queue.isNotEmpty ? List<KodaTrack>.from(room.queue) : [targetTrack];
        final idx = list.indexWhere((t) => t.trackKey == targetTrack.trackKey);
        _queue = list;
        _queueIndex = idx >= 0 ? idx : 0;
        _playContext = 'Jam · ${room.hostName}';
        await _startCurrentTrack(
          autoPlay: room.isPlaying,
          startAt: Duration(seconds: targetPosSec),
        );
      } else {
        if ((positionNotifier.value.inSeconds - targetPosSec).abs() >= 2) {
          positionNotifier.value = Duration(seconds: targetPosSec);
          await audio.seek(Duration(seconds: targetPosSec));
        }
        if (room.isPlaying && !_isPlaying) {
          await audio.play();
        } else if (!room.isPlaying && _isPlaying) {
          await audio.pause();
        }
      }
    } finally {
      _applyingRemoteJam = false;
    }
  }

  Future<void> logout() async {
    _cloudStateBackupTimer?.cancel();
    _jamPollTimer?.cancel();
    _jamPollTimer = null;
    _activeJam = null;
    _jamLastReactionId = '';
    jamReactionNotifier.value = null;
    _sessionToken = '';
    _profile = null;
    _profileDirty = false;
    _isAdmin = false;
    _linkedGoogle = false;
    _linkedTelegram = false;
    _linkedGoogleEmail = '';
    _remoteHandoff = null;
    _dismissedHandoffTs = 0;
    _friends = [];
    _incomingFriendRequests = [];
    _outgoingFriendRequests = [];
    _notifications = [];
    _likes = [];
    _playlists = [];
    _favoriteArtists = [];
    _history = [];
    _dislikedTracks = [];
    _dislikedArtists = [];
    _shadeWeights.clear();
    _sessionCompleted.clear();
    _sessionSkipped.clear();
    _skipTrackCounts.clear();
    _skipArtistCounts.clear();
    _servedWaveKeys.clear();
    _servedWaveTaKeys.clear();
    _pendingLikeKeys.clear();
    _pendingUnlikeKeys.clear();
    _localChatThemes.clear();
    _syncedAccountToken = '';
    _cloudStateDirty = false;
    _waveTracks = [];
    await _persistLocalState();
    notifyListeners();
    showToast('Вы вышли из аккаунта');
  }
}
