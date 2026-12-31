import 'dart:convert';

enum KodaWaveReason {
  liked('Из любимого'),
  newDiscovery('Новое открытие'),
  recentArtist('Недавно слушали'),
  favoriteArtist('Любимый артист'),
  genreMatch('По вашему жанру'),
  sessionMatch('Под текущую сессию'),
  tasteMatch('В ваш вкус'),
  seedTrack('Похоже на трек');

  final String label;
  const KodaWaveReason(this.label);

  static KodaWaveReason? fromId(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final v in values) {
      if (v.name == id) return v;
    }
    return null;
  }
}

enum KodaWaveSource {
  hybrid('hybrid', 'Гибрид (Все)', 'Яндекс + VK + YouTube + SoundCloud + Deezer'),
  vk('vk', 'VK Музыка', 'Русская сцена, андерграунд, ремиксы и сливы'),
  youtube('youtube', 'YouTube Music', 'Глобальные релизы, лайвы и редкие треки'),
  soundcloud('soundcloud', 'SoundCloud', 'Андерграунд, спид-апы и независимые артисты'),
  yandex('yandex', 'Яндекс Музыка', 'Чистый RU-каталог и похожие треки'),
  deezer('deezer', 'Deezer + Apple', 'Зарубежная сцена и Hi-Fi каталог');

  final String id;
  final String label;
  final String subtitle;
  const KodaWaveSource(this.id, this.label, this.subtitle);

  static KodaWaveSource fromId(String id) =>
      values.firstWhere((e) => e.id == id, orElse: () => KodaWaveSource.hybrid);
}

enum KodaWaveMode {
  favorites('favorites', 'Знакомое'),
  balanced('balanced', 'Вперемешку'),
  discovery('discovery', 'Новое'),
  radio('radio', 'Похожее');

  final String id;
  final String label;
  const KodaWaveMode(this.id, this.label);

  static KodaWaveMode fromId(String id) =>
      values.firstWhere((e) => e.id == id, orElse: () => KodaWaveMode.balanced);
}

enum KodaWaveScenario {
  auto('auto', 'Для меня', 'Живой поток под ваш вкус', '', ''),
  night('night', 'Ночной', 'Атмосфера позднего города', 'night', 'Ночь'),
  drive('drive', 'Драйв', 'Энергия, бас и скорость', 'energy', 'Дорога'),
  work('work', 'Фокус', 'Ровный ритм для работы', 'chill', 'Фокус'),
  gym('gym', 'Зал', 'Тяжёлый бас и андерграунд', 'phonk', 'Спорт'),
  sad('sad', 'Грусть', 'Лирика и глубина', 'sad', ''),
  party('party', 'Вечеринка', 'Танцевальный и клубный вайб', 'energy', 'Вечеринка'),
  chill('chill', 'Чилл', 'Спокойный отдых без суеты', 'chill', 'Отдых');

  final String id;
  final String label;
  final String subtitle;
  final String serverMood;
  final String serverActivity;
  const KodaWaveScenario(this.id, this.label, this.subtitle, this.serverMood, this.serverActivity);

  static KodaWaveScenario fromId(String id) =>
      values.firstWhere((e) => e.id == id, orElse: () => KodaWaveScenario.auto);
}

enum KodaTasteWeight {
  more('more', 'Чаще', 1.85),
  normal('normal', 'Средне', 1.0),
  less('less', 'Реже', 0.42),
  never('never', 'Нет', 0.0);

  final String id;
  final String label;
  final double multiplier;
  const KodaTasteWeight(this.id, this.label, this.multiplier);

  static KodaTasteWeight fromId(String? id) =>
      values.firstWhere((e) => e.id == id, orElse: () => KodaTasteWeight.normal);
}

class KodaTasteShade {
  final String id;
  final String title;
  final String vibeLabel;
  final int percent;
  final List<String> artists;
  final String sampleCover;
  final KodaTasteWeight weight;

  const KodaTasteShade({
    required this.id,
    required this.title,
    this.vibeLabel = '',
    required this.percent,
    required this.artists,
    this.sampleCover = '',
    this.weight = KodaTasteWeight.normal,
  });
}

enum KodaRepeatMode { off, all, one }

enum KodaSearchProvider {
  auto('auto', 'Все'),
  vk('vk', 'VK'),
  youtube('youtube', 'YouTube'),
  soundcloud('soundcloud', 'SoundCloud'),
  yandex('yandex', 'Яндекс'),
  itunes('itunes', 'Apple'),
  deezer('deezer', 'Deezer');

  final String id;
  final String label;
  const KodaSearchProvider(this.id, this.label);
}

class KodaTrack {
  final String id;
  final String title;
  final String artist;
  final List<String> artists;
  final String album;
  final String cover;
  final int duration;
  final int? catalogDuration;
  final String genre;
  final String? ymId;
  final String? scId;
  final String? scTranscodingUrl;
  final String? dzId;
  final String? ytId;
  final String? vkId;
  final String? directAudioUrl;
  final bool explicit;
  final String provider; // 'yandex' | 'soundcloud' | 'itunes' | 'deezer' | 'koda'
  final KodaWaveReason? waveReason;

  const KodaTrack({
    required this.id,
    required this.title,
    required this.artist,
    this.artists = const [],
    this.album = '',
    this.cover = '',
    this.duration = 0,
    this.catalogDuration,
    this.genre = '',
    this.ymId,
    this.scId,
    this.scTranscodingUrl,
    this.dzId,
    this.ytId,
    this.vkId,
    this.directAudioUrl,
    this.explicit = false,
    this.provider = 'yandex',
    this.waveReason,
  });

  String get primaryArtist {
    if (artists.isNotEmpty && artists.first.trim().isNotEmpty) return artists.first.trim();
    return artist.split(RegExp(r',|&|\bfeat\.?\b|\bft\.?\b', caseSensitive: false)).first.trim();
  }

  String get artistsDisplay {
    if (artists.isNotEmpty) return artists.join(', ');
    return artist;
  }

  String get trackKey => buildTrackKey(primaryArtist, title);

  static String normalizeSearchText(String input) {
    final buf = StringBuffer();
    bool needSpace = false;
    for (final rune in input.toLowerCase().runes) {
      final ch = String.fromCharCode(rune);
      final isAlnum = (rune >= 48 && rune <= 57) ||
          (rune >= 97 && rune <= 122) ||
          (rune >= 0x0400 && rune <= 0x04FF);
      if (isAlnum) {
        if (needSpace && buf.isNotEmpty) buf.write(' ');
        buf.write(ch);
        needSpace = false;
      } else {
        needSpace = true;
      }
    }
    return buf.toString();
  }

