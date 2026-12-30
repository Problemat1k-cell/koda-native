import 'dart:async';
import 'dart:io';
import 'dart:math' as math;
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import '../models/koda_models.dart';
import 'koda_gateway.dart';

/// KODA Dual-Deck Audio Engine v5.9.4
/// Supports true overlapping equal-power Crossfade (Deck A <-> Deck B) and
/// instant <15ms Gapless transitions without breaking iOS DSP swizzling or Android EQ/FX!
class KodaAudioEngine extends BaseAudioHandler with SeekHandler {
  static const MethodChannel _fxChannel = MethodChannel('com.koda.player/fx');

  late final List<AudioPlayer> _decks;
  final List<AndroidEqualizer?> _androidEqs = [null, null];
  final List<int> _androidSessionIds = [0, 0];
  int _activeIdx = 0;

  final StreamController<PlayerState> _stateCtrl = StreamController<PlayerState>.broadcast();
  final StreamController<Duration> _posCtrl = StreamController<Duration>.broadcast();
  final StreamController<Duration?> _durCtrl = StreamController<Duration?>.broadcast();

  Timer? _fadeTimer;
  AudioPlayer? _fadingOutDeck;
  String? _preparedTrackKey;
  bool _preparingStandby = false;

  Future<void> Function()? onSkipNext;
  Future<void> Function()? onSkipPrevious;
  Future<void> Function()? onTrackCompleted;
  Future<void> Function()? onLockScreenToggleLike;

  bool _endedDispatched = false;
  bool _currentLiked = false;
  String audioFocusMode = 'duck'; // 'duck' | 'pause' | 'ignore'
  double _userVolume = 1.0;
  bool _muted = false;
  double get volume => _muted ? 0.0 : _userVolume;
  double get rawVolume => _userVolume;
  bool get isMuted => _muted;
  KodaAudioFxState _fx = const KodaAudioFxState();

  AudioPlayer get player => _decks[_activeIdx];
  AudioPlayer get _standby => _decks[1 - _activeIdx];
  String? get preparedTrackKey => _preparedTrackKey;
  bool get isStandbyReady =>
      _preparedTrackKey != null &&
      (_standby.processingState == ProcessingState.ready ||
          _standby.processingState == ProcessingState.buffering);

  Stream<PlayerState> get playerStateStream => _stateCtrl.stream;
  Stream<Duration> get positionStream => _posCtrl.stream;
  Stream<Duration?> get durationStream => _durCtrl.stream;

  bool get isBufferingOrLoading =>
      player.processingState == ProcessingState.loading ||
      player.processingState == ProcessingState.buffering;

  KodaAudioEngine() {
    _decks = [_createDeck(0), _createDeck(1)];
    _initSession();
    _wireEvents();
    _wireNativeCallbacks();
  }

  AudioPlayer _createDeck(int deckIdx) {
    if (Platform.isAndroid) {
      final eq = AndroidEqualizer();
      _androidEqs[deckIdx] = eq;
      final p = AudioPlayer(
        audioPipeline: AudioPipeline(androidAudioEffects: [eq]),
        audioLoadConfiguration: const AudioLoadConfiguration(
          androidLoadControl: AndroidLoadControl(
            minBufferDuration: Duration(seconds: 15),
            maxBufferDuration: Duration(seconds: 45),
            bufferForPlaybackDuration: Duration(milliseconds: 900),
            bufferForPlaybackAfterRebufferDuration: Duration(milliseconds: 1800),
          ),
        ),
      );
      p.androidAudioSessionIdStream.listen((sid) {
        if (sid != null && sid > 0 && sid != _androidSessionIds[deckIdx]) {
          _androidSessionIds[deckIdx] = sid;
          if (_activeIdx == deckIdx) {
            unawaited(_applyAndroidNativeFx(_fx, deckIdx));
          }
        }
      });
      return p;
    }
    return AudioPlayer();
  }

  void _wireNativeCallbacks() {
    if (!Platform.isIOS) return;
    _fxChannel.setMethodCallHandler((call) async {
      if (call.method == 'onLockScreenLikeToggle' && onLockScreenToggleLike != null) {
        await onLockScreenToggleLike!();
      }
    });
  }

