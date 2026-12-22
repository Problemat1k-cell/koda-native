import 'dart:math' as math;
import '../models/koda_models.dart';

enum WaveCandidateOrigin {
  core,
  related,
  discovery,
  favorites,
  sessionAdapt,
  backfill,
}

enum WaveBucket {
  core,
  related,
  favorites,
  discovery,
  backfill,
}

class WaveCandidate {
  final KodaTrack track;
  final Set<WaveCandidateOrigin> origins;

  WaveCandidate(this.track, WaveCandidateOrigin initialOrigin) : origins = {initialOrigin};

  void addOrigin(WaveCandidateOrigin origin) => origins.add(origin);

  WaveBucket get bucket {
    if (origins.contains(WaveCandidateOrigin.favorites)) return WaveBucket.favorites;
    if (origins.contains(WaveCandidateOrigin.discovery)) return WaveBucket.discovery;
    if (origins.contains(WaveCandidateOrigin.related) || origins.contains(WaveCandidateOrigin.sessionAdapt)) {
      return WaveBucket.related;
    }
    if (origins.contains(WaveCandidateOrigin.core)) return WaveBucket.core;
    return WaveBucket.backfill;
  }

  String get artistId => KodaTrack.normalizeSearchText(track.primaryArtist);
  bool get isTracklike => isTracklikeTrack(track);
}

bool isTracklikeTrack(KodaTrack track) {
  if (track.title.trim().isEmpty || track.primaryArtist.trim().isEmpty) return false;
  if (track.duration > 0 && (track.duration < 45 || track.duration > 15 * 60)) return false;

  final rawTitle = track.title.trim().toLowerCase();
  final rawArtist = track.artistsDisplay.trim().toLowerCase();
  final norm = ' ${KodaTrack.normalizeSearchText('${track.title} ${track.artistsDisplay}')} ';

  const badTitleMarkers = [
    'official video',
    'music video',
    'lyric video',
    'video clip',
    'visualizer',
    '(live',
    '[live',
    ' live at ',
    ' live from ',
    ' livestream',
    ' full album',
    ' type beat',
    ' free beat',
  ];
  if (badTitleMarkers.any(rawTitle.contains) ||
      rawArtist.contains('podcast') ||
      rawArtist.contains('радио')) {
    return false;
  }

  const badNormMarkers = [
    ' stream ',
    ' livestream ',
    ' стрим ',
    ' podcast ',
    ' подкаст ',
    ' episode ',
    ' эпизод ',
    ' radio ',
    ' радио ',
    ' official video ',
    ' music video ',
    ' lyric video ',
    ' video clip ',
    ' visualizer ',
    ' full album ',
    ' live at ',
    ' live from ',
  ];
  return !badNormMarkers.any(norm.contains);
}

class WaveCandidatePool {
  final Map<String, WaveCandidate> _map = {};

  int get length => _map.length;

  void insert(KodaTrack track, WaveCandidateOrigin origin) {
    final key = track.trackKey;
    if (key.isEmpty) return;
    final existing = _map[key];
    if (existing != null) {
      existing.addOrigin(origin);
    } else {
      _map[key] = WaveCandidate(track, origin);
    }
  }

  void extend(Iterable<KodaTrack> tracks, WaveCandidateOrigin origin, {int maxPerOrigin = 80}) {
    int added = 0;
    for (final t in tracks) {
      insert(t, origin);
      added++;
      if (added >= maxPerOrigin) break;
    }
  }

  List<WaveCandidate> toList() => _map.values.toList();
}

class WaveTasteProfile {
  static const int dayMs = 86400000;

  final List<KodaTrack> recentTracks;
  final Set<String> recentArtistIds;
  final Map<String, double> recentArtistMap; // 14-day window (high weight)
  final Map<String, double> allArtistMap; // All-time + likes + favorite artists + starter taste
  final Set<String> likedTrackKeys;
  final Set<String> likedArtistIds;
  final Map<String, int> skippedTrackCounts;
  final Map<String, int> skippedArtistCounts;
  final Set<String> sessionCompletedArtists; // Live adaptation within current session!
  final Set<String> sessionSkippedArtists;
  final Map<String, String> artistDisplayNames;
  final Map<String, String> artistCovers;
  final List<({String key, int playedAtMs})> _playEvents;

