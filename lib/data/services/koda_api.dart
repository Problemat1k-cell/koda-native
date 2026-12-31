import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import '../models/koda_models.dart';
import '../wave/wave_engine_v3.dart';
import 'koda_gateway.dart';
import 'koda_soundcloud_client.dart';
import 'koda_youtube_client.dart';

class KodaAppUpdate {
  final String version;
  final String tag;
  final String notes;
  final String downloadUrl;
  final String releaseUrl;

  const KodaAppUpdate({
    required this.version,
    required this.tag,
    required this.notes,
    required this.downloadUrl,
    required this.releaseUrl,
  });
}

typedef KodaCloudLibraryData = ({
  bool isAdmin,
  bool linkedGoogle,
  bool linkedTelegram,
  String linkedGoogleEmail,
  KodaUserProfile? profile,
  KodaSettings? settings,
  Map<String, dynamic>? cloudState,
  KodaHandoffSnapshot? handoff,
  KodaArtistVerification artistVerification,
  List<KodaArtistRelease> myReleases,
  List<KodaArtistRelease> approvedReleases,
  List<KodaTrack> likes,
  List<KodaPlaylist> playlists,
  List<KodaArtist> favoriteArtists,
  List<KodaPlaylist> communityPlaylists,
  List<KodaFriend> friends,
  List<KodaFriendRequest> incomingFriendRequests,
  List<int> outgoingFriendRequests,
  List<KodaNotificationItem> notifications,
});

class KodaApiClient {
  String get baseUrl => KodaGateway.kodaApiBase;
  final http.Client _http = http.Client();
  final Map<String, ({int ts, KodaSearchResult res})> _searchCache = {};
  late final KodaSoundCloudClient soundcloud = KodaSoundCloudClient(_http);
  late final KodaYouTubeClient youtube = KodaYouTubeClient(_http);

  static final Map<String, String> _coverCache = {};
  static final Map<String, Future<String?>> _coverInFlight = {};
  static final Map<String, KodaLyricsResult> _lyricsCache = {};
  final Map<String, Future<KodaStreamInfo?>> _inFlightStreams = {};
  static final Map<String, List<String>> _lyricsTranslationCache = {};

  static void seedCoverCache(Map<String, String> map) => _coverCache.addAll(map);
  static Map<String, String> exportCoverCache() => Map<String, String>.from(_coverCache);
  static String? cachedCover(String artist, String title) =>
      _coverCache['${artist.trim().toLowerCase()}__${title.trim().toLowerCase()}'];
  static int get cachedCoverCount => _coverCache.values.where((v) => v.startsWith('http')).length;
  static int get cachedLyricsCount => _lyricsCache.length;
  static void clearCoverCache() => _coverCache.clear();
  static void clearLyricsCache() => _lyricsCache.clear();

