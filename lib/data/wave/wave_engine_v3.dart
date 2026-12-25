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
  String get cleanTitleKey => KodaTrack.normalizeSearchText(KodaTrack.cleanTitle(track.title));
  bool get isTracklike => isTracklikeTrack(track);
}

bool isTracklikeTrack(KodaTrack track) {
  if (track.title.trim().isEmpty || track.primaryArtist.trim().isEmpty) return false;
  if (track.duration > 0 && (track.duration < 45 || track.duration > 10 * 60)) return false;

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
    ' slowed + reverb',
    ' slowed & reverb',
    ' slowed and reverb',
    '(slowed',
    '[slowed',
    'sped up',
    'speed up',
    'nightcore',
    '8d audio',
    '(8d',
    '[8d',
    'bass boosted',
    'bassboost',
    'сниппет',
    'snippet',
    'караоке',
    'karaoke',
    'кавер',
    'cover by',
    'минус)',
    'минус]',
    ' 1 hour',
    ' mix 202',
    ' dj set',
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
    ' type beat ',
    ' free beat ',
    ' sped up ',
    ' speed up ',
    ' nightcore ',
    ' bass boosted ',
    ' snippet ',
    ' сниппет ',
    ' karaoke ',
    ' караоке ',
    ' минус ',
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
  final Map<String, double> recentArtistMap; // 14-day window
  final Map<String, double> allArtistMap; // All-time + likes + favorite artists + starter taste
  final Set<String> likedTrackKeys;
  final Set<String> likedArtistIds;
  final Map<String, int> skippedTrackCounts;
  final Map<String, int> skippedArtistCounts;
  final Set<String> sessionCompletedArtists;
  final Set<String> sessionSkippedArtists;
  final Map<String, String> artistDisplayNames;
  final Map<String, String> artistCovers;
  final Map<String, String> artistSampleGenres;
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
    required this.artistSampleGenres,
    required List<({String key, int playedAtMs})> playEvents,
  }) : _playEvents = playEvents;

  factory WaveTasteProfile.build({
    required List<KodaHistoryEntry> history,
    required List<KodaTrack> likes,
    List<KodaArtist> favoriteArtists = const [],
    List<String> starterArtists = const [],
    List<KodaTrack> sessionCompleted = const [],
    List<KodaTrack> sessionSkipped = const [],
    Map<String, int> extraSkipTrackCounts = const {},
    Map<String, int> extraSkipArtistCounts = const {},
    required int nowMs,
  }) {
    final sorted = List<KodaHistoryEntry>.of(history)
      ..sort((a, b) => b.playedAtMs.compareTo(a.playedAtMs));

    final recentTracks = <KodaTrack>[];
    final seenT = <String>{};
    final recentArtists = <String>{};
    final recentCounts = <String, double>{};
    final allCounts = <String, double>{};
    final skipTracks = Map<String, int>.from(extraSkipTrackCounts);
    final skipArtists = Map<String, int>.from(extraSkipArtistCounts);
    final displayNames = <String, String>{};
    final covers = <String, String>{};
    final genres = <String, String>{};
    final events = <({String key, int playedAtMs})>[];

    final threshold14d = nowMs - 14 * dayMs;

    for (final e in sorted) {
      final tk = e.track.trackKey;
      final aid = KodaTrack.normalizeSearchText(e.track.primaryArtist);
      events.add((key: tk, playedAtMs: e.playedAtMs));
      if (aid.isNotEmpty) {
        displayNames.putIfAbsent(aid, () => e.track.primaryArtist);
        if (e.track.cover.startsWith('http')) covers.putIfAbsent(aid, () => e.track.cover);
        if (e.track.genre.isNotEmpty) genres.putIfAbsent(aid, () => e.track.genre);
      }

      if (!e.skipped && recentTracks.length < 24 && seenT.add(tk)) recentTracks.add(e.track);
      if (!e.skipped && aid.isNotEmpty && recentArtists.length < 24) recentArtists.add(aid);

      if (e.skipped) {
        skipTracks[tk] = (skipTracks[tk] ?? 0) + 1;
        if (aid.isNotEmpty) skipArtists[aid] = (skipArtists[aid] ?? 0) + 1;
      } else if (aid.isNotEmpty) {
        final w = e.completed ? 1.65 : 1.0;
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
        if (t.genre.isNotEmpty) genres.putIfAbsent(aid, () => t.genre);
        allCounts[aid] = (allCounts[aid] ?? 0.0) + 2.15;
        recentCounts[aid] = (recentCounts[aid] ?? 0.0) + 1.35;
      }
    }

    for (final a in favoriteArtists) {
      final aid = KodaTrack.normalizeSearchText(a.name);
      if (aid.isNotEmpty) {
        likedArts.add(aid);
        displayNames.putIfAbsent(aid, () => a.name);
        if (a.picture.startsWith('http')) covers.putIfAbsent(aid, () => a.picture);
        if (a.genre.isNotEmpty) genres.putIfAbsent(aid, () => a.genre);
        allCounts[aid] = (allCounts[aid] ?? 0.0) + 2.4;
        recentCounts[aid] = (recentCounts[aid] ?? 0.0) + 1.25;
      }
    }

    final starterScale = (likes.length + sorted.length) >= 12 ? 0.45 : 1.35;
    for (final name in starterArtists) {
      final aid = KodaTrack.normalizeSearchText(name);
      if (aid.isNotEmpty) {
        displayNames.putIfAbsent(aid, () => name);
        allCounts[aid] = (allCounts[aid] ?? 0.0) + 1.2 * starterScale;
        recentCounts[aid] = (recentCounts[aid] ?? 0.0) + 0.9 * starterScale;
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
      artistSampleGenres: genres,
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

  /// Classifies an artist into a genuine musical vibe bucket so Taste Shades never mash
  /// unrelated styles together (e.g. never glues Travis Scott with Пошлая Молли!).
  static ({String bucketId, String vibeLabel}) _classifyArtistVibe(String artistName, String genre) {
    final low = '${artistName.toLowerCase()} ${genre.toLowerCase()}';
    final isRu = RegExp(r'[а-яё]').hasMatch(artistName.toLowerCase()) ||
        const [
          'madk1d', 'kai angel', '9mice', 'fortuna', 'arlekin', 'cupsize', 'mafanya',
          'saluki', 'anikv', 'friendly thug', 'kussia', 'elox1m', 'fallen777', 'sqwore',
          '17 seventeen', 'shadowraze', 'lovecult', 'yasmi', 'face', 'gone.fludd', 'gone fludd',
          'morgenshtern', 'lida', 'macan', 'big baby tape', 'kizaru', 'pharaoh', 'heronwater',
          'mayot', 'bushido zho', 'og buda', 'obladaet', 'scally milano', 'toxis', 'voskresenskii',
          'dekma', 'dexter', 'dmtboy', 'mzlff', 'cmh', 'pyrokinesis', 'три дня дождя', 'пошлая молли',
          'серега пират', 'тёмный принц', 'скриптонит', 'овсянкин', 'лизо4ка', 'юпи',
        ].any(low.contains);

    if (const ['kai angel', '9mice', 'madk1d', 'fortuna', 'arlekin', 'mafanya', 'elox1m', 'fallen777', 'kussia', 'sqwore', '17 seventeen', 'тёмный принц', 'лизо4ка', 'opium', 'hyperpop', 'glitch', 'андерграунд', 'новая школа'].any(low.contains)) {
      return (bucketId: 'ru_underground', vibeLabel: 'Андерграунд · Новая школа');
    }
    if (const ['cupsize', 'пошлая молли', 'три дня дождя', 'серега пират', 'rock', 'рок', 'punk', 'панк', 'indie', 'инди', 'grunge', 'alt', 'альтернатива', 'metal'].any(low.contains)) {
      return (bucketId: isRu ? 'ru_alt_rock' : 'en_alt_rock', vibeLabel: isRu ? 'Инди и альтернатива' : 'Alt & Indie');
    }
    if (const ['dvrst', 'kordhell', 'lxst', 'phonk', 'фонк', 'justice', 'daft punk', 'fred again', 'electro', 'электро', 'house', 'techno', 'edm', 'dnb'].any(low.contains)) {
      return (bucketId: 'electronic_phonk', vibeLabel: 'Электроника и фонк');
    }
    if (const ['weeknd', 'frank ocean', 'anikv', 'sza', 'joji', 'r&b', 'rnb', 'soul', 'chill', 'lofi'].any(low.contains)) {
      return (bucketId: 'rnb_soul', vibeLabel: 'R&B и атмосферный вайб');
    }
    if (isRu) {
      return (bucketId: 'ru_hiphop', vibeLabel: 'Русский хип-хоп и рэп');
    }
    return (bucketId: 'global_hiphop', vibeLabel: 'Зарубежный хип-хоп и трэп');
  }

  /// Builds real, musically coherent Taste Shades clusters (grouped by real vibe & language!)
  List<KodaTasteShade> buildTasteShades(Map<String, KodaTasteWeight> savedWeights) {
    if (allArtistMap.isEmpty) return const [];
    final sorted = allArtistMap.entries.toList()..sort((a, b) => b.value.compareTo(a.value));
    final top = sorted.take(32).toList();
    final totalW = top.fold<double>(0.0, (sum, e) => sum + e.value);
    if (totalW <= 0) return const [];

    final grouped = <String, ({String vibeLabel, double weight, List<MapEntry<String, double>> items})>{};
    for (final entry in top) {
      final name = artistDisplayNames[entry.key] ?? entry.key;
      final genre = artistSampleGenres[entry.key] ?? '';
      final cls = _classifyArtistVibe(name, genre);
      final cur = grouped[cls.bucketId];
      if (cur == null) {
        grouped[cls.bucketId] = (vibeLabel: cls.vibeLabel, weight: entry.value, items: [entry]);
      } else {
        cur.items.add(entry);
        grouped[cls.bucketId] = (vibeLabel: cur.vibeLabel, weight: cur.weight + entry.value, items: cur.items);
      }
    }

    final sortedGroups = grouped.entries.toList()..sort((a, b) => b.value.weight.compareTo(a.value.weight));
    final shades = <KodaTasteShade>[];
    for (final g in sortedGroups.take(6)) {
      final pct = ((g.value.weight / totalW) * 100).round().clamp(1, 99);
      final names = g.value.items.map((e) => artistDisplayNames[e.key] ?? e.key).toList();
      final shadeId = 'vibe_${g.key}';
      String cov = '';
      for (final e in g.value.items) {
        if ((artistCovers[e.key] ?? '').startsWith('http')) {
          cov = artistCovers[e.key]!;
          break;
        }
      }
      final headTitle = names.length == 1
          ? names.first
          : (names.length == 2 ? '${names[0]} и ${names[1]}' : '${names[0]}, ${names[1]} и др.');
      shades.add(KodaTasteShade(
        id: shadeId,
        title: headTitle,
        vibeLabel: g.value.vibeLabel,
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
    'underground': ['opium', 'kai angel', '9mice', 'madk1d', 'fortuna', 'arlekin', 'cupsize', 'hyperpop', 'glitch', 'underground', 'андер', 'тёмный принц', 'mafanya', 'sqwore'],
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
      KodaWaveMode.discovery => (0.10, 0.32, 0.02, 0.56),
      KodaWaveMode.favorites => (0.34, 0.24, 0.24, 0.18),
      KodaWaveMode.radio => (0.14, 0.66, 0.02, 0.18),
      KodaWaveMode.balanced => () {
          final disc = (0.24 + (n - 0.35) * 0.25).clamp(0.14, 0.45);
          const rel = 0.46;
          const fav = 0.16;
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
  final String cleanTitleKey;
  final String artistId;
  final bool isNewArtist;
  final bool isLikedExact;
  final WaveBucket bucket;
  final double score;
  final KodaWaveReason reason;

  const RankedWaveTrack({
    required this.track,
    required this.key,
    required this.cleanTitleKey,
    required this.artistId,
    required this.isNewArtist,
    required this.isLikedExact,
    required this.bucket,
    required this.score,
    required this.reason,
  });
}

/// Smart Infinite Wave 4.0 — Dotify-grade Multi-Seed Related Chaining,
/// Hard Per-Artist Batch Cap (max 1–2 tracks per artist per wave),
/// Deduplication across reuploads, Semantic Taste Shades & Live Session Adaptation.
class KodaWaveEngineV3 {
  static List<KodaTrack> rankAndSelect({
    required List<WaveCandidate> candidates,
    required WaveTasteProfile profile,
    required KodaWaveConfig config,
    required int nowMs,
    Map<String, KodaTasteWeight> shadeWeights = const {},
    Set<String> excludeTrackKeys = const {},
    Set<String> excludeArtistIds = const {},
    Set<String> excludeTitleArtistKeys = const {},
    List<KodaTrack> tasteGenreTracks = const [],
    double? langRatioRu,
    int targetSize = 30,
    bool isSeedTrackRadio = false,
  }) {
    final seedTracks = [...profile.recentTracks, ...tasteGenreTracks.take(40)];
    final genreProfile = WaveGenreProfile.fromTracks(seedTracks);
    final cooldown = profile.cooldownKeys(nowMs, config.antiRepeatHours);
    final weekCounts = profile.playCountsSince(nowMs - 7 * WaveTasteProfile.dayMs);
    final allCounts = profile.playCountsSince(0);
    final knownArtists = profile.allArtistMap.keys.toSet();

    // Map each known artist AND each vibe bucket to the user's Taste Shade weight!
    final shades = profile.buildTasteShades(shadeWeights);
    final artistShadeMul = <String, double>{};
    final vibeShadeMul = <String, double>{};
    for (final sh in shades) {
      vibeShadeMul[sh.id] = sh.weight.multiplier;
      for (final aName in sh.artists) {
        artistShadeMul[KodaTrack.normalizeSearchText(aName)] = sh.weight.multiplier;
      }
    }

    final maxRecentW = profile.recentArtistMap.values.fold<double>(1.0, math.max);
    final maxAllW = profile.allArtistMap.values.fold<double>(1.0, math.max);

    final effectiveMode = isSeedTrackRadio ? KodaWaveMode.radio : config.mode;
    final effectiveNovelty = switch (effectiveMode) {
      KodaWaveMode.favorites => 0.14,
      KodaWaveMode.discovery => 0.82,
      KodaWaveMode.radio => 0.48,
      KodaWaveMode.balanced => config.novelty,
    };
    final allowLikedExact = effectiveMode == KodaWaveMode.favorites;
    final rng = math.Random(nowMs % 9973);

    final ranked = <RankedWaveTrack>[];
    for (final c in candidates) {
      final track = c.track;
      final key = track.trackKey;
      final aid = c.artistId;
      final vibeId = 'vibe_${WaveTasteProfile._classifyArtistVibe(track.primaryArtist, track.genre).bucketId}';
      final shadeMul = artistShadeMul[aid] ?? vibeShadeMul[vibeId] ?? 1.0;

      final taKey = '${aid}__${c.cleanTitleKey}';
      if (key.isEmpty ||
          !c.isTracklike ||
          shadeMul <= 0.001 || // Hard-muted shade ("Нет")!
          excludeTrackKeys.contains(key) ||
          excludeArtistIds.contains(aid) ||
          (c.cleanTitleKey.length >= 3 && excludeTitleArtistKeys.contains(taKey)) ||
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
          : (isLikedArtist ? (effectiveMode == KodaWaveMode.favorites ? 0.45 : 0.30) : 0.0);

      final playedTotal = (allCounts[key] ?? 0).toDouble();
      final bucket = c.bucket;
      final repeatPenalty = (1.0 - effectiveNovelty) * math.min(2.8, playedTotal / 4.0);
      final skipPenalty = (profile.skippedTrackCounts[key] ?? 0) * 1.8 +
          math.min(2.6, (profile.skippedArtistCounts[aid] ?? 0) * 0.65) +
          (inSessionSkipped ? 1.75 : 0.0);

      final sessionBonus = (c.origins.contains(WaveCandidateOrigin.sessionAdapt) ? 1.25 : 0.0) +
          (inSessionCompleted ? 0.85 : 0.0);

      // Multi-origin consensus boost (track appeared across 2+ seed chains!)
      final consensusBonus = c.origins.length > 1 ? 0.55 * (c.origins.length - 1) : 0.0;

      final noveltyBonus = playedTotal <= 0 ? 1.25 * effectiveNovelty : 0.15 * effectiveNovelty;
      final newArtistBonus = isNewArtist ? 1.70 * effectiveNovelty : 0.0;
      final familiarPenalty = isNewArtist
          ? 0.0
          : effectiveNovelty * (0.85 + artistAll * 1.05 + artistRecent * 0.50);
      final simBonus = profile.recentArtistIds.contains(aid) ? 0.85 : 0.28;
      final genreSim = genreProfile.similarity(track);
      final genreBonus = (effectiveMode == KodaWaveMode.balanced || effectiveMode == KodaWaveMode.radio)
          ? 1.60 * genreSim
          : 1.20 * genreSim;
      final bucketBonus = _bucketBonus(effectiveMode, bucket);

      double providerBonus = 0.0;
      if (config.source == KodaWaveSource.vk && track.provider == 'vk') providerBonus = 0.85;
      if (config.source == KodaWaveSource.youtube && track.provider == 'youtube') providerBonus = 0.85;
      if (config.source == KodaWaveSource.soundcloud && track.provider == 'soundcloud') providerBonus = 0.85;
      if (config.source == KodaWaveSource.yandex && track.provider == 'yandex') providerBonus = 0.85;
      if (config.source == KodaWaveSource.deezer && (track.provider == 'deezer' || track.provider == 'itunes')) {
        providerBonus = 0.85;
      }

      double langAffinity = 0.0;
      if (config.languageRotation.isEmpty && langRatioRu != null) {
        final trLang = detectLanguage(track.title, track.artistsDisplay);
        if (langRatioRu >= 0.65) {
          langAffinity = trLang == 'ru' ? 0.55 : (trLang == 'en' ? -0.40 : 0.0);
        } else if (langRatioRu <= 0.25) {
          langAffinity = trLang == 'en' ? 0.50 : (trLang == 'ru' ? -0.45 : 0.0);
        }
      }

      final microJitter = (rng.nextDouble() - 0.5) * 0.22;

      double rawScore = langAffinity + switch (effectiveMode) {
        KodaWaveMode.balanced => 1.75 * artistRecent +
            0.85 * artistAll +
            0.9 * likedBoost +
            simBonus +
            genreBonus +
            sessionBonus +
            consensusBonus +
            noveltyBonus +
            newArtistBonus +
            bucketBonus +
            providerBonus -
            familiarPenalty -
            repeatPenalty -
            skipPenalty,
        KodaWaveMode.discovery => 0.55 * artistRecent +
            0.45 * artistAll +
            0.5 * likedBoost +
            0.95 * genreBonus +
            sessionBonus +
            consensusBonus +
            2.0 * noveltyBonus +
            1.95 * newArtistBonus +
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
            consensusBonus +
            bucketBonus +
            providerBonus -
            repeatPenalty -
            skipPenalty,
        KodaWaveMode.radio => 1.05 * artistRecent +
            1.05 * artistAll +
            0.75 * likedBoost +
            1.2 * simBonus +
            1.4 * genreBonus +
            sessionBonus +
            consensusBonus +
            noveltyBonus +
            newArtistBonus +
            bucketBonus +
            providerBonus -
            familiarPenalty -
            repeatPenalty -
            skipPenalty,
      };

      // Strong Shade weighting ("Чаще" boosts clearly, "Реже" suppresses strongly)
      if (shadeMul > 1.01) {
        rawScore += 1.65 * (shadeMul - 1.0);
      } else if (shadeMul < 0.99) {
        rawScore -= 1.95 * (1.0 - shadeMul);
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
        cleanTitleKey: c.cleanTitleKey,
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
    if (mode == KodaWaveMode.radio && bucket == WaveBucket.related) return 1.40;
    if (mode == KodaWaveMode.discovery && bucket == WaveBucket.discovery) return 1.30;
    if (mode == KodaWaveMode.balanced) {
      if (bucket == WaveBucket.related) return 0.85;
      if (bucket == WaveBucket.core) return 0.65;
      if (bucket == WaveBucket.discovery) return 0.55;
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
    final artistCounts = <String, int>{};
    final seenTitles = <String>{};

    // Dotify-grade diversity: NEVER let one artist flood the wave!
    // Pass 1 enforces strict cap (1 track per artist in Discovery/Radio, max 2 in Balanced/Favorites).
    // Never back-to-back same artist (`maxConsecutive = 1`) unless pool is exhausted!
    final int strictPerArtistCap = (mode == KodaWaveMode.discovery || mode == KodaWaveMode.radio) ? 1 : 2;
    final likedCap = mode == KodaWaveMode.favorites ? (queueSize * 0.25).ceil() : 0;
    int pickedNew = 0;
    int pickedLiked = 0;
    int langCursor = 0;

    void pickOne(WaveBucket? targetBucket, {required int maxPerArtist, required bool preventConsecutive}) {
      if (selected.length >= queueSize || pool.isEmpty) return;
      final prefLang = config.languageRotation.isEmpty
          ? null
          : config.languageRotation[langCursor % config.languageRotation.length];

      int? pickIdx;
      for (final requireLang in [true, false]) {
        if (pickIdx != null) break;
        for (int i = 0; i < pool.length; i++) {
          final item = pool[i];
          if (targetBucket != null && item.bucket != targetBucket) continue;
          if ((artistCounts[item.artistId] ?? 0) >= maxPerArtist) continue;
          if (preventConsecutive && selected.isNotEmpty && selected.last.artistId == item.artistId) continue;
          if (item.cleanTitleKey.length >= 4 && seenTitles.contains(item.cleanTitleKey)) continue;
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
      if (pickIdx == null) return;
      final chosen = pool.removeAt(pickIdx);
      artistCounts[chosen.artistId] = (artistCounts[chosen.artistId] ?? 0) + 1;
      if (chosen.cleanTitleKey.length >= 4) seenTitles.add(chosen.cleanTitleKey);
      if (chosen.isNewArtist) pickedNew++;
      if (chosen.isLikedExact) pickedLiked++;
      selected.add(chosen);
      if (config.languageRotation.isNotEmpty) langCursor++;
    }

    final roundQuotas = <WaveBucket, int>{
      WaveBucket.related: quotas.related,
      WaveBucket.core: quotas.core,
      WaveBucket.discovery: quotas.discovery,
      WaveBucket.favorites: quotas.favorites,
    };
    final order = mode == KodaWaveMode.discovery
        ? const [WaveBucket.discovery, WaveBucket.related, WaveBucket.core, WaveBucket.favorites]
        : (mode == KodaWaveMode.favorites
            ? const [WaveBucket.favorites, WaveBucket.core, WaveBucket.related, WaveBucket.discovery]
            : const [WaveBucket.related, WaveBucket.discovery, WaveBucket.core, WaveBucket.favorites]);

    // Pass 1: Interleaved buckets with strict per-artist cap & zero back-to-back repeats
    bool progressed = true;
    while (selected.length < queueSize && pool.isNotEmpty && progressed) {
      progressed = false;
      for (final b in order) {
        final rem = roundQuotas[b] ?? 0;
        if (rem <= 0) continue;
        final before = selected.length;
        pickOne(b, maxPerArtist: strictPerArtistCap, preventConsecutive: true);
        if (selected.length > before) {
          roundQuotas[b] = rem - 1;
          progressed = true;
        }
      }
    }

    // Pass 2: Fill remaining slots from any bucket while STILL enforcing strictPerArtistCap & no consecutive!
    while (selected.length < queueSize && pool.isNotEmpty) {
      final before = selected.length;
      pickOne(null, maxPerArtist: strictPerArtistCap, preventConsecutive: true);
      if (selected.length == before) break;
    }

    // Pass 3 (only if pool was tiny): relax to max 3 per artist, still avoiding back-to-back
    while (selected.length < queueSize && pool.isNotEmpty) {
      final before = selected.length;
      pickOne(null, maxPerArtist: 3, preventConsecutive: true);
      if (selected.length == before) break;
    }

    return selected.map((r) => r.track).toList();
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
