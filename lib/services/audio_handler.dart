import 'dart:async';
import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/services.dart';
import 'package:just_audio/just_audio.dart';
import '../core/theme.dart';
import '../models/track.dart';

class KodaAudioHandler extends BaseAudioHandler with SeekHandler {
  static const MethodChannel _fxChannel = MethodChannel('com.koda.player/fx');

  final AndroidEqualizer? _androidEq;
  late final AudioPlayer _player;

  Future<void> Function()? onSkipNext;
  Future<void> Function()? onSkipPrevious;
  Future<void> Function()? onTrackCompleted;
  Future<void> Function()? onToggleLike;
  Future<void> Function()? onPlayWhenUnavailable;
  late final Future<void> _sessionReady;
  bool _sourceReady = false;

  double _currentSpeed = 1.0;
  String _currentFx = 'normal';
  String _currentEq = 'flat';
  int _crossfadeSec = 2;
  bool _soundCheck = true;
  bool _endedDispatched = false;
  bool _currentLiked = false;
  Timer? _fadeTimer;

  KodaAudioHandler() : _androidEq = Platform.isAndroid ? AndroidEqualizer() : null {
    if (_androidEq != null) {
      _player = AudioPlayer(
        audioPipeline: AudioPipeline(androidAudioEffects: [_androidEq]),
      );
    } else {
      _player = AudioPlayer();
    }
    _sessionReady = _initSession();
    _wirePlayerEvents();
    _wireNativeChannel();
  }

  AudioPlayer get player => _player;
  String get currentFx => _currentFx;
  String get currentEq => _currentEq;

  void updateAudioPrefs({required int crossfadeSec, required bool soundCheck}) {
    _crossfadeSec = crossfadeSec.clamp(0, 8);
    _soundCheck = soundCheck;
    if (_fadeTimer == null || !_fadeTimer!.isActive) {
      unawaited(_player.setVolume(_targetVolume));
    }
  }

  double get _targetVolume => _soundCheck ? 0.92 : 1.0;


  void _wireNativeChannel() {
    if (!Platform.isIOS) return;
    _fxChannel.setMethodCallHandler((call) async {
      if (call.method == 'onLockScreenLikeToggle') {
        if (onToggleLike != null) await onToggleLike!();
      }
    });
  }

  Future<void> setLockScreenLiked(bool liked) async {
    _currentLiked = liked;
    if (!Platform.isIOS) return;
    try {
      await _fxChannel.invokeMethod<void>('setLockScreenLike', {'liked': liked});
    } catch (_) {}
  }