  const WaveTasteProfile({
    required this.recentTracks,
    required this.recentArtistIds,
    required this.recentArtistMap,
    required this.allArtistMap,
    required this.likedTrackKeys,
    required this.likedArtistIds,
    required this.skippedTrackCounts,
    required this.skippedArtistCounts,
    required this.sessionCompletedArtists,
    required this.sessionSkippedArtists,
    required this.artistDisplayNames,
    required this.artistCovers,
    required List<({String key, int playedAtMs})> playEvents,
  }) : _playEvents = playEvents;

  factory WaveTasteProfile.build({
    required List<KodaHistoryEntry> history,
    required List<KodaTrack> likes,
    List<KodaArtist> favoriteArtists = const [],
    List<String> starterArtists = const [],
    List<KodaTrack> sessionCompleted = const [],
    List<KodaTrack> sessionSkipped = const [],
    required int nowMs,
  }) {
    final sorted = List<KodaHistoryEntry>.of(history)
      ..sort((a, b) => b.playedAtMs.compareTo(a.playedAtMs));

    final recentTracks = <KodaTrack>[];
    final seenT = <String>{};
    final recentArtists = <String>{};
    final recentCounts = <String, double>{};
    final allCounts = <String, double>{};
    final skipTracks = <String, int>{};
    final skipArtists = <String, int>{};
    final displayNames = <String, String>{};
    final covers = <String, String>{};
    final events = <({String key, int playedAtMs})>[];

    final threshold14d = nowMs - 14 * dayMs;

    for (final e in sorted) {
      final tk = e.track.trackKey;
      final aid = KodaTrack.normalizeSearchText(e.track.primaryArtist);
      events.add((key: tk, playedAtMs: e.playedAtMs));
      if (aid.isNotEmpty) {
        displayNames.putIfAbsent(aid, () => e.track.primaryArtist);
        if (e.track.cover.startsWith('http')) covers.putIfAbsent(aid, () => e.track.cover);
      }

      if (recentTracks.length < 24 && seenT.add(tk)) recentTracks.add(e.track);
      if (aid.isNotEmpty && recentArtists.length < 24) recentArtists.add(aid);

      if (e.skipped) {
        skipTracks[tk] = (skipTracks[tk] ?? 0) + 1;
        if (aid.isNotEmpty) skipArtists[aid] = (skipArtists[aid] ?? 0) + 1;
      } else if (aid.isNotEmpty) {
        final w = e.completed ? 1.55 : 1.0;
        allCounts[aid] = (allCounts[aid] ?? 0.0) + w;
        if (e.playedAtMs >= threshold14d) {
          recentCounts[aid] = (recentCounts[aid] ?? 0.0) + w;
        }
      }
    }

    final likedKeys = <String>{};
    final likedArts = <String>{};
    for (final t in likes) {
      likedKeys.add(t.trackKey);
      final aid = KodaTrack.normalizeSearchText(t.primaryArtist);
      if (aid.isNotEmpty) {
        likedArts.add(aid);
        displayNames.putIfAbsent(aid, () => t.primaryArtist);
        if (t.cover.startsWith('http')) covers.putIfAbsent(aid, () => t.cover);
        allCounts[aid] = (allCounts[aid] ?? 0.0) + 1.25;
        recentCounts[aid] = (recentCounts[aid] ?? 0.0) + 0.55;
      }
    }

    for (final a in favoriteArtists) {
      final aid = KodaTrack.normalizeSearchText(a.name);
      if (aid.isNotEmpty) {
        likedArts.add(aid);
        displayNames.putIfAbsent(aid, () => a.name);
        if (a.picture.startsWith('http')) covers.putIfAbsent(aid, () => a.picture);
        allCounts[aid] = (allCounts[aid] ?? 0.0) + 2.2;
        recentCounts[aid] = (recentCounts[aid] ?? 0.0) + 1.1;
      }
    }

    for (final name in starterArtists) {
      final aid = KodaTrack.normalizeSearchText(name);
      if (aid.isNotEmpty) {
        displayNames.putIfAbsent(aid, () => name);
        allCounts[aid] = (allCounts[aid] ?? 0.0) + 1.8;
        recentCounts[aid] = (recentCounts[aid] ?? 0.0) + 1.4;
      }
    }

    final sessComp = sessionCompleted
        .map((t) => KodaTrack.normalizeSearchText(t.primaryArtist))
        .where((s) => s.isNotEmpty)
        .toSet();
    final sessSkip = sessionSkipped
        .map((t) => KodaTrack.normalizeSearchText(t.primaryArtist))
        .where((s) => s.isNotEmpty)
        .toSet();

    return WaveTasteProfile(
      recentTracks: recentTracks,
      recentArtistIds: recentArtists,
      recentArtistMap: recentCounts,
      allArtistMap: allCounts,
      likedTrackKeys: likedKeys,
      likedArtistIds: likedArts,
      skippedTrackCounts: skipTracks,
      skippedArtistCounts: skipArtists,
      sessionCompletedArtists: sessComp,
      sessionSkippedArtists: sessSkip,
      artistDisplayNames: displayNames,
      artistCovers: covers,
      playEvents: events,
    );
  }