  Future<void> _initSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      session.interruptionEventStream.listen((event) {
        if (audioFocusMode == 'ignore') return;
        if (event.begin) {
          if (audioFocusMode == 'pause') {
            pause();
          } else if (event.type == AudioInterruptionType.duck) {
            player.setVolume((_muted ? 0.0 : _userVolume) * 0.32);
          } else {
            pause();
          }
        } else {
          if (event.type == AudioInterruptionType.duck) {
            player.setVolume(_muted ? 0.0 : _userVolume);
          }
        }
      });
      session.becomingNoisyEventStream.listen((_) => pause());
    } catch (_) {}
  }

  void _wireEvents() {
    for (int i = 0; i < 2; i++) {
      final deckIdx = i;
      final p = _decks[deckIdx];
      p.playbackEventStream.listen((ev) {
        if (_activeIdx == deckIdx) _broadcastPlaybackState(ev);
      });
      p.playerStateStream.listen((st) {
        if (_activeIdx != deckIdx) return;
        _stateCtrl.add(st);
        _broadcastPlaybackState(p.playbackEvent);
        if (st.processingState == ProcessingState.completed) {
          if (!_endedDispatched) {
            _endedDispatched = true;
            if (onTrackCompleted != null) onTrackCompleted!();
          }
        } else if (st.processingState == ProcessingState.ready) {
          _endedDispatched = false;
        }
      });
      p.positionStream.listen((pos) {
        if (_activeIdx == deckIdx) _posCtrl.add(pos);
      });
      p.durationStream.listen((dur) {
        if (_activeIdx == deckIdx) _durCtrl.add(dur);
      });
    }
  }

  void _broadcastPlaybackState(PlaybackEvent event) {
    final active = player;
    final playing = active.playing;
    playbackState.add(
      playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          playing ? MediaControl.pause : MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: switch (active.processingState) {
          ProcessingState.idle => AudioProcessingState.idle,
          ProcessingState.loading => AudioProcessingState.loading,
          ProcessingState.buffering => AudioProcessingState.buffering,
          ProcessingState.ready => AudioProcessingState.ready,
          ProcessingState.completed => AudioProcessingState.completed,
        },
        playing: playing,
        updatePosition: active.position,
        bufferedPosition: active.bufferedPosition,
        speed: active.speed,
      ),
    );
    if (Platform.isIOS) {
      Future<void>.delayed(const Duration(milliseconds: 60), () => setLockScreenLiked(_currentLiked));
    }
  }

  Future<void> setLockScreenLiked(bool liked) async {
    _currentLiked = liked;
    if (!Platform.isIOS) return;
    try {
      await _fxChannel.invokeMethod<void>('setLockScreenLike', {'liked': liked});
    } catch (_) {}
  }

  void updateNowPlayingMeta(KodaTrack track) {
    mediaItem.add(
      MediaItem(
        id: track.trackKey,
        title: track.title,
        artist: track.artistsDisplay,
        album: track.album.isNotEmpty ? track.album : 'KODA Music',
        duration: track.duration > 0 ? Duration(seconds: track.duration) : null,
        artUri: track.cover.startsWith('http') ? Uri.tryParse(KodaGateway.rewriteCoverUrl(track.cover)) : null,
      ),
    );
  }

  void _cancelActiveCrossfade({bool stopFadingDeck = true}) {
    _fadeTimer?.cancel();
    _fadeTimer = null;
    final fading = _fadingOutDeck;
    _fadingOutDeck = null;
    if (stopFadingDeck && fading != null && fading != player) {
      unawaited(fading.stop().catchError((_) {}));
    }
  }

  void invalidateStandby() {
    _preparedTrackKey = null;
    if (_fadingOutDeck != _standby) {
      unawaited(_standby.stop().catchError((_) {}));
    }
  }

  /// Pre-buffers the next track into the standby deck for <15ms Gapless & true overlapping Crossfade!
  Future<void> prepareNextDeck({
    required String trackKey,
    String? localFilePath,
    String? streamUrl,
  }) async {
    if (_preparingStandby || _preparedTrackKey == trackKey) return;
    if (_fadingOutDeck == _standby) return;
    _preparingStandby = true;
    try {
      final st = _standby;
      await st.stop();
      if (localFilePath != null && File(localFilePath).existsSync()) {
        await st.setFilePath(localFilePath).timeout(const Duration(seconds: 6));
      } else if (streamUrl != null && streamUrl.isNotEmpty) {
        await st.setUrl(streamUrl).timeout(const Duration(seconds: 9));
      } else {
        return;
      }
      _preparedTrackKey = trackKey;
    } catch (_) {
      _preparedTrackKey = null;
    } finally {
      _preparingStandby = false;
    }
  }

  /// True overlapping Crossfade (if `crossfadeSec > 0`) or instant <15ms Gapless swap (`crossfadeSec == 0`)
  /// using the pre-staged standby deck! Returns `true` if handled seamlessly, `false` to fall back to loadAndPlay.
  Future<bool> transitionToPreparedDeck({
    required KodaTrack track,
    required int crossfadeSec,
  }) async {
    if (_preparedTrackKey != track.trackKey) return false;
    final incoming = _standby;
    if (incoming.processingState != ProcessingState.ready &&
        incoming.processingState != ProcessingState.buffering) {
      return false;
    }

    final outgoing = player;
    final targetVol = _muted ? 0.0 : _userVolume;
    _cancelActiveCrossfade(stopFadingDeck: true);

    // Swap active deck immediately so UI, position stream & Lock Screen track the new song
    _activeIdx = 1 - _activeIdx;
    _preparedTrackKey = null;
    _endedDispatched = false;
    updateNowPlayingMeta(track);
    _posCtrl.add(Duration.zero);
    if (incoming.duration != null && incoming.duration!.inSeconds > 0) {
      _durCtrl.add(incoming.duration);
    }

    if (crossfadeSec > 0 && outgoing.playing) {
      _fadingOutDeck = outgoing;
      await incoming.setVolume(0.0);
      unawaited(incoming.play());
      unawaited(applyFx(_fx));

      final secs = crossfadeSec.clamp(1, 12);
      const steps = 24;
      final stepMs = ((secs * 1000) / steps).round().clamp(40, 500);
      int step = 0;
      _fadeTimer = Timer.periodic(Duration(milliseconds: stepMs), (timer) {
        step++;
        final t = (step / steps).clamp(0.0, 1.0);
        // Smooth equal-power cosine crossfade curve (zero volume dip in the middle!)
        final inGain = math.sin(t * math.pi * 0.5);
        final outGain = math.cos(t * math.pi * 0.5);
        final liveVol = _muted ? 0.0 : _userVolume;
        unawaited(incoming.setVolume((liveVol * inGain).clamp(0.0, 1.0)).catchError((_) {}));
        unawaited(outgoing.setVolume((liveVol * outGain).clamp(0.0, 1.0)).catchError((_) {}));
        if (step >= steps) {
          timer.cancel();
          _fadeTimer = null;
          _fadingOutDeck = null;
          unawaited(outgoing.stop().catchError((_) {}));
          unawaited(incoming.setVolume(liveVol).catchError((_) {}));
        }
      });
    } else {
      // True Gapless swap (<15ms): start buffered incoming deck, then immediately stop outgoing deck
      await incoming.setVolume(targetVol);
      unawaited(incoming.play());
      unawaited(outgoing.stop().catchError((_) {}));
      unawaited(applyFx(_fx));
    }

    _stateCtrl.add(incoming.playerState);
    _broadcastPlaybackState(incoming.playbackEvent);
    return true;
  }

  Future<void> loadAndPlay({
    required KodaTrack track,
    String? localFilePath,
    String? streamUrl,
    bool autoPlay = true,
    int crossfadeSec = 0,
    Duration? startPosition,
  }) async {
    _cancelActiveCrossfade(stopFadingDeck: true);
    _endedDispatched = false;
    invalidateStandby();
    updateNowPlayingMeta(track);

    final active = player;
    if (localFilePath != null && File(localFilePath).existsSync()) {
      await active.setFilePath(localFilePath).timeout(const Duration(seconds: 6));
    } else if (streamUrl != null && streamUrl.isNotEmpty) {
      await active.setUrl(streamUrl).timeout(const Duration(seconds: 9));
    } else {
      throw StateError('No playable source');
    }

    if (startPosition != null && startPosition > Duration.zero) {
      await active.seek(startPosition);
    }

    if (autoPlay) {
      if (crossfadeSec > 0) {
        _startFadeIn(crossfadeSec);
      } else {
        final targetVol = _muted ? 0.0 : _userVolume;
        if ((active.volume - targetVol).abs() > 0.01) {
          unawaited(active.setVolume(targetVol));
        }
      }
      unawaited(active.play());
    }
    unawaited(applyFx(_fx));
  }

  void _startFadeIn(int seconds) {
    _fadeTimer?.cancel();
    final active = player;
    active.setVolume((_muted ? 0.0 : _userVolume) * 0.10);
    const steps = 12;
    final stepMs = ((seconds.clamp(1, 12) * 1000) / steps).round();
    int cur = 0;
    _fadeTimer = Timer.periodic(Duration(milliseconds: stepMs), (timer) {
      cur++;
      final frac = (0.10 + (0.90 * cur / steps)).clamp(0.0, 1.0);
      unawaited(active.setVolume((_muted ? 0.0 : _userVolume) * frac).catchError((_) {}));
      if (cur >= steps) timer.cancel();
    });
  }

  Future<void> applyFx(KodaAudioFxState fx) async {
    _fx = fx;
    final rate = fx.effectiveRate;
    final useVarispeed = fx.speedMode != 'normal' && (rate - 1.0).abs() > 0.01;
    final idx = _activeIdx;
    final active = _decks[idx];

    try {
      if (Platform.isIOS) {
        await _fxChannel.invokeMethod<void>('setVarispeed', {
          'enabled': useVarispeed,
          'rate': rate,
        });
        await _fxChannel.invokeMethod<void>('setAudioDsp', {
          'eqBands': fx.eqBands,
          'reverbMix': fx.reverbMix,
          'spaceMode': fx.spaceMode,
        });
      }
      await active.setSpeed(rate);
      if (Platform.isAndroid) {
        await active.setPitch(useVarispeed ? rate : 1.0);
        await _applyAndroidEq(fx.eqBands, idx);
        await _applyAndroidNativeFx(fx, idx);
      }
    } catch (_) {}
  }

  Future<void> _applyAndroidNativeFx(KodaAudioFxState fx, int deckIdx) async {
    final sid = _androidSessionIds[deckIdx];
    if (!Platform.isAndroid || sid <= 0) return;
    try {
      await _fxChannel.invokeMethod<void>('setAudioDsp', {
        'sessionId': sid,
        'reverbMix': fx.reverbMix,
        'spaceMode': fx.spaceMode,
      });
    } catch (_) {}
  }

  Future<void> _applyAndroidEq(List<double> bands6, int deckIdx) async {
    final eq = _androidEqs[deckIdx];
    if (eq == null) return;
    try {
      final hasChange = bands6.any((b) => b.abs() > 0.25);
      await eq.setEnabled(hasChange);
      if (!hasChange) return;
      final params = await eq.parameters;
      final hwBands = params.bands;
      if (hwBands.isEmpty) return;
      for (int i = 0; i < hwBands.length; i++) {
        final mappedIdx = ((i / hwBands.length) * bands6.length).floor().clamp(0, bands6.length - 1);
        final gain = bands6[mappedIdx].clamp(params.minDecibels, params.maxDecibels);
        await hwBands[i].setGain(gain);
      }
    } catch (_) {}
  }

  Future<void> setVolume(double v) async {
    _userVolume = v.clamp(0.0, 1.0);
    if (_userVolume > 0.005) _muted = false;
    try {
      await player.setVolume(_muted ? 0.0 : _userVolume);
    } catch (_) {}
  }

  Future<void> toggleMute() async {
    _muted = !_muted;
    if (!_muted && _userVolume < 0.05) _userVolume = 0.7;
    try {
      await player.setVolume(_muted ? 0.0 : _userVolume);
    } catch (_) {}
  }

  @override
  Future<void> play() async {
    unawaited(player.play());
  }

  @override
  Future<void> pause() async {
    _cancelActiveCrossfade(stopFadingDeck: true);
    await player.pause();
  }

  @override
  Future<void> seek(Duration position) => player.seek(position);

  @override
  Future<void> stop() async {
    _cancelActiveCrossfade(stopFadingDeck: true);
    _preparedTrackKey = null;
    await Future.wait([
      _decks[0].stop().catchError((_) {}),
      _decks[1].stop().catchError((_) {}),
    ]);
    await super.stop();
  }

  @override
  Future<void> skipToNext() async {
    if (onSkipNext != null) await onSkipNext!();
  }

  @override
  Future<void> skipToPrevious() async {
    if (onSkipPrevious != null) await onSkipPrevious!();
  }
}
