import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import '../state/app_state.dart';

/// Opt-in, local-only remote control. No music or account credentials are sent.
class KodaConnectService {
  KodaConnectService(this.app);
  final KodaAppState app;
  HttpServer? _server;
  Timer? _expiry;
  String? _code;
  String? get code => _code;
  String? get address => _server == null ? null : '${_server!.address.address}:${_server!.port}';
  bool _commandBusy = false;

  static bool isPrivate(String ip) {
    if (!RegExp(r'^(0|[1-9][0-9]{0,2})(\.(0|[1-9][0-9]{0,2})){3}$').hasMatch(ip)) return false;
    final parts = ip.split('.');
    if (parts.length != 4) return false;
    final n = parts.map(int.tryParse).toList();
    if (n.any((v) => v == null || v < 0 || v > 255)) return false;
    return n[0] == 10 || (n[0] == 172 && n[1]! >= 16 && n[1]! <= 31) || (n[0] == 192 && n[1] == 168);
  }

  Future<void> start() async {
    await stop();
    final interfaces = await NetworkInterface.list(type: InternetAddressType.IPv4, includeLoopback: false);
    final addresses = interfaces.expand((i) => i.addresses).where((a) => isPrivate(a.address)).toList();
    if (addresses.isEmpty) throw StateError('Подключите устройство к локальной Wi-Fi сети');
    final rng = Random.secure();
    _code = List.generate(8, (_) => rng.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
    try {
      _server = await HttpServer.bind(addresses.first, 0, shared: false);
      _server!.idleTimeout = const Duration(seconds: 10);
      _server!.listen(_handle);
      _expiry = Timer(const Duration(minutes: 30), () { unawaited(stop()); });
    } catch (_) {
      _code = null;
      rethrow;
    }
  }

  Future<void> stop() async {
    _expiry?.cancel();
    _code = null;
    final server = _server;
    _server = null;
    await server?.close(force: true);
  }

  Map<String, Object?> _snapshot() => {
    'title': app.currentTrack?.title ?? 'Нет активного трека',
    'artist': app.currentTrack?.artistsDisplay ?? '',
    'playing': app.isPlaying,
    'loading': app.loadingTrack,
    'position': app.positionNotifier.value.inSeconds,
    'duration': app.durationNotifier.value.inSeconds,
  };

  Future<void> _handle(HttpRequest request) async {
    final response = request.response;
    response.headers.contentType = ContentType.json;
    response.headers.set('Cache-Control', 'no-store');
    try {
      if (!isPrivate(request.connectionInfo?.remoteAddress.address ?? '') || _code == null || request.headers.value('X-Koda-Code') != _code) {
        response.statusCode = HttpStatus.forbidden;
        return;
      }
      if (request.method == 'GET' && request.uri.path == '/status') {
        response.write(jsonEncode(_snapshot()));
        return;
      }
      if (request.method != 'POST' || request.uri.path != '/control') {
        response.statusCode = HttpStatus.notFound;
        return;
      }
      if (_commandBusy) { response.statusCode = HttpStatus.conflict; return; }
      _commandBusy = true;
      try {
        switch (request.uri.queryParameters['action']) {
          case 'toggle': await app.togglePlayPause(); break;
          case 'next': await app.nextTrack(); break;
          case 'previous': await app.previousTrack(); break;
          case 'seek':
            final seconds = int.tryParse(request.uri.queryParameters['seconds'] ?? '');
            if (seconds == null || seconds < 0 || seconds > app.durationNotifier.value.inSeconds) {
              response.statusCode = HttpStatus.badRequest; return;
            }
            await app.seekTo(Duration(seconds: seconds)); break;
          default: response.statusCode = HttpStatus.badRequest; return;
        }
        response.write(jsonEncode(_snapshot()));
      } finally { _commandBusy = false; }
    } catch (_) {
      response.statusCode = HttpStatus.internalServerError;
    } finally { try { await response.close(); } catch (_) {} }
  }

  static Future<Map<String, dynamic>> remote(String address, String code, {String? action, int? seconds}) async {
    final parts = address.trim().split(':');
    final port = parts.length == 2 ? int.tryParse(parts[1]) : null;
    if (parts.length != 2 || !isPrivate(parts.first) || port == null || port < 1 || port > 65535 || !RegExp(r'^[a-fA-F0-9]{16}$').hasMatch(code.trim())) {
      throw FormatException('Введите локальный IPv4:порт и код из 16 символов');
    }
    final uri = Uri(scheme: 'http', host: parts.first, port: port, path: action == null ? '/status' : '/control', queryParameters: action == null ? null : {'action': action, if (seconds != null) 'seconds': '$seconds'});
    final client = HttpClient()
      ..connectionTimeout = const Duration(seconds: 4)
      ..findProxy = (_) => 'DIRECT';
    try {
      final req = await client.openUrl(action == null ? 'GET' : 'POST', uri).timeout(const Duration(seconds: 5));
      req.followRedirects = false;
      req.headers.set('X-Koda-Code', code.trim().toLowerCase());
      if (action != null) req.contentLength = 0;
      final res = await req.close().timeout(const Duration(seconds: 12));
      if (res.statusCode != 200) throw StateError(res.statusCode == 403 ? 'Неверный код или сессия закрыта' : 'Устройство не приняло команду');
      final raw = await utf8.decoder.bind(res).join().timeout(const Duration(seconds: 5));
      return Map<String, dynamic>.from(jsonDecode(raw) as Map);
    } finally { client.close(force: true); }
  }
}