  Map<String, int> playCountsSince(int sinceMs) {
    final counts = <String, int>{};
    for (final ev in _playEvents) {
      if (sinceMs > 0 && ev.playedAtMs < sinceMs) continue;
      counts[ev.key] = (counts[ev.key] ?? 0) + 1;
    }
    return counts;
  }

  Set<String> cooldownKeys(int nowMs, int cooldownHours) {
    final threshold = nowMs - math.max(1, cooldownHours) * 3600000;
    return _playEvents.where((ev) => ev.playedAtMs >= threshold).map((ev) => ev.key).toSet();
  }

  /// Builds real percentage Taste Shades clusters (for the «Оттенки вкуса» screen & wave weighting!)
  List<KodaTasteShade> buildTasteShades(Map<String, KodaTasteWeight> savedWeights) {
    if (allArtistMap.isEmpty) return const [];
    final sorted = allArtistMap.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.take(24).toList();
    final totalW = top.fold<double>(0.0, (sum, e) => sum + e.value);
    if (totalW <= 0) return const [];

    // Group into up to 6 clean shades of 1–4 artists each (top artist heads each shade)
    final shades = <KodaTasteShade>[];
    final maxGroups = math.min(6, top.length);
    final perGroup = (top.length / maxGroups).ceil().clamp(1, 4);

    for (int i = 0; i < top.length && shades.length < 6; i += perGroup) {
      final slice = top.skip(i).take(perGroup).toList();
      if (slice.isEmpty) break;
      final groupW = slice.fold<double>(0.0, (s, e) => s + e.value);
      final pct = ((groupW / totalW) * 100).round().clamp(1, 99);
      final names = slice.map((e) => artistDisplayNames[e.key] ?? e.key).toList();
      final leadId = slice.first.key;
      final shadeId = 'shade_$leadId';
      String cov = '';
      for (final e in slice) {
        if ((artistCovers[e.key] ?? '').startsWith('http')) {
          cov = artistCovers[e.key]!;
          break;
        }
      }
      shades.add(KodaTasteShade(
        id: shadeId,
        title: names.length == 1 ? names.first : '${names.first} и ${names[1]}',
        percent: pct,
        artists: names,
        sampleCover: cov,
        weight: savedWeights[shadeId] ?? KodaTasteWeight.normal,
      ));
    }
    return shades;
  }
}

class WaveGenreProfile {
  final Map<String, int> _weights;
  const WaveGenreProfile(this._weights);

  static const Map<String, List<String>> _tagRules = {
    'underground': ['opium', 'kai angel', '9mice', 'madk1d', 'fortuna', 'arlekin', 'cupsize', 'hyperpop', 'glitch', 'underground', 'андер'],
    'rap': [' rap ', ' рэп', ' hip hop', ' hip-hop', ' хип хоп', ' хип-хоп', ' trap', ' трэп'],
    'phonk': [' phonk', ' фонк', ' drift', ' дрифт', ' memphis'],
    'rock': [' рок', ' rock', ' grunge', ' punk', ' панк', ' metal', ' метал', ' indie', ' инди'],
    'electronic': [' electro', ' электро', ' edm', ' house', ' хаус', ' techno', ' техно', ' dnb'],
    'rnb': [' rnb', ' r&b', ' soul', ' соул', ' chill', ' чилл', ' lofi', ' lo-fi', ' ambient'],
    'pop': [' pop', ' поп', ' dance', ' танц'],
    'sad': [' sad', ' груст', ' печал', ' cry', ' лирик'],
  };

  static Set<String> extractTags(KodaTrack t) {
    final src = ' ${KodaTrack.normalizeSearchText('${t.title} ${t.artistsDisplay} ${t.genre}')} ';
    final tags = <String>{};
    _tagRules.forEach((tag, keys) {
      if (keys.any(src.contains)) tags.add(tag);
    });
    return tags;
  }

