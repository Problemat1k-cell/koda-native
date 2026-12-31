import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:koda_native/core/theme/koda_theme.dart';
import 'package:koda_native/data/models/koda_models.dart';
import 'package:koda_native/data/services/koda_api.dart';
import 'package:koda_native/data/services/koda_gateway.dart';
import 'package:koda_native/data/wave/wave_engine_v3.dart';

void main() {
  test('Wave Engine 4.0 enforces per-artist diversity cap, cooldown, junk filter & semantic Taste Shades', () {
    const nowMs = 2000000000000;
    final candidates = <KodaTrack>[
      const KodaTrack(id: 't0', title: 'Played Recently', artist: 'Kai Angel', duration: 185, provider: 'soundcloud'),
      const KodaTrack(id: 't1', title: 'Track A', artist: 'Урал Гайсин', duration: 190, provider: 'soundcloud'),
      const KodaTrack(id: 't2', title: 'Track B', artist: 'Урал Гайсин', duration: 175, provider: 'soundcloud'),
      const KodaTrack(id: 't3', title: 'Track C', artist: 'Урал Гайсин', duration: 182, provider: 'soundcloud'),
      const KodaTrack(id: 't4', title: 'Track D', artist: 'Урал Гайсин', duration: 195, provider: 'soundcloud'),
      const KodaTrack(id: 't5', title: 'Opium Vibe', artist: '9mice', duration: 204, provider: 'soundcloud'),
      const KodaTrack(id: 't6', title: 'New School', artist: 'FORTUNA 812', duration: 168, provider: 'vk'),
      const KodaTrack(id: 't7', title: 'Indie Track', artist: 'CUPSIZE', duration: 210, provider: 'youtube'),
      const KodaTrack(id: 't8', title: 'Alt Track', artist: 'SALUKI', duration: 224, provider: 'yandex'),
      const KodaTrack(id: 't9', title: 'Soul Track', artist: 'ANIKV', duration: 192, provider: 'deezer'),
      const KodaTrack(id: 't10', title: 'Global Trap', artist: 'Travis Scott', duration: 208, provider: 'itunes'),
      const KodaTrack(id: 't11', title: 'Rock Anthem', artist: 'Пошлая Молли', duration: 186, provider: 'vk'),
    ];
    const junk = KodaTrack(id: 'junk', title: 'Some Song (Official Video)', artist: 'Random Artist', duration: 180);
    const typeBeat = KodaTrack(id: 'beat', title: 'Opium Type Beat 2026', artist: 'Prod X', duration: 150);
    const hourMix = KodaTrack(id: 'mix', title: 'Night Phonk 1 Hour', artist: 'DJ Mix', duration: 300);
    const spedUp = KodaTrack(id: 'sped', title: 'Hit Track (Sped Up)', artist: 'Reuploader', duration: 140);
    const nightcore = KodaTrack(id: 'nc', title: 'Track Nightcore', artist: 'Reuploader', duration: 150);

    expect(isTracklikeTrack(junk), isFalse);
    expect(isTracklikeTrack(typeBeat), isFalse);
    expect(isTracklikeTrack(hourMix), isFalse);
    expect(isTracklikeTrack(spedUp), isFalse);
    expect(isTracklikeTrack(nightcore), isFalse);
    expect(isTracklikeTrack(candidates.first), isTrue);

    final pool = WaveCandidatePool()
      ..extend(candidates.take(5), WaveCandidateOrigin.core)
      ..extend(candidates.skip(5), WaveCandidateOrigin.related)
      ..insert(junk, WaveCandidateOrigin.related)
      ..insert(typeBeat, WaveCandidateOrigin.discovery)
      ..insert(hourMix, WaveCandidateOrigin.discovery);

    final profile = WaveTasteProfile.build(
      history: [
        KodaHistoryEntry(track: candidates.first, playedAtMs: nowMs - 3600000, listenedSec: 180, completed: true),
        KodaHistoryEntry(track: candidates[10], playedAtMs: nowMs - 40 * 3600000, listenedSec: 170, completed: true),
        KodaHistoryEntry(track: candidates[11], playedAtMs: nowMs - 42 * 3600000, listenedSec: 165, completed: true),
      ],
      likes: [candidates[5], candidates[6]],
      starterArtists: const ['Kai Angel', 'madk1d'],
      nowMs: nowMs,
    );

    final shades = profile.buildTasteShades(const {});
    expect(shades.isNotEmpty, isTrue);
    for (final sh in shades) {
      final hasTravis = sh.artists.any((a) => a.toLowerCase().contains('travis'));
      final hasMolly = sh.artists.any((a) => a.toLowerCase().contains('пошлая'));
      expect(hasTravis && hasMolly, isFalse);
    }

    final weights = <String, KodaTasteWeight>{};
    for (final sh in shades) {
      if (sh.artists.any((a) => a.toLowerCase().contains('travis'))) {
        weights[sh.id] = KodaTasteWeight.never;
      }
    }

    final result = KodaWaveEngineV3.rankAndSelect(
      candidates: pool.toList(),
      profile: profile,
      config: const KodaWaveConfig(source: KodaWaveSource.hybrid, mode: KodaWaveMode.balanced, antiRepeatHours: 24),
      nowMs: nowMs,
      shadeWeights: weights,
      targetSize: 10,
    );

    expect(result.any((t) => t.id == 'junk' || t.id == 'beat' || t.id == 'mix'), isFalse);
    expect(result.any((t) => t.id == 't0'), isFalse);
    expect(result.any((t) => t.primaryArtist == 'Travis Scott'), isFalse);
    expect(result.where((t) => t.primaryArtist == 'Урал Гайсин').length <= 2, isTrue);
    for (int i = 1; i < result.length; i++) {
      expect(result[i].primaryArtist == result[i - 1].primaryArtist, isFalse);
    }
  });

  test('KodaSettings v5.6 Accent Studio, Home Builder, thermal blur caps & legacy migration', () {
    const preset = KodaCustomLookPreset(
      id: 'p1',
      name: 'Cyber',
      colorPreset: 'aqua',
      appBg: 'https://example.com/a.jpg',
      playerBg: 'https://example.com/p.jpg',
      scrubberBg: 'https://example.com/s.jpg',
    );
    const orig = KodaSettings(
      accentColorId: 'custom',
      customAccentHex: '#7CC4FF',
      visualizerStyle: 'silk',
      homeShowQuickChips: true,
      homeSections: ['mixes', 'recent', 'charts'],
      dockStyle: 'rounded',
      dockAutoCollapse: false,
      dockShowLabels: true,
      glassTier: 'ultra',
      queueStyle: 'compact',
      miniCoverShape: 'hidden',
      customLookPresets: [preset],
      audioFocusMode: 'pause',
      keepAudioInBackground: false,
    );

    final restored = KodaSettings.fromJson(orig.toJson());
    expect(restored.accentColorId, 'custom');
    expect(restored.customAccentHex, '#7CC4FF');
    expect(restored.visualizerStyle, 'silk');
    expect(restored.homeShowQuickChips, isTrue);
    expect(restored.homeSections, ['mixes', 'recent', 'charts']);
    expect(restored.dockStyle, 'rounded');
    expect(restored.dockAutoCollapse, isFalse);
    expect(restored.dockShowLabels, isTrue);
    expect(restored.customLookPresets.length, 1);

    // Flagship defaults + thermal blur limits
    const def = KodaSettings();
    expect(def.accentColorId, 'mono');
    expect(def.visualizerStyle, 'matrix');
    expect(def.dockShowLabels, isFalse);
    expect(def.homeShowQuickChips, isFalse);
    expect(def.glassBlur, 14.0);
    expect(def.autoOpenPlayerOnResume, isTrue);
    expect(def.autoDownloadOnPlay, isTrue);
    expect(def.offlineLimitGb, 1.0);
    expect(def.autoPlayOnStart, isFalse);
    expect(def.effectiveGlassBlur <= 15.0, isTrue);

    // Legacy visualizers migrate cleanly
    expect(KodaSettings.fromJson(const {'visualizerStyle': 'liquid'}).visualizerStyle, 'nebula');
    expect(KodaSettings.fromJson(const {'visualizerStyle': 'aurora'}).visualizerStyle, 'silk');
    expect(KodaSettings.fromJson(const {'visualizerStyle': 'pulse'}).visualizerStyle, 'matrix');
    expect(KodaSettings.fromJson(const {'visualizerStyle': 'bars'}).visualizerStyle, 'matrix');
  });

  test('KodaSearchResult v5.6 playlists & KodaUserProfile showcase round-trip cleanly', () {
    const sp = KodaSearchPlaylist(
      id: 'sc_123',
      title: 'вышел покурить — лучшее',
      author: 'colddde',
      provider: 'soundcloud',
      trackCount: 24,
    );
    const sr = KodaSearchResult(playlists: [sp]);
    expect(sr.playlists.length, 1);
    expect(sr.playlists.first.author, 'colddde');
    expect(sr.playlists.first.trackCount, 24);

    const prof = KodaUserProfile(
      id: 42,
      displayName: 'Egor',
      username: '@egor',
      profileBgUrl: 'data:image/jpeg;base64,XYZ',
      headerStyle: 'banner',
      nickFont: 'mono',
      nickEffect: '3d',
      profileAccentHex: '#A78BFA',
      customLink: 'https://koda.fun',
      showcaseItems: [
        KodaShowcaseItem(type: 'playlist', id: 'pl1', title: 'Night Mix', subtitle: '12 треков'),
        KodaShowcaseItem(type: 'artist', id: 'Kai Angel', title: 'Kai Angel', subtitle: 'Исполнитель'),
      ],
    );
    final restored = KodaUserProfile.fromJson(prof.toJson());
    expect(restored.profileBgUrl, 'data:image/jpeg;base64,XYZ');
    expect(restored.headerStyle, 'banner');
    expect(restored.nickFont, 'mono');
    expect(restored.nickEffect, '3d');
    expect(restored.profileAccentHex, '#A78BFA');
    expect(restored.customLink, 'https://koda.fun');
    expect(restored.showcaseItems.length, 2);
  });

  test('All 11 Color Presets x 11 Accent Presets + Custom HEX resolve cleanly', () {
    expect(KodaColorPreset.values.length, 11);
    expect(KodaAccentPreset.values.length, 11);
    expect(KodaWaveSource.values.length, 6);
    expect(KodaSearchProvider.values.length, 7);
    expect(kOfficialFxCombos.length, 6);

    final monoDark = KodaPalette.resolve(preset: KodaColorPreset.amoled, isLight: false, accentColorId: 'mono');
    expect(monoDark.lime, const Color(0xFFFFFFFF));

    final customDark = KodaPalette.resolve(
      preset: KodaColorPreset.amoled,
      isLight: false,
      accentColorId: 'custom',
      customAccentHex: '#FF4D6D',
    );
    expect(customDark.lime, const Color(0xFFFF4D6D));

    for (final preset in KodaColorPreset.values) {
      for (final accent in KodaAccentPreset.values) {
        final dark = KodaPalette.resolve(preset: preset, isLight: false, accentColorId: accent.id);
        final light = KodaPalette.resolve(preset: preset, isLight: true, accentColorId: accent.id);
        expect(dark.isLight, isFalse);
        expect(light.isLight, isTrue);
      }
      expect(buildKodaTheme(KodaPalette.resolve(preset: preset, isLight: false), fontFamily: 'KodaDisplay').brightness, isNotNull);
    }
  });

  test('LRC synced lyrics parser handles timestamps, multi-tag lines, offset & word timings', () {
    final api = KodaApiClient();
    final res = api.parseLrcPayload({
      'syncedLyrics': '[offset:200]\n'
          '[00:12.34] Она съест мой мозг\n'
          '[00:16.80][01:24.50] Ни одну другую\n'
          '[00:20.15] <00:20.15>Я <00:20.50>на <00:20.90>нервах\n',
      'plainLyrics': 'Fallback plain',
    });
    expect(res, isNotNull);
    expect(res!.synced, isTrue);
    expect(res.lines.length, 4);
    expect(res.lines.first.time.inMilliseconds, 12140);
    expect(res.lines.first.text, 'Она съест мой мозг');
    expect(res.lines[2].hasWordTimings, isTrue);
    expect(res.lines[2].words.length, 3);
    expect(res.lines.last.time.inMilliseconds, 84300);
  });

  test('KodaGateway v5.9 Zero-VPN routing, cover rewriting & legacy proxy migration', () {
    // v6.4 flagship defaults: proxy off, tinted player backdrop, line scrubber
    const defV64 = KodaSettings();
    expect(defV64.proxyMode, 'off');
    expect(defV64.playerBackdrop, 'tint');
    expect(defV64.playerScrubberStyle, 'line');

    // Legacy v6.3 builtin proxy / ambient / needle migrate once to v6.4 defaults
    final migrated = KodaSettings.fromJson(const {'proxyMode': 'builtin', 'playerBackdrop': 'ambient', 'playerScrubberStyle': 'needle'});
    expect(migrated.proxyMode, 'off');
    expect(migrated.playerBackdrop, 'tint');
    expect(migrated.playerScrubberStyle, 'line');

    // Explicit user choice after v6.4 sticks permanently
    final optedIn = KodaSettings.fromJson(const {'defaultsMigratedV64': true, 'proxyMode': 'builtin', 'playerBackdrop': 'none', 'playerScrubberStyle': 'wave'});
    expect(optedIn.proxyMode, 'builtin');
    expect(optedIn.playerBackdrop, 'none');
    expect(optedIn.playerScrubberStyle, 'wave');

    KodaGateway.configure(mode: 'builtin', customUrl: '', proxyCovers: true);
    expect(KodaGateway.useGateway, isTrue);
    expect(KodaGateway.kodaApiBase, '${KodaGateway.defaultGateway}/koda-api');
    expect(KodaGateway.soundcloudApiBase, '${KodaGateway.defaultGateway}/sc-api');
    expect(KodaGateway.lrclibBase, '${KodaGateway.defaultGateway}/lrc-api');
    expect(
      KodaGateway.rewriteCoverUrl('https://i1.sndcdn.com/artworks-123-t500x500.jpg'),
      '${KodaGateway.defaultGateway}/img/sc/artworks-123-t500x500.jpg',
    );
    expect(
      KodaGateway.rewriteCoverUrl('https://avatars.yandex.net/get-music-content/1/400x400'),
      'https://avatars.yandex.net/get-music-content/1/400x400',
    );

    expect(
      KodaGateway.rewriteCoverUrl('https://lh3.googleusercontent.com/abc=w544-h544'),
      '${KodaGateway.defaultGateway}/img/gg/abc=w544-h544',
    );

    // Boot fallback safety net cleanly falls back to direct without altering saved config
    KodaGateway.setBootFallbackDirect(true);
    expect(KodaGateway.useGateway, isFalse);
    expect(KodaGateway.kodaApiBase, KodaGateway.directVercelBase);
    expect(KodaGateway.configuredGateway, KodaGateway.defaultGateway);
    KodaGateway.setBootFallbackDirect(false);

    KodaGateway.configure(mode: 'custom', customUrl: 'https://stream.koda.ru/', proxyCovers: true);
    expect(KodaGateway.kodaApiBase, 'https://stream.koda.ru/koda-api');

    KodaGateway.configure(mode: 'off', customUrl: '', proxyCovers: false);
    expect(KodaGateway.useGateway, isFalse);
    expect(KodaGateway.kodaApiBase, KodaGateway.directVercelBase);

    // Verify Google OAuth URL routes cleanly through KodaGateway
    final api = KodaApiClient();
    expect(api.googleAuthUrl, '${KodaGateway.directVercelBase}/api/auth/google?platform=native');
    KodaGateway.configure(mode: 'builtin', customUrl: '', proxyCovers: true);
    expect(api.googleAuthUrl, '${KodaGateway.defaultGateway}/koda-api/api/auth/google?platform=native');
  });

  test('Cloud stats payload inside taste_profile/settings JSON parses cleanly', () {
    final raw = const KodaSettings(accentColorId: 'aqua', proxyMode: 'builtin').toJson();
    raw['_kodaCloudState'] = {
      'v': 1,
      'history': [
        {
          'track': const KodaTrack(id: 'ym_1', title: 'Test', artist: 'LSP', duration: 180).toJson(),
          'playedAtMs': 1700000000000,
          'listenedSec': 140,
          'completed': true,
        }
      ],
      'disliked_artists': ['Bad Artist'],
    };
    final restored = KodaSettings.fromJson(raw);
    expect(restored.accentColorId, 'aqua');
    expect(restored.proxyMode, 'builtin');
    final hList = (raw['_kodaCloudState'] as Map)['history'] as List;
    final entry = KodaHistoryEntry.fromJson(Map<String, dynamic>.from(hList.first as Map));
    expect(entry.track.title, 'Test');
    expect(entry.listenedSec, 140);
    expect(entry.completed, isTrue);
  });

  test('KodaGateway security validators reject HTTP, localhost, private IPs and unsafe schemes', () {
    expect(KodaGateway.isSafeHttpsOrigin('https://stream.koda.ru'), isTrue);
    expect(KodaGateway.isSafeHttpsOrigin('http://stream.koda.ru'), isFalse);
    expect(KodaGateway.isSafeHttpsOrigin('https://127.0.0.1'), isFalse);
    expect(KodaGateway.isSafeHttpsOrigin('https://localhost:8443'), isFalse);
    expect(KodaGateway.isSafeHttpsOrigin('https://169.254.169.254'), isFalse);
    expect(KodaGateway.isSafeHttpsOrigin('https://192.168.1.1'), isFalse);
    expect(KodaGateway.isSafeHttpsOrigin('https://10.0.0.1'), isFalse);
    expect(KodaGateway.isSafeHttpsOrigin('https://172.16.0.1'), isFalse);

    expect(KodaGateway.safeExternalUri('https://t.me/koda_music')?.scheme, 'https');
    expect(KodaGateway.safeExternalUri('example.com/profile')?.scheme, 'https');
    expect(KodaGateway.safeExternalUri('javascript:alert(1)'), isNull);
    expect(KodaGateway.safeExternalUri('koda://auth?token=evil'), isNull);
    expect(KodaGateway.safeExternalUri('file:///etc/passwd'), isNull);
    expect(KodaGateway.safeExternalUri('tel:+79991234567'), isNull);
    expect(KodaGateway.safeExternalUri('data:text/html,hi'), isNull);
    expect(KodaGateway.clientHeaders[KodaGateway.clientHeaderName], KodaGateway.clientHeaderValue);
  });

  test('KodaApiClient.compareSemver accurately compares release tags', () {
    expect(KodaApiClient.compareSemver('5.9.3', '5.9.2'), greaterThan(0));
    expect(KodaApiClient.compareSemver('v5.10.0', '5.9.3'), greaterThan(0));
    expect(KodaApiClient.compareSemver('v6.0.0', '5.9.9'), greaterThan(0));
    expect(KodaApiClient.compareSemver('v5.9.3', '5.9.3+593'), equals(0));
    expect(KodaApiClient.compareSemver('5.9.2', '5.9.3'), lessThan(0));
  });

  test('KodaHandoffSnapshot & smartWifiOffline serialize cleanly', () {
    final s = const KodaSettings(smartWifiOffline: true, crossfadeSec: 6, gaplessPlayback: true);
    final restoredS = KodaSettings.fromJson(s.toJson());
    expect(restoredS.smartWifiOffline, isTrue);
    expect(restoredS.crossfadeSec, 6);
    expect(restoredS.gaplessPlayback, isTrue);

    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final snap = KodaHandoffSnapshot.fromJson({
      'device_id': 'windows_12345',
      'device_name': 'Windows',
      'context_label': 'Моя волна',
      'position_sec': 74,
      'queue_index': 1,
      'updated_at': nowMs,
      'track': {'id': 't2', 'title': 'Song 2', 'artist': 'Artist B'},
      'queue': [
        {'id': 't1', 'title': 'Song 1', 'artist': 'Artist A'},
        {'id': 't2', 'title': 'Song 2', 'artist': 'Artist B'},
      ],
    });
    expect(snap, isNotNull);
    expect(snap!.isFresh, isTrue);
    expect(snap.deviceName, 'Windows');
    expect(snap.positionSec, 74);
    expect(snap.queue.length, 2);
    expect(snap.queueIndex, 1);
  });

  test('KodaJamRoom parses room state, members and active track cleanly', () {
    final room = KodaJamRoom.fromJson({
      'code': 'A7K9P2',
      'host_tg_id': 123456,
      'host_name': 'Egor',
      'title': 'Jam с другом',
      'position_sec': 42,
      'is_playing': true,
      'rev': 5,
      'updated_at': DateTime.now().millisecondsSinceEpoch,
      'track': {'id': 't1', 'title': 'Track One', 'artist': 'Artist'},
      'queue': [
        {'id': 't1', 'title': 'Track One', 'artist': 'Artist'},
      ],
      'members': [
        {'tg_id': 123456, 'name': 'Egor'},
        {'tg_id': 654321, 'name': 'Friend'},
      ],
    });
    expect(room.code, 'A7K9P2');
    expect(room.members.length, 2);
    expect(room.isPlaying, isTrue);
    expect(room.positionSec, 42);
    expect(room.track?.title, 'Track One');
  });

  test('KodaUserProfile custom styling & dotMatrixMixes survive JSON round-trip', () {
    final prof = const KodaUserProfile(
      id: 777,
      displayName: 'pr0blema',
      username: '@pr0bl6mat1',
      statusText: 'в потоке',
      avatarUrl: 'data:image/jpeg;base64,AAAA',
      bannerUrl: 'data:image/jpeg;base64,BBBB',
      profileBgUrl: 'data:image/jpeg;base64,CCCC',
      headerStyle: 'centered',
      nickFont: 'mono',
      nickEffect: 'neon',
      profileAccentHex: '#C5FB06',
      tgLink: '@pr0bl6mat1',
      discordHandle: 'problema',
      customLink: 'https://koda.app',
    );
    final restored = KodaUserProfile.fromJson(prof.toJson());
    expect(restored.statusText, 'в потоке');
    expect(restored.avatarUrl, 'data:image/jpeg;base64,AAAA');
    expect(restored.profileBgUrl, 'data:image/jpeg;base64,CCCC');
    expect(restored.headerStyle, 'centered');
    expect(restored.nickFont, 'mono');
    expect(restored.nickEffect, 'neon');
    expect(restored.profileAccentHex, '#C5FB06');
    expect(restored.discordHandle, 'problema');

    final s = KodaSettings.fromJson(const KodaSettings(dotMatrixMixes: false).toJson());
    expect(s.dotMatrixMixes, isFalse);
    expect(const KodaSettings().dotMatrixMixes, isTrue);
    expect(const KodaSettings().miniPlayerBg, 'dotmatrix');
    expect(KodaSettings.fromJson(const {'miniPlayerBg': 'standard'}).miniPlayerBg, 'dotmatrix');
    expect(KodaSettings.fromJson(const {'miniPlayerBg': 'standard', 'miniDotMatrixMigratedV62': true}).miniPlayerBg, 'standard');

    const radar = KodaReleaseRadarItem(
      track: KodaTrack(id: 'r1', title: 'Fresh Drop', artist: 'Artist X'),
      releaseDateMs: 1798000000000,
      isFresh: true,
      badgeLabel: 'Сегодня',
    );
    expect(radar.isFresh, isTrue);
    expect(radar.badgeLabel, 'Сегодня');
  });

  test('v6.3 VLESS parser, MomentBookmark, News & JamReaction serialize cleanly', () {
    final vless = KodaVlessConfig.tryParse('vless://11111111-2222-3333-4444-555555555555@example.com:443?security=reality&sni=google.com#Finland');
    expect(vless, isNotNull);
    expect(vless!.host, 'example.com');
    expect(vless.port, 443);
    expect(vless.remark, 'Finland');
    expect(KodaVlessConfig.tryParse('https://not-vless.com'), isNull);

    const bm = KodaMomentBookmark(trackKey: 'k1', positionSec: 74, label: 'Дроп', createdAtMs: 1700000000);
    final bm2 = KodaMomentBookmark.fromJson(bm.toJson());
    expect(bm2.positionSec, 74);
    expect(bm2.label, 'Дроп');

    final rx = KodaJamReaction.fromJson({'id': 'rx1', 'sender_tg_id': 1, 'sender_name': 'Egor', 'color_hex': '#C5FB06', 'lyric_line': 'Hi', 'ts': 100});
    expect(rx.lyricLine, 'Hi');

    final news = KodaNewsPost.fromJson({'id': 'n1', 'title': 'KODA 6.3', 'text': 'Update', 'tag': 'v6.3.0', 'created_at': 123});
    expect(news.tag, 'v6.3.0');
  });

  test('v6.5 PinnedQuote, ChatTheme & rich ChatMessage (sticker/photo/voice) serialize cleanly', () {
    const q = KodaPinnedQuote(
      lines: ['Ночной город не спит', 'Музыка держит ритм'],
      trackTitle: 'sleep mode',
      trackArtist: 'onda andar',
      trackCover: 'https://example.com/c.jpg',
    );
    final prof = const KodaUserProfile(id: 42, displayName: 'Egor', pinnedQuote: q);
    final restoredProf = KodaUserProfile.fromJson(prof.toJson());
    expect(restoredProf.pinnedQuote, isNotNull);
    expect(restoredProf.pinnedQuote!.lines.length, 2);
    expect(restoredProf.pinnedQuote!.trackTitle, 'sleep mode');

    final th = KodaChatTheme.fromJson(
      const {
        'accent_hex': '#FF3D8B',
        'my_bubble_hex': '#8B5CF6',
        'wallpaper': 'waves',
        'bg_dim': 0.45,
        'bg_blur': 8.0,
        'bubble_style': 'gradient',
        'bubble_radius': 16.0,
        'bubble_opacity': 0.80,
        'bubble_tail': false,
        'input_style': 'tinted',
        'font_size': 15.5,
        'updated_by_name': 'Maffin',
      },
      shared: true,
    );
    expect(th.accentHex, '#FF3D8B');
    expect(th.myBubbleHex, '#8B5CF6');
    expect(th.wallpaper, 'waves');
    expect(th.bubbleStyle, 'gradient');
    expect(th.bubbleRadius, 16.0);
    expect(th.bubbleOpacity, 0.80);
    expect(th.bubbleTail, isFalse);
    expect(th.inputStyle, 'tinted');
    expect(th.isShared, isTrue);

    final msg = KodaChatMessage.fromJson(const {
      'id': 'dm_1',
      'sender_tg_id': 42,
      'sender_name': 'Egor',
      'text': '',
      'sticker_url': 'https://example.com/stk.webp',
      'gif_url': 'https://example.com/fun.gif',
      'image_url': 'https://example.com/p.jpg',
      'voice_url': 'https://example.com/v.m4a',
      'voice_duration': 12,
      'voice_transcript': 'Привет, зацени трек',
      'reactions': {'heart': [42, 77], 'fire': [42]},
    });
    expect(msg.stickerUrl, 'https://example.com/stk.webp');
    expect(msg.gifUrl, 'https://example.com/fun.gif');
    expect(msg.voiceTranscript, 'Привет, зацени трек');
    expect(msg.reactions['heart']?.length, 2);

    final stk = KodaCustomSticker.fromJson(const {'id': 's1', 'url': 'https://example.com/a.gif', 'is_animated': true, 'created_at': 100});
    expect(stk.isAnimated, isTrue);

    final req = KodaFriendRequest.fromJson(const {'tg_id': 99, 'display_name': 'Maffin', 'created_at': 1700000000000});
    expect(req.user.tgId, 99);
    expect(req.user.displayName, 'Maffin');

    final nf = KodaNotificationItem.fromJson(const {
      'id': 'nf_1',
      'type': 'friend_request',
      'from_tg_id': 99,
      'from_name': 'Maffin',
      'text': 'Maffin хочет добавить вас в друзья',
      'read': false,
    });
    expect(nf.read, isFalse);
    expect(nf.copyWith(read: true).read, isTrue);
  });
}
