import 'dart:io';
import 'package:flutter/services.dart';

/// Native hardware-backed secret storage (iOS Keychain / Android Keystore AES-256-GCM)
/// via the existing `com.koda.player/system` MethodChannel — zero extra pubspec plugins.
class KodaSecureStorage {
  static const MethodChannel _ch = MethodChannel('com.koda.player/system');

  static bool get isSupported => Platform.isIOS || Platform.isAndroid;

  static Future<String?> read(String key) async {
    if (!isSupported) return null;
    try {
      final val = await _ch.invokeMethod<String>('secureRead', {'key': key});
      if (val == null || val.isEmpty) return null;
      return val;
    } catch (_) {
      return null;
    }
  }

  static Future<bool> write(String key, String value) async {
    if (!isSupported) return false;
    try {
      final ok = await _ch.invokeMethod<bool>('secureWrite', {'key': key, 'value': value});
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> delete(String key) async {
    if (!isSupported) return;
    try {
      await _ch.invokeMethod<void>('secureDelete', {'key': key});
    } catch (_) {}
  }

  /// Checks whether device is currently on an unmetered Wi-Fi network (for Smart Wi-Fi Auto-Offline).
  /// Desktop platforms (Windows/macOS/Linux) return `true`.
  static Future<bool> isOnWifi() async {
    if (!isSupported) return true;
    try {
      final res = await _ch.invokeMethod<bool>('isOnWifi');
      return res == true;
    } catch (_) {
      return false;
    }
  }

  /// Opens native OS Share Sheet with text/link (iOS UIActivityViewController / Android ACTION_SEND chooser).
  static Future<bool> shareText(String text, {String subject = 'KODA Music'}) async {
    if (!isSupported || text.trim().isEmpty) return false;
    try {
      final ok = await _ch.invokeMethod<bool>('shareText', {'text': text, 'subject': subject});
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  /// Opens native OS Share Sheet with an exported PNG card (iOS UIActivityViewController / Android KodaFileProvider).
  static Future<bool> shareImageFile(String filePath, {String text = ''}) async {
    if (!isSupported || filePath.isEmpty) return false;
    try {
      final ok = await _ch.invokeMethod<bool>('shareImage', {'path': filePath, 'text': text});
      return ok == true;
    } catch (_) {
      return false;
    }
  }

  /// Starts recording a voice message (AAC 44.1kHz 64kbps). Call `stopVoiceRecord` to finish.
  static Future<({bool ok, String? error})> startVoiceRecord() async {
    if (!isSupported) {
      return (ok: false, error: 'Голосовые сообщения поддерживаются на iOS и Android');
    }
    try {
      final res = await _ch.invokeMethod<dynamic>('startVoiceRecord');
      if (res is Map) {
        return (ok: res['ok'] == true, error: res['error']?.toString());
      }
      return (ok: res == true, error: null);
    } catch (_) {
      return (ok: false, error: 'Проверьте разрешение на микрофон');
    }
  }

  /// Stops an active voice recording and returns `{base64, durationSec}` or cancels when `discard: true`.
  static Future<({String? audioBase64, int durationSec, String? error, bool cancelled})> stopVoiceRecord({bool discard = false}) async {
    if (!isSupported) {
      return (audioBase64: null, durationSec: 0, error: 'Не поддерживается', cancelled: discard);
    }
    try {
      final res = await _ch.invokeMethod<dynamic>('stopVoiceRecord', {'discard': discard});
      if (res is Map) {
        if (res['cancelled'] == true) {
          return (audioBase64: null, durationSec: 0, error: null, cancelled: true);
        }
        final b64 = res['base64']?.toString();
        final dur = (res['durationSec'] is num) ? (res['durationSec'] as num).toInt() : 1;
        if (b64 != null && b64.isNotEmpty) {
          return (audioBase64: b64, durationSec: dur, error: null, cancelled: false);
        }
        return (audioBase64: null, durationSec: 0, error: res['error']?.toString() ?? 'Ошибка записи', cancelled: false);
      }
      return (audioBase64: null, durationSec: 0, error: 'Ошибка записи', cancelled: false);
    } catch (_) {
      return (audioBase64: null, durationSec: 0, error: 'Не удалось сохранить голосовое', cancelled: false);
    }
  }

  /// Transcribes a voice message audio URL on-device using native iOS SFSpeechRecognizer (zero API keys).
  static Future<({String? text, String? error, bool unsupported})> transcribeVoiceUrl(String url) async {
    if (!isSupported || url.trim().isEmpty) {
      return (text: null, error: null, unsupported: true);
    }
    try {
      final res = await _ch.invokeMethod<dynamic>('transcribeVoice', {'url': url});
      if (res is Map) {
        if (res['unsupported'] == true) {
          return (text: null, error: null, unsupported: true);
        }
        if (res['ok'] == true && res['text'] != null && res['text'].toString().trim().isNotEmpty) {
          return (text: res['text'].toString().trim(), error: null, unsupported: false);
        }
        return (text: null, error: res['error']?.toString() ?? 'Речь не распознана', unsupported: false);
      }
      return (text: null, error: null, unsupported: true);
    } catch (_) {
      return (text: null, error: null, unsupported: true);
    }
  }

  /// Cancels an active native microphone recording immediately and restores playback session.
  static Future<void> cancelAudioRecording() async {
    if (!isSupported) return;
    try {
      await _ch.invokeMethod<bool>('cancelAudioRecording');
    } catch (_) {}
  }

  /// Records a crisp 44.1kHz AAC/M4A audio snippet (~6.5s) for music recognition.
  static Future<({String? audioBase64, String? error, bool cancelled})> recordAudioSnippet({int durationMs = 6500}) async {
    if (!isSupported) {
      return (audioBase64: null, error: 'Запись с микрофона поддерживается на iOS и Android', cancelled: false);
    }
    try {
      final res = await _ch.invokeMethod<dynamic>('recordAudioSnippet', {'durationMs': durationMs});
      if (res is Map) {
        if (res['cancelled'] == true) {
          return (audioBase64: null, error: null, cancelled: true);
        }
        final b64 = res['base64']?.toString();
        final err = res['error']?.toString();
        if (b64 != null && b64.isNotEmpty) return (audioBase64: b64, error: null, cancelled: false);
        return (audioBase64: null, error: err ?? 'Не удалось записать звук', cancelled: false);
      }
      if (res is String && res.isNotEmpty) return (audioBase64: res, error: null, cancelled: false);
      return (audioBase64: null, error: 'Не удалось получить запись с микрофона', cancelled: false);
    } catch (_) {
      return (audioBase64: null, error: 'Проверьте разрешение на доступ к микрофону', cancelled: false);
    }
  }
}
