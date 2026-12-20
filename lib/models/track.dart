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

class KodaPlaylist {
  final String id;
  final String title;
  final String source;
  final String cover;
  final List<KodaTrack> tracks;
  final bool isPublic;

  const KodaPlaylist({
    required this.id,
    required this.title,
    this.source = 'KODA',
    this.cover = '',
    required this.tracks,
    this.isPublic = true,
  });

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
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'source': source,
        'cover': cover,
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
}

class KodaUserProfile {
  final int id;
  final String displayName;
  final String username;
  final String bio;
  final String avatarUrl;

  const KodaUserProfile({
    required this.id,
    required this.displayName,
    this.username = '',
    this.bio = '',
    this.avatarUrl = '',
  });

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
    );
  }

  Map<String, dynamic> toJson() => {
        'tg_id': id,
        'display_name': displayName,
        'username': username,
        'bio': bio,
        'avatar_url': avatarUrl,
      };
}

class KodaSearchResult {
  final List<KodaTrack> tracks;
  final List<KodaArtist> artists;
  final String altQuery;

  const KodaSearchResult({
    this.tracks = const [],
    this.artists = const [],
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