  Future<void> _initSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure((const AudioSessionConfiguration.music()).copyWith(
        avAudioSessionRouteSharingPolicy: AVAudioSessionRouteSharingPolicy.longFormAudio,
      ));
      session.becomingNoisyEventStream.listen((_) {
        pause();
      });
    } catch (_) {}
  }

  void _wirePlayerEvents() {
    _player.playbackEventStream.listen((event) {
      _broadcastState();
    });

    _player.playerStateStream.listen((st) {
      _broadcastState();
      if (st.playing && (_player.speed - _currentSpeed).abs() > 0.015) {
        unawaited(_enforceCurrentFx());
      }
      if (st.processingState == ProcessingState.completed) {
        if (!_endedDispatched) {
          _endedDispatched = true;
          onTrackCompleted?.call();
        }
      } else {
        _endedDispatched = false;
      }
    });

    _player.durationStream.listen((dur) {
      final cur = mediaItem.value;
      if (cur != null && dur != null && dur.inSeconds > 1) {
        mediaItem.add(cur.copyWith(duration: dur));
      }
    });
  }

  Future<void> _setIosVarispeed(bool enabled, double rate) async {
    if (!Platform.isIOS) return;
    try {
      await _fxChannel.invokeMethod<void>('setVarispeed', {'enabled': enabled, 'rate': rate});
    } catch (_) {}
  }

  Future<void> _enforceCurrentFx() async {
    final useVarispeed = _currentFx != 'normal';
    await _setIosVarispeed(useVarispeed, _currentSpeed);
    try {
      await _player.setSpeed(_currentSpeed);
    } catch (_) {}
    if (Platform.isAndroid) {
      try {
        await _player.setPitch(useVarispeed ? _currentSpeed : 1.0);
      } catch (_) {}
    }
  }

  void _runFadeIn() {
    _fadeTimer?.cancel();
    final target = _targetVolume;
    if (_crossfadeSec <= 0) {
      unawaited(_player.setVolume(target));
      return;
    }
    const steps = 16;
    final stepMs = ((_crossfadeSec * 1000) / steps).round().clamp(40, 500);
    int curStep = 0;
    unawaited(_player.setVolume(0.08 * target));
    _fadeTimer = Timer.periodic(Duration(milliseconds: stepMs), (timer) {
      curStep++;
      final frac = (0.08 + 0.92 * (curStep / steps)).clamp(0.08, 1.0);
      unawaited(_player.setVolume(frac * target));
      if (curStep >= steps) timer.cancel();
    });
  }

  void _broadcastState() {
    final playing = _player.playing && _player.processingState != ProcessingState.completed;
    final proc = _mapProcessingState(_player.processingState);
    playbackState.add(
      PlaybackState(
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
        processingState: proc,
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

  AudioProcessingState _mapProcessingState(ProcessingState s) {
    switch (s) {
      case ProcessingState.idle:
        return AudioProcessingState.idle;
      case ProcessingState.loading:
        return AudioProcessingState.loading;
      case ProcessingState.buffering:
        return AudioProcessingState.buffering;
      case ProcessingState.ready:
        return AudioProcessingState.ready;
      case ProcessingState.completed:
        return AudioProcessingState.completed;
    }
  }

  void updateNowPlayingMeta(KodaTrack track) {
    mediaItem.add(
      MediaItem(
        id: track.trackKey,
        title: track.title,
        artist: track.artistsDisplay,
        album: track.album.isNotEmpty ? track.album : 'KODA Music',
        duration: track.duration > 1 ? Duration(seconds: track.duration) : null,
        artUri: track.cover.startsWith('http') ? Uri.tryParse(track.cover) : null,
      ),
    );
  }

  Future<Duration?> loadAndPlay({
    required KodaTrack track,
    String? localFilePath,
    String? streamUrl,
    bool Function()? isCurrent,
  }) async {
    _sourceReady = false;
    _endedDispatched = false;
    await _sessionReady;
    if (isCurrent != null && !isCurrent()) return null;
    updateNowPlayingMeta(track);
    // Ensure native iOS AVPlayerItem hook knows varispeed mode BEFORE item loads!
    await _setIosVarispeed(_currentFx != 'normal', _currentSpeed);
    try {
      final session = await AudioSession.instance;
      await session.setActive(true);
    } catch (_) {}

    Duration? dur;
    if (localFilePath != null && localFilePath.isNotEmpty) {
      dur = await _player.setFilePath(localFilePath);
    } else if (streamUrl != null && streamUrl.isNotEmpty) {
      dur = await _player.setUrl(streamUrl);
    } else {
      throw Exception('No audio source provided');
    }

    if (isCurrent != null && !isCurrent()) return dur;
    await _enforceCurrentFx();
    await applyEqPreset(_currentEq);
    if (isCurrent != null && !isCurrent()) return dur;
    _sourceReady = true;
    _runFadeIn();
    unawaited(_player.play().catchError((Object e, StackTrace st) {
      _broadcastState();
    }));
    return dur;
  }

  Future<void> applyFx(String fxMode) async {
    _currentFx = fxMode;
    if (fxMode == 'slowed') {
      _currentSpeed = 0.84;
    } else if (fxMode == 'sped') {
      _currentSpeed = 1.22;
    } else {
      _currentSpeed = 1.0;
    }
    await _enforceCurrentFx();
    _broadcastState();
  }

  Future<void> applyEqPreset(String eqId) async {
    _currentEq = eqId;
    final eq = _androidEq;
    if (eq == null) return;
    try {
      final preset = eqPresetById(eqId);
      final enabled = eqId != 'flat';
      await eq.setEnabled(enabled);
      if (!enabled) return;
      final params = await eq.parameters;
      final bands = params.bands;
      for (int i = 0; i < bands.length; i++) {
        final idx = i < preset.dbGains.length ? i : preset.dbGains.length - 1;
        final gain = preset.dbGains[idx].clamp(params.minDecibels, params.maxDecibels);
        await bands[i].setGain(gain);
      }
    } catch (_) {}
  }

  @override
  Future<void> play() async {
    if (!_sourceReady) {
      await onPlayWhenUnavailable?.call();
      return;
    }
    await _sessionReady;
    try {
      final session = await AudioSession.instance;
      await session.setActive(true);
    } catch (_) {}
    await _enforceCurrentFx();
    unawaited(_player.play().catchError((Object e, StackTrace st) { _broadcastState(); }));
  }

  @override
  Future<void> pause() async {
    _fadeTimer?.cancel();
    await _player.pause();
    await _player.setVolume(_targetVolume);
  }

  Future<void> stopForSelection() async {
    _sourceReady = false;
    _fadeTimer?.cancel();
    await _player.stop();
  }

  @override
  Future<void> stop() async {
    _sourceReady = false;
    _fadeTimer?.cancel();
    await _player.stop();
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() async {
    if (onSkipNext != null) await onSkipNext!();
  }

  @override
  Future<void> skipToPrevious() async {
    if (_player.position.inSeconds > 3) {
      await _player.seek(Duration.zero);
    } else if (onSkipPrevious != null) {
      await onSkipPrevious!();
    }
  }
}
