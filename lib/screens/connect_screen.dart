import 'dart:async';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../services/connect_service.dart';
import '../state/app_state.dart';

Future<void> openKodaConnect(BuildContext context, KodaAppState app) => Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ConnectScreen(app: app)));

class ConnectScreen extends StatefulWidget {
  const ConnectScreen({super.key, required this.app});
  final KodaAppState app;
  @override
  State<ConnectScreen> createState() => _ConnectScreenState();
}
class _ConnectScreenState extends State<ConnectScreen> {
  late final KodaConnectService _host;
  final _address = TextEditingController();
  final _code = TextEditingController();
  Timer? _poll;
  Timer? _hostRefresh;
  Map<String, dynamic>? _remote;
  bool _busy = false;
  String? _error;
  @override
  void initState() { super.initState(); _host = KodaConnectService(widget.app); _hostRefresh = Timer.periodic(const Duration(seconds: 2), (_) { if (mounted && !_busy) setState(() {}); }); }
  @override
  void dispose() { _poll?.cancel(); _hostRefresh?.cancel(); unawaited(_host.stop()); _address.dispose(); _code.dispose(); super.dispose(); }
  Future<void> _start() async {
    setState(() { _busy = true; _error = null; });
    try { await _host.start(); if (!mounted) await _host.stop(); }
    catch (e) { if (mounted) setState(() => _error = 'Не удалось открыть сессию: $e'); }
    finally { if (mounted) setState(() => _busy = false); }
  }
  Future<void> _request([String? action, int? seconds]) async {
    if (_busy) return;
    setState(() { _busy = true; _error = null; });
    try {
      final result = await KodaConnectService.remote(_address.text, _code.text, action: action, seconds: seconds);
      if (!mounted) return;
      setState(() => _remote = result);
      _poll ??= Timer.periodic(const Duration(seconds: 3), (_) => _request());
    } catch (e) {
      _poll?.cancel(); _poll = null;
      if (mounted) setState(() { _error = 'Связь недоступна: $e'; _remote = null; });
    } finally { if (mounted) setState(() => _busy = false); }
  }
  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final host = _host.address;
    final remote = _remote;
    return Scaffold(
      appBar: AppBar(title: const Text('KODA Connect')),
      body: ListView(padding: const EdgeInsets.all(20), children: [
        Container(padding: const EdgeInsets.all(24), decoration: BoxDecoration(borderRadius: BorderRadius.circular(26), gradient: LinearGradient(colors: [p.lime.withValues(alpha: .18), p.surface2], begin: Alignment.topLeft, end: Alignment.bottomRight)), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(Icons.devices_rounded, color: p.lime, size: 36), const SizedBox(height: 16),
          const Text('Музыка на ваших устройствах', style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)), const SizedBox(height: 8),
          Text('Выберите аудиовыход или управляйте другим KODA в одной сети.', style: TextStyle(color: p.text2)),
        ])),
        const SizedBox(height: 24), const Text('Аудиовыход', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        if (Platform.isIOS) const ListTile(leading: Icon(Icons.airplay), title: Text('AirPlay / Bluetooth'), subtitle: Text('Выберите системное устройство'), trailing: SizedBox(width: 48, height: 48, child: UiKitView(viewType: 'com.koda.player/airplay', layoutDirection: TextDirection.ltr)))
        else if (Platform.isAndroid) ListTile(leading: const Icon(Icons.bluetooth), title: const Text('Bluetooth'), subtitle: const Text('Открыть системные настройки'), trailing: const Icon(Icons.open_in_new), onTap: () async { try { await const MethodChannel('com.koda.player/routes').invokeMethod<void>('bluetooth'); } catch (_) { if (mounted) setState(() => _error = 'Откройте настройки Bluetooth вручную.'); } })
        else const ListTile(leading: Icon(Icons.speaker), title: Text('Системный аудиовыход'), subtitle: Text('Выберите устройство в настройках звука Windows.')),
        const SizedBox(height: 20), const Text('Пульт по Wi-Fi · BETA', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800)),
        Text('Оба устройства должны быть в одной доверенной сети. Музыка остаётся на принимающем устройстве. Сессия закрывается при выходе с этого экрана или через 30 минут. Код не шифруется в сети.', style: TextStyle(color: p.text2, fontSize: 13)),
        const SizedBox(height: 16),
        if (host == null) FilledButton.icon(onPressed: _busy ? null : _start, icon: const Icon(Icons.speaker_group), label: const Text('Разрешить управление этим KODA'))
        else ...[
          SelectableText('Адрес: $host\nКод: ${_host.code}', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
          OutlinedButton(onPressed: () async { await _host.stop(); if (mounted) setState(() {}); }, child: const Text('Отключить пульт')),
        ],
        const SizedBox(height: 20), const Text('Управлять другим KODA', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)), const SizedBox(height: 8),
        TextField(controller: _address, enabled: remote == null && !_busy, autocorrect: false, decoration: const InputDecoration(labelText: 'IPv4:порт', hintText: '192.168.1.10:12345')),
        const SizedBox(height: 8), TextField(controller: _code, enabled: remote == null && !_busy, autocorrect: false, obscureText: true, decoration: const InputDecoration(labelText: 'Код подключения')),
        const SizedBox(height: 12),
        if (remote == null) FilledButton(onPressed: _busy ? null : () => _request(), child: const Text('Подключиться'))
        else ...[
          Text('${remote['title']}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)), Text('${remote['artist']}', style: TextStyle(color: p.text2)),
          LinearProgressIndicator(value: ((remote['position'] as num? ?? 0) / ((remote['duration'] as num? ?? 0) > 0 ? remote['duration'] as num : 1)).clamp(0.0, 1.0).toDouble()),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            IconButton(onPressed: _busy ? null : () => _request('previous'), icon: const Icon(Icons.skip_previous_rounded, size: 32)),
            IconButton(onPressed: _busy ? null : () => _request('toggle'), icon: Icon(remote['playing'] == true ? Icons.pause_circle_filled : Icons.play_circle_fill, size: 44)),
            IconButton(onPressed: _busy ? null : () => _request('next'), icon: const Icon(Icons.skip_next_rounded, size: 32)),
          ]),
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            TextButton.icon(onPressed: _busy ? null : () => _request('seek', ((remote['position'] as num? ?? 0).toInt() - 15).clamp(0, (remote['duration'] as num? ?? 0).toInt())), icon: const Icon(Icons.fast_rewind), label: const Text('−15 с')),
            TextButton.icon(onPressed: _busy ? null : () => _request('seek', ((remote['position'] as num? ?? 0).toInt() + 15).clamp(0, (remote['duration'] as num? ?? 0).toInt())), icon: const Icon(Icons.fast_forward), label: const Text('+15 с')),
          ]),
          OutlinedButton(onPressed: _busy ? null : () { _poll?.cancel(); _poll = null; setState(() => _remote = null); }, child: const Text('Отключиться')),
        ],
        if (_busy) const LinearProgressIndicator(), if (_error != null) Padding(padding: const EdgeInsets.only(top: 12), child: Text(_error!, style: TextStyle(color: p.danger))),
      ]),
    );
  }
}