  factory WaveGenreProfile.fromTracks(Iterable<KodaTrack> tracks) {
    final map = <String, int>{};
    for (final t in tracks) {
      for (final tag in extractTags(t)) {
        map[tag] = (map[tag] ?? 0) + 1;
      }
    }
    return WaveGenreProfile(map);
  }

  double similarity(KodaTrack t) {
    if (_weights.isEmpty) return 0.0;
    final tags = extractTags(t);
    if (tags.isEmpty) return 0.0;
    final total = _weights.values.fold<int>(0, (a, b) => a + b).clamp(1, 100000);
    double matched = 0.0;
    for (final tag in tags) {
      matched += (_weights[tag] ?? 0).toDouble();
    }
    return ((matched / total) * 4.0).clamp(0.0, 1.0);
  }
}

class WaveQueueQuotas {
  final int core;
  final int related;
  final int favorites;
  final int discovery;

  const WaveQueueQuotas({
    required this.core,
    required this.related,
    required this.favorites,
    required this.discovery,
  });

  factory WaveQueueQuotas.calculate(int queueSize, KodaWaveMode mode, double novelty) {
    final safeSize = math.max(1, queueSize);
    final n = novelty.clamp(0.0, 1.0);
    final (double rCore, double rRel, double rFav, double rDisc) = switch (mode) {
      KodaWaveMode.discovery => (0.15, 0.28, 0.02, 0.55),
      KodaWaveMode.favorites => (0.34, 0.24, 0.24, 0.18),
      KodaWaveMode.radio => (0.18, 0.62, 0.02, 0.18),
      KodaWaveMode.balanced => () {
          final disc = (0.22 + (n - 0.35) * 0.25).clamp(0.12, 0.44);
          const rel = 0.42;
          const fav = 0.18;
          final core = math.max(0.08, 1.0 - rel - fav - disc);
          return (core, rel, fav, disc);
        }(),
    };

    int core = (safeSize * rCore).round();
    int rel = (safeSize * rRel).round();
    int fav = (safeSize * rFav).round();
    int disc = (safeSize * rDisc).round();

    while (core + rel + fav + disc > safeSize) {
      if (fav > 0) {
        fav--;
      } else if (core > 0) {
        core--;
      } else if (rel > 0) {
        rel--;
      } else if (disc > 0) {
        disc--;
      }
    }
    while (core + rel + fav + disc < safeSize) {
      if (n >= 0.5) {
        disc++;
      } else {
        rel++;
      }
    }
    return WaveQueueQuotas(core: core, related: rel, favorites: fav, discovery: disc);
  }
}

class RankedWaveTrack {
  final KodaTrack track;
  final String key;
  final String artistId;
  final bool isNewArtist;
  final bool isLikedExact;
  final WaveBucket bucket;
  final double score;
  final KodaWaveReason reason;

  const RankedWaveTrack({
    required this.track,
    required this.key,
    required this.artistId,
    required this.isNewArtist,
    required this.isLikedExact,
    required this.bucket,
    required this.score,
    required this.reason,
  });
}

