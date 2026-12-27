import 'dart:async';
import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import '../models/koda_models.dart';
import 'koda_gateway.dart';

class KodaAudioEngine extends BaseAudioHandler with SeekHandler {
  static const MethodChannel _fxChannel = MethodChannel('com.koda.player/fx');

  late final AudioPlayer _player;
  AndroidEqualizer? _androidEq;
  int _androidSessionId = 0;
  Timer? _fadeTimer;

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

  AudioPlayer get player => _player;
  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;

  bool get isBufferingOrLoading =>
      _player.processingState == ProcessingState.loading ||
      _player.processingState == ProcessingState.buffering;

  KodaAudioEngine() {
    if (Platform.isAndroid) {
      _androidEq = AndroidEqualizer();
      _player = AudioPlayer(
        audioPipeline: AudioPipeline(androidAudioEffects: [_androidEq!]),
        audioLoadConfiguration: const AudioLoadConfiguration(
          androidLoadControl: AndroidLoadControl(
            minBufferDuration: Duration(seconds: 15),
            maxBufferDuration: Duration(seconds: 45),
            bufferForPlaybackDuration: Duration(milliseconds: 900),
            bufferForPlaybackAfterRebufferDuration: Duration(milliseconds: 1800),
          ),
        ),
      );
      _player.androidAudioSessionIdStream.listen((sid) {
        if (sid != null && sid > 0 && sid != _androidSessionId) {
          _androidSessionId = sid;
          unawaited(_applyAndroidNativeFx(_fx));
        }
      });
    } else {
      _player = AudioPlayer();
    }
    _initSession();
    _wireEvents();
    _wireNativeCallbacks();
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
            _player.setVolume((_muted ? 0.0 : _userVolume) * 0.32);
          } else {
            pause();
          }
        } else {
          if (event.type == AudioInterruptionType.duck) {
            _player.setVolume(_muted ? 0.0 : _userVolume);
          }
        }
      });
      session.becomingNoisyEventStream.listen((_) => pause());
    } catch (_) {}
  }

  void _wireEvents() {
    _player.playbackEventStream.listen(_broadcastPlaybackState);
    _player.playerStateStream.listen((st) {
      _broadcastPlaybackState(_player.playbackEvent);
      if (st.processingState == ProcessingState.completed) {
        if (!_endedDispatched) {
          _endedDispatched = true;
          if (onTrackCompleted != null) onTrackCompleted!();
        }
      } else if (st.processingState == ProcessingState.ready) {
        _endedDispatched = false;
      }
    });
  }

  void _broadcastPlaybackState(PlaybackEvent event) {
    final playing = _player.playing;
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
        processingState: switch (_player.processingState) {
          ProcessingState.idle => AudioProcessingState.idle,
          ProcessingState.loading => AudioProcessingState.loading,
          ProcessingState.buffering => AudioProcessingState.buffering,
          ProcessingState.ready => AudioProcessingState.ready,
          ProcessingState.completed => AudioProcessingState.completed,
        },
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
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

  Future<void> loadAndPlay({
    required KodaTrack track,
    String? localFilePath,
    String? streamUrl,
    bool autoPlay = true,
    int crossfadeSec = 0,
    Duration? startPosition,
  }) async {
    _endedDispatched = false;
    updateNowPlayingMeta(track);

    if (localFilePath != null && File(localFilePath).existsSync()) {
      await _player.setFilePath(localFilePath).timeout(const Duration(seconds: 6));
    } else if (streamUrl != null && streamUrl.isNotEmpty) {
      await _player.setUrl(streamUrl).timeout(const Duration(seconds: 9));
    } else {
      throw StateError('No playable source');
    }

    if (startPosition != null && startPosition > Duration.zero) {
      await _player.seek(startPosition);
    }

    if (autoPlay) {
      if (crossfadeSec > 0) {
        _startFadeIn(crossfadeSec);
      } else {
        _fadeTimer?.cancel();
        final targetVol = _muted ? 0.0 : _userVolume;
        if ((_player.volume - targetVol).abs() > 0.01) {
          unawaited(_player.setVolume(targetVol));
        }
      }
      // Start audio immediately without blocking on platform FX channel round-trips!
      unawaited(_player.play());
    }
    unawaited(applyFx(_fx));
  }

  void _startFadeIn(int seconds) {
    _fadeTimer?.cancel();
    _player.setVolume((_muted ? 0.0 : _userVolume) * 0.10);
    const steps = 12;
    final stepMs = ((seconds.clamp(1, 12) * 1000) / steps).round();
    int cur = 0;
    _fadeTimer = Timer.periodic(Duration(milliseconds: stepMs), (timer) {
      cur++;
      final frac = (0.10 + (0.90 * cur / steps)).clamp(0.0, 1.0);
      _player.setVolume((_muted ? 0.0 : _userVolume) * frac);
      if (cur >= steps) timer.cancel();
    });
  }

  Future<void> applyFx(KodaAudioFxState fx) async {
    _fx = fx;
    final rate = fx.effectiveRate;
    final useVarispeed = fx.speedMode != 'normal' && (rate - 1.0).abs() > 0.01;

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
      await _player.setSpeed(rate);
      if (Platform.isAndroid) {
        await _player.setPitch(useVarispeed ? rate : 1.0);
        await _applyAndroidEq(fx.eqBands);
        await _applyAndroidNativeFx(fx);
      }
    } catch (_) {}
  }

  Future<void> _applyAndroidNativeFx(KodaAudioFxState fx) async {
    if (!Platform.isAndroid || _androidSessionId <= 0) return;
    try {
      await _fxChannel.invokeMethod<void>('setAudioDsp', {
        'sessionId': _androidSessionId,
        'reverbMix': fx.reverbMix,
        'spaceMode': fx.spaceMode,
      });
    } catch (_) {}
  }

  Future<void> _applyAndroidEq(List<double> bands6) async {
    final eq = _androidEq;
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
      await _player.setVolume(_muted ? 0.0 : _userVolume);
    } catch (_) {}
  }

  Future<void> toggleMute() async {
    _muted = !_muted;
    if (!_muted && _userVolume < 0.05) _userVolume = 0.7;
    try {
      await _player.setVolume(_muted ? 0.0 : _userVolume);
    } catch (_) {}
  }

  @override
  Future<void> play() async {
    unawaited(_player.play());
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> stop() async {
    _fadeTimer?.cancel();
    await _player.stop();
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
