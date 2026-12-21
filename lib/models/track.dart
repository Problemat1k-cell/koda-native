class KodaTrack {
  final String id;
  final String? ymId;
  final String title;
  final String artist;
  final List<String> artists;
  final String album;
  final String cover;
  final int duration;
  final int? catalogDuration;
  final String genre;
  final String? directAudioUrl;

  const KodaTrack({
    required this.id,
    this.ymId,
    required this.title,
    required this.artist,
    required this.artists,
    this.album = '',
    this.cover = '',
    this.duration = 0,
    this.catalogDuration,
    this.genre = '',
    this.directAudioUrl,
  });

  static final RegExp _cleanTitleRe = RegExp(
    r'\s*[\(\[]\s*(?:from\b|ost\b|soundtrack|prod\.?|produced\s+by|feat\.?|ft\.?|with\b|explicit|clean(?:\s+version)?|censored|edited|radio\s*edit|цензур[а-яё]*|без\s+мата|remaster(?:ed)?|deluxe.*|single\s+version|album\s+version|official.*|audio|video|bonus.*|lyric.*|music\s+video)[^\)\]]*(?:[\)\]]|$)',
    caseSensitive: false,
  );

  static final RegExp _nonAlnumRe = RegExp(r'[^a-zа-яё0-9]', caseSensitive: false);

  static String cleanTitle(String raw) {
    final t = raw
        .replaceAll('…', '...')
        .replaceAll(_cleanTitleRe, '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return t.isEmpty ? raw.trim() : t;
  }

  static List<String> splitArtists(String artistStr) {
    final parts = artistStr
        .split(RegExp(r'\s*(?:,|&|\bx\b|\bfeat\.?\b|\bft\.?\b|\bпри уч\.?\b)\s*', caseSensitive: false))
        .map((e) => e.replaceAll(RegExp(r'[\(\)\[\]]'), '').trim())
        .where((e) => e.length > 1)
        .toList();
    return parts.isNotEmpty ? parts : [artistStr.trim().isEmpty ? 'Неизвестный артист' : artistStr.trim()];
  }

  String get trackKey {
    final a = artist.toLowerCase().replaceAll(_nonAlnumRe, '');
    final n = cleanTitle(title).toLowerCase().replaceAll(_nonAlnumRe, '');
    return '${a}__$n';
  }

  String get primaryArtist => artists.isNotEmpty ? artists.first : artist.split(',').first.trim();
  String get artistsDisplay => artists.isNotEmpty ? artists.join(', ') : artist;

  KodaTrack copyWith({
    String? cover,
    int? duration,
    int? catalogDuration,
    String? album,
  }) {
    return KodaTrack(
      id: id,
      ymId: ymId,
      title: title,
      artist: artist,
      artists: artists,
      album: album ?? this.album,
      cover: cover ?? this.cover,
      duration: duration ?? this.duration,
      catalogDuration: catalogDuration ?? this.catalogDuration,
      genre: genre,
      directAudioUrl: directAudioUrl,
    );
  }

  factory KodaTrack.fromJson(Map<String, dynamic> j) {
    final rawTitle = (j['title'] ?? '').toString().trim();
    final rawArtist = (j['artist'] ?? '').toString().trim();
    final rawArtists = j['artists'];
    List<String> artList;
    if (rawArtists is List && rawArtists.isNotEmpty) {
      artList = rawArtists.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList();
    } else {
      artList = splitArtists(rawArtist);
    }
    final durVal = (j['duration'] is num) ? (j['duration'] as num).round() : int.tryParse('${j['duration'] ?? 0}') ?? 0;
    final catVal = (j['catalogDuration'] is num)
        ? (j['catalogDuration'] as num).round()
        : int.tryParse('${j['catalogDuration'] ?? ''}');
    return KodaTrack(
      id: (j['id'] ?? 't_${rawTitle.hashCode}').toString(),
      ymId: j['ym_id']?.toString(),
      title: rawTitle.isEmpty ? 'Без названия' : rawTitle,
      artist: rawArtist.isEmpty ? artList.join(', ') : rawArtist,
      artists: artList,
      album: (j['album'] ?? '').toString(),
      cover: (j['cover'] ?? '').toString(),
      duration: durVal,
      catalogDuration: (catVal != null && catVal > 0) ? catVal : null,
      genre: (j['genre'] ?? '').toString(),
      directAudioUrl: j['directAudioUrl']?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      if (ymId != null && ymId!.isNotEmpty) 'ym_id': ymId,
      'title': title,
      'artist': artist,
      'artists': artists,
      'album': album,
      'cover': cover,
      'duration': duration,
      if (catalogDuration != null && catalogDuration! > 0) 'catalogDuration': catalogDuration,
      'genre': genre,
      if (directAudioUrl != null && directAudioUrl!.isNotEmpty) 'directAudioUrl': directAudioUrl,
    };
  }
}

class KodaAlbum {
  final String id;
  final String? ymId;
  final int? dzId;
  final String title;
  final String artist;
  final String cover;
  final String year;
  final int trackCount;

  const KodaAlbum({
    required this.id,
    this.ymId,
    this.dzId,
    required this.title,
    required this.artist,
    this.cover = '',
    this.year = '',
    this.trackCount = 0,
  });

  factory KodaAlbum.fromJson(Map<String, dynamic> j) {
    final ym = j['ymId']?.toString() ?? (j['id']?.toString().startsWith('ym_alb_') == true ? j['id'].toString().substring(7) : null);
    final dz = (j['dzId'] is num) ? (j['dzId'] as num).toInt() : null;
    return KodaAlbum(
      id: (j['id'] ?? 'alb_${j['title']}').toString(),
      ymId: ym,
      dzId: dz,
      title: (j['title'] ?? 'Альбом').toString(),
      artist: (j['artist'] ?? '').toString(),
      cover: (j['cover'] ?? '').toString(),
      year: (j['year'] ?? '').toString(),
      trackCount: (j['trackCount'] is num) ? (j['trackCount'] as num).toInt() : 0,
    );
  }
}

class KodaPlaylist {
  final String id;
  final String title;
  final String source;
  final String cover;
  final List<KodaTrack> tracks;
  final bool isPublic;
  final String authorName;

  const KodaPlaylist({
    required this.id,
    required this.title,
    this.source = 'KODA',
    this.cover = '',
    required this.tracks,
    this.isPublic = true,
    this.authorName = '',
  });

  KodaPlaylist copyWith({
    String? title,
    String? cover,
    List<KodaTrack>? tracks,
    bool? isPublic,
  }) {
    return KodaPlaylist(
      id: id,
      title: title ?? this.title,
      source: source,
      cover: cover ?? this.cover,
      tracks: tracks ?? this.tracks,
      isPublic: isPublic ?? this.isPublic,
      authorName: authorName,
    );
  }

  factory KodaPlaylist.fromJson(Map<String, dynamic> j) {
    final rawTracks = j['tracks'];
    final list = <KodaTrack>[];
    if (rawTracks is List) {
      for (final item in rawTracks) {
        if (item is Map<String, dynamic>) {
          list.add(KodaTrack.fromJson(item));
        } else if (item is Map) {
          list.add(KodaTrack.fromJson(Map<String, dynamic>.from(item)));
        }
      }
    }
    final cov = (j['cover_url'] ?? j['cover'] ?? '').toString();
    return KodaPlaylist(
      id: (j['id'] ?? 'pl_${DateTime.now().millisecondsSinceEpoch}').toString(),
      title: (j['title'] ?? 'Плейлист').toString(),
      source: (j['source'] ?? 'KODA').toString(),
      cover: cov.isNotEmpty ? cov : (list.isNotEmpty ? list.first.cover : ''),
      tracks: list,
      isPublic: j['is_public'] != false,
      authorName: (j['author_name'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'source': source,
        'cover': cover,
        'cover_url': cover,
        'is_public': isPublic,
        'tracks': tracks.map((t) => t.toJson()).toList(),
      };
}

class KodaArtist {
  final String name;
  final String picture;
  final String genre;
  final int fans;

  const KodaArtist({
    required this.name,
    this.picture = '',
    this.genre = '',
    this.fans = 0,
  });

  KodaArtist copyWith({String? picture, String? genre, int? fans}) {
    return KodaArtist(
      name: name,
      picture: picture ?? this.picture,
      genre: genre ?? this.genre,
      fans: fans ?? this.fans,
    );
  }

  factory KodaArtist.fromJson(Map<String, dynamic> j) {
    return KodaArtist(
      name: (j['name'] ?? '').toString(),
      picture: (j['picture'] ?? j['cover'] ?? '').toString(),
      genre: (j['genre'] ?? '').toString(),
      fans: (j['fans'] is num) ? (j['fans'] as num).toInt() : 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'name': name,
        'picture': picture,
        'genre': genre,
        'fans': fans,
      };
}

class KodaArtistFullData {
  final KodaArtist artist;
  final List<KodaTrack> allTracks;
  final List<KodaAlbum> albums;
  final List<KodaArtist> similarArtists;

  const KodaArtistFullData({
    required this.artist,
    this.allTracks = const [],
    this.albums = const [],
    this.similarArtists = const [],
  });
}

class KodaWaveFilters {
  final String mood;
  final String activity;
  final String scene;
  final String lang;
  final String character;
  final String era;
  final List<String> genres;
  final bool noAiTracks;
  final bool noRepeat;
  final bool vocalOnly;
  final bool useLikes;
  final bool proEnabled;
  final int bpm;
  final int discovery;
  final int bass;
  final int popularity;

  const KodaWaveFilters({
    this.mood = '',
    this.activity = '',
    this.scene = 'Всё',
    this.lang = 'Любой',
    this.character = '',
    this.era = 'Любая',
    this.genres = const [],
    this.noAiTracks = true,
    this.noRepeat = true,
    this.vocalOnly = false,
    this.useLikes = true,
    this.proEnabled = false,
    this.bpm = 118,
    this.discovery = 40,
    this.bass = 65,
    this.popularity = 55,
  });

  int get activeCount {
    int c = 0;
    if (mood.isNotEmpty) c++;
    if (activity.isNotEmpty) c++;
    if (scene != 'Всё') c++;
    if (lang != 'Любой') c++;
    if (character.isNotEmpty) c++;
    if (era != 'Любая') c++;
    if (genres.isNotEmpty) c += genres.length;
    if (vocalOnly) c++;
    if (proEnabled) c++;
    return c;
  }

  List<String> get activeTags {
    final tags = <String>[];
    if (activity.isNotEmpty) tags.add(activity);
    if (scene != 'Всё') tags.add(scene);
    if (lang != 'Любой') tags.add(lang);
    if (character.isNotEmpty) tags.add(character);
    if (era != 'Любая') tags.add(era);
    tags.addAll(genres);
    if (vocalOnly) tags.add('С вокалом');
    if (proEnabled) tags.add('$bpm BPM');
    return tags;
  }

  KodaWaveFilters copyWith({
    String? mood,
    String? activity,
    String? scene,
    String? lang,
    String? character,
    String? era,
    List<String>? genres,
    bool? noAiTracks,
    bool? noRepeat,
    bool? vocalOnly,
    bool? useLikes,
    bool? proEnabled,
    int? bpm,
    int? discovery,
    int? bass,
    int? popularity,
  }) {
    return KodaWaveFilters(
      mood: mood ?? this.mood,
      activity: activity ?? this.activity,
      scene: scene ?? this.scene,
      lang: lang ?? this.lang,
      character: character ?? this.character,
      era: era ?? this.era,
      genres: genres ?? this.genres,
      noAiTracks: noAiTracks ?? this.noAiTracks,
      noRepeat: noRepeat ?? this.noRepeat,
      vocalOnly: vocalOnly ?? this.vocalOnly,
      useLikes: useLikes ?? this.useLikes,
      proEnabled: proEnabled ?? this.proEnabled,
      bpm: bpm ?? this.bpm,
      discovery: discovery ?? this.discovery,
      bass: bass ?? this.bass,
      popularity: popularity ?? this.popularity,
    );
  }
}

class KodaUserProfile {
  final int id;
  final String displayName;
  final String username;
  final String bio;
  final String avatarUrl;
  final String bannerTheme;
  final String bannerUrl;

  const KodaUserProfile({
    required this.id,
    required this.displayName,
    this.username = '',
    this.bio = '',
    this.avatarUrl = '',
    this.bannerTheme = 'obsidian',
    this.bannerUrl = '',
  });

  KodaUserProfile copyWith({
    String? displayName,
    String? username,
    String? bio,
    String? avatarUrl,
    String? bannerTheme,
    String? bannerUrl,
  }) {
    return KodaUserProfile(
      id: id,
      displayName: displayName ?? this.displayName,
      username: username ?? this.username,
      bio: bio ?? this.bio,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bannerTheme: bannerTheme ?? this.bannerTheme,
      bannerUrl: bannerUrl ?? this.bannerUrl,
    );
  }

  factory KodaUserProfile.fromJson(Map<String, dynamic> j) {
    final first = (j['first_name'] ?? '').toString().trim();
    final last = (j['last_name'] ?? '').toString().trim();
    final combined = [first, last].where((s) => s.isNotEmpty).join(' ');
    final dName = (j['display_name'] ?? '').toString().trim();
    final uName = (j['username'] ?? '').toString().trim();
    final cleanHandle = uName.isEmpty ? '' : (uName.startsWith('@') ? uName : '@$uName');
    return KodaUserProfile(
      id: (j['tg_id'] is num)
          ? (j['tg_id'] as num).toInt()
          : ((j['id'] is num) ? (j['id'] as num).toInt() : int.tryParse('${j['tg_id'] ?? j['id'] ?? 0}') ?? 0),
      displayName: dName.isNotEmpty ? dName : (combined.isNotEmpty ? combined : (cleanHandle.isNotEmpty ? cleanHandle : 'Слушатель KODA')),
      username: cleanHandle,
      bio: (j['bio'] ?? '').toString(),
      avatarUrl: (j['avatar_url'] ?? j['photo_url'] ?? '').toString(),
      bannerTheme: (j['banner_theme'] ?? 'obsidian').toString().isNotEmpty ? (j['banner_theme'] ?? 'obsidian').toString() : 'obsidian',
      bannerUrl: (j['banner_url'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'tg_id': id,
        'display_name': displayName,
        'username': username,
        'bio': bio,
        'avatar_url': avatarUrl,
        'banner_theme': bannerTheme,
        'banner_url': bannerUrl,
      };
}

class KodaSettings {
  final String theme; // 'system' | 'dark' | 'light' | 'midnight'
  final String quality; // 'std' | 'high' | 'lossless'
  final int crossfade; // 0..8 seconds
  final String eq; // 'flat' | 'bass' | 'vocal' | 'night' | 'club'
  final String fx; // 'normal' | 'slowed' | 'sped'
  final bool soundCheck;
  final bool autoplay;
  final bool ambient;
  final bool haptics;
  final bool autoDownloadLikes;
  final bool autoDownloadPlayed;
  final double offlineLimitGb; // 0.5, 1, 2, 5, 10, 0 (unlimited)
  final bool hideNowPlaying;
  final bool hidePlaylists;
  final bool hideLikes;
  final bool hideFavArtists;
  final bool hideFromSearch;
  final bool privateSession;

  const KodaSettings({
    this.theme = 'dark',
    this.quality = 'high',
    this.crossfade = 2,
    this.eq = 'flat',
    this.fx = 'normal',
    this.soundCheck = true,
    this.autoplay = true,
    this.ambient = true,
    this.haptics = true,
    this.autoDownloadLikes = false,
    this.autoDownloadPlayed = false,
    this.offlineLimitGb = 2.0,
    this.hideNowPlaying = false,
    this.hidePlaylists = false,
    this.hideLikes = false,
    this.hideFavArtists = false,
    this.hideFromSearch = false,
    this.privateSession = false,
  });

  KodaSettings copyWith({
    String? theme,
    String? quality,
    int? crossfade,
    String? eq,
    String? fx,
    bool? soundCheck,
    bool? autoplay,
    bool? ambient,
    bool? haptics,
    bool? autoDownloadLikes,
    bool? autoDownloadPlayed,
    double? offlineLimitGb,
    bool? hideNowPlaying,
    bool? hidePlaylists,
    bool? hideLikes,
    bool? hideFavArtists,
    bool? hideFromSearch,
    bool? privateSession,
  }) {
    return KodaSettings(
      theme: theme ?? this.theme,
      quality: quality ?? this.quality,
      crossfade: crossfade ?? this.crossfade,
      eq: eq ?? this.eq,
      fx: fx ?? this.fx,
      soundCheck: soundCheck ?? this.soundCheck,
      autoplay: autoplay ?? this.autoplay,
      ambient: ambient ?? this.ambient,
      haptics: haptics ?? this.haptics,
      autoDownloadLikes: autoDownloadLikes ?? this.autoDownloadLikes,
      autoDownloadPlayed: autoDownloadPlayed ?? this.autoDownloadPlayed,
      offlineLimitGb: offlineLimitGb ?? this.offlineLimitGb,
      hideNowPlaying: hideNowPlaying ?? this.hideNowPlaying,
      hidePlaylists: hidePlaylists ?? this.hidePlaylists,
      hideLikes: hideLikes ?? this.hideLikes,
      hideFavArtists: hideFavArtists ?? this.hideFavArtists,
      hideFromSearch: hideFromSearch ?? this.hideFromSearch,
      privateSession: privateSession ?? this.privateSession,
    );
  }

  factory KodaSettings.fromJson(Map<String, dynamic> j) {
    final cf = (j['crossfade'] is num) ? (j['crossfade'] as num).round().clamp(0, 8) : 2;
    final lim = (j['offlineLimitGb'] is num) ? (j['offlineLimitGb'] as num).toDouble() : 2.0;
    return KodaSettings(
      theme: (j['theme'] ?? 'dark').toString(),
      quality: (j['quality'] ?? 'high').toString(),
      crossfade: cf,
      eq: (j['eq'] ?? 'flat').toString(),
      fx: 'normal',
      soundCheck: j['soundCheck'] != false,
      autoplay: j['autoplay'] != false,
      ambient: j['ambient'] != false,
      haptics: j['haptics'] != false,
      autoDownloadLikes: j['autoDownloadLikes'] == true,
      autoDownloadPlayed: j['autoDownloadPlayed'] == true,
      offlineLimitGb: lim,
      hideNowPlaying: j['hideNowPlaying'] == true,
      hidePlaylists: j['hidePlaylists'] == true,
      hideLikes: j['hideLikes'] == true,
      hideFavArtists: j['hideFavArtists'] == true,
      hideFromSearch: j['hideFromSearch'] == true,
      privateSession: j['privateSession'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'theme': theme,
        'quality': quality,
        'crossfade': crossfade,
        'eq': eq,
        'fx': 'normal',
        'soundCheck': soundCheck,
        'autoplay': autoplay,
        'ambient': ambient,
        'haptics': haptics,
        'autoDownloadLikes': autoDownloadLikes,
        'autoDownloadPlayed': autoDownloadPlayed,
        'offlineLimitGb': offlineLimitGb,
        'hideNowPlaying': hideNowPlaying,
        'hidePlaylists': hidePlaylists,
        'hideLikes': hideLikes,
        'hideFavArtists': hideFavArtists,
        'hideFromSearch': hideFromSearch,
        'privateSession': privateSession,
      };
}

class KodaCollectionPreset {
  final String id;
  final String tag;
  final String title;
  final List<String> queries;
  final List<int> colors;
  final String cover;

  const KodaCollectionPreset({
    required this.id,
    required this.tag,
    required this.title,
    required this.queries,
    required this.colors,
    this.cover = '',
  });

  KodaCollectionPreset copyWith({String? cover}) => KodaCollectionPreset(
        id: id,
        tag: tag,
        title: title,
        queries: queries,
        colors: colors,
        cover: cover ?? this.cover,
      );
}

class KodaLyricLine {
  final Duration time;
  final String text;
  const KodaLyricLine(this.time, this.text);
}

class KodaLyricsResult {
  final List<KodaLyricLine> lines;
  final bool synced;
  const KodaLyricsResult({this.lines = const [], this.synced = false});
}

class KodaSearchResult {
  final List<KodaTrack> tracks;
  final List<KodaArtist> artists;
  final List<KodaAlbum> albums;
  final String altQuery;

  const KodaSearchResult({
    this.tracks = const [],
    this.artists = const [],
    this.albums = const [],
    this.altQuery = '',
  });
}

class KodaStreamInfo {
  final String url;
  final bool permanent;
  final int duration;
  final String source;

  const KodaStreamInfo({
    required this.url,
    this.permanent = false,
    this.duration = 0,
    this.source = '',
  });
}


class KodaNowPlaying {
  final String title;
  final String artist;
  final String cover;
  final String trackKey;
  final int duration;
  final bool isPlaying;
  final int updatedAtMs;

  const KodaNowPlaying({
    required this.title,
    required this.artist,
    this.cover = '',
    this.trackKey = '',
    this.duration = 0,
    this.isPlaying = false,
    this.updatedAtMs = 0,
  });

  bool get isFresh {
    if (title.isEmpty) return false;
    if (updatedAtMs <= 0) return true;
    return DateTime.now().millisecondsSinceEpoch - updatedAtMs < 1000 * 60 * 60 * 6;
  }

  KodaTrack toTrack() => KodaTrack(
        id: 'np_${trackKey.isNotEmpty ? trackKey : title.hashCode}',
        title: title,
        artist: artist,
        artists: KodaTrack.splitArtists(artist),
        cover: cover,
        duration: duration,
      );

  factory KodaNowPlaying.fromJson(Map<String, dynamic> j) {
    return KodaNowPlaying(
      title: (j['title'] ?? '').toString(),
      artist: (j['artist'] ?? '').toString(),
      cover: (j['cover'] ?? '').toString(),
      trackKey: (j['track_key'] ?? '').toString(),
      duration: (j['duration'] is num) ? (j['duration'] as num).round() : 0,
      isPlaying: j['is_playing'] == true,
      updatedAtMs: (j['updated_at'] is num) ? (j['updated_at'] as num).toInt() : 0,
    );
  }
}

class KodaFriend {
  final int tgId;
  final String displayName;
  final String username;
  final String bio;
  final String avatarUrl;
  final String bannerTheme;
  final KodaNowPlaying? nowPlaying;
  final List<KodaArtist> favoriteArtists;
  final bool isVerifiedArtist;

  const KodaFriend({
    required this.tgId,
    required this.displayName,
    this.username = '',
    this.bio = '',
    this.avatarUrl = '',
    this.bannerTheme = 'obsidian',
    this.nowPlaying,
    this.favoriteArtists = const [],
    this.isVerifiedArtist = false,
  });

  factory KodaFriend.fromJson(Map<String, dynamic> j) {
    KodaNowPlaying? np;
    if (j['now_playing'] is Map) {
      final parsed = KodaNowPlaying.fromJson(Map<String, dynamic>.from(j['now_playing'] as Map));
      if (parsed.title.isNotEmpty) np = parsed;
    }
    final favs = <KodaArtist>[];
    if (j['favorite_artists'] is List) {
      for (final item in j['favorite_artists'] as List) {
        if (item is Map) {
          favs.add(KodaArtist.fromJson(Map<String, dynamic>.from(item)));
        } else if (item is String && item.isNotEmpty) {
          favs.add(KodaArtist(name: item));
        }
      }
    }
    final uName = (j['username'] ?? '').toString().trim();
    final handle = uName.isEmpty ? '' : (uName.startsWith('@') ? uName : '@$uName');
    return KodaFriend(
      tgId: (j['tg_id'] is num) ? (j['tg_id'] as num).toInt() : int.tryParse('${j['tg_id'] ?? 0}') ?? 0,
      displayName: (j['display_name'] ?? '').toString().trim().isNotEmpty
          ? (j['display_name'] ?? '').toString().trim()
          : (handle.isNotEmpty ? handle : 'Слушатель KODA'),
      username: handle,
      bio: (j['bio'] ?? '').toString(),
      avatarUrl: (j['avatar_url'] ?? '').toString(),
      bannerTheme: (j['banner_theme'] ?? 'obsidian').toString(),
      nowPlaying: np,
      favoriteArtists: favs,
      isVerifiedArtist: j['is_verified_artist'] == true,
    );
  }

  Map<String, dynamic> toJson() => {
        'tg_id': tgId,
        'display_name': displayName,
        'username': username,
        'bio': bio,
        'avatar_url': avatarUrl,
        'banner_theme': bannerTheme,
        'is_verified_artist': isVerifiedArtist,
        if (nowPlaying != null)
          'now_playing': {
            'title': nowPlaying!.title,
            'artist': nowPlaying!.artist,
            'cover': nowPlaying!.cover,
            'track_key': nowPlaying!.trackKey,
            'duration': nowPlaying!.duration,
            'is_playing': nowPlaying!.isPlaying,
            'updated_at': nowPlaying!.updatedAtMs,
          },
      };
}

class KodaFriendProfileData {
  final KodaFriend friend;
  final String bannerUrl;
  final int likesCount;
  final List<KodaTrack> recentLikes;
  final List<KodaArtist> favoriteArtists;
  final List<KodaPlaylist> playlists;
  final bool isFriend;
  final int? tasteMatch;
  final bool hideLikes;
  final bool hidePlaylists;
  final bool hideFavArtists;

  const KodaFriendProfileData({
    required this.friend,
    this.bannerUrl = '',
    this.likesCount = 0,
    this.recentLikes = const [],
    this.favoriteArtists = const [],
    this.playlists = const [],
    this.isFriend = false,
    this.tasteMatch,
    this.hideLikes = false,
    this.hidePlaylists = false,
    this.hideFavArtists = false,
  });
}


class KodaArtistVerification {
  final String status; // 'none' | 'pending' | 'approved' | 'rejected'
  final String stageName;
  final String genre;
  final String socialLink;
  final String rejectReason;

  const KodaArtistVerification({
    this.status = 'none',
    this.stageName = '',
    this.genre = 'Хип-хоп',
    this.socialLink = '',
    this.rejectReason = '',
  });

  bool get isApproved => status == 'approved';
  bool get isPending => status == 'pending';

  factory KodaArtistVerification.fromJson(Map<String, dynamic> j) {
    return KodaArtistVerification(
      status: (j['status'] ?? 'none').toString(),
      stageName: (j['stage_name'] ?? '').toString(),
      genre: (j['genre'] ?? 'Хип-хоп').toString(),
      socialLink: (j['social_link'] ?? '').toString(),
      rejectReason: (j['reject_reason'] ?? '').toString(),
    );
  }
}

class KodaArtistRelease {
  final String id;
  final int tgId;
  final String title;
  final String artist;
  final String feat;
  final String genre;
  final int duration;
  final String coverUrl;
  final String audioUrl;
  final String status; // 'pending' | 'approved' | 'rejected'
  final String rejectReason;

  const KodaArtistRelease({
    required this.id,
    this.tgId = 0,
    required this.title,
    required this.artist,
    this.feat = '',
    this.genre = 'KODA Release',
    this.duration = 180,
    this.coverUrl = '',
    this.audioUrl = '',
    this.status = 'pending',
    this.rejectReason = '',
  });

  KodaTrack toTrack() => KodaTrack(
        id: 'rel_$id',
        title: title,
        artist: artist,
        artists: KodaTrack.splitArtists(artist),
        cover: coverUrl,
        duration: duration,
        genre: genre,
        directAudioUrl: audioUrl,
      );

  factory KodaArtistRelease.fromJson(Map<String, dynamic> j) {
    return KodaArtistRelease(
      id: (j['id'] ?? '').toString(),
      tgId: (j['tg_id'] is num) ? (j['tg_id'] as num).toInt() : 0,
      title: (j['title'] ?? 'Без названия').toString(),
      artist: (j['artist'] ?? 'Артист KODA').toString(),
      feat: (j['feat'] ?? '').toString(),
      genre: (j['genre'] ?? 'KODA Release').toString(),
      duration: (j['duration'] is num) ? (j['duration'] as num).round() : 180,
      coverUrl: (j['cover'] ?? j['cover_url'] ?? '').toString(),
      audioUrl: (j['audio_url'] ?? '').toString(),
      status: (j['status'] ?? 'pending').toString(),
      rejectReason: (j['reject_reason'] ?? '').toString(),
    );
  }
}