/// Smart Infinite Wave 3.0 — Multi-Provider Scoring, Taste Shades Weighting,
/// Live Session Adaptation, Strict Quotas, Anti-Repetition & Language Rotation.
class KodaWaveEngineV3 {
  static List<KodaTrack> rankAndSelect({
    required List<WaveCandidate> candidates,
    required WaveTasteProfile profile,
    required KodaWaveConfig config,
    required int nowMs,
    Map<String, KodaTasteWeight> shadeWeights = const {},
    Set<String> excludeTrackKeys = const {},
    Set<String> excludeArtistIds = const {},
    int targetSize = 30,
    bool isSeedTrackRadio = false,
  }) {
    final seedTracks = profile.recentTracks;
    final genreProfile = WaveGenreProfile.fromTracks(seedTracks);
    final cooldown = profile.cooldownKeys(nowMs, config.antiRepeatHours);
    final weekCounts = profile.playCountsSince(nowMs - 7 * WaveTasteProfile.dayMs);
    final allCounts = profile.playCountsSince(0);
    final knownArtists = profile.allArtistMap.keys.toSet();

    // Map each artist to its Taste Shade weight multiplier!
    final shades = profile.buildTasteShades(shadeWeights);
    final artistShadeMul = <String, double>{};
    for (final sh in shades) {
      for (final aName in sh.artists) {
        artistShadeMul[KodaTrack.normalizeSearchText(aName)] = sh.weight.multiplier;
      }
    }

    final maxRecentW = profile.recentArtistMap.values.fold<double>(1.0, math.max);
    final maxAllW = profile.allArtistMap.values.fold<double>(1.0, math.max);

    final effectiveMode = isSeedTrackRadio ? KodaWaveMode.radio : config.mode;
    final effectiveNovelty = switch (effectiveMode) {
      KodaWaveMode.favorites => 0.14,
      KodaWaveMode.discovery => 0.80,
      KodaWaveMode.radio => 0.45,
      KodaWaveMode.balanced => config.novelty,
    };
    final allowLikedExact = effectiveMode == KodaWaveMode.favorites;
    final rng = math.Random(nowMs % 9973);

    final ranked = <RankedWaveTrack>[];
    for (final c in candidates) {
      final track = c.track;
      final key = track.trackKey;
      final aid = c.artistId;
      final shadeMul = artistShadeMul[aid] ?? 1.0;

      if (key.isEmpty ||
          !c.isTracklike ||
          shadeMul <= 0.001 || // Hard-muted shade ("Нет")!
          excludeTrackKeys.contains(key) ||
          excludeArtistIds.contains(aid) ||
          cooldown.contains(key) ||
          (weekCounts[key] ?? 0) >= config.maxPlaysPerWeek) {
        continue;
      }

      final isLikedExact = profile.likedTrackKeys.contains(key);
      if (isLikedExact && !allowLikedExact) continue;

      final artistRecent = (profile.recentArtistMap[aid] ?? 0.0) / maxRecentW;
      final artistAll = (profile.allArtistMap[aid] ?? 0.0) / maxAllW;
      final isNewArtist = !knownArtists.contains(aid);
      final isLikedArtist = profile.likedArtistIds.contains(aid);
      final inSessionCompleted = profile.sessionCompletedArtists.contains(aid);
      final inSessionSkipped = profile.sessionSkippedArtists.contains(aid);

      final likedBoost = isLikedExact
          ? (effectiveMode == KodaWaveMode.favorites ? 0.65 : 0.35)
          : (isLikedArtist ? (effectiveMode == KodaWaveMode.favorites ? 0.40 : 0.28) : 0.0);

      final playedTotal = (allCounts[key] ?? 0).toDouble();
      final bucket = c.bucket;
      final repeatPenalty = (1.0 - effectiveNovelty) * math.min(2.8, playedTotal / 4.0);
      final skipPenalty = (profile.skippedTrackCounts[key] ?? 0) * 1.5 +
          math.min(2.2, (profile.skippedArtistCounts[aid] ?? 0) * 0.5) +
          (inSessionSkipped ? 1.35 : 0.0);

      final sessionBonus = (c.origins.contains(WaveCandidateOrigin.sessionAdapt) ? 1.15 : 0.0) +
          (inSessionCompleted ? 0.75 : 0.0);

      final noveltyBonus = playedTotal <= 0 ? 1.2 * effectiveNovelty : 0.15 * effectiveNovelty;
      final newArtistBonus = isNewArtist ? 1.65 * effectiveNovelty : 0.0;
      final familiarPenalty = isNewArtist
          ? 0.0
          : effectiveNovelty * (0.90 + artistAll * 1.10 + artistRecent * 0.55);
      final simBonus = profile.recentArtistIds.contains(aid) ? 0.85 : 0.25;
      final genreSim = genreProfile.similarity(track);
      final genreBonus = (effectiveMode == KodaWaveMode.balanced || effectiveMode == KodaWaveMode.radio)
          ? 1.55 * genreSim
          : 1.15 * genreSim;
      final bucketBonus = _bucketBonus(effectiveMode, bucket);

      // Gentle provider preference bonus when user selects a specific source
      double providerBonus = 0.0;
      if (config.source == KodaWaveSource.vk && track.provider == 'vk') providerBonus = 0.85;
      if (config.source == KodaWaveSource.youtube && track.provider == 'youtube') providerBonus = 0.85;
      if (config.source == KodaWaveSource.soundcloud && track.provider == 'soundcloud') providerBonus = 0.85;
      if (config.source == KodaWaveSource.yandex && track.provider == 'yandex') providerBonus = 0.85;
      if (config.source == KodaWaveSource.deezer && (track.provider == 'deezer' || track.provider == 'itunes')) {
        providerBonus = 0.85;
      }

      // Micro-jitter keeps infinite wave fresh across refreshes without breaking ranking
      final microJitter = (rng.nextDouble() - 0.5) * 0.18;

      double rawScore = switch (effectiveMode) {
        KodaWaveMode.balanced => 1.8 * artistRecent +
            0.85 * artistAll +
            0.9 * likedBoost +
            simBonus +
            genreBonus +
            sessionBonus +
            noveltyBonus +
            newArtistBonus +
            bucketBonus +
            providerBonus -
            familiarPenalty -
            repeatPenalty -
            skipPenalty,
        KodaWaveMode.discovery => 0.6 * artistRecent +
            0.5 * artistAll +
            0.5 * likedBoost +
            0.9 * genreBonus +
            sessionBonus +
            1.95 * noveltyBonus +
            1.85 * newArtistBonus +
            bucketBonus +
            providerBonus -
            repeatPenalty * 0.85 -
            skipPenalty,
        KodaWaveMode.favorites => 0.85 * artistRecent +
            1.55 * artistAll +
            1.4 * likedBoost +
            0.8 * simBonus +
            0.85 * genreBonus +
            sessionBonus +
            bucketBonus +
            providerBonus -
            repeatPenalty -
            skipPenalty,
        KodaWaveMode.radio => 1.1 * artistRecent +
            1.1 * artistAll +
            0.75 * likedBoost +
            1.15 * simBonus +
            1.35 * genreBonus +
            sessionBonus +
            noveltyBonus +
            newArtistBonus +
            bucketBonus +
            providerBonus -
            familiarPenalty -
            repeatPenalty -
            skipPenalty,
      };

      // Apply user's Taste Shade multiplier ("Чаще 1.85x" / "Реже 0.42x")
      if (shadeMul > 1.01) {
        rawScore += 1.25 * (shadeMul - 1.0);
      } else if (shadeMul < 0.99) {
        rawScore -= 1.45 * (1.0 - shadeMul);
      }
      final score = rawScore + microJitter;

      final reason = isSeedTrackRadio
          ? KodaWaveReason.seedTrack
          : _selectReason(
              isLikedExact,
              c.origins.contains(WaveCandidateOrigin.sessionAdapt),
              playedTotal,
              isNewArtist,
              artistRecent,
              artistAll,
              genreSim,
            );

      ranked.add(RankedWaveTrack(
        track: track.copyWith(waveReason: reason),
        key: key,
        artistId: aid,
        isNewArtist: isNewArtist,
        isLikedExact: isLikedExact,
        bucket: bucket,
        score: score,
        reason: reason,
      ));
    }

    ranked.sort((a, b) {
      final cmp = b.score.compareTo(a.score);
      return cmp != 0 ? cmp : a.key.compareTo(b.key);
    });

    final quotas = WaveQueueQuotas.calculate(targetSize, effectiveMode, effectiveNovelty);
    return _selectRanked(ranked, config, quotas, targetSize, effectiveMode);
  }

