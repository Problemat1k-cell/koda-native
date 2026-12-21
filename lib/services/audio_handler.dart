import 'dart:async';
import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';
import '../core/theme.dart';
import '../models/track.dart';

class KodaAudioHandler extends BaseAudioHandler with SeekHandler {
  final AndroidEqualizer? _androidEq;
  late final AudioPlayer _player;

  Future<void> Function()? onSkipNext;
  Future<void> Function()? onSkipPrevious;
  Future<void> Function()? onTrackCompleted;

  double _currentSpeed = 1.0;
  String _currentFx = 'normal';
  String _currentEq = 'flat';
  bool _endedDispatched = false;

  KodaAudioHandler() : _androidEq = Platform.isAndroid ? AndroidEqualizer() : null {
    if (_androidEq != null) {
      _player = AudioPlayer(
        audioPipeline: AudioPipeline(androidAudioEffects: [_androidEq]),
      );
    } else {
      _player = AudioPlayer();
    }
    _initSession();
    _wirePlayerEvents();
  }

  AudioPlayer get player => _player;
  String get currentFx => _currentFx;
  String get currentEq => _currentEq;

  Future<void> _initSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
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
      // Re-enforce FX speed on iOS/Android right when playback transitions to ready/playing!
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

  Future<void> _enforceCurrentFx() async {
    try {
      await _player.setSpeed(_currentSpeed);
    } catch (_) {}
    try {
      await _player.setPitch(_currentFx == 'normal' ? 1.0 : _currentSpeed);
    } catch (_) {}
  }

  void _broadcastState() {
    final playing = _player.playing;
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
  }) async {
    _endedDispatched = false;
    updateNowPlayingMeta(track);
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

    unawaited(_player.play());
    await Future<void>.delayed(const Duration(milliseconds: 60));
    await _enforceCurrentFx();
    await applyEqPreset(_currentEq);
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
    try {
      final session = await AudioSession.instance;
      await session.setActive(true);
    } catch (_) {}
    unawaited(_player.play());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    await _enforceCurrentFx();
  }

  @override
  Future<void> pause() => _player.pause();

  @override
  Future<void> stop() async {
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
