import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../models/koda_models.dart';

class KodaOfflineEntry {
  final String trackKey;
  final String filePath;
  final int sizeBytes;
  final int savedAtMs;
  final KodaTrack track;

  const KodaOfflineEntry({
    required this.trackKey,
    required this.filePath,
    required this.sizeBytes,
    required this.savedAtMs,
    required this.track,
  });

  factory KodaOfflineEntry.fromJson(Map<String, dynamic> j) => KodaOfflineEntry(
        trackKey: (j['trackKey'] ?? '').toString(),
        filePath: (j['filePath'] ?? '').toString(),
        sizeBytes: (j['sizeBytes'] is num) ? (j['sizeBytes'] as num).toInt() : 0,
        savedAtMs: (j['savedAtMs'] is num) ? (j['savedAtMs'] as num).toInt() : 0,
        track: KodaTrack.fromJson(Map<String, dynamic>.from(j['track'] as Map)),
      );

  Map<String, dynamic> toJson() => {
        'trackKey': trackKey,
        'filePath': filePath,
        'sizeBytes': sizeBytes,
        'savedAtMs': savedAtMs,
        'track': track.toJson(),
      };
}

class KodaOfflineService {
  Directory? _dir;
  File? _indexFile;
  final Map<String, KodaOfflineEntry> _entries = {};

  List<KodaOfflineEntry> get entries {
    final list = _entries.values.toList()..sort((a, b) => b.savedAtMs.compareTo(a.savedAtMs));
    return list;
  }

  int get count => _entries.length;
  int get totalBytes => _entries.values.fold<int>(0, (sum, e) => sum + e.sizeBytes);

  String formattedSize([int? bytes]) {
    final mb = (bytes ?? totalBytes) / (1024 * 1024);
    if (mb >= 1024) return '${(mb / 1024).toStringAsFixed(2)} ГБ';
    return '${mb.toStringAsFixed(1)} МБ';
  }

  bool isSaved(String trackKey) => _entries.containsKey(trackKey);

  String? localFilePath(String trackKey) {
    final e = _entries[trackKey];
    if (e == null) return null;
    if (File(e.filePath).existsSync()) return e.filePath;
    _entries.remove(trackKey);
    return null;
  }

  Future<void> init() async {
    final base = await getApplicationDocumentsDirectory();
    _dir = Directory('${base.path}/koda_offline_v5');
    if (!await _dir!.exists()) await _dir!.create(recursive: true);
    _indexFile = File('${_dir!.path}/index.json');
    if (await _indexFile!.exists()) {
      try {
        final raw = await _indexFile!.readAsString();
        final list = jsonDecode(raw) as List;
        for (final item in list) {
          if (item is Map) {
            final entry = KodaOfflineEntry.fromJson(Map<String, dynamic>.from(item));
            if (entry.trackKey.isNotEmpty && File(entry.filePath).existsSync()) {
              _entries[entry.trackKey] = entry;
            }
          }
        }
      } catch (_) {}
    }
  }

  Future<void> _saveIndex() async {
    if (_indexFile == null) return;
    try {
      await _indexFile!.writeAsString(jsonEncode(_entries.values.map((e) => e.toJson()).toList()));
    } catch (_) {}
  }

  Future<bool> saveTrack(KodaTrack track, String audioUrl, {double limitGb = 0}) async {
    if (_dir == null) await init();
    if (audioUrl.contains('.m3u8')) return false;
    try {
      final resp = await http.get(Uri.parse(audioUrl)).timeout(const Duration(seconds: 35));
      if (resp.statusCode != 200 || resp.bodyBytes.length < 16000) return false;
      final safeName = track.trackKey.replaceAll(RegExp(r'[^a-zA-Z0-9а-яА-ЯёЁ_]'), '_');
      final file = File('${_dir!.path}/${safeName.hashCode.abs()}_$safeName.m4a');
      await file.writeAsBytes(resp.bodyBytes, flush: true);
      _entries[track.trackKey] = KodaOfflineEntry(
        trackKey: track.trackKey,
        filePath: file.path,
        sizeBytes: resp.bodyBytes.length,
        savedAtMs: DateTime.now().millisecondsSinceEpoch,
        track: track,
      );
      await enforceLimit(limitGb);
      await _saveIndex();
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<void> removeTrack(String trackKey) async {
    final e = _entries.remove(trackKey);
    if (e != null) {
      try {
        final f = File(e.filePath);
        if (await f.exists()) await f.delete();
      } catch (_) {}
      await _saveIndex();
    }
  }

  Future<void> enforceLimit(double limitGb) async {
    if (limitGb <= 0) return;
    final capBytes = (limitGb * 1024 * 1024 * 1024).round();
    if (totalBytes <= capBytes) return;
    final oldestFirst = _entries.values.toList()..sort((a, b) => a.savedAtMs.compareTo(b.savedAtMs));
    for (final e in oldestFirst) {
      if (totalBytes <= capBytes) break;
      _entries.remove(e.trackKey);
      try {
        final f = File(e.filePath);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    await _saveIndex();
  }

  Future<void> clearAll() async {
    for (final e in _entries.values) {
      try {
        final f = File(e.filePath);
        if (await f.exists()) await f.delete();
      } catch (_) {}
    }
    _entries.clear();
    await _saveIndex();
  }
}