  static double _bucketBonus(KodaWaveMode mode, WaveBucket bucket) {
    if (mode == KodaWaveMode.favorites && bucket == WaveBucket.favorites) return 1.45;
    if (mode == KodaWaveMode.radio && bucket == WaveBucket.related) return 1.35;
    if (mode == KodaWaveMode.discovery && bucket == WaveBucket.discovery) return 1.25;
    if (mode == KodaWaveMode.balanced) {
      if (bucket == WaveBucket.core) return 0.65;
      if (bucket == WaveBucket.related) return 0.72;
      if (bucket == WaveBucket.discovery) return 0.48;
    }
    return 0.0;
  }

  static KodaWaveReason _selectReason(
    bool liked,
    bool sessionAdapt,
    double playedTotal,
    bool newArtist,
    double artistRecent,
    double artistAll,
    double genreSim,
  ) {
    if (liked) return KodaWaveReason.liked;
    if (sessionAdapt) return KodaWaveReason.sessionMatch;
    if (playedTotal <= 0 || newArtist) return KodaWaveReason.newDiscovery;
    if (artistRecent > 0.5) return KodaWaveReason.recentArtist;
    if (artistAll > 0.55) return KodaWaveReason.favoriteArtist;
    if (genreSim >= 0.28) return KodaWaveReason.genreMatch;
    return KodaWaveReason.tasteMatch;
  }