  static String cleanTitle(String raw) {
    return raw
        .replaceAll(RegExp(r'\s*[\(\[]\s*(feat\.?|ft\.?|official|video|audio|lyrics|lyric|remaster(?:ed)?|explicit|clean|radio\s+edit)[^\)\]]*[\)\]]', caseSensitive: false), '')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  static List<String> splitArtists(String raw) {
    final parts = raw
        .split(RegExp(r'\s*(?:,|&|\bfeat\.?\b|\bft\.?\b|\bx\b)\s*', caseSensitive: false))
        .map((s) => s.trim())
        .where((s) => s.isNotEmpty)
        .toList();
    return parts.isEmpty ? [raw.trim()] : parts;
  }

  static String buildTrackKey(String artist, String title) {
    final a = normalizeSearchText(artist.split(',').first);
    final t = normalizeSearchText(cleanTitle(title));
    return '${a}__$t';
  }

  KodaTrack copyWith({
    String? id,
    String? title,
    String? artist,
    List<String>? artists,
    String? album,
    String? cover,
    int? duration,
    int? catalogDuration,
    String? genre,
    String? ymId,
    String? scId,
    String? scTranscodingUrl,
    String? dzId,
    String? ytId,
    String? vkId,
    String? directAudioUrl,
    bool? explicit,
    String? provider,
    KodaWaveReason? waveReason,
  }) {
    return KodaTrack(
      id: id ?? this.id,
      title: title ?? this.title,
      artist: artist ?? this.artist,
      artists: artists ?? this.artists,
      album: album ?? this.album,
      cover: cover ?? this.cover,
      duration: duration ?? this.duration,
      catalogDuration: catalogDuration ?? this.catalogDuration,
      genre: genre ?? this.genre,
      ymId: ymId ?? this.ymId,
      scId: scId ?? this.scId,
      scTranscodingUrl: scTranscodingUrl ?? this.scTranscodingUrl,
      dzId: dzId ?? this.dzId,
      ytId: ytId ?? this.ytId,
      vkId: vkId ?? this.vkId,
      directAudioUrl: directAudioUrl ?? this.directAudioUrl,
      explicit: explicit ?? this.explicit,
      provider: provider ?? this.provider,
      waveReason: waveReason ?? this.waveReason,
    );
  }

  factory KodaTrack.fromJson(Map<String, dynamic> j) {
    final rawArtist = (j['artist'] ?? j['artists_display'] ?? '').toString().trim();
    final rawTitle = (j['title'] ?? '').toString().trim();
    List<String> arts = [];
    if (j['artists'] is List) {
      for (final a in j['artists'] as List) {
        if (a is String && a.trim().isNotEmpty) {
          arts.add(a.trim());
        } else if (a is Map && a['name'] != null) {
          arts.add(a['name'].toString().trim());
        }
      }
    }
    if (arts.isEmpty && rawArtist.isNotEmpty) arts = splitArtists(rawArtist);
    final dur = (j['duration'] is num) ? (j['duration'] as num).round() : 0;
    final catDur = (j['catalogDuration'] is num) ? (j['catalogDuration'] as num).round() : (dur > 0 ? dur : null);
    final rawCover = (j['cover'] ?? j['coverUrl'] ?? j['artwork'] ?? '').toString().trim();
    final explicitFlag = j['explicit'] == true ||
        j['contentWarning'] == 'explicit' ||
        rawTitle.toLowerCase().contains('explicit');

    return KodaTrack(
      id: (j['id'] ?? '${rawArtist}_$rawTitle'.hashCode).toString(),
      title: rawTitle,
      artist: rawArtist.isNotEmpty ? rawArtist : arts.join(', '),
      artists: arts,
      album: (j['album'] ?? '').toString(),
      cover: rawCover,
      duration: dur,
      catalogDuration: catDur,
      genre: (j['genre'] ?? '').toString(),
      ymId: j['ymId']?.toString() ?? j['ym_id']?.toString(),
      scId: j['scId']?.toString() ?? j['sc_id']?.toString(),
      scTranscodingUrl: j['scTranscodingUrl']?.toString(),
      dzId: j['dzId']?.toString() ?? j['dz_id']?.toString(),
      ytId: j['ytId']?.toString() ?? j['yt_id']?.toString(),
      vkId: j['vkId']?.toString() ?? j['vk_id']?.toString(),
      directAudioUrl: j['audio_url']?.toString() ?? j['directAudioUrl']?.toString(),
      explicit: explicitFlag,
      provider: (j['provider'] ??
              (j['scId'] != null || j['sc_id'] != null
                  ? 'soundcloud'
                  : (j['ymId'] != null || j['ym_id'] != null ? 'yandex' : 'koda')))
          .toString(),
      waveReason: KodaWaveReason.fromId(j['waveReason']?.toString()),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'artists': artists,
        'album': album,
        'cover': cover,
        'duration': duration,
        if (catalogDuration != null) 'catalogDuration': catalogDuration,
        'genre': genre,
        if (ymId != null) 'ymId': ymId,
        if (scId != null) 'scId': scId,
        if (scTranscodingUrl != null) 'scTranscodingUrl': scTranscodingUrl,
        if (dzId != null) 'dzId': dzId,
        if (ytId != null) 'ytId': ytId,
        if (vkId != null) 'vkId': vkId,
        if (directAudioUrl != null) 'audio_url': directAudioUrl,
        'explicit': explicit,
        'provider': provider,
        if (waveReason != null) 'waveReason': waveReason!.name,
      };
}

class KodaHistoryEntry {
  final KodaTrack track;
  final int playedAtMs;
  final int listenedSec;
  final bool completed;
  final bool skipped;

  const KodaHistoryEntry({
    required this.track,
    required this.playedAtMs,
    this.listenedSec = 0,
    this.completed = false,
    this.skipped = false,
  });

  factory KodaHistoryEntry.fromJson(Map<String, dynamic> j) {
    if (j['track'] is Map) {
      return KodaHistoryEntry(
        track: KodaTrack.fromJson(Map<String, dynamic>.from(j['track'] as Map)),
        playedAtMs: (j['playedAtMs'] is num) ? (j['playedAtMs'] as num).toInt() : DateTime.now().millisecondsSinceEpoch,
        listenedSec: (j['listenedSec'] is num) ? (j['listenedSec'] as num).toInt() : 0,
        completed: j['completed'] == true,
        skipped: j['skipped'] == true,
      );
    }
    return KodaHistoryEntry(
      track: KodaTrack.fromJson(j),
      playedAtMs: DateTime.now().millisecondsSinceEpoch,
      listenedSec: 120,
      completed: true,
    );
  }

  Map<String, dynamic> toJson() => {
        'track': track.toJson(),
        'playedAtMs': playedAtMs,
        'listenedSec': listenedSec,
        'completed': completed,
        'skipped': skipped,
      };
}

/// Playlist with Riff-style live `sourceUrl` synchronization support!
class KodaPlaylist {
  final String id;
  final String title;
  final String source;
  final String sourceUrl;
  final int lastSyncedAtMs;
  final String cover;
  final List<KodaTrack> tracks;
  final bool isPublic;
  final String authorName;
  final int authorTgId;

  const KodaPlaylist({
    required this.id,
    required this.title,
    this.source = 'KODA',
    this.sourceUrl = '',
    this.lastSyncedAtMs = 0,
    this.cover = '',
    this.tracks = const [],
    this.isPublic = true,
    this.authorName = '',
    this.authorTgId = 0,
  });

  bool get canSync => sourceUrl.startsWith('http');

  KodaPlaylist copyWith({
    String? title,
    String? sourceUrl,
    int? lastSyncedAtMs,
    String? cover,
    List<KodaTrack>? tracks,
    bool? isPublic,
  }) {
    return KodaPlaylist(
      id: id,
      title: title ?? this.title,
      source: source,
      sourceUrl: sourceUrl ?? this.sourceUrl,
      lastSyncedAtMs: lastSyncedAtMs ?? this.lastSyncedAtMs,
      cover: cover ?? this.cover,
      tracks: tracks ?? this.tracks,
      isPublic: isPublic ?? this.isPublic,
      authorName: authorName,
      authorTgId: authorTgId,
    );
  }

  factory KodaPlaylist.fromJson(Map<String, dynamic> j) {
    final list = <KodaTrack>[];
    if (j['tracks'] is List) {
      for (final item in j['tracks'] as List) {
        if (item is Map) list.add(KodaTrack.fromJson(Map<String, dynamic>.from(item)));
      }
    }
    final rawCover = (j['cover'] ?? '').toString();
    final cov = rawCover.isNotEmpty
        ? rawCover
        : (list.isNotEmpty ? list.firstWhere((t) => t.cover.startsWith('http'), orElse: () => list.first).cover : '');
    return KodaPlaylist(
      id: (j['id'] ?? 'pl_${DateTime.now().millisecondsSinceEpoch}').toString(),
      title: (j['title'] ?? 'Плейлист').toString(),
      source: (j['source'] ?? 'KODA').toString(),
      sourceUrl: (j['source_url'] ?? j['sourceUrl'] ?? '').toString(),
      lastSyncedAtMs: (j['lastSyncedAtMs'] is num) ? (j['lastSyncedAtMs'] as num).toInt() : 0,
      cover: cov,
      tracks: list,
      isPublic: j['is_public'] != false && j['isPublic'] != false,
      authorName: (j['author_name'] ?? j['authorName'] ?? '').toString(),
      authorTgId: (j['author_tg_id'] is num) ? (j['author_tg_id'] as num).toInt() : 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'source': source,
        if (sourceUrl.isNotEmpty) 'source_url': sourceUrl,
        if (lastSyncedAtMs > 0) 'lastSyncedAtMs': lastSyncedAtMs,
        'cover': cover,
        'tracks': tracks.map((t) => t.toJson()).toList(),
        'is_public': isPublic,
        'author_name': authorName,
        'author_tg_id': authorTgId,
      };
}

class KodaArtist {
  final String name;
  final String picture;
  final String genre;
  final int fans;
  final String? dzId;
  final String? ymId;

  const KodaArtist({
    required this.name,
    this.picture = '',
    this.genre = '',
    this.fans = 0,
    this.dzId,
    this.ymId,
  });

  KodaArtist copyWith({String? picture, String? genre, int? fans, String? dzId, String? ymId}) {
    return KodaArtist(
      name: name,
      picture: picture ?? this.picture,
      genre: genre ?? this.genre,
      fans: fans ?? this.fans,
      dzId: dzId ?? this.dzId,
      ymId: ymId ?? this.ymId,
    );
  }

  factory KodaArtist.fromJson(Map<String, dynamic> j) => KodaArtist(
        name: (j['name'] ?? '').toString().trim(),
        picture: (j['picture'] ?? j['cover'] ?? j['photo'] ?? '').toString(),
        genre: (j['genre'] ?? '').toString(),
        fans: (j['fans'] is num) ? (j['fans'] as num).toInt() : 0,
        dzId: j['dzId']?.toString() ?? j['id']?.toString(),
        ymId: j['ymId']?.toString(),
      );

  Map<String, dynamic> toJson() => {
        'name': name,
        'picture': picture,
        'genre': genre,
        'fans': fans,
        if (dzId != null) 'dzId': dzId,
        if (ymId != null) 'ymId': ymId,
      };
}

class KodaAlbum {
  final String title;
  final String artist;
  final String cover;
  final String year;
  final String? dzId;
  final String? ymId;

  const KodaAlbum({
    required this.title,
    required this.artist,
    this.cover = '',
    this.year = '',
    this.dzId,
    this.ymId,
  });

  factory KodaAlbum.fromJson(Map<String, dynamic> j) => KodaAlbum(
        title: (j['title'] ?? '').toString(),
        artist: (j['artist'] ?? '').toString(),
        cover: (j['cover'] ?? '').toString(),
        year: (j['year'] ?? '').toString(),
        dzId: j['dzId']?.toString() ?? j['id']?.toString(),
        ymId: j['ymId']?.toString(),
      );
}

class KodaArtistFull {
  final KodaArtist artist;
  final List<KodaTrack> topTracks;
  final List<KodaAlbum> albums;
  final List<KodaArtist> related;

  const KodaArtistFull({
    required this.artist,
    this.topTracks = const [],
    this.albums = const [],
    this.related = const [],
  });
}

class KodaLyricWord {
  final Duration start;
  final Duration end;
  final String text;
  const KodaLyricWord({required this.start, required this.end, required this.text});
}

class KodaLyricLine {
  final Duration time;
  final Duration endTime;
  final Duration? nextLineTime;
  final bool hasWordTimings;
  final String text;
  final List<KodaLyricWord> words;

  const KodaLyricLine({
    required this.time,
    required this.endTime,
    this.nextLineTime,
    this.hasWordTimings = false,
    required this.text,
    this.words = const [],
  });
}

class KodaLyricsResult {
  final bool synced;
  final List<KodaLyricLine> lines;
  const KodaLyricsResult({this.synced = false, this.lines = const []});
}

class KodaStreamInfo {
  final String url;
  final bool permanent;
  final int duration;
  final String source;
  final bool uncensored;

  const KodaStreamInfo({
    required this.url,
    this.permanent = false,
    this.duration = 0,
    this.source = 'stream',
    this.uncensored = true,
  });
}

class KodaSearchPlaylist {
  final String id;
  final String title;
  final String author;
  final String cover;
  final String provider; // 'soundcloud' | 'deezer' | 'koda'
  final int trackCount;
  final List<KodaTrack> tracks;

  const KodaSearchPlaylist({
    required this.id,
    required this.title,
    this.author = '',
    this.cover = '',
    this.provider = 'soundcloud',
    this.trackCount = 0,
    this.tracks = const [],
  });
}

class KodaSearchResult {
  final List<KodaTrack> tracks;
  final List<KodaArtist> artists;
  final List<KodaAlbum> albums;
  final List<KodaSearchPlaylist> playlists;
  final String altQuery;

  const KodaSearchResult({
    this.tracks = const [],
    this.artists = const [],
    this.albums = const [],
    this.playlists = const [],
    this.altQuery = '',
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

  factory KodaNowPlaying.fromJson(Map<String, dynamic> j) => KodaNowPlaying(
        title: (j['title'] ?? '').toString(),
        artist: (j['artist'] ?? '').toString(),
        cover: (j['cover'] ?? '').toString(),
        trackKey: (j['track_key'] ?? '').toString(),
        duration: (j['duration'] is num) ? (j['duration'] as num).round() : 0,
        isPlaying: j['is_playing'] == true,
        updatedAtMs: (j['updated_at'] is num) ? (j['updated_at'] as num).toInt() : 0,
      );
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

class KodaFriendProfile {
  final KodaFriend friend;
  final KodaPinnedQuote? pinnedQuote;
  final String bannerUrl;
  final int likesCount;
  final List<KodaTrack> recentLikes;
  final List<KodaArtist> favoriteArtists;
  final List<KodaPlaylist> playlists;
  final bool isFriend;
  final bool requestSent;
  final bool requestReceived;
  final int? tasteMatch;
  final bool hideLikes;
  final bool hidePlaylists;
  final bool hideFavArtists;

  const KodaFriendProfile({
    required this.friend,
    this.pinnedQuote,
    this.bannerUrl = '',
    this.likesCount = 0,
    this.recentLikes = const [],
    this.favoriteArtists = const [],
    this.playlists = const [],
    this.isFriend = false,
    this.requestSent = false,
    this.requestReceived = false,
    this.tasteMatch,
    this.hideLikes = false,
    this.hidePlaylists = false,
    this.hideFavArtists = false,
  });
}

class KodaShowcaseItem {
  final String type; // 'playlist' | 'album' | 'artist'
  final String id;
  final String title;
  final String subtitle;
  final String cover;

  const KodaShowcaseItem({
    required this.type,
    required this.id,
    required this.title,
    this.subtitle = '',
    this.cover = '',
  });

  factory KodaShowcaseItem.fromJson(Map<String, dynamic> j) => KodaShowcaseItem(
        type: (j['type'] ?? 'artist').toString(),
        id: (j['id'] ?? '').toString(),
        title: (j['title'] ?? '').toString(),
        subtitle: (j['subtitle'] ?? '').toString(),
        cover: (j['cover'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'type': type,
        'id': id,
        'title': title,
        'subtitle': subtitle,
        'cover': cover,
      };
}

class KodaPinnedQuote {
  final List<String> lines;
  final String trackTitle;
  final String trackArtist;
  final String trackCover;

  const KodaPinnedQuote({
    required this.lines,
    required this.trackTitle,
    required this.trackArtist,
    this.trackCover = '',
  });

  bool get isEmpty => lines.isEmpty;

  factory KodaPinnedQuote.fromJson(Map<String, dynamic> j) {
    final rawL = j['lines'] is List ? (j['lines'] as List).map((e) => e.toString().trim()).where((s) => s.isNotEmpty).take(4).toList() : const <String>[];
    return KodaPinnedQuote(
      lines: rawL,
      trackTitle: (j['track_title'] ?? j['trackTitle'] ?? '').toString(),
      trackArtist: (j['track_artist'] ?? j['trackArtist'] ?? '').toString(),
      trackCover: (j['track_cover'] ?? j['trackCover'] ?? '').toString(),
    );
  }

  Map<String, dynamic> toJson() => {
        'lines': lines,
        'track_title': trackTitle,
        'track_artist': trackArtist,
        'track_cover': trackCover,
      };
}

class KodaUserProfile {
  final int id;
  final String displayName;
  final String username;
  final String bio;
  final String statusText;
  final String avatarUrl;
  final String bannerTheme;
  final String bannerUrl;
  final String profileBgUrl;
  final String headerStyle; // 'avatar' | 'large' | 'banner' | 'centered'
  final String nickFont; // 'default' | 'mono' | 'italic' | 'wide' | 'thin' | 'heavy'
  final String nickEffect; // 'none' | 'shimmer' | 'lime' | 'neon' | 'highlight' | '3d' | 'retro'
  final String profileAccentHex;
  final String tgLink;
  final String discordHandle;
  final String customLink;
  final List<KodaShowcaseItem> showcaseItems;
  final KodaPinnedQuote? pinnedQuote;

  const KodaUserProfile({
    required this.id,
    required this.displayName,
    this.username = '',
    this.bio = '',
    this.statusText = '',
    this.avatarUrl = '',
    this.bannerTheme = 'obsidian',
    this.bannerUrl = '',
    this.profileBgUrl = '',
    this.headerStyle = 'avatar',
    this.nickFont = 'default',
    this.nickEffect = 'none',
    this.profileAccentHex = '',
    this.tgLink = '',
    this.discordHandle = '',
    this.customLink = '',
    this.showcaseItems = const [],
    this.pinnedQuote,
  });

  KodaUserProfile copyWith({
    String? displayName,
    String? username,
    String? bio,
    String? statusText,
    String? avatarUrl,
    String? bannerTheme,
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
    KodaPinnedQuote? pinnedQuote,
    bool clearPinnedQuote = false,
  }) {
    return KodaUserProfile(
      id: id,
      displayName: displayName ?? this.displayName,
      username: username ?? this.username,
      bio: bio ?? this.bio,
      statusText: statusText ?? this.statusText,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      bannerTheme: bannerTheme ?? this.bannerTheme,
      bannerUrl: bannerUrl ?? this.bannerUrl,
      profileBgUrl: profileBgUrl ?? this.profileBgUrl,
      headerStyle: headerStyle ?? this.headerStyle,
      nickFont: nickFont ?? this.nickFont,
      nickEffect: nickEffect ?? this.nickEffect,
      profileAccentHex: profileAccentHex ?? this.profileAccentHex,
      tgLink: tgLink ?? this.tgLink,
      discordHandle: discordHandle ?? this.discordHandle,
      customLink: customLink ?? this.customLink,
      showcaseItems: showcaseItems ?? this.showcaseItems,
      pinnedQuote: clearPinnedQuote ? null : (pinnedQuote ?? this.pinnedQuote),
    );
  }

  factory KodaUserProfile.fromJson(Map<String, dynamic> j) {
    final u = (j['username'] ?? '').toString().trim();
    final rawShow = j['showcase_items'] ?? j['showcaseItems'];
    final rawQ = j['pinned_quote'] ?? j['pinnedQuote'];
    final parsedQ = rawQ is Map ? KodaPinnedQuote.fromJson(Map<String, dynamic>.from(rawQ)) : null;
    return KodaUserProfile(
      id: (j['tg_id'] is num) ? (j['tg_id'] as num).toInt() : ((j['id'] is num) ? (j['id'] as num).toInt() : 0),
      displayName: (j['display_name'] ?? j['displayName'] ?? 'Слушатель KODA').toString(),
      username: u.isEmpty ? '' : (u.startsWith('@') ? u : '@$u'),
      bio: (j['bio'] ?? '').toString(),
      statusText: (j['status_text'] ?? j['statusText'] ?? '').toString(),
      avatarUrl: (j['avatar_url'] ?? j['avatarUrl'] ?? '').toString(),
      bannerTheme: (j['banner_theme'] ?? j['bannerTheme'] ?? 'obsidian').toString(),
      bannerUrl: (j['banner_url'] ?? j['bannerUrl'] ?? '').toString(),
      profileBgUrl: (j['profile_bg_url'] ?? j['profileBgUrl'] ?? '').toString(),
      headerStyle: (j['header_style'] ?? j['headerStyle'] ?? 'avatar').toString(),
      nickFont: (j['nick_font'] ?? j['nickFont'] ?? 'default').toString(),
      nickEffect: (j['nick_effect'] ?? j['nickEffect'] ?? 'none').toString(),
      profileAccentHex: (j['profile_accent'] ?? j['profileAccentHex'] ?? '').toString(),
      tgLink: (j['tg_link'] ?? j['tgLink'] ?? '').toString(),
      discordHandle: (j['discord_handle'] ?? j['discordHandle'] ?? '').toString(),
      customLink: (j['custom_link'] ?? j['customLink'] ?? '').toString(),
      showcaseItems: rawShow is List
          ? rawShow.whereType<Map>().map((e) => KodaShowcaseItem.fromJson(Map<String, dynamic>.from(e))).take(3).toList()
          : const [],
      pinnedQuote: (parsedQ != null && !parsedQ.isEmpty) ? parsedQ : null,
    );
  }

  Map<String, dynamic> toJson() => {
        'tg_id': id,
        'display_name': displayName,
        'username': username,
        'bio': bio,
        'status_text': statusText,
        'avatar_url': avatarUrl,
        'banner_theme': bannerTheme,
        'banner_url': bannerUrl,
        'profile_bg_url': profileBgUrl,
        'header_style': headerStyle,
        'nick_font': nickFont,
        'nick_effect': nickEffect,
        'profile_accent': profileAccentHex,
        'tg_link': tgLink,
        'discord_handle': discordHandle,
        'custom_link': customLink,
        'showcase_items': showcaseItems.map((e) => e.toJson()).toList(),
        'pinned_quote': pinnedQuote?.toJson(),
      };
}

class KodaArtistVerification {
  final String status;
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

  factory KodaArtistVerification.fromJson(Map<String, dynamic> j) => KodaArtistVerification(
        status: (j['status'] ?? 'none').toString(),
        stageName: (j['stage_name'] ?? '').toString(),
        genre: (j['genre'] ?? 'Хип-хоп').toString(),
        socialLink: (j['social_link'] ?? '').toString(),
        rejectReason: (j['reject_reason'] ?? '').toString(),
      );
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
  final String status;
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
        provider: 'koda',
      );

  factory KodaArtistRelease.fromJson(Map<String, dynamic> j) => KodaArtistRelease(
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

// ==================== 6-BAND EQ + RIFF 1-TAP COMBO FX PRESETS ====================
class KodaEqPreset {
  final String id;
  final String label;
  final List<double> bands; // 6 values: -12..+12 dB
  const KodaEqPreset(this.id, this.label, this.bands);
}

const List<String> kEqBandLabels = ['60', '150', '400', '1k', '2.4k', '15k'];

const List<KodaEqPreset> kBuiltInEqPresets = [
  KodaEqPreset('neutral', 'Нейтральный', [0, 0, 0, 0, 0, 0]),
  KodaEqPreset('bass', 'Басы', [8, 6, 1, -1, 1, 2]),
  KodaEqPreset('treble', 'Высокие', [-1, 0, 1, 3, 6, 8]),
  KodaEqPreset('vocal', 'Вокал', [-2, 0, 3, 6, 4, 1]),
  KodaEqPreset('clear', 'Чистый', [2, 1, 0, 3, 5, 6]),
  KodaEqPreset('rock', 'Рок', [5, 3, -1, 2, 5, 6]),
  KodaEqPreset('pop', 'Поп', [2, 4, 2, 0, 3, 4]),
  KodaEqPreset('night', 'Ночной', [4, 2, 0, -1, -2, -3]),
];

class KodaFxComboPreset {
  final String id;
  final String label;
  final String subtitle;
  final KodaAudioFxState state;
  const KodaFxComboPreset({
    required this.id,
    required this.label,
    required this.subtitle,
    required this.state,
  });
}

const List<KodaFxComboPreset> kOfficialFxCombos = [
  KodaFxComboPreset(
    id: 'default',
    label: 'Оригинал',
    subtitle: 'Чистый студийный звук',
    state: KodaAudioFxState(),
  ),
  KodaFxComboPreset(
    id: 'slowed_reverb',
    label: 'Slowed + Reverb',
    subtitle: '0.84× · Глубокий бас · Реверб 48%',
    state: KodaAudioFxState(
      speedMode: 'slowed',
      eqPreset: 'bass',
      eqBands: [6, 4, 0, -1, 1, 2],
      reverbMix: 48,
    ),
  ),
  KodaFxComboPreset(
    id: 'nightcore',
    label: 'Nightcore',
    subtitle: '1.22× · Яркие высокие',
    state: KodaAudioFxState(
      speedMode: 'sped',
      eqPreset: 'treble',
      eqBands: [2, 1, 1, 3, 5, 6],
      reverbMix: 12,
    ),
  ),
  KodaFxComboPreset(
    id: 'bass_boost',
    label: 'Bass Boost',
    subtitle: '1.0× · Усиленный саб-бас',
    state: KodaAudioFxState(
      speedMode: 'normal',
      eqPreset: 'bass',
      eqBands: [9, 7, 2, -1, 1, 2],
      reverbMix: 0,
    ),
  ),
  KodaFxComboPreset(
    id: 'clear_sound',
    label: 'Чистый звук',
    subtitle: '1.0× · Прозрачный вокал и детали',
    state: KodaAudioFxState(
      speedMode: 'normal',
      eqPreset: 'clear',
      eqBands: [2, 1, 0, 3, 5, 6],
      reverbMix: 0,
    ),
  ),
  KodaFxComboPreset(
    id: 'night_8d',
    label: 'Ночной 8D',
    subtitle: '0.92× · 8D объём · Реверб 32%',
    state: KodaAudioFxState(
      speedMode: 'custom',
      customSpeed: 0.92,
      eqPreset: 'night',
      eqBands: [4, 2, 0, -1, -2, -3],
      spaceMode: '8d',
      reverbMix: 32,
    ),
  ),
];

class KodaSavedFxProfile {
  final String id;
  final String name;
  final String speedMode;
  final double customSpeed;
  final String eqPreset;
  final List<double> eqBands;
  final String spaceMode;
  final double reverbMix;

  const KodaSavedFxProfile({
    required this.id,
    required this.name,
    required this.speedMode,
    required this.customSpeed,
    required this.eqPreset,
    required this.eqBands,
    required this.spaceMode,
    required this.reverbMix,
  });

  factory KodaSavedFxProfile.fromJson(Map<String, dynamic> j) => KodaSavedFxProfile(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? 'Пресет').toString(),
        speedMode: (j['speedMode'] ?? 'normal').toString(),
        customSpeed: (j['customSpeed'] is num) ? (j['customSpeed'] as num).toDouble() : 1.0,
        eqPreset: (j['eqPreset'] ?? 'neutral').toString(),
        eqBands: (j['eqBands'] is List && (j['eqBands'] as List).length == 6)
            ? (j['eqBands'] as List).map((e) => (e is num) ? e.toDouble() : 0.0).toList()
            : [0, 0, 0, 0, 0, 0],
        spaceMode: (j['spaceMode'] ?? 'normal').toString(),
        reverbMix: (j['reverbMix'] is num) ? (j['reverbMix'] as num).toDouble() : 0.0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'speedMode': speedMode,
        'customSpeed': customSpeed,
        'eqPreset': eqPreset,
        'eqBands': eqBands,
        'spaceMode': spaceMode,
        'reverbMix': reverbMix,
      };
}

class KodaAudioFxState {
  final String speedMode; // 'slowed' | 'normal' | 'sped' | 'custom'
  final double customSpeed; // 0.65 .. 1.50
  final String eqPreset;
  final List<double> eqBands; // 6 bands: -12 .. +12 dB
  final String spaceMode; // 'normal' | '8d' | '16d'
  final double reverbMix; // 0 .. 100

  const KodaAudioFxState({
    this.speedMode = 'normal',
    this.customSpeed = 1.0,
    this.eqPreset = 'neutral',
    this.eqBands = const [0, 0, 0, 0, 0, 0],
    this.spaceMode = 'normal',
    this.reverbMix = 0,
  });

  double get effectiveRate => switch (speedMode) {
        'slowed' => 0.84,
        'sped' => 1.22,
        'custom' => customSpeed.clamp(0.65, 1.50),
        _ => 1.0,
      };

  bool get isModified =>
      speedMode != 'normal' ||
      eqPreset != 'neutral' ||
      spaceMode != 'normal' ||
      reverbMix > 0.5 ||
      eqBands.any((b) => b.abs() > 0.1);

  KodaAudioFxState copyWith({
    String? speedMode,
    double? customSpeed,
    String? eqPreset,
    List<double>? eqBands,
    String? spaceMode,
    double? reverbMix,
  }) {
    return KodaAudioFxState(
      speedMode: speedMode ?? this.speedMode,
      customSpeed: customSpeed ?? this.customSpeed,
      eqPreset: eqPreset ?? this.eqPreset,
      eqBands: eqBands ?? this.eqBands,
      spaceMode: spaceMode ?? this.spaceMode,
      reverbMix: reverbMix ?? this.reverbMix,
    );
  }

  factory KodaAudioFxState.fromJson(Map<String, dynamic> j) {
    final bands = (j['eqBands'] is List && (j['eqBands'] as List).length == 6)
        ? (j['eqBands'] as List).map((e) => (e is num) ? e.toDouble().clamp(-12.0, 12.0) : 0.0).toList()
        : const <double>[0, 0, 0, 0, 0, 0];
    return KodaAudioFxState(
      speedMode: (j['speedMode'] ?? 'normal').toString(),
      customSpeed: (j['customSpeed'] is num) ? (j['customSpeed'] as num).toDouble().clamp(0.65, 1.50) : 1.0,
      eqPreset: (j['eqPreset'] ?? 'neutral').toString(),
      eqBands: bands,
      spaceMode: (j['spaceMode'] ?? 'normal').toString(),
      reverbMix: (j['reverbMix'] is num) ? (j['reverbMix'] as num).toDouble().clamp(0.0, 100.0) : 0.0,
    );
  }

  Map<String, dynamic> toJson() => {
        'speedMode': speedMode,
        'customSpeed': customSpeed,
        'eqPreset': eqPreset,
        'eqBands': eqBands,
        'spaceMode': spaceMode,
        'reverbMix': reverbMix,
      };
}

class KodaWaveConfig {
  final KodaWaveSource source;
  final KodaWaveMode mode;
  final KodaWaveScenario scenario;
  final double novelty; // 0.0 .. 1.0
  final List<String> languageRotation; // [] = auto, ['ru'], ['en'], ['ru', 'en']
  final int antiRepeatHours; // 24h
  final int maxPlaysPerWeek; // 2
  final int maxArtistStreak; // 2
  final bool noAiTracks;
  final bool vocalOnly;
  final bool useLikes;
  final List<String> genres;
  final String era;

  const KodaWaveConfig({
    this.source = KodaWaveSource.hybrid,
    this.mode = KodaWaveMode.balanced,
    this.scenario = KodaWaveScenario.auto,
    this.novelty = 0.38,
    this.languageRotation = const [],
    this.antiRepeatHours = 24,
    this.maxPlaysPerWeek = 2,
    this.maxArtistStreak = 2,
    this.noAiTracks = true,
    this.vocalOnly = false,
    this.useLikes = true,
    this.genres = const [],
    this.era = 'Любая',
  });

  int get activeFilterCount {
    int c = 0;
    if (source != KodaWaveSource.hybrid) c++;
    if (scenario != KodaWaveScenario.auto) c++;
    if (mode != KodaWaveMode.balanced) c++;
    if (languageRotation.isNotEmpty) c++;
    if (genres.isNotEmpty) c += genres.length;
    if (era != 'Любая') c++;
    if (vocalOnly) c++;
    return c;
  }

  KodaWaveConfig copyWith({
    KodaWaveSource? source,
    KodaWaveMode? mode,
    KodaWaveScenario? scenario,
    double? novelty,
    List<String>? languageRotation,
    int? antiRepeatHours,
    int? maxPlaysPerWeek,
    int? maxArtistStreak,
    bool? noAiTracks,
    bool? vocalOnly,
    bool? useLikes,
    List<String>? genres,
    String? era,
  }) {
    return KodaWaveConfig(
      source: source ?? this.source,
      mode: mode ?? this.mode,
      scenario: scenario ?? this.scenario,
      novelty: novelty ?? this.novelty,
      languageRotation: languageRotation ?? this.languageRotation,
      antiRepeatHours: antiRepeatHours ?? this.antiRepeatHours,
      maxPlaysPerWeek: maxPlaysPerWeek ?? this.maxPlaysPerWeek,
      maxArtistStreak: maxArtistStreak ?? this.maxArtistStreak,
      noAiTracks: noAiTracks ?? this.noAiTracks,
      vocalOnly: vocalOnly ?? this.vocalOnly,
      useLikes: useLikes ?? this.useLikes,
      genres: genres ?? this.genres,
      era: era ?? this.era,
    );
  }
}

class KodaCustomLookPreset {
  final String id;
  final String name;
  final String colorPreset;
  final String appBg;
  final String playerBg;
  final String coverFallback;
  final String scrubberBg;
  final String coverMode;

  const KodaCustomLookPreset({
    required this.id,
    required this.name,
    required this.colorPreset,
    this.appBg = '',
    this.playerBg = '',
    this.coverFallback = '',
    this.scrubberBg = '',
    this.coverMode = 'fallback',
  });

  factory KodaCustomLookPreset.fromJson(Map<String, dynamic> j) => KodaCustomLookPreset(
        id: (j['id'] ?? '').toString(),
        name: (j['name'] ?? 'Пресет').toString(),
        colorPreset: (j['colorPreset'] ?? 'amoled').toString(),
        appBg: (j['appBg'] ?? '').toString(),
        playerBg: (j['playerBg'] ?? '').toString(),
        coverFallback: (j['coverFallback'] ?? '').toString(),
        scrubberBg: (j['scrubberBg'] ?? '').toString(),
        coverMode: (j['coverMode'] ?? 'fallback').toString(),
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'colorPreset': colorPreset,
        'appBg': appBg,
        'playerBg': playerBg,
        'coverFallback': coverFallback,
        'scrubberBg': scrubberBg,
        'coverMode': coverMode,
      };
}

class KodaSettings {
  final bool onboardingCompleted;
  final String themeMode; // 'system' | 'dark' | 'light'
  final String colorPreset; // KodaColorPreset.id
  final String accentColorId; // 'mono' | 'adaptive' | 'ice' | 'violet' | 'crimson' | 'rose' | 'gold' | 'mint' | 'sunset' | 'lime' | 'custom'
  final String customAccentHex; // '#RRGGBB'
  final double trackTintIntensity; // 0.1 .. 1.0
  final String visualizerStyle; // 'matrix' | 'nebula' | 'silk' | 'orb'
  final bool homeShowQuickChips;
  final List<String> homeSections;
  // Appearance & Glass (Вид)
  final String appFontFamily; // 'KodaDisplay' | 'System' | 'KodaMono'
  final double appFontSize; // 13.0 .. 18.0
  final String dockStyle; // 'classic' | 'rounded' | 'floating' | 'compact'
  final bool dockAutoCollapse;
  final bool dockShowLabels; // Auto-morph into 1 compact row on scroll down!
  final bool showProviderBadges;
  final bool dotMatrixMixes;
  final bool glassEnabled;
  final String glassTier; // 'balance' | 'ultra' | 'none'
  final double glassOpacity; // 0.10 .. 0.95
  final double glassBlur; // 0.0 .. 32.0
  final double customBgBlur; // 0.0 .. 24.0
  final double customBgDim; // 0.0 .. 0.85
  // Player customization (Плеер)
  final String playerStyle; // 'cover' | 'vinyl' | 'full'
  final String playerBackdrop; // 'ambient' | 'blur' | 'tint' | 'none'
  final String queueStyle; // 'list' | 'compact'
  final String playerTitleAlign; // 'left' | 'center'
  final String playerScrubberStyle; // 'needle' | 'line' | 'wave'
  final String playerPlayBtnShape; // 'circle' | 'squircle' | 'minimal'
  final bool showMiniCoverInPlayer;
  final bool autoOpenPlayerOnResume;
  final double coverRadius; // 8 .. 24
  // Mini-player customization (Мини-плеер)
  final String miniPlayerStyle; // 'capsule' | 'standard' | 'minimal' | 'deck'
  final String miniPlayerBg; // 'dotmatrix' | 'standard' | 'tint' | 'cover'
  final String miniCoverShape; // 'circle' | 'rounded' | 'square' | 'hidden'
  final String miniProgressStyle; // 'fill' | 'line' | 'ring' | 'none'
  final String miniCornerStyle; // 'pill' | 'rounded' | 'sharp'
  // Lyrics customization (Текст песни)
  final double lyricFontScale; // 0.78 .. 1.38
  final String lyricWeight; // 'regular' | 'medium' | 'semibold' | 'bold'
  final String lyricAlign; // 'left' | 'center'
  final double lyricInactiveBlur; // 0.0 .. 1.0
  final double lyricLineHeight; // 1.15 .. 1.65
  final String lyricStyle; // 'smooth' | 'line' | 'plain'
  final bool lyricAutoHide;
  // Gestures (Жесты)
  final String doubleTapCover; // 'focus' | 'like' | 'lyrics' | 'next' | 'none'
  final String tripleTapCover; // 'next' | 'lyrics' | 'like' | 'focus' | 'none'
  final String swipeTrackLeft; // 'queue' | 'like' | 'none'
  final String swipeTrackRight; // 'like' | 'queue' | 'none'
  final String swipeQueueLeft; // 'remove' | 'like' | 'none'
  final String swipeQueueRight; // 'like' | 'remove' | 'none'
  final String swipeMiniLeft; // 'next' | 'prev' | 'like' | 'none'
  final String swipeMiniRight; // 'prev' | 'next' | 'like' | 'none'
  // Custom Background Media (Кастомизация)
  final String customAppBg;
  final String customPlayerBg;
  final String customCoverFallback;
  final String customScrubberBg;
  final String customCoverMode; // 'fallback' | 'always'
  final List<String> customMediaLibrary;
  final List<KodaCustomLookPreset> customLookPresets;
  // General, Audio & Wave
  final String waveSource; // KodaWaveSource.id
  final String restoreOnStart; // 'none' | 'track' | 'queue' | 'both'
  final bool autoPlayOnStart;
  final bool continueQueue;
  final bool playlistInsertTop;
  final bool uncensoredMode;
  final String audioQuality; // 'eco' | 'high' | 'lossless'
  final int crossfadeSec; // 0 .. 12
  final bool gaplessPlayback;
  final bool normalizeVolume;
  final String audioFocusMode; // 'duck' | 'pause' | 'ignore'
  final bool keepAudioInBackground;
  final bool haptics;
  final bool uiSounds;
  final bool autoDownloadLikes;
  final bool autoDownloadOnPlay;
  final bool smartWifiOffline;
  final double offlineLimitGb; // 0 = unlimited
  // Granular privacy (all | friends | none)
  final String visibilityOnline;
  final String visibilityActivity;
  final String visibilityStats;
  final String visibilityFriends;
  final bool privateSession;
  final bool allowListenTogether;
  // Proxy & SoundCloud
  final String proxyMode; // 'off' | 'builtin' | 'custom'
  final String customProxyUrl;
  final String vlessKey;
  final String localProxyHost;
  final bool proxyCovers;
  final bool waveNoRepeatsWeek;
  final String scClientIdOverride;

  const KodaSettings({
    this.onboardingCompleted = false,
    this.themeMode = 'dark',
    this.colorPreset = 'amoled',
    this.accentColorId = 'mono',
    this.customAccentHex = '#FFFFFF',
    this.trackTintIntensity = 0.55,
    this.visualizerStyle = 'matrix',
    this.homeShowQuickChips = false,
    this.homeSections = const ['recent', 'mixes', 'similar', 'releases', 'playlists', 'niche', 'scene', 'charts', 'stream'],
    this.appFontFamily = 'KodaDisplay',
    this.appFontSize = 15.0,
    this.dockStyle = 'floating',
    this.dockAutoCollapse = true,
    this.dockShowLabels = false,
    this.showProviderBadges = true,
    this.dotMatrixMixes = true,
    this.glassEnabled = true,
    this.glassTier = 'balance',
    this.glassOpacity = 0.78,
    this.glassBlur = 14.0,
    this.customBgBlur = 4.0,
    this.customBgDim = 0.48,
    this.playerStyle = 'cover',
    this.playerBackdrop = 'tint',
    this.queueStyle = 'list',
    this.playerTitleAlign = 'left',
    this.playerScrubberStyle = 'line',
    this.playerPlayBtnShape = 'circle',
    this.showMiniCoverInPlayer = false,
    this.autoOpenPlayerOnResume = true,
    this.coverRadius = 20,
    this.miniPlayerStyle = 'capsule',
    this.miniPlayerBg = 'dotmatrix',
    this.miniCoverShape = 'rounded',
    this.miniProgressStyle = 'fill',
    this.miniCornerStyle = 'pill',
    this.lyricFontScale = 1.08,
    this.lyricWeight = 'bold',
    this.lyricAlign = 'left',
    this.lyricInactiveBlur = 0.0,
    this.lyricLineHeight = 1.28,
    this.lyricStyle = 'smooth',
    this.lyricAutoHide = true,
    this.doubleTapCover = 'focus',
    this.tripleTapCover = 'next',
    this.swipeTrackLeft = 'queue',
    this.swipeTrackRight = 'like',
    this.swipeQueueLeft = 'remove',
    this.swipeQueueRight = 'like',
    this.swipeMiniLeft = 'next',
    this.swipeMiniRight = 'prev',
    this.customAppBg = '',
    this.customPlayerBg = '',
    this.customCoverFallback = '',
    this.customScrubberBg = '',
    this.customCoverMode = 'fallback',
    this.customMediaLibrary = const [],
    this.customLookPresets = const [],
    this.waveSource = 'hybrid',
    this.restoreOnStart = 'both',
    this.autoPlayOnStart = false,
    this.continueQueue = true,
    this.playlistInsertTop = true,
    this.uncensoredMode = true,
    this.audioQuality = 'high',
    this.crossfadeSec = 0,
    this.gaplessPlayback = true,
    this.normalizeVolume = false,
    this.audioFocusMode = 'duck',
    this.keepAudioInBackground = true,
    this.haptics = true,
    this.uiSounds = false,
    this.autoDownloadLikes = false,
    this.autoDownloadOnPlay = true,
    this.smartWifiOffline = false,
    this.offlineLimitGb = 1.0,
    this.visibilityOnline = 'all',
    this.visibilityActivity = 'all',
    this.visibilityStats = 'friends',
    this.visibilityFriends = 'all',
    this.privateSession = false,
    this.allowListenTogether = true,
    this.proxyMode = 'off',
    this.customProxyUrl = '',
    this.vlessKey = '',
    this.localProxyHost = '',
    this.proxyCovers = true,
    this.waveNoRepeatsWeek = false,
    this.scClientIdOverride = '',
  });

  bool get hideNowPlaying => visibilityActivity == 'none';
  bool get ambientGlow => playerBackdrop != 'none';
  double get appTextScale => (appFontSize / 15.0).clamp(0.90, 1.18);
  double get effectiveGlassBlur {
    if (!glassEnabled || glassTier == 'none') return 0.0;
    if (glassTier == 'ultra') return (glassBlur * 1.25).clamp(10.0, 24.0);
    return glassBlur.clamp(0.0, 15.0);
  }

  KodaSettings copyWith({
    bool? onboardingCompleted,
    String? themeMode,
    String? colorPreset,
    String? accentColorId,
    String? customAccentHex,
    double? trackTintIntensity,
    String? visualizerStyle,
    bool? homeShowQuickChips,
    List<String>? homeSections,
    String? appFontFamily,
    double? appFontSize,
    String? dockStyle,
    bool? dockAutoCollapse,
    bool? dockShowLabels,
    bool? showProviderBadges,
    bool? dotMatrixMixes,
    bool? glassEnabled,
    String? glassTier,
    double? glassOpacity,
    double? glassBlur,
    double? customBgBlur,
    double? customBgDim,
    String? playerStyle,
    String? playerBackdrop,
    String? queueStyle,
    String? playerTitleAlign,
    String? playerScrubberStyle,
    String? playerPlayBtnShape,
    bool? showMiniCoverInPlayer,
    bool? autoOpenPlayerOnResume,
    double? coverRadius,
    String? miniPlayerStyle,
    String? miniPlayerBg,
    String? miniCoverShape,
    String? miniProgressStyle,
    String? miniCornerStyle,
    double? lyricFontScale,
    String? lyricWeight,
    String? lyricAlign,
    double? lyricInactiveBlur,
    double? lyricLineHeight,
    String? lyricStyle,
    bool? lyricAutoHide,
    String? doubleTapCover,
    String? tripleTapCover,
    String? swipeTrackLeft,
    String? swipeTrackRight,
    String? swipeQueueLeft,
    String? swipeQueueRight,
    String? swipeMiniLeft,
    String? swipeMiniRight,
    String? customAppBg,
    String? customPlayerBg,
    String? customCoverFallback,
    String? customScrubberBg,
    String? customCoverMode,
    List<String>? customMediaLibrary,
    List<KodaCustomLookPreset>? customLookPresets,
    String? waveSource,
    String? restoreOnStart,
    bool? autoPlayOnStart,
    bool? continueQueue,
    bool? playlistInsertTop,
    bool? uncensoredMode,
    String? audioQuality,
    int? crossfadeSec,
    bool? gaplessPlayback,
    bool? normalizeVolume,
    String? audioFocusMode,
    bool? keepAudioInBackground,
    bool? haptics,
    bool? uiSounds,
    bool? autoDownloadLikes,
    bool? autoDownloadOnPlay,
    bool? smartWifiOffline,
    double? offlineLimitGb,
    String? visibilityOnline,
    String? visibilityActivity,
    String? visibilityStats,
    String? visibilityFriends,
    bool? privateSession,
    bool? allowListenTogether,
    String? proxyMode,
    String? customProxyUrl,
    String? vlessKey,
    String? localProxyHost,
    bool? proxyCovers,
    bool? waveNoRepeatsWeek,
    String? scClientIdOverride,
  }) {
    return KodaSettings(
      onboardingCompleted: onboardingCompleted ?? this.onboardingCompleted,
      themeMode: themeMode ?? this.themeMode,
      colorPreset: colorPreset ?? this.colorPreset,
      accentColorId: accentColorId ?? this.accentColorId,
      customAccentHex: customAccentHex ?? this.customAccentHex,
      trackTintIntensity: trackTintIntensity ?? this.trackTintIntensity,
      visualizerStyle: visualizerStyle ?? this.visualizerStyle,
      homeShowQuickChips: homeShowQuickChips ?? this.homeShowQuickChips,
      homeSections: homeSections ?? this.homeSections,
      appFontFamily: appFontFamily ?? this.appFontFamily,
      appFontSize: appFontSize ?? this.appFontSize,
      dockStyle: dockStyle ?? this.dockStyle,
      dockAutoCollapse: dockAutoCollapse ?? this.dockAutoCollapse,
      dockShowLabels: dockShowLabels ?? this.dockShowLabels,
      showProviderBadges: showProviderBadges ?? this.showProviderBadges,
      dotMatrixMixes: dotMatrixMixes ?? this.dotMatrixMixes,
      glassEnabled: glassEnabled ?? this.glassEnabled,
      glassTier: glassTier ?? this.glassTier,
      glassOpacity: glassOpacity ?? this.glassOpacity,
      glassBlur: glassBlur ?? this.glassBlur,
      customBgBlur: customBgBlur ?? this.customBgBlur,
      customBgDim: customBgDim ?? this.customBgDim,
      playerStyle: playerStyle ?? this.playerStyle,
      playerBackdrop: playerBackdrop ?? this.playerBackdrop,
      queueStyle: queueStyle ?? this.queueStyle,
      playerTitleAlign: playerTitleAlign ?? this.playerTitleAlign,
      playerScrubberStyle: playerScrubberStyle ?? this.playerScrubberStyle,
      playerPlayBtnShape: playerPlayBtnShape ?? this.playerPlayBtnShape,
      showMiniCoverInPlayer: showMiniCoverInPlayer ?? this.showMiniCoverInPlayer,
      autoOpenPlayerOnResume: autoOpenPlayerOnResume ?? this.autoOpenPlayerOnResume,
      coverRadius: coverRadius ?? this.coverRadius,
      miniPlayerStyle: miniPlayerStyle ?? this.miniPlayerStyle,
      miniPlayerBg: miniPlayerBg ?? this.miniPlayerBg,
      miniCoverShape: miniCoverShape ?? this.miniCoverShape,
      miniProgressStyle: miniProgressStyle ?? this.miniProgressStyle,
      miniCornerStyle: miniCornerStyle ?? this.miniCornerStyle,
      lyricFontScale: lyricFontScale ?? this.lyricFontScale,
      lyricWeight: lyricWeight ?? this.lyricWeight,
      lyricAlign: lyricAlign ?? this.lyricAlign,
      lyricInactiveBlur: lyricInactiveBlur ?? this.lyricInactiveBlur,
      lyricLineHeight: lyricLineHeight ?? this.lyricLineHeight,
      lyricStyle: lyricStyle ?? this.lyricStyle,
      lyricAutoHide: lyricAutoHide ?? this.lyricAutoHide,
      doubleTapCover: doubleTapCover ?? this.doubleTapCover,
      tripleTapCover: tripleTapCover ?? this.tripleTapCover,
      swipeTrackLeft: swipeTrackLeft ?? this.swipeTrackLeft,
      swipeTrackRight: swipeTrackRight ?? this.swipeTrackRight,
      swipeQueueLeft: swipeQueueLeft ?? this.swipeQueueLeft,
      swipeQueueRight: swipeQueueRight ?? this.swipeQueueRight,
      swipeMiniLeft: swipeMiniLeft ?? this.swipeMiniLeft,
      swipeMiniRight: swipeMiniRight ?? this.swipeMiniRight,
      customAppBg: customAppBg ?? this.customAppBg,
      customPlayerBg: customPlayerBg ?? this.customPlayerBg,
      customCoverFallback: customCoverFallback ?? this.customCoverFallback,
      customScrubberBg: customScrubberBg ?? this.customScrubberBg,
      customCoverMode: customCoverMode ?? this.customCoverMode,
      customMediaLibrary: customMediaLibrary ?? this.customMediaLibrary,
      customLookPresets: customLookPresets ?? this.customLookPresets,
      waveSource: waveSource ?? this.waveSource,
      restoreOnStart: restoreOnStart ?? this.restoreOnStart,
      autoPlayOnStart: autoPlayOnStart ?? this.autoPlayOnStart,
      continueQueue: continueQueue ?? this.continueQueue,
      playlistInsertTop: playlistInsertTop ?? this.playlistInsertTop,
      uncensoredMode: uncensoredMode ?? this.uncensoredMode,
      audioQuality: audioQuality ?? this.audioQuality,
      crossfadeSec: crossfadeSec ?? this.crossfadeSec,
      gaplessPlayback: gaplessPlayback ?? this.gaplessPlayback,
      normalizeVolume: normalizeVolume ?? this.normalizeVolume,
      audioFocusMode: audioFocusMode ?? this.audioFocusMode,
      keepAudioInBackground: keepAudioInBackground ?? this.keepAudioInBackground,
      haptics: haptics ?? this.haptics,
      uiSounds: uiSounds ?? this.uiSounds,
      autoDownloadLikes: autoDownloadLikes ?? this.autoDownloadLikes,
      autoDownloadOnPlay: autoDownloadOnPlay ?? this.autoDownloadOnPlay,
      smartWifiOffline: smartWifiOffline ?? this.smartWifiOffline,
      offlineLimitGb: offlineLimitGb ?? this.offlineLimitGb,
      visibilityOnline: visibilityOnline ?? this.visibilityOnline,
      visibilityActivity: visibilityActivity ?? this.visibilityActivity,
      visibilityStats: visibilityStats ?? this.visibilityStats,
      visibilityFriends: visibilityFriends ?? this.visibilityFriends,
      privateSession: privateSession ?? this.privateSession,
      allowListenTogether: allowListenTogether ?? this.allowListenTogether,
      proxyMode: proxyMode ?? this.proxyMode,
      customProxyUrl: customProxyUrl ?? this.customProxyUrl,
      vlessKey: vlessKey ?? this.vlessKey,
      localProxyHost: localProxyHost ?? this.localProxyHost,
      proxyCovers: proxyCovers ?? this.proxyCovers,
      waveNoRepeatsWeek: waveNoRepeatsWeek ?? this.waveNoRepeatsWeek,
      scClientIdOverride: scClientIdOverride ?? this.scClientIdOverride,
    );
  }

  factory KodaSettings.fromJson(Map<String, dynamic> j) => KodaSettings(
        onboardingCompleted: j['onboardingCompleted'] == true,
        themeMode: (j['themeMode'] ?? j['theme'] ?? 'dark').toString(),
        colorPreset: (j['colorPreset'] ?? 'amoled').toString(),
        accentColorId: (j['accentColorId'] ?? 'mono').toString(),
        customAccentHex: (j['customAccentHex'] ?? '#FFFFFF').toString(),
        trackTintIntensity: (j['trackTintIntensity'] is num) ? (j['trackTintIntensity'] as num).toDouble().clamp(0.1, 1.0) : 0.55,
        visualizerStyle: (() {
          final v = (j['visualizerStyle'] ?? 'matrix').toString();
          return switch (v) {
            'matrix' || 'nebula' || 'silk' || 'orb' => v,
            'liquid' => 'nebula',
            'aurora' => 'silk',
            _ => 'matrix',
          };
        })(),
        homeShowQuickChips: j['homeShowQuickChips'] == true,
        homeSections: (j['homeSections'] is List && (j['homeSections'] as List).isNotEmpty)
            ? (j['homeSections'] as List).map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
            : const ['recent', 'mixes', 'similar', 'releases', 'playlists', 'niche', 'scene', 'charts', 'stream'],
        appFontFamily: (j['appFontFamily'] ?? 'KodaDisplay').toString(),
        appFontSize: (j['appFontSize'] is num) ? (j['appFontSize'] as num).toDouble().clamp(13.0, 18.0) : 15.0,
        dockStyle: (j['dockStyle'] ?? 'floating').toString(),
        dockAutoCollapse: j['dockAutoCollapse'] != false,
        dockShowLabels: j['dockShowLabels'] == true,
        showProviderBadges: j['showProviderBadges'] != false,
        dotMatrixMixes: j['dotMatrixMixes'] != false,
        glassEnabled: j['glassEnabled'] != false,
        glassTier: (j['glassTier'] ?? 'balance').toString(),
        glassOpacity: (j['glassOpacity'] is num) ? (j['glassOpacity'] as num).toDouble().clamp(0.10, 0.95) : 0.78,
        glassBlur: (j['glassBlur'] is num) ? (j['glassBlur'] as num).toDouble().clamp(0.0, 24.0) : 14.0,
        customBgBlur: (j['customBgBlur'] is num) ? (j['customBgBlur'] as num).toDouble().clamp(0.0, 24.0) : 4.0,
        customBgDim: (j['customBgDim'] is num) ? (j['customBgDim'] as num).toDouble().clamp(0.0, 0.85) : 0.48,
        playerStyle: (j['playerStyle'] ?? 'cover').toString(),
        playerBackdrop: (j['defaultsMigratedV64'] != true && (j['playerBackdrop'] == null || j['playerBackdrop'] == 'ambient'))
            ? 'tint'
            : (j['playerBackdrop'] ?? 'tint').toString(),
        queueStyle: (j['queueStyle'] ?? 'list').toString(),
        playerTitleAlign: (j['playerTitleAlign'] ?? 'left').toString(),
        playerScrubberStyle: (j['defaultsMigratedV64'] != true && (j['playerScrubberStyle'] == null || j['playerScrubberStyle'] == 'needle'))
            ? 'line'
            : (j['playerScrubberStyle'] ?? 'line').toString(),
        playerPlayBtnShape: (j['playerPlayBtnShape'] ?? 'circle').toString(),
        showMiniCoverInPlayer: j['showMiniCoverInPlayer'] == true,
        autoOpenPlayerOnResume: j['autoOpenPlayerOnResume'] != false,
        coverRadius: (j['coverRadius'] is num) ? (j['coverRadius'] as num).toDouble().clamp(8.0, 24.0) : 20.0,
        miniPlayerStyle: (j['miniPlayerStyle'] ?? 'capsule').toString(),
        miniPlayerBg: (j['miniDotMatrixMigratedV62'] != true && (j['miniPlayerBg'] == null || j['miniPlayerBg'] == 'standard'))
            ? 'dotmatrix'
            : (j['miniPlayerBg'] ?? 'dotmatrix').toString(),
        miniCoverShape: (j['miniCoverShape'] ?? 'rounded').toString(),
        miniProgressStyle: (j['miniProgressStyle'] ?? 'fill').toString(),
        miniCornerStyle: (j['miniCornerStyle'] ?? 'pill').toString(),
        lyricFontScale: (j['lyricFontScale'] is num) ? (j['lyricFontScale'] as num).toDouble().clamp(0.78, 1.38) : 1.08,
        lyricWeight: (j['lyricWeight'] ?? 'bold').toString(),
        lyricAlign: (j['lyricAlign'] ?? 'left').toString(),
        lyricInactiveBlur: (j['lyricInactiveBlur'] is num) ? (j['lyricInactiveBlur'] as num).toDouble().clamp(0.0, 1.0) : 0.0,
        lyricLineHeight: (j['lyricLineHeight'] is num) ? (j['lyricLineHeight'] as num).toDouble().clamp(1.15, 1.65) : 1.28,
        lyricStyle: (j['lyricStyle'] ?? 'smooth').toString(),
        lyricAutoHide: j['lyricAutoHide'] != false,
        doubleTapCover: (j['doubleTapCover'] ?? 'focus').toString(),
        tripleTapCover: (j['tripleTapCover'] ?? 'next').toString(),
        swipeTrackLeft: (j['swipeTrackLeft'] ?? 'queue').toString(),
        swipeTrackRight: (j['swipeTrackRight'] ?? 'like').toString(),
        swipeQueueLeft: (j['swipeQueueLeft'] ?? 'remove').toString(),
        swipeQueueRight: (j['swipeQueueRight'] ?? 'like').toString(),
        swipeMiniLeft: (j['swipeMiniLeft'] ?? 'next').toString(),
        swipeMiniRight: (j['swipeMiniRight'] ?? 'prev').toString(),
        customAppBg: (j['customAppBg'] ?? '').toString(),
        customPlayerBg: (j['customPlayerBg'] ?? '').toString(),
        customCoverFallback: (j['customCoverFallback'] ?? '').toString(),
        customScrubberBg: (j['customScrubberBg'] ?? '').toString(),
        customCoverMode: (j['customCoverMode'] ?? 'fallback').toString(),
        customMediaLibrary: (j['customMediaLibrary'] is List)
            ? (j['customMediaLibrary'] as List).map((e) => e.toString()).where((s) => s.isNotEmpty).take(6).toList()
            : const [],
        customLookPresets: (j['customLookPresets'] is List)
            ? (j['customLookPresets'] as List)
                .whereType<Map>()
                .map((e) => KodaCustomLookPreset.fromJson(Map<String, dynamic>.from(e)))
                .take(8)
                .toList()
            : const [],
        waveSource: (j['waveSource'] ?? 'hybrid').toString(),
        restoreOnStart: (j['restoreOnStart'] ?? 'both').toString(),
        autoPlayOnStart: j['autoPlayOnStart'] == true,
        continueQueue: j['continueQueue'] != false,
        playlistInsertTop: j['playlistInsertTop'] != false,
        uncensoredMode: j['uncensoredMode'] != false,
        audioQuality: (j['audioQuality'] ?? 'high').toString(),
        crossfadeSec: (j['crossfadeSec'] is num) ? (j['crossfadeSec'] as num).round().clamp(0, 12) : 0,
        gaplessPlayback: j['gaplessPlayback'] != false,
        normalizeVolume: j['normalizeVolume'] == true,
        audioFocusMode: (j['audioFocusMode'] ?? 'duck').toString(),
        keepAudioInBackground: j['keepAudioInBackground'] != false,
        haptics: j['haptics'] != false,
        uiSounds: j['uiSounds'] == true,
        autoDownloadLikes: j['autoDownloadLikes'] == true,
        autoDownloadOnPlay: j['autoDownloadOnPlay'] != false,
        smartWifiOffline: j['smartWifiOffline'] == true,
        offlineLimitGb: (j['offlineLimitGb'] is num) ? (j['offlineLimitGb'] as num).toDouble() : 1.0,
        visibilityOnline: (j['visibilityOnline'] ?? 'all').toString(),
        visibilityActivity: (j['visibilityActivity'] ?? (j['hideNowPlaying'] == true ? 'none' : 'all')).toString(),
        visibilityStats: (j['visibilityStats'] ?? 'friends').toString(),
        visibilityFriends: (j['visibilityFriends'] ?? 'all').toString(),
        privateSession: j['privateSession'] == true,
        allowListenTogether: j['allowListenTogether'] != false,
        proxyMode: (j['defaultsMigratedV64'] != true && (j['proxyMode'] == null || j['proxyMode'] == 'builtin'))
            ? 'off'
            : (j['proxyMode'] ?? 'off').toString(),
        customProxyUrl: (j['customProxyUrl'] ?? '').toString(),
        vlessKey: (j['vlessKey'] ?? '').toString(),
        localProxyHost: (j['localProxyHost'] ?? '').toString(),
        waveNoRepeatsWeek: j['waveNoRepeatsWeek'] == true,
        proxyCovers: (j['proxyMigratedV59'] != true && (j['proxyMode'] == null || j['proxyMode'] == 'off'))
            ? true
            : j['proxyCovers'] != false,
        scClientIdOverride: (j['scClientIdOverride'] ?? '').toString(),
      );

  Map<String, dynamic> toJson() => {
        'onboardingCompleted': onboardingCompleted,
        'themeMode': themeMode,
        'colorPreset': colorPreset,
        'accentColorId': accentColorId,
        'customAccentHex': customAccentHex,
        'trackTintIntensity': trackTintIntensity,
        'visualizerStyle': visualizerStyle,
        'homeShowQuickChips': homeShowQuickChips,
        'homeSections': homeSections,
        'appFontFamily': appFontFamily,
        'appFontSize': appFontSize,
        'dockStyle': dockStyle,
        'dockAutoCollapse': dockAutoCollapse,
        'dockShowLabels': dockShowLabels,
        'showProviderBadges': showProviderBadges,
        'dotMatrixMixes': dotMatrixMixes,
        'glassEnabled': glassEnabled,
        'glassTier': glassTier,
        'glassOpacity': glassOpacity,
        'glassBlur': glassBlur,
        'customBgBlur': customBgBlur,
        'customBgDim': customBgDim,
        'playerStyle': playerStyle,
        'playerBackdrop': playerBackdrop,
        'queueStyle': queueStyle,
        'playerTitleAlign': playerTitleAlign,
        'playerScrubberStyle': playerScrubberStyle,
        'playerPlayBtnShape': playerPlayBtnShape,
        'showMiniCoverInPlayer': showMiniCoverInPlayer,
        'autoOpenPlayerOnResume': autoOpenPlayerOnResume,
        'coverRadius': coverRadius,
        'miniPlayerStyle': miniPlayerStyle,
        'miniPlayerBg': miniPlayerBg,
        'miniDotMatrixMigratedV62': true,
        'miniCoverShape': miniCoverShape,
        'miniProgressStyle': miniProgressStyle,
        'miniCornerStyle': miniCornerStyle,
        'lyricFontScale': lyricFontScale,
        'lyricWeight': lyricWeight,
        'lyricAlign': lyricAlign,
        'lyricInactiveBlur': lyricInactiveBlur,
        'lyricLineHeight': lyricLineHeight,
        'lyricStyle': lyricStyle,
        'lyricAutoHide': lyricAutoHide,
        'doubleTapCover': doubleTapCover,
        'tripleTapCover': tripleTapCover,
        'swipeTrackLeft': swipeTrackLeft,
        'swipeTrackRight': swipeTrackRight,
        'swipeQueueLeft': swipeQueueLeft,
        'swipeQueueRight': swipeQueueRight,
        'swipeMiniLeft': swipeMiniLeft,
        'swipeMiniRight': swipeMiniRight,
        'customAppBg': customAppBg,
        'customPlayerBg': customPlayerBg,
        'customCoverFallback': customCoverFallback,
        'customScrubberBg': customScrubberBg,
        'customCoverMode': customCoverMode,
        'customMediaLibrary': customMediaLibrary,
        'customLookPresets': customLookPresets.map((e) => e.toJson()).toList(),
        'waveSource': waveSource,
        'restoreOnStart': restoreOnStart,
        'autoPlayOnStart': autoPlayOnStart,
        'continueQueue': continueQueue,
        'playlistInsertTop': playlistInsertTop,
        'uncensoredMode': uncensoredMode,
        'audioQuality': audioQuality,
        'crossfadeSec': crossfadeSec,
        'gaplessPlayback': gaplessPlayback,
        'normalizeVolume': normalizeVolume,
        'audioFocusMode': audioFocusMode,
        'keepAudioInBackground': keepAudioInBackground,
        'haptics': haptics,
        'uiSounds': uiSounds,
        'autoDownloadLikes': autoDownloadLikes,
        'autoDownloadOnPlay': autoDownloadOnPlay,
        'smartWifiOffline': smartWifiOffline,
        'offlineLimitGb': offlineLimitGb,
        'visibilityOnline': visibilityOnline,
        'visibilityActivity': visibilityActivity,
        'visibilityStats': visibilityStats,
        'visibilityFriends': visibilityFriends,
        'privateSession': privateSession,
        'allowListenTogether': allowListenTogether,
        'proxyMode': proxyMode,
        'customProxyUrl': customProxyUrl,
        'vlessKey': vlessKey,
        'localProxyHost': localProxyHost,
        'waveNoRepeatsWeek': waveNoRepeatsWeek,
        'proxyCovers': proxyCovers,
        'proxyMigratedV59': true,
        'defaultsMigratedV64': true,
        'scClientIdOverride': scClientIdOverride,
      };
}

class KodaReleaseRadarItem {
  final KodaTrack track;
  final int releaseDateMs;
  final bool isFresh;
  final String badgeLabel;

  const KodaReleaseRadarItem({
    required this.track,
    required this.releaseDateMs,
    required this.isFresh,
    required this.badgeLabel,
  });
}

class KodaJamMember {
  final int tgId;
  final String name;
  final String avatarUrl;
  const KodaJamMember({required this.tgId, required this.name, this.avatarUrl = ''});

  factory KodaJamMember.fromJson(Map<String, dynamic> j) => KodaJamMember(
        tgId: (j['tg_id'] is num) ? (j['tg_id'] as num).toInt() : 0,
        name: (j['name'] ?? 'Слушатель').toString(),
        avatarUrl: (j['avatar_url'] ?? '').toString(),
      );
}

class KodaJamReaction {
  final String id;
  final int senderTgId;
  final String senderName;
  final String colorHex;
  final String lyricLine;
  final int ts;

  const KodaJamReaction({
    required this.id,
    required this.senderTgId,
    required this.senderName,
    this.colorHex = '#C5FB06',
    this.lyricLine = '',
    this.ts = 0,
  });

  factory KodaJamReaction.fromJson(Map<String, dynamic> j) => KodaJamReaction(
        id: (j['id'] ?? '').toString(),
        senderTgId: (j['sender_tg_id'] is num) ? (j['sender_tg_id'] as num).toInt() : 0,
        senderName: (j['sender_name'] ?? 'Друг').toString(),
        colorHex: (j['color_hex'] ?? '#C5FB06').toString(),
        lyricLine: (j['lyric_line'] ?? '').toString(),
        ts: (j['ts'] is num) ? (j['ts'] as num).toInt() : 0,
      );
}

class KodaJamRoom {
  final String code;
  final int hostTgId;
  final String hostName;
  final String hostAvatar;
  final String title;
  final bool isPublic;
  final int maxMembers;
  final KodaTrack? track;
  final List<KodaTrack> queue;
  final int queueIndex;
  final int positionSec;
  final bool isPlaying;
  final int rev;
  final int updatedAtMs;
  final KodaJamReaction? lastReaction;
  final List<KodaJamMember> members;

  const KodaJamRoom({
    required this.code,
    required this.hostTgId,
    required this.hostName,
    this.hostAvatar = '',
    required this.title,
    this.isPublic = false,
    this.maxMembers = 8,
    this.track,
    this.queue = const [],
    this.queueIndex = 0,
    this.positionSec = 0,
    this.isPlaying = false,
    this.rev = 1,
    this.updatedAtMs = 0,
    this.lastReaction,
    this.members = const [],
  });

  factory KodaJamRoom.fromJson(Map<String, dynamic> j) {
    final q = <KodaTrack>[];
    if (j['queue'] is List) {
      for (final raw in j['queue'] as List) {
        if (raw is Map) {
          final tr = KodaTrack.fromJson(Map<String, dynamic>.from(raw));
          if (tr.title.isNotEmpty) q.add(tr);
        }
      }
    }
    final tr = j['track'] is Map ? KodaTrack.fromJson(Map<String, dynamic>.from(j['track'] as Map)) : (q.isNotEmpty ? q.first : null);
    final mems = <KodaJamMember>[];
    if (j['members'] is List) {
      for (final raw in j['members'] as List) {
        if (raw is Map) mems.add(KodaJamMember.fromJson(Map<String, dynamic>.from(raw)));
      }
    }
    final lr = j['last_reaction'] is Map ? KodaJamReaction.fromJson(Map<String, dynamic>.from(j['last_reaction'] as Map)) : null;
    return KodaJamRoom(
      code: (j['code'] ?? '').toString(),
      hostTgId: (j['host_tg_id'] is num) ? (j['host_tg_id'] as num).toInt() : 0,
      hostName: (j['host_name'] ?? 'Слушатель KODA').toString(),
      hostAvatar: (j['host_avatar'] ?? '').toString(),
      title: (j['title'] ?? 'Совместный эфир').toString(),
      isPublic: j['is_public'] == true,
      maxMembers: (j['max_members'] is num) ? (j['max_members'] as num).toInt() : 8,
      track: tr,
      queue: q,
      queueIndex: (j['queue_index'] is num) ? (j['queue_index'] as num).toInt() : 0,
      positionSec: (j['position_sec'] is num) ? (j['position_sec'] as num).toInt() : 0,
      isPlaying: j['is_playing'] == true,
      rev: (j['rev'] is num) ? (j['rev'] as num).toInt() : 1,
      updatedAtMs: (j['updated_at'] is num) ? (j['updated_at'] as num).toInt() : 0,
      lastReaction: lr,
      members: mems,
    );
  }
}

class KodaNewsPost {
  final String id;
  final String title;
  final String text;
  final String tag;
  final KodaTrack? track;
  final int createdAtMs;

  const KodaNewsPost({
    required this.id,
    required this.title,
    required this.text,
    this.tag = 'KODA',
    this.track,
    this.createdAtMs = 0,
  });

  factory KodaNewsPost.fromJson(Map<String, dynamic> j) => KodaNewsPost(
        id: (j['id'] ?? '').toString(),
        title: (j['title'] ?? 'Новости KODA').toString(),
        text: (j['text'] ?? '').toString(),
        tag: (j['tag'] ?? 'KODA').toString(),
        track: j['track'] is Map ? KodaTrack.fromJson(Map<String, dynamic>.from(j['track'] as Map)) : null,
        createdAtMs: (j['created_at'] is num) ? (j['created_at'] as num).toInt() : 0,
      );
}

class KodaFriendRequest {
  final KodaFriend user;
  final int createdAtMs;

  const KodaFriendRequest({
    required this.user,
    this.createdAtMs = 0,
  });

  factory KodaFriendRequest.fromJson(Map<String, dynamic> j) => KodaFriendRequest(
        user: KodaFriend.fromJson(j),
        createdAtMs: (j['created_at'] is num) ? (j['created_at'] as num).toInt() : 0,
      );
}

class KodaNotificationItem {
  final String id;
  final String type; // 'friend_request' | 'friend_accepted' | 'info'
  final int fromTgId;
  final String fromName;
  final String fromAvatar;
  final String text;
  final bool read;
  final int createdAtMs;

  const KodaNotificationItem({
    required this.id,
    required this.type,
    this.fromTgId = 0,
    this.fromName = '',
    this.fromAvatar = '',
    required this.text,
    this.read = false,
    this.createdAtMs = 0,
  });

  KodaNotificationItem copyWith({bool? read}) => KodaNotificationItem(
        id: id,
        type: type,
        fromTgId: fromTgId,
        fromName: fromName,
        fromAvatar: fromAvatar,
        text: text,
        read: read ?? this.read,
        createdAtMs: createdAtMs,
      );

  factory KodaNotificationItem.fromJson(Map<String, dynamic> j) => KodaNotificationItem(
        id: (j['id'] ?? '').toString(),
        type: (j['type'] ?? 'info').toString(),
        fromTgId: (j['from_tg_id'] is num) ? (j['from_tg_id'] as num).toInt() : 0,
        fromName: (j['from_name'] ?? '').toString(),
        fromAvatar: (j['from_avatar'] ?? '').toString(),
        text: (j['text'] ?? '').toString(),
        read: j['read'] == true,
        createdAtMs: (j['created_at'] is num) ? (j['created_at'] as num).toInt() : 0,
      );
}

class KodaCustomSticker {
  final String id;
  final String url;
  final bool isAnimated;
  final int createdAtMs;

  const KodaCustomSticker({
    required this.id,
    required this.url,
    this.isAnimated = false,
    this.createdAtMs = 0,
  });

  factory KodaCustomSticker.fromJson(Map<String, dynamic> j) => KodaCustomSticker(
        id: (j['id'] ?? '').toString(),
        url: (j['url'] ?? '').toString(),
        isAnimated: j['is_animated'] == true || j['isAnimated'] == true,
        createdAtMs: (j['created_at'] is num) ? (j['created_at'] as num).toInt() : 0,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'url': url,
        'is_animated': isAnimated,
        'created_at': createdAtMs,
      };
}

class KodaGifItem {
  final String id;
  final String title;
  final String url;
  final String previewUrl;
  final bool isSticker;

  const KodaGifItem({
    required this.id,
    this.title = '',
    required this.url,
    required this.previewUrl,
    this.isSticker = false,
  });

  factory KodaGifItem.fromJson(Map<String, dynamic> j) => KodaGifItem(
        id: (j['id'] ?? '').toString(),
        title: (j['title'] ?? '').toString(),
        url: (j['url'] ?? '').toString(),
        previewUrl: (j['preview_url'] ?? j['url'] ?? '').toString(),
        isSticker: j['is_sticker'] == true,
      );
}

class KodaChatMessage {
  final String id;
  final int senderTgId;
  final String senderName;
  final String avatarUrl;
  final bool isAdmin;
  final String text;
  final KodaTrack? track;
  final String stickerUrl;
  final String gifUrl;
  final String imageUrl;
  final String voiceUrl;
  final int voiceDuration;
  final String voiceTranscript;
  final Map<String, List<int>> reactions;
  final String replyToSender;
  final String replyToText;
  final int createdAtMs;
  final bool isPending;

  const KodaChatMessage({
    required this.id,
    required this.senderTgId,
    required this.senderName,
    this.avatarUrl = '',
    this.isAdmin = false,
    required this.text,
    this.track,
    this.stickerUrl = '',
    this.gifUrl = '',
    this.imageUrl = '',
    this.voiceUrl = '',
    this.voiceDuration = 0,
    this.voiceTranscript = '',
    this.reactions = const {},
    this.replyToSender = '',
    this.replyToText = '',
    this.createdAtMs = 0,
    this.isPending = false,
  });

  KodaChatMessage copyWith({
    String? voiceTranscript,
    Map<String, List<int>>? reactions,
    bool? isPending,
  }) =>
      KodaChatMessage(
        id: id,
        senderTgId: senderTgId,
        senderName: senderName,
        avatarUrl: avatarUrl,
        isAdmin: isAdmin,
        text: text,
        track: track,
        stickerUrl: stickerUrl,
        gifUrl: gifUrl,
        imageUrl: imageUrl,
        voiceUrl: voiceUrl,
        voiceDuration: voiceDuration,
        voiceTranscript: voiceTranscript ?? this.voiceTranscript,
        reactions: reactions ?? this.reactions,
        replyToSender: replyToSender,
        replyToText: replyToText,
        createdAtMs: createdAtMs,
        isPending: isPending ?? this.isPending,
      );

  factory KodaChatMessage.fromJson(Map<String, dynamic> j) {
    final parsedRx = <String, List<int>>{};
    if (j['reactions'] is Map) {
      (j['reactions'] as Map).forEach((k, v) {
        if (v is List) {
          final ids = v.whereType<num>().map((n) => n.toInt()).where((id) => id > 0).toList();
          if (ids.isNotEmpty) parsedRx[k.toString()] = ids;
        }
      });
    }
    return KodaChatMessage(
      id: (j['id'] ?? '').toString(),
      senderTgId: (j['sender_tg_id'] is num) ? (j['sender_tg_id'] as num).toInt() : 0,
      senderName: (j['sender_name'] ?? 'Слушатель').toString(),
      avatarUrl: (j['avatar_url'] ?? '').toString(),
      isAdmin: j['is_admin'] == true,
      text: (j['text'] ?? '').toString(),
      track: j['track'] is Map ? KodaTrack.fromJson(Map<String, dynamic>.from(j['track'] as Map)) : null,
      stickerUrl: (j['sticker_url'] ?? '').toString(),
      gifUrl: (j['gif_url'] ?? '').toString(),
      imageUrl: (j['image_url'] ?? '').toString(),
      voiceUrl: (j['voice_url'] ?? '').toString(),
      voiceDuration: (j['voice_duration'] is num) ? (j['voice_duration'] as num).toInt() : 0,
      voiceTranscript: (j['voice_transcript'] ?? '').toString(),
      reactions: parsedRx,
      replyToSender: (j['reply_to_sender'] ?? '').toString(),
      replyToText: (j['reply_to_text'] ?? '').toString(),
      createdAtMs: (j['created_at'] is num) ? (j['created_at'] as num).toInt() : 0,
    );
  }
}

class KodaChatTheme {
  final String accentHex;
  final String myBubbleHex; // '' = match accentHex, or custom #RRGGBB for sent bubbles
  final String wallpaper; // 'dots' | 'aura' | 'matrix' | 'waves' | 'oled' | 'photo'
  final String bgImageUrl;
  final double bgDim; // 0.15 .. 0.85
  final double bgBlur; // 0.0 .. 20.0
  final String bubbleStyle; // 'glass' | 'gradient' | 'solid' | 'outline' | 'dark'
  final double bubbleRadius; // 6.0 .. 26.0
  final double bubbleOpacity; // 0.35 .. 1.0
  final bool bubbleTail; // true = Telegram asymmetric corner, false = uniform rounded
  final String inputStyle; // 'capsule' | 'tinted' | 'outline'
  final double fontSize; // 13.0 .. 17.0
  final String updatedByName;
  final bool isShared;

  const KodaChatTheme({
    this.accentHex = '#C5FB06',
    this.myBubbleHex = '',
    this.wallpaper = 'dots',
    this.bgImageUrl = '',
    this.bgDim = 0.58,
    this.bgBlur = 0.0,
    this.bubbleStyle = 'glass',
    this.bubbleRadius = 20.0,
    this.bubbleOpacity = 0.94,
    this.bubbleTail = true,
    this.inputStyle = 'capsule',
    this.fontSize = 14.5,
    this.updatedByName = '',
    this.isShared = false,
  });

  factory KodaChatTheme.fromJson(Map<String, dynamic> j, {bool shared = false}) => KodaChatTheme(
        accentHex: (j['accent_hex'] ?? j['accentHex'] ?? '#C5FB06').toString(),
        myBubbleHex: (j['my_bubble_hex'] ?? j['myBubbleHex'] ?? '').toString(),
        wallpaper: (j['wallpaper'] ?? 'dots').toString(),
        bgImageUrl: (j['bg_image_url'] ?? j['bgImageUrl'] ?? '').toString(),
        bgDim: (j['bg_dim'] is num) ? (j['bg_dim'] as num).toDouble().clamp(0.15, 0.85).toDouble() : 0.58,
        bgBlur: (j['bg_blur'] is num) ? (j['bg_blur'] as num).toDouble().clamp(0.0, 20.0).toDouble() : 0.0,
        bubbleStyle: (j['bubble_style'] ?? j['bubbleStyle'] ?? 'glass').toString(),
        bubbleRadius: (j['bubble_radius'] is num) ? (j['bubble_radius'] as num).toDouble().clamp(6.0, 26.0).toDouble() : 20.0,
        bubbleOpacity: (j['bubble_opacity'] is num) ? (j['bubble_opacity'] as num).toDouble().clamp(0.35, 1.0).toDouble() : 0.94,
        bubbleTail: j['bubble_tail'] != false && j['bubbleTail'] != false,
        inputStyle: (j['input_style'] ?? j['inputStyle'] ?? 'capsule').toString(),
        fontSize: (j['font_size'] is num) ? (j['font_size'] as num).toDouble().clamp(13.0, 17.0).toDouble() : 14.5,
        updatedByName: (j['updated_by_name'] ?? '').toString(),
        isShared: shared || j['isShared'] == true,
      );

  Map<String, dynamic> toJson() => {
        'accent_hex': accentHex,
        'my_bubble_hex': myBubbleHex,
        'wallpaper': wallpaper,
        'bg_image_url': bgImageUrl,
        'bg_dim': bgDim,
        'bg_blur': bgBlur,
        'bubble_style': bubbleStyle,
        'bubble_radius': bubbleRadius,
        'bubble_opacity': bubbleOpacity,
        'bubble_tail': bubbleTail,
        'input_style': inputStyle,
        'font_size': fontSize,
        'updated_by_name': updatedByName,
        'isShared': isShared,
      };
}

class KodaDmThread {
  final int peerTgId;
  final String peerName;
  final String peerUsername;
  final String peerAvatar;
  final String lastText;
  final int lastSenderTgId;
  final int updatedAtMs;

  const KodaDmThread({
    required this.peerTgId,
    required this.peerName,
    this.peerUsername = '',
    this.peerAvatar = '',
    this.lastText = '',
    this.lastSenderTgId = 0,
    this.updatedAtMs = 0,
  });

  factory KodaDmThread.fromJson(Map<String, dynamic> j) => KodaDmThread(
        peerTgId: (j['peer_tg_id'] is num) ? (j['peer_tg_id'] as num).toInt() : 0,
        peerName: (j['peer_name'] ?? 'Друг').toString(),
        peerUsername: (j['peer_username'] ?? '').toString(),
        peerAvatar: (j['peer_avatar'] ?? '').toString(),
        lastText: (j['last_text'] ?? '').toString(),
        lastSenderTgId: (j['last_sender_tg_id'] is num) ? (j['last_sender_tg_id'] as num).toInt() : 0,
        updatedAtMs: (j['updated_at'] is num) ? (j['updated_at'] as num).toInt() : 0,
      );
}

class KodaMomentBookmark {
  final String trackKey;
  final int positionSec;
  final String label;
  final int createdAtMs;

  const KodaMomentBookmark({
    required this.trackKey,
    required this.positionSec,
    required this.label,
    required this.createdAtMs,
  });

  factory KodaMomentBookmark.fromJson(Map<String, dynamic> j) => KodaMomentBookmark(
        trackKey: (j['trackKey'] ?? '').toString(),
        positionSec: (j['positionSec'] is num) ? (j['positionSec'] as num).toInt() : 0,
        label: (j['label'] ?? 'Момент').toString(),
        createdAtMs: (j['createdAtMs'] is num) ? (j['createdAtMs'] as num).toInt() : 0,
      );

  Map<String, dynamic> toJson() => {
        'trackKey': trackKey,
        'positionSec': positionSec,
        'label': label,
        'createdAtMs': createdAtMs,
      };
}

class KodaDailyVinyl {
  final String dateKey;
  final String dayLabel;
  final KodaTrack topTrack;
  final int totalMinutes;
  final int tracksCount;
  final int accentArgb;

  const KodaDailyVinyl({
    required this.dateKey,
    required this.dayLabel,
    required this.topTrack,
    required this.totalMinutes,
    required this.tracksCount,
    required this.accentArgb,
  });
}

class KodaHandoffSnapshot {
  final String deviceId;
  final String deviceName;
  final KodaTrack track;
  final List<KodaTrack> queue;
  final int queueIndex;
  final int positionSec;
  final String contextLabel;
  final int updatedAtMs;

  const KodaHandoffSnapshot({
    required this.deviceId,
    required this.deviceName,
    required this.track,
    required this.queue,
    required this.queueIndex,
    required this.positionSec,
    required this.contextLabel,
    required this.updatedAtMs,
  });

  bool get isFresh =>
      updatedAtMs > 0 &&
      (DateTime.now().millisecondsSinceEpoch - updatedAtMs) < 24 * 60 * 60 * 1000;

  static KodaHandoffSnapshot? fromJson(Map<String, dynamic> j) {
    final devId = (j['device_id'] ?? '').toString().trim();
    if (devId.isEmpty || j['track'] is! Map) return null;
    final tr = KodaTrack.fromJson(Map<String, dynamic>.from(j['track'] as Map));
    if (tr.title.isEmpty) return null;
    final q = <KodaTrack>[];
    if (j['queue'] is List) {
      for (final raw in j['queue'] as List) {
        if (raw is Map) {
          final item = KodaTrack.fromJson(Map<String, dynamic>.from(raw));
          if (item.title.isNotEmpty) q.add(item);
        }
      }
    }
    if (q.isEmpty) q.add(tr);
    final rawIdx = (j['queue_index'] is num) ? (j['queue_index'] as num).toInt() : 0;
    final safeIdx = rawIdx.clamp(0, q.length - 1);
    return KodaHandoffSnapshot(
      deviceId: devId,
      deviceName: (j['device_name'] ?? 'Другое устройство').toString(),
      track: tr,
      queue: q,
      queueIndex: safeIdx,
      positionSec: (j['position_sec'] is num) ? (j['position_sec'] as num).toInt().clamp(0, 86400) : 0,
      contextLabel: (j['context_label'] ?? 'Продолжить').toString(),
      updatedAtMs: (j['updated_at'] is num) ? (j['updated_at'] as num).toInt() : 0,
    );
  }
}

class KodaQueueSnapshot {
  final List<KodaTrack> tracks;
  final int currentIndex;
  final int positionSec;
  final String playContext;
  final bool shuffle;
  final KodaRepeatMode repeatMode;

  const KodaQueueSnapshot({
    this.tracks = const [],
    this.currentIndex = 0,
    this.positionSec = 0,
    this.playContext = 'Моя волна',
    this.shuffle = false,
    this.repeatMode = KodaRepeatMode.off,
  });

  String encode() => jsonEncode({
        'tracks': tracks.take(80).map((t) => t.toJson()).toList(),
        'currentIndex': currentIndex,
        'positionSec': positionSec,
        'playContext': playContext,
        'shuffle': shuffle,
        'repeatMode': repeatMode.name,
      });

  static KodaQueueSnapshot? decode(String? raw) {
    if (raw == null || raw.isEmpty) return null;
    try {
      final m = Map<String, dynamic>.from(jsonDecode(raw) as Map);
      final list = <KodaTrack>[];
      if (m['tracks'] is List) {
        for (final item in m['tracks'] as List) {
          if (item is Map) list.add(KodaTrack.fromJson(Map<String, dynamic>.from(item)));
        }
      }
      final repStr = (m['repeatMode'] ?? 'off').toString();
      final rep = KodaRepeatMode.values.firstWhere((e) => e.name == repStr, orElse: () => KodaRepeatMode.off);
      return KodaQueueSnapshot(
        tracks: list,
        currentIndex: (m['currentIndex'] is num) ? (m['currentIndex'] as num).toInt() : 0,
        positionSec: (m['positionSec'] is num) ? (m['positionSec'] as num).toInt() : 0,
        playContext: (m['playContext'] ?? 'Моя волна').toString(),
        shuffle: m['shuffle'] == true,
        repeatMode: rep,
      );
    } catch (_) {
      return null;
    }
  }
}


class KodaEditorialPlaylist {
  final String id;
  final String title;
  final String subtitle;
  final String source;
  final String providerId;
  final String cover;
  final List<String> seeds;
  final List<KodaTrack> tracks;

  const KodaEditorialPlaylist({
    required this.id,
    required this.title,
    required this.subtitle,
    this.source = 'KODA',
    this.providerId = 'auto',
    this.cover = '',
    this.seeds = const [],
    this.tracks = const [],
  });
}

class KodaChartBundle {
  final String region;
  final List<KodaTrack> tracks;
  final List<KodaArtist> artists;
  final List<KodaAlbum> albums;
  final List<KodaEditorialPlaylist> playlists;

  const KodaChartBundle({
    required this.region,
    this.tracks = const [],
    this.artists = const [],
    this.albums = const [],
    this.playlists = const [],
  });

  bool get isEmpty => tracks.isEmpty && artists.isEmpty && albums.isEmpty && playlists.isEmpty;
}

class KodaSimilarFeed {
  final String seedArtistName;
  final String seedArtistPic;
  final List<KodaTrack> tracks;
  final List<KodaArtist> relatedArtists;

  const KodaSimilarFeed({
    required this.seedArtistName,
    this.seedArtistPic = '',
    this.tracks = const [],
    this.relatedArtists = const [],
  });

  bool get isEmpty => tracks.isEmpty && relatedArtists.isEmpty;
}
