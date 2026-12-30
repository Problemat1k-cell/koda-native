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

  /// Records a short compressed AAC/M4A audio snippet (~5.5s) for music recognition and returns base64 + optional error.
  static Future<({String? audioBase64, String? error})> recordAudioSnippet({int durationMs = 5500}) async {
    if (!isSupported) {
      return (audioBase64: null, error: 'Запись с микрофона поддерживается на iOS и Android');
    }
    try {
      final res = await _ch.invokeMethod<dynamic>('recordAudioSnippet', {'durationMs': durationMs});
      if (res is Map) {
        final b64 = res['base64']?.toString();
        final err = res['error']?.toString();
        if (b64 != null && b64.isNotEmpty) return (audioBase64: b64, error: null);
        return (audioBase64: null, error: err ?? 'Не удалось записать звук');
      }
      if (res is String && res.isNotEmpty) return (audioBase64: res, error: null);
      return (audioBase64: null, error: 'Не удалось получить запись с микрофона');
    } catch (_) {
      return (audioBase64: null, error: 'Проверьте разрешение на доступ к микрофону');
    }
  }
}