  static List<KodaTrack> _selectRanked(
    List<RankedWaveTrack> ranked,
    KodaWaveConfig config,
    WaveQueueQuotas quotas,
    int queueSize,
    KodaWaveMode mode,
  ) {
    final pool = List<RankedWaveTrack>.of(ranked);
    final selected = <RankedWaveTrack>[];
    final likedCap = mode == KodaWaveMode.favorites ? (queueSize * 0.25).ceil() : 0;
    int pickedNew = 0;
    int pickedLiked = 0;
    int langCursor = 0;

    void pickBucket(WaveBucket? targetBucket, int targetCount) {
      int pickedForBucket = 0;
      while (selected.length < queueSize && pickedForBucket < targetCount && pool.isNotEmpty) {
        final prefLang = config.languageRotation.isEmpty
            ? null
            : config.languageRotation[langCursor % config.languageRotation.length];

        int? pickIdx;
        for (final requireLang in [true, false]) {
          if (pickIdx != null) break;
          for (int i = 0; i < pool.length; i++) {
            final item = pool[i];
            if (targetBucket != null && item.bucket != targetBucket) continue;
            if (!_streakAllowed(selected, item.artistId, config.maxArtistStreak)) continue;
            if (item.isLikedExact &&
                (pickedLiked >= likedCap || (selected.isNotEmpty && selected.last.isLikedExact))) {
              continue;
            }
            if (targetBucket == WaveBucket.discovery &&
                pickedNew + 1 <= quotas.discovery &&
                !item.isNewArtist) {
              continue;
            }
            if (requireLang &&
                prefLang != null &&
                detectLanguage(item.track.title, item.track.artistsDisplay) != prefLang) {
              continue;
            }
            pickIdx = i;
            break;
          }
        }
        if (pickIdx == null) break;
        final chosen = pool.removeAt(pickIdx);
        if (chosen.isNewArtist) pickedNew++;
        if (chosen.isLikedExact) pickedLiked++;
        selected.add(chosen);
        pickedForBucket++;
        if (config.languageRotation.isNotEmpty) langCursor++;
      }
    }

    // Interleave buckets cleanly instead of clumping all Favorites at the start!
    final roundQuotas = <WaveBucket, int>{
      WaveBucket.core: quotas.core,
      WaveBucket.related: quotas.related,
      WaveBucket.discovery: quotas.discovery,
      WaveBucket.favorites: quotas.favorites,
    };
    final order = mode == KodaWaveMode.discovery
        ? const [WaveBucket.discovery, WaveBucket.related, WaveBucket.core, WaveBucket.favorites]
        : (mode == KodaWaveMode.favorites
            ? const [WaveBucket.favorites, WaveBucket.core, WaveBucket.related, WaveBucket.discovery]
            : const [WaveBucket.related, WaveBucket.core, WaveBucket.discovery, WaveBucket.favorites]);

    bool progressed = true;
    while (selected.length < queueSize && pool.isNotEmpty && progressed) {
      progressed = false;
      for (final b in order) {
        final rem = roundQuotas[b] ?? 0;
        if (rem <= 0) continue;
        final before = selected.length;
        pickBucket(b, 1);
        if (selected.length > before) {
          roundQuotas[b] = rem - 1;
          progressed = true;
        }
      }
    }
    // Backfill remaining slots cleanly from best overall candidates
    pickBucket(null, queueSize - selected.length);

    return selected.map((r) => r.track).toList();
  }

  static bool _streakAllowed(List<RankedWaveTrack> current, String artistId, int maxStreak) {
    if (current.isEmpty) return true;
    if (current.last.artistId != artistId) return true;
    int streak = 0;
    for (int i = current.length - 1; i >= 0; i--) {
      if (current[i].artistId == artistId) {
        streak++;
      } else {
        break;
      }
    }
    return streak < math.max(1, maxStreak);
  }

  static String detectLanguage(String title, String artist) {
    int cyr = 0;
    int lat = 0;
    for (final r in '$title $artist'.runes) {
      if ((r >= 65 && r <= 90) || (r >= 97 && r <= 122)) {
        lat++;
      } else if (r >= 0x0400 && r <= 0x04FF) {
        cyr++;
      }
    }
    if (cyr == 0 && lat == 0) return 'other';
    return (cyr >= lat && cyr > 0) ? 'ru' : 'en';
  }
}