  Map<String, String> _headers({String? sessionToken}) {
    final h = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      KodaGateway.clientHeaderName: KodaGateway.clientHeaderValue,
    };
    if (sessionToken != null && sessionToken.isNotEmpty) {
      h['X-Telegram-Init-Data'] = 'koda_sess:$sessionToken';
    }
    return h;
  }

  /// Compares two semantic versions (e.g. "5.9.3" vs "v5.10.0").
  /// Returns > 0 if `a > b`, 0 if equal, < 0 if `a < b`.
  static int compareSemver(String a, String b) {
    List<int> parse(String s) {
      final clean = s.trim().toLowerCase().replaceFirst(RegExp(r'^v'), '').split('+').first.split('-').first;
      return clean.split('.').map((p) => int.tryParse(p) ?? 0).toList();
    }
    final pa = parse(a);
    final pb = parse(b);
    final len = pa.length > pb.length ? pa.length : pb.length;
    for (int i = 0; i < len; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }

  /// Checks GitHub Releases for a newer KODA Native version and selects the right platform binary.
  Future<KodaAppUpdate?> checkAppUpdate(String currentVersion) async {
    try {
      final resp = await _http
          .get(
            Uri.parse('https://api.github.com/repos/Problemat1k-cell/koda-native/releases/latest'),
            headers: const {
              'Accept': 'application/vnd.github+json',
              'User-Agent': 'KODA-Music-Native',
            },
          )
          .timeout(const Duration(seconds: 7));
      if (resp.statusCode != 200) return null;
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (d is! Map) return null;
      final tag = (d['tag_name'] ?? '').toString().trim();
      if (tag.isEmpty) return null;
      final ver = tag.replaceFirst(RegExp(r'^[vV]'), '');
      if (compareSemver(ver, currentVersion) <= 0) return null;

      final htmlUrl = (d['html_url'] ?? 'https://github.com/Problemat1k-cell/koda-native/releases/latest').toString();
      String assetUrl = htmlUrl;
      if (d['assets'] is List) {
        final ext = Platform.isIOS ? '.ipa' : (Platform.isAndroid ? '.apk' : (Platform.isWindows ? '.zip' : ''));
        if (ext.isNotEmpty) {
          for (final raw in d['assets'] as List) {
            if (raw is! Map) continue;
            final name = (raw['name'] ?? '').toString().toLowerCase();
            final dl = (raw['browser_download_url'] ?? '').toString();
            if (name.endsWith(ext) && dl.startsWith('https://')) {
              assetUrl = dl;
              break;
            }
          }
        }
      }
      final rawNotes = (d['body'] ?? '').toString().trim();
      final shortNotes = rawNotes.length > 260 ? '${rawNotes.substring(0, 257)}...' : rawNotes;
      return KodaAppUpdate(
        version: ver,
        tag: tag,
        notes: shortNotes,
        downloadUrl: assetUrl,
        releaseUrl: htmlUrl,
      );
    } catch (_) {
      return null;
    }
  }

  Future<void> pingWorker() async {
    try {
      await _http
          .get(Uri.parse('$baseUrl/api/stream?ping=1'), headers: KodaGateway.clientHeaders)
          .timeout(const Duration(seconds: 5));
    } catch (_) {}
  }

  /// Fast startup probe: if VPS replies HTTP 404 to /koda-health (old Caddyfile without gateway routes),
  /// smoothly fall back to direct Vercel for this session so nothing ever breaks!
  Future<void> verifyGatewayOnBoot() async {
    final gw = KodaGateway.configuredGateway;
    if (gw == null) return;
    try {
      final r = await _http
          .get(Uri.parse('$gw/koda-health'), headers: KodaGateway.clientHeaders)
          .timeout(const Duration(milliseconds: 2400));
      if (r.statusCode == 200 && r.body.contains('KODA OK')) {
        KodaGateway.setBootFallbackDirect(false);
      } else if (r.statusCode == 404) {
        KodaGateway.setBootFallbackDirect(true);
      }
    } catch (_) {
      // Keep gateway active on transient timeout so RF users don't lose Zero-VPN mode
    }
  }

  /// Live diagnostic check for Settings -> Прокси (verifies real KODA OK gateway response & ping in ms).
  Future<({bool ok, int latencyMs, String endpoint, String detail})> checkGatewayHealth() async {
    final sw = Stopwatch()..start();
    final gw = KodaGateway.configuredGateway;
    final target = KodaGateway.healthUrl;
    try {
      final r = await _http
          .get(Uri.parse(target), headers: KodaGateway.clientHeaders)
          .timeout(const Duration(seconds: 6));
      sw.stop();
      if (gw != null) {
        if (r.statusCode == 200 && r.body.contains('KODA OK')) {
          KodaGateway.setBootFallbackDirect(false);
          return (ok: true, latencyMs: sw.elapsedMilliseconds, endpoint: gw, detail: 'Работает без VPN · ${sw.elapsedMilliseconds} мс');
        }
        if (r.statusCode == 404) {
          KodaGateway.setBootFallbackDirect(true);
          return (ok: false, latencyMs: sw.elapsedMilliseconds, endpoint: gw, detail: 'Обновите Caddyfile на VPS (код 404)');
        }
        return (ok: false, latencyMs: sw.elapsedMilliseconds, endpoint: gw, detail: 'Ответ сервера: HTTP ${r.statusCode}');
      } else {
        final ok = r.statusCode >= 200 && r.statusCode < 400;
        return (
          ok: ok,
          latencyMs: sw.elapsedMilliseconds,
          endpoint: 'Прямое',
          detail: ok ? 'Прямой доступ · ${sw.elapsedMilliseconds} мс' : 'Нет доступа (HTTP ${r.statusCode})',
        );
      }
    } catch (_) {
      sw.stop();
    }
    return (
      ok: false,
      latencyMs: sw.elapsedMilliseconds,
      endpoint: gw ?? 'Прямое',
      detail: 'Нет ответа (${sw.elapsedMilliseconds} мс) — проверьте сеть или Caddy',
    );
  }

  // ==================== STREAM RESOLVER (SOUNDCLOUD DIRECT + KODA SERVER + АНТИБЛЮР!) ====================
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
    final flightKey = '${track.trackKey}::${uncensored ? 'u' : 'c'}::$quality::${forceCache ? 'fc' : 'st'}';
    if (!refresh && _inFlightStreams.containsKey(flightKey)) {
      return _inFlightStreams[flightKey];
    }
    final fut = _resolveStreamImpl(
      track,
      uncensored: uncensored,
      refresh: refresh,
      forceCache: forceCache,
      quality: quality,
    );
    _inFlightStreams[flightKey] = fut;
    try {
      return await fut;
    } finally {
      if (identical(_inFlightStreams[flightKey], fut)) {
        _inFlightStreams.remove(flightKey);
      }
    }
  }

  Future<KodaStreamInfo?> _resolveStreamImpl(
    KodaTrack track, {
    bool uncensored = true,
    bool refresh = false,
    bool forceCache = false,
    String quality = 'high',
  }) async {

    // Only try direct SoundCloud audio CDN when NOT in Zero-VPN gateway mode (cf-media.sndcdn.com is blocked in RF!)
    if (!KodaGateway.useGateway && !forceCache && uncensored && track.scTranscodingUrl != null && track.scTranscodingUrl!.startsWith('http')) {
      try {
        final scFast = await soundcloud
            .resolveFromTranscodingUrl(
              track.scTranscodingUrl!,
              fallbackDuration: track.duration,
            )
            .timeout(const Duration(milliseconds: 1800));
        if (scFast != null && scFast.url.startsWith('http')) {
          return scFast;
        }
      } catch (_) {}
    }

    if (!KodaGateway.useGateway && !forceCache && track.scId != null && track.scId!.isNotEmpty && uncensored) {
      try {
        final scDirect = await soundcloud
            .resolveStreamUrl(track.scId!)
            .timeout(const Duration(milliseconds: 2500));
        if (scDirect != null && scDirect.url.startsWith('http')) {
          return scDirect;
        }
      } catch (_) {}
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
                'supports_hls': supportsHls && !forceCache && attempt > 0,
                'force_cache': forceCache,
                'refresh': refresh || attempt > 0,
                'priority': true,
                'uncensored': uncensored,
                'quality': quality,
                'preferred_provider': track.provider,
                if (track.ytId != null && track.ytId!.isNotEmpty) 'yt_id': track.ytId,
                if (track.vkId != null && track.vkId!.isNotEmpty) 'vk_id': track.vkId,
              }),
            )
            .timeout(Duration(seconds: forceCache ? 22 : (attempt == 0 ? 6 : 7)));

        if (resp.statusCode == 200) {
          final data = jsonDecode(utf8.decode(resp.bodyBytes));
          if (data is Map && data['url'] != null && data['url'].toString().isNotEmpty) {
            final finalUrl = KodaGateway.rewriteStreamUrl(data['url'].toString());
            return KodaStreamInfo(
              url: finalUrl,
              permanent: data['permanent'] == true || finalUrl.contains('/audio/'),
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

  // ==================== MULTI-PROVIDER WAVE 4.0 HARVESTER (DOTIFY MULTI-SEED CHAINING!) ====================
  Future<({WaveCandidatePool pool, bool networkError})> harvestWaveCandidates({
    required KodaWaveConfig config,
    required List<String> seedArtists,
    List<KodaTrack> seedTracks = const [],
    required List<String> likedYmIds,
    required List<String> likedQueries,
    required List<KodaTrack> sessionSeeds,
    required List<KodaTrack> comfortLikes,
    required List<String> dislikedArtists,
    required List<String> excludeKeys,
    double? langRatioRu,
  }) async {
    final pool = WaveCandidatePool();
    final src = config.source;
    final useYandex = src == KodaWaveSource.hybrid || src == KodaWaveSource.yandex;
    final useVk = src == KodaWaveSource.hybrid || src == KodaWaveSource.vk;
    final useYt = src == KodaWaveSource.hybrid || src == KodaWaveSource.youtube;
    final useSc = src == KodaWaveSource.hybrid || src == KodaWaveSource.soundcloud;
    final useDz = src == KodaWaveSource.hybrid || src == KodaWaveSource.deezer;

    final effectiveSeeds = seedArtists.isNotEmpty
        ? seedArtists
        : const ['Kai Angel', 'madk1d', 'CUPSIZE', 'Скриптонит', 'SALUKI', 'The Weeknd'];

    // Pick up to 5 DIVERSE seed tracks (each from a DIFFERENT artist!) for Dotify-style related chaining
    final diverseSeedTracks = <KodaTrack>[];
    final seenSeedArts = <String>{};
    for (final t in [...sessionSeeds, ...seedTracks, ...comfortLikes]) {
      final aid = KodaTrack.normalizeSearchText(t.primaryArtist);
      if (aid.isNotEmpty && seenSeedArts.add(aid)) {
        diverseSeedTracks.add(t);
        if (diverseSeedTracks.length >= 5) break;
      }
    }

    final futures = <Future<void>>[];
    bool ymNetErr = false;

    // 1. YANDEX WAVE (Primary RU + Global similar pool)
    if (useYandex) {
      futures.add(() async {
        final r = await fetchServerWaveCandidates(
          config: config,
          mode: config.mode == KodaWaveMode.favorites ? 'likes' : 'wave',
          seedArtists: effectiveSeeds,
          likedYmIds: likedYmIds,
          likedQueries: likedQueries,
          dislikedArtists: dislikedArtists,
          langRatioRu: langRatioRu,
          excludeKeys: excludeKeys,
          limit: 36,
        );
        ymNetErr = r.networkError;
        final seedLow = effectiveSeeds.map((e) => e.toLowerCase()).toSet();
        for (final t in r.tracks) {
          final isCore = seedLow.contains(t.primaryArtist.toLowerCase());
          pool.insert(t, isCore ? WaveCandidateOrigin.core : WaveCandidateOrigin.related);
        }
      }());
    }

    // 2. SOUNDCLOUD v2 MULTI-SEED RELATED CHAINING (Exact Dotify mechanics!)
    // Instead of chaining off 1 uploader, chains `/tracks/{id}/related` off 3–4 DIFFERENT liked/seed artists!
    if (useSc) {
      futures.add(() async {
        final cid = await soundcloud.ensureClientId();
        if (cid == null) return;

        // A) Direct `/tracks/{id}/related` from up to 3 existing SoundCloud seed tracks
        final directScSeeds = diverseSeedTracks.where((t) => t.scId != null && t.scId!.isNotEmpty).take(3).toList();
        final directRelFutures = directScSeeds.map((s) => soundcloud.fetchRelated(s.scId!, limit: 18));

        // B) For non-SC liked tracks / seed artists, resolve 1 clean SC track per DIFFERENT artist -> chain `/related`!
        final targetChains = src == KodaWaveSource.soundcloud ? 4 : 3;
        final queriesToResolve = <String>[];
        for (final st in diverseSeedTracks) {
          if (st.scId == null || st.scId!.isEmpty) {
            queriesToResolve.add('${st.primaryArtist} ${KodaTrack.cleanTitle(st.title)}');
          }
          if (queriesToResolve.length >= targetChains) break;
        }
        for (final a in effectiveSeeds) {
          if (queriesToResolve.length >= targetChains) break;
          if (!queriesToResolve.any((q) => q.toLowerCase().startsWith(a.toLowerCase()))) {
            queriesToResolve.add(a);
          }
        }

        final searchResults = await Future.wait(
          queriesToResolve.take(targetChains).map((q) => soundcloud.searchTracks(q, limit: 5)),
        );

        final chainIds = <String>{};
        for (final batch in searchResults) {
          // Take at most 2 tracks per search into Core so one uploader NEVER floods the pool!
          pool.extend(batch.take(2), WaveCandidateOrigin.core, maxPerOrigin: 12);
          for (final t in batch) {
            if (t.scId != null && t.scId!.isNotEmpty && chainIds.add(t.scId!)) {
              break; // 1 unique SC track ID per distinct artist!
            }
          }
        }

        // Pull `/tracks/{id}/related` from ALL resolved seed IDs in parallel (up to 4 chains = 60+ diverse artists!)
        final allRelBatches = await Future.wait([
          ...directRelFutures,
          ...chainIds.take(targetChains).map((id) => soundcloud.fetchRelated(id, limit: 18)),
        ]);

        for (int i = 0; i < allRelBatches.length; i++) {
          final isSess = i < directScSeeds.length;
          pool.extend(
            allRelBatches[i],
            isSess ? WaveCandidateOrigin.sessionAdapt : WaveCandidateOrigin.related,
            maxPerOrigin: 30,
          );
        }

        final discTracks = await soundcloud.searchTracks(_discoveryQueryFor(config, langRatioRu: langRatioRu), limit: 14);
        pool.extend(discTracks, WaveCandidateOrigin.discovery, maxPerOrigin: 18);
      }());
    }

    // 3. VK MUSIC HARVEST (Diverse multi-artist seeds)
    if (useVk) {
      futures.add(() async {
        final vkSeeds = effectiveSeeds.take(src == KodaWaveSource.vk ? 5 : 2).toList();
        final batches = await Future.wait(vkSeeds.map((a) => searchVkTracks(a, limit: 6)));
        for (final b in batches) {
          pool.extend(b.take(3), WaveCandidateOrigin.core, maxPerOrigin: 15);
          pool.extend(b.skip(3).take(3), WaveCandidateOrigin.related, maxPerOrigin: 15);
        }
        if (src == KodaWaveSource.vk) {
          final discVk = await searchVkTracks(_discoveryQueryFor(config, langRatioRu: langRatioRu), limit: 14);
          pool.extend(discVk, WaveCandidateOrigin.discovery, maxPerOrigin: 16);
        }
      }());
    }

    // 4. YOUTUBE MUSIC HARVEST (Multi-seed `relatedStreams` chaining)
    if (useYt) {
      futures.add(() async {
        final ytDirect = diverseSeedTracks.where((t) => t.ytId != null && t.ytId!.isNotEmpty).take(2).toList();
        for (final s in ytDirect) {
          final rel = await youtube.fetchRelated(s.ytId!, limit: 14);
          pool.extend(rel, WaveCandidateOrigin.sessionAdapt, maxPerOrigin: 18);
        }
        final ytArtists = effectiveSeeds.take(src == KodaWaveSource.youtube ? 3 : 2).toList();
        final ytBatches = await Future.wait(ytArtists.map((a) => youtube.searchTracks(a, limit: 5)));
        final ytChainIds = <String>[];
        for (final b in ytBatches) {
          pool.extend(b.take(2), WaveCandidateOrigin.core, maxPerOrigin: 10);
          if (b.isNotEmpty && b.first.ytId != null) ytChainIds.add(b.first.ytId!);
        }
        if (ytChainIds.isNotEmpty) {
          final rels = await Future.wait(ytChainIds.take(2).map((id) => youtube.fetchRelated(id, limit: 14)));
          for (final r in rels) {
            pool.extend(r, WaveCandidateOrigin.related, maxPerOrigin: 18);
          }
        }
        if (src == KodaWaveSource.youtube) {
          final discYt = await youtube.searchTracks(_discoveryQueryFor(config, langRatioRu: langRatioRu), limit: 14);
          pool.extend(discYt, WaveCandidateOrigin.discovery, maxPerOrigin: 16);
        }
      }());
    }

    // 5. DEEZER RELATED + APPLE ITUNES DISCOVERY
    if (useDz) {
      futures.add(() async {
        final dzArtists = effectiveSeeds.take(src == KodaWaveSource.deezer ? 4 : 2).toList();
        final relBatches = await Future.wait(dzArtists.map((a) => fetchDeezerRelatedTracksByArtist(a, limit: 10)));
        for (final b in relBatches) {
          pool.extend(b, WaveCandidateOrigin.discovery, maxPerOrigin: 18);
        }
        final itDisc = await searchItunesTracks(_discoveryQueryFor(config, langRatioRu: langRatioRu), limit: 12);
        pool.extend(itDisc, WaveCandidateOrigin.discovery, maxPerOrigin: 16);
      }());
    }

    await Future.wait(futures);

    // 6. COMFORT / FAVORITES BUCKET (strictly excluding disliked artists & excluded keys!)
    if (comfortLikes.isNotEmpty) {
      final badArts = dislikedArtists.map((a) => KodaTrack.normalizeSearchText(a)).where((s) => s.isNotEmpty).toSet();
      final badKeys = excludeKeys.toSet();
      final cleanLikes = comfortLikes.where((t) {
        if (badKeys.contains(t.trackKey)) return false;
        if (badArts.contains(KodaTrack.normalizeSearchText(t.primaryArtist))) return false;
        return true;
      }).take(40);
      pool.extend(cleanLikes, WaveCandidateOrigin.favorites, maxPerOrigin: 40);
    }

    // 7. SAFETY BACKFILL ONLY IF POOL IS STILL SPARSE
    if (pool.length < 22) {
      final fbSeeds = List<String>.of(effectiveSeeds)..shuffle();
      final fb = await fetchCollectionTracks(fbSeeds.take(6).toList());
      pool.extend(fb, WaveCandidateOrigin.backfill, maxPerOrigin: 36);
    }

    return (pool: pool, networkError: ymNetErr && pool.length == 0);
  }

  String _discoveryQueryFor(KodaWaveConfig cfg, {double? langRatioRu}) {
    final preferEn = (cfg.languageRotation.length == 1 && cfg.languageRotation.first == 'en') ||
        (cfg.languageRotation.isEmpty && langRatioRu != null && langRatioRu < 0.30);
    if (cfg.genres.isNotEmpty) return '${cfg.genres.first} music';
    return switch (cfg.scenario) {
      KodaWaveScenario.night => preferEn ? 'night drive underground' : 'ночной вайб рэп андерграунд',
      KodaWaveScenario.drive => preferEn ? 'phonk bass drive' : 'фонк трэп в машину',
      KodaWaveScenario.work => 'lofi ambient focus',
      KodaWaveScenario.gym => preferEn ? 'phonk trap workout' : 'жёсткий трэп фонк тренировка',
      KodaWaveScenario.sad => preferEn ? 'sad indie alternative' : 'грустный инди рок альтернатива',
      KodaWaveScenario.party => preferEn ? 'club electronic house' : 'клубный электро хаус',
      KodaWaveScenario.chill => preferEn ? 'chill rnb soul' : 'чилл rnb атмосфера',
      KodaWaveScenario.auto => preferEn ? 'new underground trap' : 'новинки андерграунд рэп',
    };
  }

  Future<({List<KodaTrack> tracks, bool networkError})> fetchServerWaveCandidates({
    required KodaWaveConfig config,
    String mode = 'wave',
    List<String> seedArtists = const [],
    List<String> likedYmIds = const [],
    List<String> likedQueries = const [],
    List<String> dislikedArtists = const [],
    double? langRatioRu,
    List<String> excludeKeys = const [],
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
              'limit': limit,
            }),
          )
          .timeout(const Duration(seconds: 12));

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

  /// «Вкус по треку» (Multi-provider Track Radio: SoundCloud Related + Yandex Similar + Deezer Related!)
  Future<List<KodaTrack>> fetchSeedTrackCandidates(KodaTrack seed) async {
    final res = await Future.wait([
      if (seed.scId != null && seed.scId!.isNotEmpty)
        soundcloud.fetchRelated(seed.scId!, limit: 22)
      else
        soundcloud.searchTracks('${seed.primaryArtist} ${KodaTrack.cleanTitle(seed.title)}', limit: 6).then((found) async {
          if (found.isNotEmpty && found.first.scId != null) {
            return soundcloud.fetchRelated(found.first.scId!, limit: 18);
          }
          return const <KodaTrack>[];
        }),
      fetchServerWaveCandidates(
        config: const KodaWaveConfig(mode: KodaWaveMode.radio, novelty: 0.45),
        seedArtists: [seed.primaryArtist, ...seed.artists],
        likedYmIds: [if (seed.ymId != null && seed.ymId!.isNotEmpty) seed.ymId!],
        likedQueries: ['${seed.primaryArtist} - ${KodaTrack.cleanTitle(seed.title)}'],
        excludeKeys: [seed.trackKey],
        limit: 22,
      ).then((r) => r.tracks),
      fetchDeezerRelatedTracksByArtist(seed.primaryArtist, limit: 10),
    ]);

    final out = <KodaTrack>[];
    final seen = <String>{seed.trackKey};
    for (final batch in res) {
      for (final t in batch) {
        if (seen.add(t.trackKey)) out.add(t);
      }
    }
    return out;
  }

  // ==================== MULTI-PROVIDER SEARCH (ALL / SOUNDCLOUD / YANDEX / APPLE / DEEZER) ====================
  Future<KodaSearchResult> search(String query, {KodaSearchProvider provider = KodaSearchProvider.auto}) async {
    final q = query.trim();
    if (q.isEmpty) return const KodaSearchResult();
    final cacheKey = '${provider.name}::${q.toLowerCase()}';
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final cached = _searchCache[cacheKey];
    if (cached != null && (nowMs - cached.ts) < 5 * 60 * 1000) {
      return cached.res;
    }

    if (provider == KodaSearchProvider.vk) {
      final list = await searchVkTracks(q, limit: 25);
      return KodaSearchResult(tracks: list);
    }
    if (provider == KodaSearchProvider.youtube) {
      final list = await youtube.searchTracks(q, limit: 25);
      return KodaSearchResult(tracks: list);
    }
    if (provider == KodaSearchProvider.soundcloud) {
      final res = await Future.wait([
        soundcloud.searchTracks(q, limit: 25).catchError((_) => const <KodaTrack>[]),
        soundcloud.searchUsers(q, limit: 10).catchError((_) => const <KodaArtist>[]),
        soundcloud.searchAlbums(q, limit: 10).catchError((_) => const <KodaAlbum>[]),
        soundcloud.searchPlaylists(q, limit: 12).catchError((_) => const <KodaSearchPlaylist>[]),
      ]);
      return KodaSearchResult(
        tracks: res[0] as List<KodaTrack>,
        artists: res[1] as List<KodaArtist>,
        albums: res[2] as List<KodaAlbum>,
        playlists: res[3] as List<KodaSearchPlaylist>,
      );
    }
    if (provider == KodaSearchProvider.itunes) {
      final list = await searchItunesTracks(q, limit: 22);
      return KodaSearchResult(tracks: list);
    }
    if (provider == KodaSearchProvider.deezer) {
      final res = await Future.wait([
        searchDeezerTracks(q, limit: 22).catchError((_) => const <KodaTrack>[]),
        searchDeezerPlaylists(q, limit: 10).catchError((_) => const <KodaSearchPlaylist>[]),
      ]);
      return KodaSearchResult(
        tracks: res[0] as List<KodaTrack>,
        playlists: res[1] as List<KodaSearchPlaylist>,
      );
    }

    final tracks = <KodaTrack>[];
    final seenT = <String>{};
    final artists = <KodaArtist>[];
    final seenA = <String>{};
    final albums = <KodaAlbum>[];
    final seenAlb = <String>{};
    String altQ = '';

    // Turbo Parallel Search: strict per-provider timeouts so no slow provider stalls results!
    final ymFut = _http
        .post(Uri.parse('$baseUrl/api/import'), headers: _headers(), body: jsonEncode({'action': 'smart_search', 'query': q}))
        .timeout(const Duration(milliseconds: 3800))
        .then((r) => r.statusCode == 200 ? jsonDecode(utf8.decode(r.bodyBytes)) : null)
        .catchError((_) => null);

    final scFut = provider == KodaSearchProvider.auto
        ? soundcloud.searchTracks(q, limit: 8).timeout(const Duration(milliseconds: 2600), onTimeout: () => const <KodaTrack>[]).catchError((_) => const <KodaTrack>[])
        : Future.value(const <KodaTrack>[]);
    final ytFut = provider == KodaSearchProvider.auto
        ? youtube.searchTracks(q, limit: 8).timeout(const Duration(milliseconds: 2600), onTimeout: () => const <KodaTrack>[]).catchError((_) => const <KodaTrack>[])
        : Future.value(const <KodaTrack>[]);
    final vkFut = provider == KodaSearchProvider.auto
        ? searchVkTracks(q, limit: 8, allowFallback: false).timeout(const Duration(milliseconds: 2800), onTimeout: () => const <KodaTrack>[]).catchError((_) => const <KodaTrack>[])
        : Future.value(const <KodaTrack>[]);
    final scPlFut = soundcloud.searchPlaylists(q, limit: 8).timeout(const Duration(milliseconds: 2400), onTimeout: () => const <KodaSearchPlaylist>[]).catchError((_) => const <KodaSearchPlaylist>[]);
    final dzPlFut = searchDeezerPlaylists(q, limit: 6).timeout(const Duration(milliseconds: 2400), onTimeout: () => const <KodaSearchPlaylist>[]).catchError((_) => const <KodaSearchPlaylist>[]);

    final results = await Future.wait([ymFut, scFut, ytFut, vkFut, scPlFut, dzPlFut]);
    final ymData = results[0];
    final scTracks = results[1] as List<KodaTrack>;
    final ytTracks = results[2] as List<KodaTrack>;
    final vkTracks = results[3] as List<KodaTrack>;
    final scPlaylists = results[4] as List<KodaSearchPlaylist>;
    final dzPlaylists = results[5] as List<KodaSearchPlaylist>;

    if (ymData is Map && ymData['ok'] == true) {
      if (ymData['altQuery'] != null) altQ = ymData['altQuery'].toString().trim();
      if (ymData['artists'] is List) {
        for (final a in ymData['artists'] as List) {
          if (a is Map && a['name'] != null) {
            final item = KodaArtist.fromJson(Map<String, dynamic>.from(a));
            if (item.name.isNotEmpty && seenA.add(item.name.toLowerCase())) artists.add(item);
          }
        }
      }
      if (ymData['albums'] is List) {
        for (final alb in ymData['albums'] as List) {
          if (alb is Map && alb['title'] != null) {
            final item = KodaAlbum.fromJson(Map<String, dynamic>.from(alb));
            if (item.title.isNotEmpty && seenAlb.add(item.title.toLowerCase())) albums.add(item);
          }
        }
      }
      if (ymData['tracks'] is List) {
        for (final t in ymData['tracks'] as List) {
          if (t is Map) {
            final item = KodaTrack.fromJson(Map<String, dynamic>.from(t));
            if (item.title.isNotEmpty && seenT.add(item.trackKey)) tracks.add(item);
          }
        }
      }
    }

    // Interleave VK, SoundCloud and YouTube tracks so rare underground & uncensored releases always surface!
    final maxExtra = [vkTracks.length, scTracks.length, ytTracks.length].reduce((a, b) => a > b ? a : b);
    for (int i = 0; i < maxExtra; i++) {
      if (i < vkTracks.length && seenT.add(vkTracks[i].trackKey)) tracks.add(vkTracks[i]);
      if (i < scTracks.length && seenT.add(scTracks[i].trackKey)) tracks.add(scTracks[i]);
      if (i < ytTracks.length && seenT.add(ytTracks[i].trackKey)) tracks.add(ytTracks[i]);
    }

    if (provider == KodaSearchProvider.auto && tracks.length < 10) {
      final it = await searchItunesTracks(q, limit: 12);
      for (final t in it) {
        if (seenT.add(t.trackKey)) tracks.add(t);
      }
    }

    final mergedPlaylists = <KodaSearchPlaylist>[];
    final seenPl = <String>{};
    for (final pl in [...scPlaylists, ...dzPlaylists]) {
      final k = '${pl.provider}:${pl.id}';
      if (seenPl.add(k)) mergedPlaylists.add(pl);
    }
    final finalRes = KodaSearchResult(
      tracks: tracks,
      artists: artists,
      albums: albums,
      playlists: mergedPlaylists,
      altQuery: altQ,
    );
    if (tracks.isNotEmpty || artists.isNotEmpty) {
      if (_searchCache.length > 48) _searchCache.remove(_searchCache.keys.first);
      _searchCache[cacheKey] = (ts: DateTime.now().millisecondsSinceEpoch, res: finalRes);
    }
    return finalRes;
  }


  /// VK Music track search via KODA backend (`action: vk_search` / `provider: vk`)
  /// with clean underground RU fallback so VK search never comes back empty.
  Future<List<KodaTrack>> searchVkTracks(String query, {int limit = 20, bool allowFallback = true}) async {
    final q = query.trim();
    if (q.isEmpty) return const [];
    final out = <KodaTrack>[];
    final seen = <String>{};

    // 1. Try KODA Server VK Music search endpoint
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/import'),
            headers: _headers(),
            body: jsonEncode({'action': 'vk_search', 'provider': 'vk', 'query': q, 'limit': limit}),
          )
          .timeout(const Duration(seconds: 7));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['tracks'] is List) {
          for (final item in (d['tracks'] as List).whereType<Map>()) {
            final t = KodaTrack.fromJson(Map<String, dynamic>.from(item)).copyWith(provider: 'vk');
            if (t.title.isNotEmpty && seen.add(t.trackKey)) out.add(t);
          }
        }
      }
    } catch (_) {}

    if (!allowFallback || out.length >= 6) return out.take(limit).toList();

    // 2. Resilient fallback when user explicitly selects VK tab: combine Yandex RU + SoundCloud RU
    final fb = await Future.wait([
      _http
          .post(Uri.parse('$baseUrl/api/import'), headers: _headers(), body: jsonEncode({'action': 'smart_search', 'query': q}))
          .timeout(const Duration(seconds: 6))
          .then((r) => r.statusCode == 200 ? jsonDecode(utf8.decode(r.bodyBytes)) : null)
          .catchError((_) => null),
      soundcloud.searchTracks(q, limit: 12).catchError((_) => const <KodaTrack>[]),
    ]);
    if (fb[0] is Map && (fb[0] as Map)['tracks'] is List) {
      for (final item in ((fb[0] as Map)['tracks'] as List).whereType<Map>()) {
        final t = KodaTrack.fromJson(Map<String, dynamic>.from(item)).copyWith(provider: 'vk');
        if (t.title.isNotEmpty && seen.add(t.trackKey)) out.add(t);
      }
    }
    for (final t in (fb[1] as List<KodaTrack>)) {
      if (seen.add(t.trackKey)) out.add(t.copyWith(provider: 'vk'));
    }
    return out.take(limit).toList();
  }

  Future<List<KodaTrack>> searchItunesTracks(String query, {int limit = 10, String country = 'RU'}) async {
    final qEnc = Uri.encodeQueryComponent(query.trim());
    if (qEnc.isEmpty) return [];
    final bases = <String>[
      'https://itunes.apple.com',
      if (KodaGateway.itunesBase != 'https://itunes.apple.com') KodaGateway.itunesBase,
    ];
    for (final base in bases) {
      try {
        final resp = await _http
            .get(
              Uri.parse('$base/search?term=$qEnc&entity=song&limit=$limit&country=$country'),
              headers: base == 'https://itunes.apple.com' ? null : KodaGateway.clientHeaders,
            )
            .timeout(const Duration(seconds: 6));
        if (resp.statusCode != 200) continue;
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is! Map || d['results'] is! List) continue;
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
      if (out.isNotEmpty) return out;
      } catch (_) {}
    }
    return [];
  }

  Future<List<KodaTrack>> searchDeezerTracks(String query, {int limit = 12}) async {
    try {
      final qEnc = Uri.encodeQueryComponent(query.trim());
      final resp = await _http
          .get(Uri.parse('${KodaGateway.deezerApiBase}/search?q=$qEnc&limit=$limit'), headers: KodaGateway.clientHeaders)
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
            dzId: item['id']?.toString(),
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

  Future<List<KodaTrack>> fetchDeezerRelatedTracksByArtist(String artistName, {int limit = 12}) async {
    try {
      final qEnc = Uri.encodeQueryComponent(artistName.trim());
      final aResp = await _http
          .get(Uri.parse('${KodaGateway.deezerApiBase}/search/artist?q=$qEnc&limit=1'), headers: KodaGateway.clientHeaders)
          .timeout(const Duration(seconds: 5));
      if (aResp.statusCode != 200) return const [];
      final ad = jsonDecode(utf8.decode(aResp.bodyBytes));
      if (ad is! Map || ad['data'] is! List || (ad['data'] as List).isEmpty) return const [];
      final dzId = (ad['data'] as List).first['id']?.toString();
      if (dzId == null || dzId.isEmpty) return const [];

      final rResp = await _http
          .get(Uri.parse('${KodaGateway.deezerApiBase}/artist/$dzId/related?limit=4'), headers: KodaGateway.clientHeaders)
          .timeout(const Duration(seconds: 5));
      if (rResp.statusCode != 200) return const [];
      final rd = jsonDecode(utf8.decode(rResp.bodyBytes));
      if (rd is! Map || rd['data'] is! List) return const [];
      final relIds = (rd['data'] as List).whereType<Map>().map((m) => m['id']?.toString() ?? '').where((s) => s.isNotEmpty).take(3).toList();
      if (relIds.isEmpty) return const [];

      final topLists = await Future.wait(relIds.map((rid) async {
        try {
          final tr = await _http
              .get(Uri.parse('${KodaGateway.deezerApiBase}/artist/$rid/top?limit=4'), headers: KodaGateway.clientHeaders)
              .timeout(const Duration(seconds: 5));
          if (tr.statusCode != 200) return const <KodaTrack>[];
          final td = jsonDecode(utf8.decode(tr.bodyBytes));
          if (td is! Map || td['data'] is! List) return const <KodaTrack>[];
          return (td['data'] as List).whereType<Map>().map((item) {
            final art = item['artist'] is Map ? (item['artist']['name'] ?? '').toString() : '';
            final cov = item['album'] is Map ? (item['album']['cover_big'] ?? item['album']['cover_medium'] ?? '').toString() : '';
            final dur = (item['duration'] is num) ? (item['duration'] as num).round() : 180;
            return KodaTrack(
              id: 'dz_${item['id']}',
              dzId: item['id']?.toString(),
              title: KodaTrack.cleanTitle((item['title'] ?? '').toString()),
              artist: art,
              artists: KodaTrack.splitArtists(art),
              cover: cov,
              duration: dur,
              catalogDuration: dur,
              explicit: item['explicit_lyrics'] == true,
              provider: 'deezer',
            );
          }).where((t) => t.title.isNotEmpty).toList();
        } catch (_) {
          return const <KodaTrack>[];
        }
      }));

      final out = <KodaTrack>[];
      final seen = <String>{};
      for (final b in topLists) {
        for (final t in b) {
          if (seen.add(t.trackKey)) out.add(t);
        }
      }
      return out.take(limit).toList();
    } catch (_) {
      return const [];
    }
  }

  /// Live Apple Music / iTunes Official Top Songs RSS (updated daily with what RU / US really listens to!)
  Future<List<KodaTrack>> _fetchLiveAppleTopSongs(String country, {int limit = 25}) async {
    final cc = country.toLowerCase();
    final appleLimit = limit <= 10 ? 10 : (limit <= 25 ? 25 : 50);
    // 1. Apple Marketing Tools v2 (official Apple Music Most-Played chart — valid limits: 10, 25, 50)
    for (final host in const ['rss.applemarketingtools.com', 'rss.marketingtools.apple.com']) {
      try {
        final resp = await _http
            .get(Uri.parse('https://$host/api/v2/$cc/music/most-played/$appleLimit/songs.json'))
            .timeout(const Duration(seconds: 7));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        final feed = d is Map ? d['feed'] : null;
        final results = feed is Map ? feed['results'] : null;
        if (results is List && results.isNotEmpty) {
          final out = <KodaTrack>[];
          final seen = <String>{};
          for (final item in results) {
            if (item is! Map) continue;
            final title = KodaTrack.cleanTitle((item['name'] ?? '').toString());
            final artist = (item['artistName'] ?? '').toString().trim();
            if (title.isEmpty || artist.isEmpty) continue;
            final rawCov = (item['artworkUrl100'] ?? '').toString();
            final cov = rawCov.startsWith('http')
                ? rawCov.replaceAll(RegExp(r'\d+x\d+bb'), '600x600bb')
                : '';
            String genre = '';
            if (item['genres'] is List && (item['genres'] as List).isNotEmpty) {
              final g0 = (item['genres'] as List).first;
              if (g0 is Map && g0['name'] != null) genre = g0['name'].toString();
            }
            final t = KodaTrack(
              id: 'am_${item['id'] ?? out.length}',
              title: title,
              artist: artist,
              artists: KodaTrack.splitArtists(artist),
              album: (item['collectionName'] ?? '').toString(),
              cover: cov,
              duration: 185,
              genre: genre,
              explicit: (item['contentAdvisoryRating'] ?? '').toString().toLowerCase() == 'explicit',
              provider: 'itunes',
            );
            if (seen.add(t.trackKey)) out.add(t);
          }
          if (out.length >= 6) return out;
        }
      }
      } catch (_) {}
    }

    // 2. Classic iTunes Official RSS Top Songs JSON (direct + Caddy fallback)
    final rssUrls = <String>[
      'https://itunes.apple.com/$cc/rss/topsongs/limit=$limit/json',
      if (KodaGateway.itunesBase != 'https://itunes.apple.com')
        '${KodaGateway.itunesBase}/$cc/rss/topsongs/limit=$limit/json',
    ];
    for (final url in rssUrls) {
      try {
        final resp = await _http
            .get(Uri.parse(url), headers: url.startsWith('https://itunes.apple.com') ? null : KodaGateway.clientHeaders)
            .timeout(const Duration(seconds: 7));
        if (resp.statusCode != 200) continue;
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        final feed = d is Map ? d['feed'] : null;
        final entries = feed is Map ? feed['entry'] : null;
        if (entries is! List || entries.isEmpty) continue;
        final out = <KodaTrack>[];
        final seen = <String>{};
        for (final item in entries) {
          if (item is! Map) continue;
          final title = KodaTrack.cleanTitle(
            item['im:name'] is Map ? (item['im:name']['label'] ?? '').toString() : '',
          );
          final artist = item['im:artist'] is Map ? (item['im:artist']['label'] ?? '').toString().trim() : '';
          if (title.isEmpty || artist.isEmpty) continue;
          String cov = '';
          if (item['im:image'] is List && (item['im:image'] as List).isNotEmpty) {
            final lastImg = (item['im:image'] as List).last;
            if (lastImg is Map && lastImg['label'] != null) {
              cov = lastImg['label'].toString().replaceAll(RegExp(r'\d+x\d+bb'), '600x600bb');
            }
          }
          final album = item['im:collection'] is Map && item['im:collection']['im:name'] is Map
              ? (item['im:collection']['im:name']['label'] ?? '').toString()
              : '';
          final genre = item['category'] is Map && item['category']['attributes'] is Map
              ? (item['category']['attributes']['label'] ?? '').toString()
              : '';
          final rawId = item['id'] is Map && item['id']['attributes'] is Map
              ? (item['id']['attributes']['im:id'] ?? out.length).toString()
              : '${out.length}';
          final t = KodaTrack(
            id: 'it_$rawId',
            title: title,
            artist: artist,
            artists: KodaTrack.splitArtists(artist),
            album: album,
            cover: cov,
            duration: 185,
            genre: genre,
            provider: 'itunes',
          );
          if (seen.add(t.trackKey)) out.add(t);
        }
        if (out.isNotEmpty) return out;
      } catch (_) {}
    }
    return const [];
  }

  /// Live Apple Music Official Top Albums RSS (RU / US)
  Future<List<KodaAlbum>> _fetchLiveAppleTopAlbums(String country, {int limit = 25}) async {
    final cc = country.toLowerCase();
    final appleLimit = limit <= 10 ? 10 : (limit <= 25 ? 25 : 50);
    for (final host in const ['rss.applemarketingtools.com', 'rss.marketingtools.apple.com']) {
      try {
        final resp = await _http
            .get(Uri.parse('https://$host/api/v2/$cc/music/most-played/$appleLimit/albums.json'))
            .timeout(const Duration(seconds: 7));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        final results = (d is Map && d['feed'] is Map) ? d['feed']['results'] : null;
        if (results is List && results.isNotEmpty) {
          final out = <KodaAlbum>[];
          final seen = <String>{};
          for (final item in results) {
            if (item is! Map) continue;
            final title = (item['name'] ?? '').toString().trim();
            final artist = (item['artistName'] ?? '').toString().trim();
            final rawCov = (item['artworkUrl100'] ?? '').toString();
            final cov = rawCov.startsWith('http')
                ? rawCov.replaceAll(RegExp(r'\d+x\d+bb'), '600x600bb')
                : '';
            if (title.isEmpty || artist.isEmpty) continue;
            if (seen.add('${artist.toLowerCase()}::${title.toLowerCase()}')) {
              out.add(KodaAlbum(
                dzId: 'am_alb_${item['id'] ?? out.length}',
                title: title,
                artist: artist,
                cover: cov,
              ));
            }
          }
          if (out.isNotEmpty) return out;
        }
      }
      } catch (_) {}
    }

    try {
      final resp = await _http
          .get(Uri.parse('https://itunes.apple.com/$cc/rss/topalbums/limit=$limit/json'))
          .timeout(const Duration(seconds: 7));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        final entries = (d is Map && d['feed'] is Map) ? d['feed']['entry'] : null;
        if (entries is List) {
          final out = <KodaAlbum>[];
          final seen = <String>{};
          for (final item in entries) {
            if (item is! Map) continue;
            final title = item['im:name'] is Map ? (item['im:name']['label'] ?? '').toString().trim() : '';
            final artist = item['im:artist'] is Map ? (item['im:artist']['label'] ?? '').toString().trim() : '';
            String cov = '';
            if (item['im:image'] is List && (item['im:image'] as List).isNotEmpty) {
              final lastImg = (item['im:image'] as List).last;
              if (lastImg is Map && lastImg['label'] != null) {
                cov = lastImg['label'].toString().replaceAll(RegExp(r'\d+x\d+bb'), '600x600bb');
              }
            }
            if (title.isEmpty || artist.isEmpty) continue;
            if (seen.add('${artist.toLowerCase()}::${title.toLowerCase()}')) {
              out.add(KodaAlbum(
                dzId: 'it_alb_${out.length}',
                title: title,
                artist: artist,
                cover: cov,
              ));
            }
          }
          if (out.isNotEmpty) return out;
        }
      }
    } catch (_) {}
    return const [];
  }

  /// Live Deezer Global Chart via KODA Caddy gateway (tracks + artists + albums)
  Future<({List<KodaTrack> tracks, List<KodaArtist> artists, List<KodaAlbum> albums})> _fetchLiveDeezerGlobalChart() async {
    try {
      final resp = await _http
          .get(Uri.parse('${KodaGateway.deezerApiBase}/chart/0?limit=25'), headers: KodaGateway.clientHeaders)
          .timeout(const Duration(seconds: 7));
      if (resp.statusCode != 200) {
        return (tracks: const <KodaTrack>[], artists: const <KodaArtist>[], albums: const <KodaAlbum>[]);
      }
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (d is! Map) {
        return (tracks: const <KodaTrack>[], artists: const <KodaArtist>[], albums: const <KodaAlbum>[]);
      }

      final tracks = <KodaTrack>[];
      final seenT = <String>{};
      final rawTracks = d['tracks'] is Map ? d['tracks']['data'] : null;
      if (rawTracks is List) {
        for (final item in rawTracks) {
          if (item is! Map || item['title'] == null) continue;
          final art = item['artist'] is Map ? (item['artist']['name'] ?? '').toString() : '';
          final cov = item['album'] is Map ? (item['album']['cover_big'] ?? item['album']['cover_medium'] ?? '').toString() : '';
          final dur = (item['duration'] is num) ? (item['duration'] as num).round() : 180;
          final t = KodaTrack(
            id: 'dz_${item['id']}',
            dzId: item['id']?.toString(),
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
          if (t.title.isNotEmpty && seenT.add(t.trackKey)) tracks.add(t);
        }
      }

      final artists = <KodaArtist>[];
      final seenA = <String>{};
      final rawArts = d['artists'] is Map ? d['artists']['data'] : null;
      if (rawArts is List) {
        for (final item in rawArts) {
          if (item is! Map || item['name'] == null) continue;
          final name = item['name'].toString().trim();
          final pic = (item['picture_big'] ?? item['picture_medium'] ?? '').toString();
          if (name.isNotEmpty && seenA.add(name.toLowerCase())) {
            artists.add(KodaArtist(name: name, picture: pic, genre: 'Global Chart'));
          }
        }
      }

      final albums = <KodaAlbum>[];
      final seenAlb = <String>{};
      final rawAlbs = d['albums'] is Map ? d['albums']['data'] : null;
      if (rawAlbs is List) {
        for (final item in rawAlbs) {
          if (item is! Map || item['title'] == null) continue;
          final title = item['title'].toString().trim();
          final art = item['artist'] is Map ? (item['artist']['name'] ?? '').toString().trim() : '';
          final cov = (item['cover_big'] ?? item['cover_medium'] ?? '').toString();
          if (title.isNotEmpty && seenAlb.add('${art.toLowerCase()}::${title.toLowerCase()}')) {
            albums.add(KodaAlbum(dzId: '${item['id'] ?? albums.length}', title: title, artist: art, cover: cov));
          }
        }
      }

      return (tracks: tracks, artists: artists, albums: albums);
    } catch (_) {
      return (tracks: const <KodaTrack>[], artists: const <KodaArtist>[], albums: const <KodaAlbum>[]);
    }
  }

  /// Live Yandex Music Official Russia Chart via KODA backend `/api/import`
  Future<List<KodaTrack>> _fetchYandexRuChart() async {
    try {
      final imp = await importByUrl('https://music.yandex.ru/chart');
      if (imp.ok && imp.tracks.length >= 6) return imp.tracks;
    } catch (_) {}
    return const [];
  }

  Future<List<KodaTrack>> fetchChartTracks(String region) async {
    final isGlobal = region == 'GLOBAL';
    final live = await _fetchLiveAppleTopSongs(isGlobal ? 'us' : 'ru', limit: 25);
    if (live.isNotEmpty) return live;
    if (isGlobal) {
      final dz = await _fetchLiveDeezerGlobalChart();
      if (dz.tracks.isNotEmpty) return dz.tracks;
    } else {
      final ym = await _fetchYandexRuChart();
      if (ym.isNotEmpty) return ym;
    }
    return const [];
  }

  /// Smart Release Radar: fetches newest tracks/singles for the user's top artists
  /// with real `releaseDate` parsing (highlighting fresh drops from the last 45 days).
  Future<List<KodaReleaseRadarItem>> fetchArtistReleaseRadar(List<String> artistNames) async {
    final cleanSeeds = artistNames.map((a) => a.trim()).where((a) => a.length >= 2).toSet().take(8).toList();
    if (cleanSeeds.isEmpty) return const [];

    final now = DateTime.now();
    final nowMs = now.millisecondsSinceEpoch;
    final cutoffFreshMs = nowMs - 45 * 86400000;

    String formatBadge(int relMs) {
      final diffDays = ((nowMs - relMs) / 86400000).floor();
      if (diffDays <= 0) return 'Сегодня';
      if (diffDays == 1) return 'Вчера';
      if (diffDays < 7) return '$diffDays дн. назад';
      if (diffDays < 14) return 'Неделю назад';
      if (diffDays <= 45) return '${(diffDays / 7).floor()} нед. назад';
      final dt = DateTime.fromMillisecondsSinceEpoch(relMs);
      const mShort = ['янв', 'фев', 'мар', 'апр', 'май', 'июн', 'июл', 'авг', 'сен', 'окт', 'ноя', 'дек'];
      return '${dt.day} ${mShort[(dt.month - 1).clamp(0, 11).toInt()]}';
    }

    final batches = await Future.wait(cleanSeeds.map((seed) async {
      final normSeed = KodaTrack.normalizeSearchText(seed);
      final qEnc = Uri.encodeQueryComponent(seed);
      final bases = KodaGateway.useGateway
          ? <String>[KodaGateway.itunesBase, 'https://itunes.apple.com']
          : <String>['https://itunes.apple.com'];
      for (final base in bases) {
        try {
          final resp = await _http
              .get(
                Uri.parse('$base/search?term=$qEnc&entity=song&limit=15&country=RU'),
                headers: base == 'https://itunes.apple.com' ? null : KodaGateway.clientHeaders,
              )
              .timeout(const Duration(seconds: 6));
          if (resp.statusCode != 200) continue;
          final d = jsonDecode(utf8.decode(resp.bodyBytes));
          if (d is! Map || d['results'] is! List) continue;
          final found = <KodaReleaseRadarItem>[];
          for (final item in d['results'] as List) {
            if (item is! Map || item['trackName'] == null || item['artistName'] == null) continue;
            final art = item['artistName'].toString().trim();
            final normArt = KodaTrack.normalizeSearchText(art);
            if (!normArt.contains(normSeed) && !normSeed.contains(normArt)) continue;
            final relRaw = (item['releaseDate'] ?? '').toString();
            final relDt = DateTime.tryParse(relRaw);
            if (relDt == null) continue;
            final relMs = relDt.millisecondsSinceEpoch;
            if (relMs > nowMs + 86400000) continue;
            final rawCov = (item['artworkUrl100'] ?? '').toString();
            final cov = rawCov.startsWith('http') ? rawCov.replaceAll('100x100bb', '600x600bb') : '';
            final dur = ((item['trackTimeMillis'] is num ? (item['trackTimeMillis'] as num).toDouble() : 180000) / 1000).round();
            final tr = KodaTrack(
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
            found.add(KodaReleaseRadarItem(
              track: tr,
              releaseDateMs: relMs,
              isFresh: relMs >= cutoffFreshMs,
              badgeLabel: formatBadge(relMs),
            ));
          }
          if (found.isNotEmpty) {
            found.sort((a, b) => b.releaseDateMs.compareTo(a.releaseDateMs));
            return found.take(2).toList();
          }
        } catch (_) {}
      }
      return const <KodaReleaseRadarItem>[];
    }));

    final merged = <KodaReleaseRadarItem>[];
    final seenKeys = <String>{};
    for (final batch in batches) {
      for (final item in batch) {
        if (seenKeys.add(item.track.trackKey)) {
          merged.add(item);
        }
      }
    }
    merged.sort((a, b) => b.releaseDateMs.compareTo(a.releaseDateMs));
    return merged.take(16).toList();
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

  // ==================== COVER & ARTIST RESOLVERS ====================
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
            if (item is Map && (item['cover'] ?? '').toString().startsWith('http')) return item['cover'].toString();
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

    if (tracks.length < 6) {
      final sc = await soundcloud.searchTracks(artistName, limit: 12);
      for (final t in sc) {
        if (seenT.add(t.trackKey)) tracks.add(t);
      }
    }
    if (tracks.isEmpty) {
      final it = await searchItunesTracks(artistName, limit: 15);
      for (final t in it) {
        if (seenT.add(t.trackKey)) tracks.add(t);
      }
    }
    if (!artist.picture.startsWith('http') && tracks.isNotEmpty && tracks.first.cover.startsWith('http')) {
      artist = artist.copyWith(picture: tracks.first.cover);
    }

    return KodaArtistFull(artist: artist, topTracks: tracks, albums: albums, related: related);
  }

  Future<List<KodaTrack>> fetchAlbumTracks(KodaAlbum album) async {
    if (album.dzId != null && album.dzId!.startsWith('sc_pl_')) {
      final scList = await soundcloud.fetchPlaylistTracks(album.dzId!);
      if (scList.isNotEmpty) return scList;
    }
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

  // ==================== DURATION-MATCHED SYNCED & ENHANCED LRC LYRICS (CACHED) ====================
  static const Map<String, String> _lrcHeaders = {
    'User-Agent': 'KODA-Music/5.9.3 (https://github.com/Problemat1k-cell/koda-native)',
    'Accept': 'application/json',
    KodaGateway.clientHeaderName: KodaGateway.clientHeaderValue,
  };

  KodaLyricsResult? parseLrcPayload(Map item) {
    final syncedRaw = (item['syncedLyrics'] ?? '').toString().replaceAll('\r', '').trim();
    if (syncedRaw.isNotEmpty) {
      final rawEntries = <({Duration time, String text})>[];
      final lineRe = RegExp(r'^((?:\[\d+:\d+(?:\.\d+)?\])+)\s*(.*)$');
      final tagRe = RegExp(r'\[(\d+):(\d+(?:\.\d+)?)\]');
      final wordTagRe = RegExp(r'<(\d+):(\d+(?:\.\d+)?)>');
      final offsetRe = RegExp(r'^\[offset:([+-]?\d+)\]$', caseSensitive: false);
      int lrcOffsetMs = 0;

      for (final raw in syncedRaw.split('\n')) {
        final trimmed = raw.trim();
        if (trimmed.isEmpty) continue;
        final om = offsetRe.firstMatch(trimmed);
        if (om != null) {
          lrcOffsetMs = int.tryParse(om.group(1) ?? '0') ?? 0;
          continue;
        }
        final m = lineRe.firstMatch(trimmed);
        if (m == null) continue;
        final tagsStr = m.group(1) ?? '';
        final body = (m.group(2) ?? '').trim();
        if (body.isEmpty) continue;
        for (final tm in tagRe.allMatches(tagsStr)) {
          final mins = int.tryParse(tm.group(1) ?? '0') ?? 0;
          final secs = double.tryParse(tm.group(2) ?? '0') ?? 0.0;
          final ms = (((mins * 60 + secs) * 1000).round() - lrcOffsetMs).clamp(0, 7200000);
          rawEntries.add((
            time: Duration(milliseconds: ms),
            text: body,
          ));
        }
      }
      rawEntries.sort((a, b) => a.time.compareTo(b.time));

      final lines = <KodaLyricLine>[];
      for (int i = 0; i < rawEntries.length; i++) {
        final start = rawEntries[i].time;
        final nextTime = (i + 1 < rawEntries.length) ? rawEntries[i + 1].time : null;
        final rawBody = rawEntries[i].text;
        final cleanText = rawBody.replaceAll(wordTagRe, '').replaceAll(RegExp(r'\s+'), ' ').trim();
        if (cleanText.isEmpty) continue;

        final rawGapMs = nextTime != null ? (nextTime.inMilliseconds - start.inMilliseconds) : 4200;
        final naturalVocalMs = (cleanText.length * 95 + 1100).clamp(1200, 7200);
        // Keep exact LRC line-to-line sweep for normal gaps (<=7.5s, like Dotify!), only cap very long instrumental breaks!
        final effectiveSpanMs = rawGapMs > 0
            ? (rawGapMs > 7500 && rawGapMs > naturalVocalMs + 2400 ? naturalVocalMs : rawGapMs.clamp(450, 9500))
            : naturalVocalMs;
        final vocalEnd = start + Duration(milliseconds: effectiveSpanMs);

        final words = <KodaLyricWord>[];
        bool hasRealWordTimings = false;
        if (wordTagRe.hasMatch(rawBody)) {
          final matches = wordTagRe.allMatches(rawBody).toList();
          for (int wi = 0; wi < matches.length; wi++) {
            final wm = matches[wi];
            final wMin = int.tryParse(wm.group(1) ?? '0') ?? 0;
            final wSec = double.tryParse(wm.group(2) ?? '0') ?? 0.0;
            final wStart = Duration(milliseconds: ((wMin * 60 + wSec) * 1000).round());
            final txtStart = wm.end;
            final txtEnd = (wi + 1 < matches.length) ? matches[wi + 1].start : rawBody.length;
            final tok = rawBody.substring(txtStart, txtEnd).trim();
            if (tok.isEmpty) continue;
            Duration wEnd = vocalEnd;
            if (wi + 1 < matches.length) {
              final nm = matches[wi + 1];
              final nMin = int.tryParse(nm.group(1) ?? '0') ?? 0;
              final nSec = double.tryParse(nm.group(2) ?? '0') ?? 0.0;
              wEnd = Duration(milliseconds: ((nMin * 60 + nSec) * 1000).round());
            }
            if (wEnd <= wStart) wEnd = wStart + const Duration(milliseconds: 220);
            words.add(KodaLyricWord(start: wStart, end: wEnd, text: tok));
          }
          hasRealWordTimings = words.length >= 2;
        }
        lines.add(KodaLyricLine(
          time: start,
          endTime: vocalEnd,
          nextLineTime: nextTime,
          hasWordTimings: hasRealWordTimings,
          text: cleanText,
          words: words,
        ));
      }
      if (lines.isNotEmpty) return KodaLyricsResult(synced: true, lines: lines);
    }

    final plainRaw = (item['plainLyrics'] ?? '').toString().trim();
    if (plainRaw.isNotEmpty) {
      final lines = plainRaw
          .split('\n')
          .map((l) => l.trim())
          .where((l) => l.isNotEmpty)
          .map((l) => KodaLyricLine(time: Duration.zero, endTime: Duration.zero, text: l))
          .toList();
      if (lines.isNotEmpty) return KodaLyricsResult(synced: false, lines: lines);
    }
    return null;
  }

  Future<KodaLyricsResult> fetchLyrics(KodaTrack track, {int? actualDurationSec}) async {
    final cached = _lyricsCache[track.trackKey];
    if (cached != null) return cached;

    final cleanTitle = KodaTrack.cleanTitle(track.title);
    final cleanArtist = track.primaryArtist.trim();
    final targetDur = (actualDurationSec != null && actualDurationSec > 20)
        ? actualDurationSec
        : (track.catalogDuration ?? track.duration);

    try {
      final tEnc = Uri.encodeQueryComponent(cleanTitle);
      final aEnc = Uri.encodeQueryComponent(cleanArtist);

      if (targetDur > 20) {
        try {
          final exactResp = await _http
              .get(
                Uri.parse('${KodaGateway.lrclibBase}/api/get?track_name=$tEnc&artist_name=$aEnc&duration=$targetDur'),
                headers: _lrcHeaders,
              )
              .timeout(const Duration(seconds: 5));
          if (exactResp.statusCode == 200) {
            final exactMap = jsonDecode(utf8.decode(exactResp.bodyBytes));
            if (exactMap is Map && (exactMap['syncedLyrics'] ?? '').toString().trim().isNotEmpty) {
              final parsed = parseLrcPayload(exactMap);
              if (parsed != null && parsed.synced) {
                _lyricsCache[track.trackKey] = parsed;
                return parsed;
              }
            }
          }
        } catch (_) {}
      }

      final candidates = <Map>[];
      final seenIds = <String>{};
      void addItems(dynamic data) {
        if (data is! List) return;
        for (final item in data.whereType<Map>()) {
          final id = (item['id'] ?? '${item['trackName']}_${item['artistName']}_${item['duration']}').toString();
          if (seenIds.add(id)) candidates.add(item);
        }
      }

      final resp = await _http
          .get(
            Uri.parse('${KodaGateway.lrclibBase}/api/search?track_name=$tEnc&artist_name=$aEnc'),
            headers: _lrcHeaders,
          )
          .timeout(const Duration(seconds: 6));
      if (resp.statusCode == 200) {
        addItems(jsonDecode(utf8.decode(resp.bodyBytes)));
      }

      bool hasAnySynced() => candidates.any((c) => (c['syncedLyrics'] ?? '').toString().trim().isNotEmpty);

      // If multi-artist track (e.g. "YUNG TRAPPA, ЛСП") or no synced match yet, broaden search cleanly!
      if (!hasAnySynced()) {
        final fullArtist = track.artistsDisplay.trim();
        final queries = <String>{
          '$cleanArtist $cleanTitle',
          if (fullArtist.isNotEmpty && fullArtist != cleanArtist) '$fullArtist $cleanTitle',
          if (track.artists.length > 1) '${track.artists[1].trim()} $cleanTitle',
        };
        await Future.wait(queries.map((q) async {
          try {
            final qEnc = Uri.encodeQueryComponent(q);
            final qResp = await _http
                .get(Uri.parse('${KodaGateway.lrclibBase}/api/search?q=$qEnc'), headers: _lrcHeaders)
                .timeout(const Duration(seconds: 5));
            if (qResp.statusCode == 200) {
              addItems(jsonDecode(utf8.decode(qResp.bodyBytes)));
            }
          } catch (_) {}
        }));
      }
      if (candidates.isEmpty) return const KodaLyricsResult();

      final normT = KodaTrack.normalizeSearchText(cleanTitle);
      final normArtists = <String>{
        KodaTrack.normalizeSearchText(cleanArtist),
        ...track.artists.map(KodaTrack.normalizeSearchText),
      }..removeWhere((s) => s.isEmpty);

      double scoreCandidate(Map item) {
        final hasSynced = (item['syncedLyrics'] ?? '').toString().trim().isNotEmpty;
        final hasPlain = (item['plainLyrics'] ?? '').toString().trim().isNotEmpty;
        if (!hasSynced && !hasPlain) return -1000.0;

        double sc = hasSynced ? 120.0 : 10.0;
        final itemT = KodaTrack.normalizeSearchText((item['trackName'] ?? item['name'] ?? '').toString());
        final itemA = KodaTrack.normalizeSearchText((item['artistName'] ?? '').toString());

        final bool titleMatch = itemT == normT || (normT.length >= 3 && (itemT.contains(normT) || normT.contains(itemT)));
        if (itemT == normT) {
          sc += 34.0;
        } else if (titleMatch) {
          sc += 18.0;
        } else {
          sc -= 55.0;
        }

        bool artExact = false;
        bool artPartial = false;
        for (final na in normArtists) {
          if (itemA == na) {
            artExact = true;
            break;
          }
          if (na.length >= 2 && (itemA.contains(na) || na.contains(itemA))) {
            artPartial = true;
          }
        }
        if (!titleMatch && !artExact && !artPartial) return -1000.0;
        if (artExact) {
          sc += 28.0;
        } else if (artPartial) {
          sc += 18.0;
        } else {
          sc -= 50.0;
        }

        final itemDur = (item['duration'] is num) ? (item['duration'] as num).round() : 0;
        if (targetDur > 20 && itemDur > 20) {
          final diff = (itemDur - targetDur).abs();
          if (diff <= 3) {
            sc += 42.0;
          } else if (diff <= 8) {
            sc += 24.0;
          } else if (diff <= 15) {
            sc += 6.0;
          } else {
            sc -= (diff - 15) * 2.2;
          }
        }
        return sc;
      }

      candidates.sort((a, b) => scoreCandidate(b).compareTo(scoreCandidate(a)));
      for (final best in candidates) {
        if (scoreCandidate(best) < 0.0) continue;
        final parsed = parseLrcPayload(best);
        if (parsed != null && parsed.lines.isNotEmpty) {
          _lyricsCache[track.trackKey] = parsed;
          return parsed;
        }
      }
    } catch (_) {}
    return const KodaLyricsResult();
  }

  // ==================== IMPORT + RIFF LIVE PLAYLIST SYNC ====================
  Future<({bool ok, String title, String platform, List<KodaTrack> tracks, String? error})> importByUrl(String url) async {
    final cleanUrl = url.trim();
    if (cleanUrl.contains('youtube.com') || cleanUrl.contains('youtu.be') || cleanUrl.contains('music.youtube.com')) {
      final yt = await youtube.importPlaylistUrl(cleanUrl);
      if (yt.ok && yt.tracks.isNotEmpty) {
        return (ok: true, title: yt.title, platform: 'YouTube Music', tracks: yt.tracks, error: null);
      }
    }
    if (cleanUrl.contains('soundcloud.com')) {
      final sc = await soundcloud.importPlaylistUrl(cleanUrl);
      if (sc.ok && sc.tracks.isNotEmpty) {
        return (ok: true, title: sc.title, platform: 'SoundCloud', tracks: sc.tracks, error: null);
      }
    }
    try {
      final resp = await _http
          .post(Uri.parse('$baseUrl/api/import'), headers: _headers(), body: jsonEncode({'url': cleanUrl}))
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

  String get googleAuthUrl => '$baseUrl/api/auth/google?platform=native';

  String googleLinkUrl(String linkToken) =>
      '$baseUrl/api/auth/google?platform=native&link_token=${Uri.encodeQueryComponent(linkToken)}';

  Future<({bool ok, String? linkToken, String? error})> createAccountLinkToken(String sessionToken) async {
    if (sessionToken.isEmpty) return (ok: false, linkToken: null, error: 'Необходим вход в аккаунт');
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({'action': 'create_link_token', 'payload': {}}),
          )
          .timeout(const Duration(seconds: 12));
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && d is Map && d['ok'] == true && d['link_token'] != null) {
        return (ok: true, linkToken: d['link_token'].toString(), error: null);
      }
      return (ok: false, linkToken: null, error: (d is Map && d['error'] != null) ? d['error'].toString() : 'Ошибка сервера');
    } catch (_) {
      return (ok: false, linkToken: null, error: 'Нет связи с сервером');
    }
  }

  Future<({bool ok, String? token, KodaUserProfile? user, String? error})> linkTelegramCode(
    String sessionToken,
    String rawCode,
  ) async {
    final code = rawCode.replaceAll(RegExp(r'\D+'), '').trim();
    if (code.length != 6) return (ok: false, token: null, user: null, error: 'Введите ровно 6 цифр из бота');
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({'action': 'link_telegram_code', 'payload': {'code': code}}),
          )
          .timeout(const Duration(seconds: 16));
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && d is Map && d['ok'] == true && d['session_token'] != null) {
        return (
          ok: true,
          token: d['session_token'].toString(),
          user: d['user'] is Map ? KodaUserProfile.fromJson(Map<String, dynamic>.from(d['user'] as Map)) : null,
          error: null,
        );
      }
      return (
        ok: false,
        token: null,
        user: null,
        error: (d is Map && d['error'] != null) ? d['error'].toString() : 'Неверный или истёкший код',
      );
    } catch (_) {
      return (ok: false, token: null, user: null, error: 'Нет связи с сервером');
    }
  }

  Future<KodaCloudLibraryData?> fetchLibrary(String sessionToken) async {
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
      Map<String, dynamic>? cloudState;
      KodaHandoffSnapshot? handoff;
      if (data['profile'] is Map) {
        final pm = Map<String, dynamic>.from(data['profile'] as Map);
        if (pm['taste_profile'] is Map) {
          final tp = Map<String, dynamic>.from(pm['taste_profile'] as Map);
          if (tp['profile_custom'] is Map) {
            final custom = Map<String, dynamic>.from(tp['profile_custom'] as Map);
            for (final entry in custom.entries) {
              if (pm[entry.key] == null || pm[entry.key].toString().isEmpty) {
                pm[entry.key] = entry.value;
              }
            }
          }
          if (tp['koda_cloud_state'] is Map) {
            cloudState = Map<String, dynamic>.from(tp['koda_cloud_state'] as Map);
          }
          if (tp['handoff'] is Map) {
            handoff = KodaHandoffSnapshot.fromJson(Map<String, dynamic>.from(tp['handoff'] as Map));
          }
        }
        prof = KodaUserProfile.fromJson(pm);
        if (pm['settings'] is Map) {
          final sm = Map<String, dynamic>.from(pm['settings'] as Map);
          sets = KodaSettings.fromJson(sm);
          if (cloudState == null && sm['_kodaCloudState'] is Map) {
            cloudState = Map<String, dynamic>.from(sm['_kodaCloudState'] as Map);
          }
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

      final linkedMap = data['linked_accounts'] is Map
          ? Map<String, dynamic>.from(data['linked_accounts'] as Map)
          : const <String, dynamic>{};
      final profId = prof?.id ?? 0;
      final linkedGoogle = linkedMap['google'] == true || profId >= 900000000000;
      final linkedTelegram = linkedMap.containsKey('telegram')
          ? linkedMap['telegram'] == true
          : (profId > 0 && profId < 900000000000);
      final linkedGoogleEmail = (linkedMap['google_email'] ?? '').toString();

      final incReqs = (data['incoming_friend_requests'] is List)
          ? (data['incoming_friend_requests'] as List).whereType<Map>().map((m) => KodaFriendRequest.fromJson(Map<String, dynamic>.from(m))).toList()
          : const <KodaFriendRequest>[];
      final outReqs = (data['outgoing_friend_requests'] is List)
          ? (data['outgoing_friend_requests'] as List).whereType<num>().map((n) => n.toInt()).toList()
          : const <int>[];
      final notifs = (data['notifications'] is List)
          ? (data['notifications'] as List).whereType<Map>().map((m) => KodaNotificationItem.fromJson(Map<String, dynamic>.from(m))).toList()
          : const <KodaNotificationItem>[];

      return (
        isAdmin: data['is_admin'] == true,
        linkedGoogle: linkedGoogle,
        linkedTelegram: linkedTelegram,
        linkedGoogleEmail: linkedGoogleEmail,
        profile: prof,
        settings: sets,
        cloudState: cloudState,
        handoff: handoff,
        artistVerification: av,
        myReleases: myRels,
        approvedReleases: appRels,
        likes: likes,
        playlists: pls,
        favoriteArtists: favArts,
        communityPlaylists: commPls,
        friends: friends,
        incomingFriendRequests: incReqs,
        outgoingFriendRequests: outReqs,
        notifications: notifs,
      );
    } catch (_) {
      return null;
    }
  }

  Future<bool> _postLib(String token, String action, Map<String, dynamic>? payload) async {
    if (token.isEmpty) return false;
    try {
      final resp = await _http
          .post(Uri.parse('$baseUrl/api/library'), headers: _headers(sessionToken: token), body: jsonEncode({'action': action, 'payload': payload}))
          .timeout(const Duration(seconds: 12));
      return resp.statusCode >= 200 && resp.statusCode < 300;
    } catch (_) {
      return false;
    }
  }

  Future<bool> syncLike(String token, KodaTrack track, bool liked) =>
      _postLib(token, 'toggle_like', {'track_key': track.trackKey, 'track_data': track.toJson(), 'liked': liked});
  Future<bool> bulkAddLikes(String token, List<KodaTrack> tracks) => _postLib(
        token,
        'bulk_add_likes',
        {
          'tracks': tracks.map((t) => {...t.toJson(), 'track_key': t.trackKey}).toList(),
        },
      );
  Future<bool> removeLikeByKey(String token, String trackKey) =>
      _postLib(token, 'toggle_like', {'track_key': trackKey, 'liked': false});
  Future<bool> savePlaylist(String token, KodaPlaylist pl) => _postLib(token, 'save_playlist', pl.toJson());
  Future<bool> deletePlaylist(String token, String id) => _postLib(token, 'delete_playlist', {'id': id});
  Future<bool> saveFavoriteArtists(String token, List<KodaArtist> arts) =>
      _postLib(token, 'save_favorite_artists', {'artists': arts.map((a) => a.toJson()).toList()});
  Future<bool> saveProfile(String token, KodaUserProfile p) => _postLib(token, 'save_profile', p.toJson());
  Future<bool> saveSettings(
    String token,
    KodaSettings s, {
    Map<String, dynamic>? cloudState,
    Map<String, dynamic>? handoff,
  }) {
    final payload = <String, dynamic>{'settings': s.toJson()};
    final tp = <String, dynamic>{};
    if (cloudState != null) tp['koda_cloud_state'] = cloudState;
    if (handoff != null) tp['handoff'] = handoff;
    if (tp.isNotEmpty) payload['taste_profile'] = tp;
    return _postLib(token, 'save_settings', payload);
  }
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

  Future<({bool ok, String status, bool isFriend, List<KodaFriend> friends, List<int> outgoingRequests, List<KodaFriendRequest> incomingRequests})> toggleFriend(
    String token,
    int friendTgId, {
    bool? add,
  }) async {
    if (token.isEmpty) {
      return (ok: false, status: 'error', isFriend: false, friends: const <KodaFriend>[], outgoingRequests: const <int>[], incomingRequests: const <KodaFriendRequest>[]);
    }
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
        final outReqs = (d['outgoing_friend_requests'] is List)
            ? (d['outgoing_friend_requests'] as List).whereType<num>().map((n) => n.toInt()).toList()
            : const <int>[];
        final incReqs = (d['incoming_friend_requests'] is List)
            ? (d['incoming_friend_requests'] as List).whereType<Map>().map((m) => KodaFriendRequest.fromJson(Map<String, dynamic>.from(m))).toList()
            : const <KodaFriendRequest>[];
        return (
          ok: true,
          status: (d['status'] ?? (d['is_friend'] == true ? 'friends' : 'removed')).toString(),
          isFriend: d['is_friend'] == true,
          friends: list,
          outgoingRequests: outReqs,
          incomingRequests: incReqs,
        );
      }
    } catch (_) {}
    return (ok: false, status: 'error', isFriend: false, friends: const <KodaFriend>[], outgoingRequests: const <int>[], incomingRequests: const <KodaFriendRequest>[]);
  }

  Future<({bool ok, List<KodaFriend> friends, List<KodaFriendRequest> incomingRequests, List<KodaNotificationItem> notifications})> respondFriendRequest(
    String token,
    int requesterTgId, {
    required bool accept,
  }) async {
    if (token.isEmpty) {
      return (ok: false, friends: const <KodaFriend>[], incomingRequests: const <KodaFriendRequest>[], notifications: const <KodaNotificationItem>[]);
    }
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({
              'action': 'respond_friend_request',
              'payload': {'requester_tg_id': requesterTgId, 'decision': accept ? 'accept' : 'decline'},
            }),
          )
          .timeout(const Duration(seconds: 10));
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && d is Map && d['ok'] == true) {
        final frs = (d['friends'] is List)
            ? (d['friends'] as List).whereType<Map>().map((m) => KodaFriend.fromJson(Map<String, dynamic>.from(m))).toList()
            : const <KodaFriend>[];
        final inc = (d['incoming_friend_requests'] is List)
            ? (d['incoming_friend_requests'] as List).whereType<Map>().map((m) => KodaFriendRequest.fromJson(Map<String, dynamic>.from(m))).toList()
            : const <KodaFriendRequest>[];
        final notifs = (d['notifications'] is List)
            ? (d['notifications'] as List).whereType<Map>().map((m) => KodaNotificationItem.fromJson(Map<String, dynamic>.from(m))).toList()
            : const <KodaNotificationItem>[];
        return (ok: true, friends: frs, incomingRequests: inc, notifications: notifs);
      }
    } catch (_) {}
    return (ok: false, friends: const <KodaFriend>[], incomingRequests: const <KodaFriendRequest>[], notifications: const <KodaNotificationItem>[]);
  }

  Future<List<KodaNotificationItem>?> markNotificationsRead(String token) async {
    if (token.isEmpty) return null;
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({'action': 'notifications_read', 'payload': const {}}),
          )
          .timeout(const Duration(seconds: 8));
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && d is Map && d['ok'] == true && d['notifications'] is List) {
        return (d['notifications'] as List).whereType<Map>().map((m) => KodaNotificationItem.fromJson(Map<String, dynamic>.from(m))).toList();
      }
    } catch (_) {}
    return null;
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
      final rawPq = pm['pinned_quote'];
      final parsedPq = rawPq is Map ? KodaPinnedQuote.fromJson(Map<String, dynamic>.from(rawPq)) : null;
      return KodaFriendProfile(
        friend: KodaFriend.fromJson(pm),
        pinnedQuote: (parsedPq != null && !parsedPq.isEmpty) ? parsedPq : null,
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
        requestSent: d['request_sent'] == true,
        requestReceived: d['request_received'] == true,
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

  /// Translates lyric lines to Russian via KODA backend (Zero-VPN in RF!) with in-memory cache.
  Future<List<String>?> translateLyricsToRu(String trackKey, List<String> lines, {String? sessionToken}) async {
    if (lines.isEmpty) return const [];
    final cached = _lyricsTranslationCache[trackKey];
    if (cached != null && cached.length == lines.length) return cached;
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({
              'action': 'translate_lyrics',
              'payload': {'lines': lines.take(140).toList()},
            }),
          )
          .timeout(const Duration(seconds: 18));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['translations'] is List) {
          final tr = (d['translations'] as List).map((e) => (e ?? '').toString()).toList();
          if (tr.isNotEmpty) {
            _lyricsTranslationCache[trackKey] = tr;
            return tr;
          }
        }
      }
    } catch (_) {}
    return null;
  }

  /// Sends a short recorded base64 AAC audio snippet to KODA backend -> AudD recognition.
  Future<({bool found, String? title, String? artist, String? cover, String? error})> recognizeAudioBase64(
    String audioBase64, {
    String? sessionToken,
  }) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({
              'action': 'recognize_audio',
              'payload': {'audio_base64': audioBase64},
            }),
          )
          .timeout(const Duration(seconds: 22));
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && d is Map) {
        if (d['found'] == true && d['track'] is Map) {
          final tm = Map<String, dynamic>.from(d['track'] as Map);
          return (
            found: true,
            title: (tm['title'] ?? '').toString(),
            artist: (tm['artist'] ?? '').toString(),
            cover: (tm['cover'] ?? '').toString(),
            error: null,
          );
        }
        return (found: false, title: null, artist: null, cover: null, error: d['error']?.toString());
      }
      return (found: false, title: null, artist: null, cover: null, error: 'Ошибка сервера распознавания');
    } catch (_) {
      return (found: false, title: null, artist: null, cover: null, error: 'Нет связи с сервером');
    }
  }

  /// Searches LRCLIB by lyric snippet (fallback for humming / lyric recognition when mic is unavailable).
  Future<List<({String title, String artist})>> searchByLyricSnippet(String snippet) async {
    final q = snippet.trim();
    if (q.length < 3) return const [];
    try {
      final resp = await _http
          .get(
            Uri.parse('${KodaGateway.lrclibBase}/api/search?q=${Uri.encodeQueryComponent(q)}'),
            headers: _lrcHeaders,
          )
          .timeout(const Duration(seconds: 7));
      if (resp.statusCode != 200) return const [];
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (d is! List) return const [];
      final out = <({String title, String artist})>[];
      final seen = <String>{};
      for (final item in d) {
        if (item is! Map) continue;
        final t = (item['trackName'] ?? '').toString().trim();
        final a = (item['artistName'] ?? '').toString().trim();
        if (t.isNotEmpty && a.isNotEmpty && seen.add('${a.toLowerCase()}::${t.toLowerCase()}')) {
          out.add((title: t, artist: a));
          if (out.length >= 6) break;
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  // ==================== JAM (REAL-TIME SHARED LISTENING ROOMS) ====================
  Future<({KodaJamRoom? room, String? error})> jamCreate(
    String token, {
    String? title,
    bool isPublic = false,
    int maxMembers = 8,
    KodaTrack? track,
    List<KodaTrack> queue = const [],
    int queueIndex = 0,
    int positionSec = 0,
    bool isPlaying = false,
  }) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({
              'action': 'jam_create',
              'payload': {
                if (title != null) 'title': title,
                'is_public': isPublic,
                'max_members': maxMembers,
                if (track != null) 'track': track.toJson(),
                'queue': queue.take(20).map((t) => t.toJson()).toList(),
                'queue_index': queueIndex,
                'position_sec': positionSec,
                'is_playing': isPlaying,
              },
            }),
          )
          .timeout(const Duration(seconds: 12));
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && d is Map && d['ok'] == true && d['room'] is Map) {
        return (room: KodaJamRoom.fromJson(Map<String, dynamic>.from(d['room'] as Map)), error: null);
      }
      return (room: null, error: (d is Map && d['error'] != null) ? d['error'].toString() : 'Не удалось создать Jam');
    } catch (_) {
      return (room: null, error: 'Нет связи с сервером');
    }
  }

  Future<({KodaJamRoom? room, String? error})> jamJoin(String token, {String? code, int? hostTgId}) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({
              'action': 'jam_join',
              'payload': {
                if (code != null && code.isNotEmpty) 'code': code.trim().toUpperCase(),
                if (hostTgId != null && hostTgId > 0) 'host_tg_id': hostTgId,
              },
            }),
          )
          .timeout(const Duration(seconds: 12));
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && d is Map && d['ok'] == true && d['room'] is Map) {
        return (room: KodaJamRoom.fromJson(Map<String, dynamic>.from(d['room'] as Map)), error: null);
      }
      return (room: null, error: (d is Map && d['error'] != null) ? d['error'].toString() : 'Комната Jam не найдена');
    } catch (_) {
      return (room: null, error: 'Нет связи с сервером');
    }
  }

  Future<KodaJamRoom?> jamSync(
    String token, {
    required String code,
    KodaTrack? track,
    List<KodaTrack>? queue,
    int? queueIndex,
    int? positionSec,
    bool? isPlaying,
  }) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({
              'action': 'jam_sync',
              'payload': {
                'code': code,
                if (track != null) 'track': track.toJson(),
                if (queue != null) 'queue': queue.take(20).map((t) => t.toJson()).toList(),
                if (queueIndex != null) 'queue_index': queueIndex,
                if (positionSec != null) 'position_sec': positionSec,
                if (isPlaying != null) 'is_playing': isPlaying,
              },
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['room'] is Map) {
          return KodaJamRoom.fromJson(Map<String, dynamic>.from(d['room'] as Map));
        }
      }
    } catch (_) {}
    return null;
  }

  Future<({KodaJamRoom? room, bool closed})> jamState(String token, String code) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({'action': 'jam_state', 'payload': {'code': code}}),
          )
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 404) return (room: null, closed: true);
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['room'] is Map) {
          return (room: KodaJamRoom.fromJson(Map<String, dynamic>.from(d['room'] as Map)), closed: false);
        }
      }
    } catch (_) {}
    return (room: null, closed: false);
  }

  Future<void> jamLeave(String token, String code) => _postLib(token, 'jam_leave', {'code': code});

  Future<KodaJamRoom?> jamTogglePublic(String token, String code, bool isPublic) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({'action': 'jam_toggle_public', 'payload': {'code': code, 'is_public': isPublic}}),
          )
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['room'] is Map) {
          return KodaJamRoom.fromJson(Map<String, dynamic>.from(d['room'] as Map));
        }
      }
    } catch (_) {}
    return null;
  }

  Future<KodaJamRoom?> jamReact(String token, {required String code, String colorHex = '#C5FB06', String lyricLine = ''}) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({
              'action': 'jam_react',
              'payload': {'code': code, 'color_hex': colorHex, if (lyricLine.isNotEmpty) 'lyric_line': lyricLine},
            }),
          )
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['room'] is Map) {
          return KodaJamRoom.fromJson(Map<String, dynamic>.from(d['room'] as Map));
        }
      }
    } catch (_) {}
    return null;
  }

  Future<({List<KodaJamRoom> publicJams, List<KodaNewsPost> news, List<KodaChatMessage> chat})> fetchCommunityFeed({String? sessionToken}) async {
    try {
      final resp = await _http
          .get(
            Uri.parse('$baseUrl/api/library?community_feed=1&_t=${DateTime.now().millisecondsSinceEpoch}'),
            headers: _headers(sessionToken: sessionToken),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map) {
          final jams = d['public_jams'] is List
              ? (d['public_jams'] as List).whereType<Map>().map((m) => KodaJamRoom.fromJson(Map<String, dynamic>.from(m))).toList()
              : const <KodaJamRoom>[];
          final news = d['news'] is List
              ? (d['news'] as List).whereType<Map>().map((m) => KodaNewsPost.fromJson(Map<String, dynamic>.from(m))).toList()
              : const <KodaNewsPost>[];
          final chat = d['general_chat'] is List
              ? (d['general_chat'] as List).whereType<Map>().map((m) => KodaChatMessage.fromJson(Map<String, dynamic>.from(m))).toList()
              : const <KodaChatMessage>[];
          return (publicJams: jams, news: news, chat: chat);
        }
      }
    } catch (_) {}
    return (publicJams: const <KodaJamRoom>[], news: const <KodaNewsPost>[], chat: const <KodaChatMessage>[]);
  }

  Future<List<KodaNewsPost>?> adminPostNews(String token, {required String title, required String text, String tag = 'KODA', KodaTrack? track}) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({
              'action': 'admin_post_news',
              'payload': {'title': title, 'text': text, 'tag': tag, if (track != null) 'track': track.toJson()},
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['news'] is List) {
          return (d['news'] as List).whereType<Map>().map((m) => KodaNewsPost.fromJson(Map<String, dynamic>.from(m))).toList();
        }
      }
    } catch (_) {}
    return null;
  }

  Future<List<KodaNewsPost>?> adminDeleteNews(String token, String id) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({'action': 'admin_delete_news', 'payload': {'id': id}}),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['news'] is List) {
          return (d['news'] as List).whereType<Map>().map((m) => KodaNewsPost.fromJson(Map<String, dynamic>.from(m))).toList();
        }
      }
    } catch (_) {}
    return null;
  }

  Future<({String? url, String? error})> uploadChatMedia(
    String token, {
    required String kind,
    required String base64Data,
    String ext = '',
  }) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({
              'action': 'chat_upload_media',
              'payload': {'kind': kind, 'base64': base64Data, if (ext.isNotEmpty) 'ext': ext},
            }),
          )
          .timeout(const Duration(seconds: 22));
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && d is Map && d['ok'] == true && d['url'] != null) {
        return (url: d['url'].toString(), error: null);
      }
      return (url: null, error: (d is Map ? d['error']?.toString() : null) ?? 'Ошибка загрузки файла');
    } catch (_) {
      return (url: null, error: 'Не удалось загрузить файл');
    }
  }

  Future<List<KodaGifItem>> searchChatMedia({
    String query = '',
    bool stickers = false,
    String? sessionToken,
  }) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({
              'action': 'media_search',
              'payload': {'query': query, 'stickers': stickers, 'limit': 24},
            }),
          )
          .timeout(const Duration(seconds: 9));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['items'] is List) {
          return (d['items'] as List)
              .whereType<Map>()
              .map((m) => KodaGifItem.fromJson(Map<String, dynamic>.from(m)))
              .where((x) => x.url.isNotEmpty)
              .toList();
        }
      }
    } catch (_) {}
    return const [];
  }

  Future<({String? text, String? error})> transcribeVoiceRemote(String voiceUrl, {String? sessionToken}) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: sessionToken),
            body: jsonEncode({'action': 'transcribe_voice', 'payload': {'voice_url': voiceUrl}}),
          )
          .timeout(const Duration(seconds: 22));
      final d = jsonDecode(utf8.decode(resp.bodyBytes));
      if (resp.statusCode == 200 && d is Map && d['ok'] == true && d['text'] != null) {
        return (text: d['text'].toString(), error: null);
      }
      return (text: null, error: (d is Map ? d['error']?.toString() : null) ?? 'Речь не распознана');
    } catch (_) {
      return (text: null, error: 'Не удалось распознать голосовое');
    }
  }

  Future<List<KodaCustomSticker>> fetchCustomStickers(String token) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({'action': 'stickers_list', 'payload': const {}}),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['stickers'] is List) {
          return (d['stickers'] as List).whereType<Map>().map((m) => KodaCustomSticker.fromJson(Map<String, dynamic>.from(m))).toList();
        }
      }
    } catch (_) {}
    return const [];
  }

  Future<List<KodaCustomSticker>?> addCustomSticker(String token, String url, {bool isAnimated = false}) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({'action': 'stickers_add', 'payload': {'url': url, 'is_animated': isAnimated}}),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['stickers'] is List) {
          return (d['stickers'] as List).whereType<Map>().map((m) => KodaCustomSticker.fromJson(Map<String, dynamic>.from(m))).toList();
        }
      }
    } catch (_) {}
    return null;
  }

  Future<List<KodaCustomSticker>?> deleteCustomSticker(String token, String id) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({'action': 'stickers_delete', 'payload': {'id': id}}),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['stickers'] is List) {
          return (d['stickers'] as List).whereType<Map>().map((m) => KodaCustomSticker.fromJson(Map<String, dynamic>.from(m))).toList();
        }
      }
    } catch (_) {}
    return null;
  }

  Future<List<KodaChatMessage>?> sendCommunityChat(
    String token, {
    required String text,
    KodaTrack? track,
    String stickerUrl = '',
    String gifUrl = '',
    String imageUrl = '',
    String voiceUrl = '',
    int voiceDuration = 0,
    String replyToSender = '',
    String replyToText = '',
  }) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({
              'action': 'community_chat_send',
              'payload': {
                'text': text,
                if (track != null) 'track': track.toJson(),
                if (stickerUrl.isNotEmpty) 'sticker_url': stickerUrl,
                if (gifUrl.isNotEmpty) 'gif_url': gifUrl,
                if (imageUrl.isNotEmpty) 'image_url': imageUrl,
                if (voiceUrl.isNotEmpty) 'voice_url': voiceUrl,
                if (voiceDuration > 0) 'voice_duration': voiceDuration,
                if (replyToSender.isNotEmpty) 'reply_to_sender': replyToSender,
                if (replyToText.isNotEmpty) 'reply_to_text': replyToText,
              },
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['messages'] is List) {
          return (d['messages'] as List).whereType<Map>().map((m) => KodaChatMessage.fromJson(Map<String, dynamic>.from(m))).toList();
        }
      }
    } catch (_) {}
    return null;
  }

  Future<List<KodaChatMessage>?> toggleCommunityReaction(String token, String msgId, String reaction) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({'action': 'community_chat_react', 'payload': {'id': msgId, 'reaction': reaction}}),
          )
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['messages'] is List) {
          return (d['messages'] as List).whereType<Map>().map((m) => KodaChatMessage.fromJson(Map<String, dynamic>.from(m))).toList();
        }
      }
    } catch (_) {}
    return null;
  }

  Future<List<KodaChatMessage>?> saveCommunityTranscript(String token, String msgId, String transcript) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({'action': 'community_chat_save_transcript', 'payload': {'id': msgId, 'transcript': transcript}}),
          )
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['messages'] is List) {
          return (d['messages'] as List).whereType<Map>().map((m) => KodaChatMessage.fromJson(Map<String, dynamic>.from(m))).toList();
        }
      }
    } catch (_) {}
    return null;
  }

  Future<List<KodaChatMessage>?> deleteCommunityChat(String token, String id) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({'action': 'community_chat_delete', 'payload': {'id': id}}),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['messages'] is List) {
          return (d['messages'] as List).whereType<Map>().map((m) => KodaChatMessage.fromJson(Map<String, dynamic>.from(m))).toList();
        }
      }
    } catch (_) {}
    return null;
  }

  Future<List<KodaDmThread>> fetchDmThreads(String token) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({'action': 'dm_threads', 'payload': const {}}),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['threads'] is List) {
          return (d['threads'] as List).whereType<Map>().map((m) => KodaDmThread.fromJson(Map<String, dynamic>.from(m))).toList();
        }
      }
    } catch (_) {}
    return const [];
  }

  Future<({List<KodaChatMessage> messages, KodaChatTheme? sharedTheme})> fetchDmBundle(String token, int friendTgId) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({'action': 'dm_messages', 'payload': {'friend_tg_id': friendTgId}}),
          )
          .timeout(const Duration(seconds: 9));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true) {
          final msgs = d['messages'] is List
              ? (d['messages'] as List).whereType<Map>().map((m) => KodaChatMessage.fromJson(Map<String, dynamic>.from(m))).toList()
              : const <KodaChatMessage>[];
          final st = d['shared_theme'] is Map
              ? KodaChatTheme.fromJson(Map<String, dynamic>.from(d['shared_theme'] as Map), shared: true)
              : null;
          return (messages: msgs, sharedTheme: st);
        }
      }
    } catch (_) {}
    return (messages: const <KodaChatMessage>[], sharedTheme: null);
  }

  Future<List<KodaChatMessage>> fetchDmMessages(String token, int friendTgId) async {
    final b = await fetchDmBundle(token, friendTgId);
    return b.messages;
  }

  Future<KodaChatTheme?> setSharedDmTheme(
    String token,
    int friendTgId, {
    required KodaChatTheme theme,
    bool reset = false,
  }) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({
              'action': 'dm_set_theme',
              'payload': {
                'friend_tg_id': friendTgId,
                'accent_hex': theme.accentHex,
                'my_bubble_hex': theme.myBubbleHex,
                'wallpaper': theme.wallpaper,
                'bg_image_url': theme.bgImageUrl,
                'bg_dim': theme.bgDim,
                'bg_blur': theme.bgBlur,
                'bubble_style': theme.bubbleStyle,
                'bubble_radius': theme.bubbleRadius,
                'bubble_opacity': theme.bubbleOpacity,
                'bubble_tail': theme.bubbleTail,
                'input_style': theme.inputStyle,
                'font_size': theme.fontSize,
                'reset': reset,
              },
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['shared_theme'] is Map) {
          return KodaChatTheme.fromJson(Map<String, dynamic>.from(d['shared_theme'] as Map), shared: true);
        }
      }
    } catch (_) {}
    return null;
  }

  Future<List<KodaChatMessage>?> toggleDmReaction(String token, int friendTgId, String msgId, String reaction) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({'action': 'dm_react', 'payload': {'friend_tg_id': friendTgId, 'id': msgId, 'reaction': reaction}}),
          )
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['messages'] is List) {
          return (d['messages'] as List).whereType<Map>().map((m) => KodaChatMessage.fromJson(Map<String, dynamic>.from(m))).toList();
        }
      }
    } catch (_) {}
    return null;
  }

  Future<List<KodaChatMessage>?> saveDmTranscript(String token, int friendTgId, String msgId, String transcript) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({'action': 'dm_save_transcript', 'payload': {'friend_tg_id': friendTgId, 'id': msgId, 'transcript': transcript}}),
          )
          .timeout(const Duration(seconds: 8));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['messages'] is List) {
          return (d['messages'] as List).whereType<Map>().map((m) => KodaChatMessage.fromJson(Map<String, dynamic>.from(m))).toList();
        }
      }
    } catch (_) {}
    return null;
  }

  Future<List<KodaChatMessage>?> sendDmMessage(
    String token,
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
  }) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({
              'action': 'dm_send',
              'payload': {
                'friend_tg_id': friendTgId,
                'text': text,
                if (track != null) 'track': track.toJson(),
                if (stickerUrl.isNotEmpty) 'sticker_url': stickerUrl,
                if (gifUrl.isNotEmpty) 'gif_url': gifUrl,
                if (imageUrl.isNotEmpty) 'image_url': imageUrl,
                if (voiceUrl.isNotEmpty) 'voice_url': voiceUrl,
                if (voiceDuration > 0) 'voice_duration': voiceDuration,
                if (replyToSender.isNotEmpty) 'reply_to_sender': replyToSender,
                if (replyToText.isNotEmpty) 'reply_to_text': replyToText,
              },
            }),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['messages'] is List) {
          return (d['messages'] as List).whereType<Map>().map((m) => KodaChatMessage.fromJson(Map<String, dynamic>.from(m))).toList();
        }
      }
    } catch (_) {}
    return null;
  }

  Future<List<KodaChatMessage>?> deleteDmMessage(String token, int friendTgId, String msgId) async {
    try {
      final resp = await _http
          .post(
            Uri.parse('$baseUrl/api/library'),
            headers: _headers(sessionToken: token),
            body: jsonEncode({'action': 'dm_delete', 'payload': {'friend_tg_id': friendTgId, 'id': msgId}}),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['ok'] == true && d['messages'] is List) {
          return (d['messages'] as List).whereType<Map>().map((m) => KodaChatMessage.fromJson(Map<String, dynamic>.from(m))).toList();
        }
      }
    } catch (_) {}
    return null;
  }

  Future<KodaPlaylist?> fetchSharedPlaylist(String playlistId, {String? sessionToken}) async {
    try {
      final resp = await _http
          .get(
            Uri.parse('$baseUrl/api/library?shared_playlist=${Uri.encodeQueryComponent(playlistId)}'),
            headers: _headers(sessionToken: sessionToken),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['playlist'] is Map) {
          return KodaPlaylist.fromJson(Map<String, dynamic>.from(d['playlist'] as Map));
        }
      }
    } catch (_) {}
    return null;
  }

  Future<({String authorName, List<KodaTrack> tracks})?> fetchSharedLikes(int targetTgId, {String? sessionToken}) async {
    try {
      final resp = await _http
          .get(
            Uri.parse('$baseUrl/api/library?shared_likes=$targetTgId'),
            headers: _headers(sessionToken: sessionToken),
          )
          .timeout(const Duration(seconds: 10));
      if (resp.statusCode == 200) {
        final d = jsonDecode(utf8.decode(resp.bodyBytes));
        if (d is Map && d['shared_likes'] is Map) {
          final sl = Map<String, dynamic>.from(d['shared_likes'] as Map);
          final tracks = sl['tracks'] is List
              ? (sl['tracks'] as List).whereType<Map>().map((m) => KodaTrack.fromJson(Map<String, dynamic>.from(m))).toList()
              : const <KodaTrack>[];
          return (authorName: (sl['author_name'] ?? 'Слушатель KODA').toString(), tracks: tracks);
        }
      }
    } catch (_) {}
    return null;
  }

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

  /// Fetches ALL tracks for an artist by merging `existing` top tracks with live multi-provider search
  /// across SoundCloud, VK, iTunes & Deezer (deduplicated & matched cleanly to the artist!).
  Future<List<KodaTrack>> fetchArtistAllTracks(
    String artistName, {
    List<KodaTrack> existing = const [],
  }) async {
    final normTarget = KodaTrack.normalizeSearchText(artistName);
    final out = <KodaTrack>[];
    final seen = <String>{};

    void addAll(Iterable<KodaTrack> items, {bool strictMatch = false}) {
      for (final t in items) {
        if (t.title.trim().isEmpty) continue;
        if (strictMatch && normTarget.length >= 2) {
          final aNorm = KodaTrack.normalizeSearchText(t.artistsDisplay);
          final tNorm = KodaTrack.normalizeSearchText(t.title);
          if (!aNorm.contains(normTarget) && !tNorm.contains(normTarget)) continue;
        }
        if (seen.add(t.trackKey)) out.add(t);
      }
    }

    addAll(existing, strictMatch: false);

    final results = await Future.wait([
      soundcloud.searchTracks(artistName, limit: 28),
      searchVkTracks(artistName, limit: 24, allowFallback: false),
      searchItunesTracks(artistName, limit: 20, country: 'RU'),
      searchDeezerTracks(artistName, limit: 20),
    ]);

    for (final batch in results) {
      addAll(batch, strictMatch: true);
    }
    return out;
  }

  /// Fetches REAL live 4-category Charts Bundle (Tracks, Artists, Albums, Playlists) for RU or GLOBAL!
  /// Sources: Apple Music Official Top Charts (RU/US) + Yandex Music RU Chart + Deezer Global Chart.
  Future<KodaChartBundle> fetchChartBundle(String region) async {
    final isGlobal = region == 'GLOBAL';
    final cc = isGlobal ? 'us' : 'ru';

    final appleSongsFut = _fetchLiveAppleTopSongs(cc, limit: 25);
    final appleAlbumsFut = _fetchLiveAppleTopAlbums(cc, limit: 25);
    final secondaryFut = isGlobal ? _fetchLiveDeezerGlobalChart() : null;
    final ymRuFut = !isGlobal ? _fetchYandexRuChart() : null;

    var tracks = await appleSongsFut;
    var albums = await appleAlbumsFut;
    List<KodaArtist> dzArtists = const [];

    if (isGlobal && secondaryFut != null) {
      final dz = await secondaryFut;
      if (tracks.isEmpty) tracks = dz.tracks;
      if (albums.isEmpty) albums = dz.albums;
      dzArtists = dz.artists;
    } else if (!isGlobal && ymRuFut != null) {
      final ymTracks = await ymRuFut;
      if (ymTracks.length >= 8) {
        final merged = <KodaTrack>[];
        final seen = <String>{};
        final maxLen = ymTracks.length > tracks.length ? ymTracks.length : tracks.length;
        for (int i = 0; i < maxLen && merged.length < 30; i++) {
          if (i < ymTracks.length && seen.add(ymTracks[i].trackKey)) merged.add(ymTracks[i]);
          if (i < tracks.length && seen.add(tracks[i].trackKey)) merged.add(tracks[i]);
        }
        tracks = merged;
      }
    }

    if (tracks.isEmpty) {
      final dzFallback = await _fetchLiveDeezerGlobalChart();
      tracks = dzFallback.tracks;
      if (albums.isEmpty) albums = dzFallback.albums;
      if (dzArtists.isEmpty) dzArtists = dzFallback.artists;
    }

    final rankedNames = <String>[];
    final seenArt = <String>{};
    final fallbackCoverByArtist = <String, String>{};
    for (final t in tracks) {
      final primary = t.primaryArtist.trim();
      if (primary.isEmpty) continue;
      final low = primary.toLowerCase();
      if (t.cover.startsWith('http')) {
        fallbackCoverByArtist.putIfAbsent(low, () => t.cover);
      }
      if (seenArt.add(low)) {
        rankedNames.add(primary);
        if (rankedNames.length >= 14) break;
      }
    }
    for (final alb in albums) {
      if (rankedNames.length >= 14) break;
      final primary = KodaTrack.splitArtists(alb.artist).first.trim();
      if (primary.isEmpty) continue;
      final low = primary.toLowerCase();
      if (alb.cover.startsWith('http')) fallbackCoverByArtist.putIfAbsent(low, () => alb.cover);
      if (seenArt.add(low)) rankedNames.add(primary);
    }

    final dzPicMap = <String, String>{
      for (final a in dzArtists)
        if (a.picture.startsWith('http')) a.name.trim().toLowerCase(): a.picture,
    };

    final covers = rankedNames.isNotEmpty
        ? await fetchArtistCovers(rankedNames.take(12).toList())
        : const <String, String>{};

    final artists = <KodaArtist>[];
    if (rankedNames.isNotEmpty) {
      for (final name in rankedNames.take(12)) {
        final low = name.toLowerCase();
        String pic = covers[name] ?? covers[low] ?? dzPicMap[low] ?? fallbackCoverByArtist[low] ?? '';
        artists.add(KodaArtist(
          name: name,
          picture: pic,
          genre: isGlobal ? 'Global Chart' : 'Чарт RU',
        ));
      }
    } else {
      artists.addAll(dzArtists.take(12));
    }

    if (albums.isEmpty && tracks.isNotEmpty) {
      final seenAlb = <String>{};
      final derived = <KodaAlbum>[];
      for (final t in tracks) {
        final albName = t.album.trim().isNotEmpty ? t.album.trim() : t.title;
        final k = '${t.primaryArtist.toLowerCase()}::${albName.toLowerCase()}';
        if (t.cover.startsWith('http') && seenAlb.add(k)) {
          derived.add(KodaAlbum(
            dzId: 'ch_alb_${derived.length}_${t.id}',
            title: albName,
            artist: t.primaryArtist,
            cover: t.cover,
          ));
          if (derived.length >= 12) break;
        }
      }
      albums = derived;
    }

    final playlists = buildEditorialPlaylists(isGlobal: isGlobal, sampleTracks: tracks);

    return KodaChartBundle(
      region: region,
      tracks: tracks.take(25).toList(),
      artists: artists,
      albums: albums.take(14).toList(),
      playlists: playlists,
    );
  }

  /// Multi-platform curated playlists (KODA, VK, SoundCloud, Yandex, Global)
  List<KodaEditorialPlaylist> buildEditorialPlaylists({
    required bool isGlobal,
    List<KodaTrack> sampleTracks = const [],
  }) {
    String coverAt(int i) => (i < sampleTracks.length && sampleTracks[i].cover.startsWith('http')) ? sampleTracks[i].cover : '';
    if (isGlobal) {
      return [
        KodaEditorialPlaylist(
          id: 'ed_gl_opium',
          title: 'Opium & Rage 2026',
          subtitle: 'SoundCloud · Андерграунд',
          source: 'SoundCloud',
          providerId: 'soundcloud',
          cover: coverAt(0),
          seeds: const ['Playboi Carti', 'Ken Carson', 'Destroy Lonely', 'Yeat'],
        ),
        KodaEditorialPlaylist(
          id: 'ed_gl_night',
          title: 'After Hours Pulse',
          subtitle: 'KODA · Ночной R&B',
          source: 'KODA',
          providerId: 'auto',
          cover: coverAt(1),
          seeds: const ['The Weeknd', 'Don Toliver', 'SZA', 'Frank Ocean'],
        ),
        KodaEditorialPlaylist(
          id: 'ed_gl_trap',
          title: 'Global Trap Rotation',
          subtitle: 'Deezer · Главные хиты',
          source: 'Deezer',
          providerId: 'deezer',
          cover: coverAt(2),
          seeds: const ['Travis Scott', 'Kendrick Lamar', 'Future', 'Drake'],
        ),
        KodaEditorialPlaylist(
          id: 'ed_gl_electro',
          title: 'Club & Garage',
          subtitle: 'YouTube · Электроника',
          source: 'YouTube',
          providerId: 'youtube',
          cover: coverAt(3),
          seeds: const ['Fred again', 'Justice', 'Disclosure', 'Kaytranada'],
        ),
      ];
    }
    return [
      KodaEditorialPlaylist(
        id: 'ed_ru_new',
        title: 'Новая школа RU',
        subtitle: 'VK · Андерграунд и глитч',
        source: 'VK',
        providerId: 'vk',
        cover: coverAt(0),
        seeds: const ['Kai Angel', '9mice', 'madk1d', 'FORTUNA 812'],
      ),
      KodaEditorialPlaylist(
        id: 'ed_ru_sc',
        title: 'SoundCloud Андер',
        subtitle: 'SoundCloud · Редкие релизы',
        source: 'SoundCloud',
        providerId: 'soundcloud',
        cover: coverAt(1),
        seeds: const ['тёмный принц', 'CUPSIZE', 'mafanya', 'sqwore'],
      ),
      KodaEditorialPlaylist(
        id: 'ed_ru_ym',
        title: 'Вечерний поток',
        subtitle: 'Яндекс · Атмосфера и хип-хоп',
        source: 'Yandex',
        providerId: 'yandex',
        cover: coverAt(2),
        seeds: const ['Скриптонит', 'SALUKI', 'Friendly Thug 52 NGG', 'ANIKV'],
      ),
      KodaEditorialPlaylist(
        id: 'ed_ru_koda',
        title: 'Выбор KODA',
        subtitle: 'KODA · Лучшее за неделю',
        source: 'KODA',
        providerId: 'auto',
        cover: coverAt(3),
        seeds: const ['madk1d', 'SALUKI', 'Kai Angel', 'GONE.Fludd'],
      ),
    ];
  }

  /// Builds the "Похоже на [Artist]" personalized discovery shelf (tracks + circular related artists)
  Future<KodaSimilarFeed> fetchSimilarFeedForArtist(String artistName, {String initialPic = ''}) async {
    final full = await fetchArtistFull(artistName, initialPicture: initialPic);
    final relTracks = await fetchDeezerRelatedTracksByArtist(artistName, limit: 10);
    final scRel = await soundcloud.searchTracks(artistName, limit: 8);

    final merged = <KodaTrack>[];
    final seen = <String>{};
    for (final t in [...relTracks, ...scRel, ...full.topTracks]) {
      if (t.cover.startsWith('http') && seen.add(t.trackKey)) merged.add(t);
      if (merged.length >= 10) break;
    }

    return KodaSimilarFeed(
      seedArtistName: full.artist.name,
      seedArtistPic: full.artist.picture.startsWith('http') ? full.artist.picture : initialPic,
      tracks: merged,
      relatedArtists: full.related.take(8).toList(),
    );
  }


  /// Resolves a real circular artist avatar across 4 providers:
  /// 1) Server / Yandex cache -> 2) Deezer Artist API -> 3) SoundCloud Users API -> 4) iTunes track artwork.
  Future<String?> resolveArtistAvatar(String artistName) async {
    final clean = artistName.trim();
    if (clean.isEmpty) return null;
    final key = clean.toLowerCase();

    // 1. Fast server / Yandex cache
    try {
      final map = await fetchArtistCovers([clean]);
      final hit = map[key];
      if (hit != null && hit.startsWith('http')) return hit;
    } catch (_) {}

    // 2. Deezer Artist Search (best official portraits)
    try {
      final qEnc = Uri.encodeQueryComponent(clean);
      final r = await _http
          .get(Uri.parse('${KodaGateway.deezerApiBase}/search/artist?q=$qEnc&limit=4'), headers: KodaGateway.clientHeaders)
          .timeout(const Duration(seconds: 5));
      if (r.statusCode == 200) {
        final d = jsonDecode(utf8.decode(r.bodyBytes));
        if (d is Map && d['data'] is List) {
          final normTarget = KodaTrack.normalizeSearchText(clean);
          String? fallback;
          for (final item in d['data'] as List) {
            if (item is! Map) continue;
            final pic = (item['picture_big'] ?? item['picture_medium'] ?? item['picture'] ?? '').toString().trim();
            if (!pic.startsWith('http') || pic.contains('/artist//')) continue;
            final name = KodaTrack.normalizeSearchText((item['name'] ?? '').toString());
            if (name == normTarget || name.contains(normTarget) || normTarget.contains(name)) {
              return pic;
            }
            fallback ??= pic;
          }
          if (fallback != null) return fallback;
        }
      }
    } catch (_) {}

    // 3. SoundCloud User Avatar (essential for CUPSIZE, FORTUNA 812, underground RU/Opium artists!)
    try {
      final scAv = await soundcloud.searchArtistAvatar(clean);
      if (scAv != null && scAv.startsWith('http')) return scAv;
    } catch (_) {}

    // 4. iTunes fallback cover so artist avatar is never left blank
    try {
      final it = await searchItunesTracks(clean, limit: 1);
      if (it.isNotEmpty && it.first.cover.startsWith('http')) return it.first.cover;
    } catch (_) {}

    return null;
  }


  /// Searches public Deezer playlists containing/matching the artist or query.
  Future<List<KodaSearchPlaylist>> searchDeezerPlaylists(String query, {int limit = 10}) async {
    final clean = query.trim();
    if (clean.isEmpty) return const [];
    try {
      final qEnc = Uri.encodeQueryComponent(clean);
      final r = await _http
          .get(Uri.parse('${KodaGateway.deezerApiBase}/search/playlist?q=$qEnc&limit=$limit'), headers: KodaGateway.clientHeaders)
          .timeout(const Duration(seconds: 6));
      if (r.statusCode != 200) return const [];
      final d = jsonDecode(utf8.decode(r.bodyBytes));
      if (d is! Map || d['data'] is! List) return const [];
      final out = <KodaSearchPlaylist>[];
      for (final raw in d['data'] as List) {
        if (raw is! Map) continue;
        final id = (raw['id'] ?? '').toString();
        final title = (raw['title'] ?? '').toString().trim();
        if (id.isEmpty || title.isEmpty) continue;
        final user = raw['user'] is Map ? Map<String, dynamic>.from(raw['user'] as Map) : const <String, dynamic>{};
        final author = (user['name'] ?? 'Deezer').toString().trim();
        final cov = (raw['picture_big'] ?? raw['picture_medium'] ?? raw['picture'] ?? '').toString().trim();
        final cnt = (raw['nb_tracks'] is num) ? (raw['nb_tracks'] as num).toInt() : 0;
        out.add(KodaSearchPlaylist(
          id: id,
          title: title,
          author: author.isNotEmpty ? author : 'Deezer',
          cover: cov.startsWith('http') ? cov : '',
          provider: 'deezer',
          trackCount: cnt,
        ));
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  /// Loads live tracks for any discovered playlist from Search (SoundCloud, Deezer, or KODA).
  Future<List<KodaTrack>> fetchSearchPlaylistTracks(KodaSearchPlaylist pl) async {
    if (pl.tracks.length >= 4) return pl.tracks;
    if (pl.provider == 'soundcloud') {
      final sc = await soundcloud.fetchPlaylistTracks(pl.id);
      if (sc.isNotEmpty) return sc;
    }
    if (pl.provider == 'deezer') {
      try {
        final r = await _http
            .get(Uri.parse('${KodaGateway.deezerApiBase}/playlist/${pl.id}/tracks?limit=40'), headers: KodaGateway.clientHeaders)
            .timeout(const Duration(seconds: 7));
        if (r.statusCode == 200) {
          final d = jsonDecode(utf8.decode(r.bodyBytes));
          if (d is Map && d['data'] is List) {
            final out = <KodaTrack>[];
            for (final item in d['data'] as List) {
              if (item is! Map) continue;
              final t = (item['title'] ?? '').toString().trim();
              final a = (item['artist'] is Map ? item['artist']['name'] : '').toString().trim();
              final cov = (item['album'] is Map ? (item['album']['cover_big'] ?? item['album']['cover_medium'] ?? '') : '').toString();
              if (t.isEmpty) continue;
              out.add(KodaTrack(
                id: 'dz_${item['id']}',
                title: t,
                artist: a,
                cover: cov.startsWith('http') ? cov : '',
                duration: (item['duration'] is num) ? (item['duration'] as num).toInt() : 0,
                provider: 'deezer',
              ));
            }
            if (out.isNotEmpty) return out;
          }
        }
      } catch (_) {}
    }
    if (pl.tracks.isNotEmpty) return pl.tracks;
    return searchItunesTracks(pl.title, limit: 16);
  }

}
