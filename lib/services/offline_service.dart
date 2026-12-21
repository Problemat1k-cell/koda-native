import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import '../models/track.dart';

class KodaOfflineRecord {
  final String key;
  final KodaTrack track;
  final int sizeBytes;
  final int savedAtMs;

  const KodaOfflineRecord({
    required this.key,
    required this.track,
    required this.sizeBytes,
    required this.savedAtMs,
  });

  factory KodaOfflineRecord.fromJson(Map<String, dynamic> j) {
    return KodaOfflineRecord(
      key: (j['key'] ?? '').toString(),
      track: KodaTrack.fromJson(Map<String, dynamic>.from(j['track'] as Map)),
      sizeBytes: (j['sizeBytes'] is num) ? (j['sizeBytes'] as num).toInt() : 0,
      savedAtMs: (j['savedAt'] is num) ? (j['savedAt'] as num).toInt() : 0,
    );
  }

  Map<String, dynamic> toJson() => {
        'key': key,
        'track': track.toJson(),
        'sizeBytes': sizeBytes,
        'savedAt': savedAtMs,
      };
}

class KodaOfflineService {
  Directory? _dir;
  List<KodaOfflineRecord> _records = [];
  int _totalBytes = 0;
  Future<void> _indexTail = Future<void>.value();
  int _clearGeneration = 0;

  List<KodaOfflineRecord> get records => List.unmodifiable(_records);
  int get totalBytes => _totalBytes;
  Set<String> get keys => _records.map((r) => r.key).toSet();

  static String _safeHash(String input) {
    var h1 = 0x811c9dc5;
    var h2 = 0x01000193;
    final bytes = utf8.encode(input);
    for (final b in bytes) {
      h1 = ((h1 ^ b) * 0x01000193) & 0xFFFFFFFF;
      h2 = ((h2 ^ (b + 17)) * 0x811c9dc5) & 0xFFFFFFFF;
    }
    return '${h1.toRadixString(16).padLeft(8, '0')}${h2.toRadixString(16).padLeft(8, '0')}';
  }

  Future<Directory> _ensureDir() async {
    if (_dir != null && await _dir!.exists()) return _dir!;
    final base = await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}${Platform.pathSeparator}koda_offline');
    if (!await d.exists()) {
      await d.create(recursive: true);
    }
    _dir = d;
    return d;
  }

  Future<File> _audioFileFor(String trackKey) async {
    final d = await _ensureDir();
    return File('${d.path}${Platform.pathSeparator}${_safeHash(trackKey)}.m4a');
  }

  Future<File> _indexFile() async {
    final d = await _ensureDir();
    return File('${d.path}${Platform.pathSeparator}index.json');
  }

  Future<void> loadIndex() async {
    try {
      final idxFile = await _indexFile();
      if (!await idxFile.exists()) {
        _records = [];
        _totalBytes = 0;
        return;
      }
      final raw = jsonDecode(await idxFile.readAsString());
      if (raw is! List) return;

      final valid = <KodaOfflineRecord>[];
      int sum = 0;
      for (final item in raw) {
        if (item is! Map) continue;
        KodaOfflineRecord rec;
        try { rec = KodaOfflineRecord.fromJson(Map<String, dynamic>.from(item)); } catch (_) { continue; }
        final f = await _audioFileFor(rec.key);
        if (await f.exists()) {
          final sz = await f.length();
          if (sz > 30000) {
            sum += sz;
            valid.add(KodaOfflineRecord(
              key: rec.key,
              track: rec.track,
              sizeBytes: sz,
              savedAtMs: rec.savedAtMs,
            ));
          }
        }
      }
      valid.sort((a, b) => b.savedAtMs.compareTo(a.savedAtMs));
      _records = valid;
      _totalBytes = sum;
    } catch (_) {
      _records = [];
      _totalBytes = 0;
    }
  }

  Future<void> _saveIndex() {
    final next = _indexTail.then((_) async {
      try {
        final f = await _indexFile();
        final tmp = File('${f.path}.tmp');
        await tmp.writeAsString(jsonEncode(_records.map((r) => r.toJson()).toList()), flush: true);
        await tmp.rename(f.path);
      } catch (_) {}
    });
    _indexTail = next;
    return next;
  }

  Future<String?> getLocalFilePath(String trackKey) async {
    try {
      final f = await _audioFileFor(trackKey);
      if (await f.exists() && await f.length() > 30000) {
        return f.path;
      }
    } catch (_) {}
    return null;
  }

  Future<bool> downloadTrack(KodaTrack track, String audioUrl) async {
    final generation = _clearGeneration;
    final client = http.Client();
    File? tmp;
    IOSink? sink;
    try {
      final resp = await client.send(http.Request('GET', Uri.parse(audioUrl))).timeout(const Duration(seconds: 30));
      final type = (resp.headers['content-type'] ?? '').toLowerCase();
      if (resp.statusCode != 200 || type.contains('text/html') || type.contains('application/json')) return false;
      final dst = await _audioFileFor(track.trackKey);
      tmp = File('${dst.path}.${DateTime.now().microsecondsSinceEpoch}.part');
      sink = tmp.openWrite();
      int bytes = 0;
      await for (final chunk in resp.stream.timeout(const Duration(seconds: 20))) {
        if (generation != _clearGeneration) return false;
        bytes += chunk.length;
        if (bytes > 250 * 1024 * 1024) return false;
        sink.add(chunk);
      }
      await sink.flush();
      await sink.close();
      sink = null;
      if (generation != _clearGeneration || bytes < 30000 || (resp.contentLength != null && resp.contentLength != bytes)) return false;
      await tmp.rename(dst.path);
      if (generation != _clearGeneration) return false;
      _records.removeWhere((r) => r.key == track.trackKey);
      _records.insert(0, KodaOfflineRecord(key: track.trackKey, track: track, sizeBytes: bytes, savedAtMs: DateTime.now().millisecondsSinceEpoch));
      _totalBytes = _records.fold(0, (s, r) => s + r.sizeBytes);
      await _saveIndex();
      return generation == _clearGeneration;
    } catch (_) { return false; }
    finally {
      client.close();
      try { await sink?.close(); } catch (_) {}
      try { if (tmp != null && await tmp.exists()) await tmp.delete(); } catch (_) {}
    }
  }

  Future<void> deleteTrack(String trackKey) async {
    try {
      final f = await _audioFileFor(trackKey);
      if (await f.exists()) await f.delete();
    } catch (_) {}
    _records.removeWhere((r) => r.key == trackKey);
    _totalBytes = _records.fold(0, (s, r) => s + r.sizeBytes);
    await _saveIndex();
  }

  Future<void> clearAll() async {
    _clearGeneration++;
    _records = [];
    _totalBytes = 0;
    await _indexTail;
    try {
      final d = await _ensureDir();
      if (await d.exists()) {
        await for (final entity in d.list()) {
          try {
            await entity.delete(recursive: true);
          } catch (_) {}
        }
      }
    } catch (_) {}
    _records = [];
    _totalBytes = 0;
  }


  Future<void> enforceLimitBytes(int maxBytes) async {
    if (maxBytes <= 0 || _totalBytes <= maxBytes) return;
    _records.sort((a, b) => b.savedAtMs.compareTo(a.savedAtMs));
    while (_totalBytes > maxBytes && _records.isNotEmpty) {
      final oldest = _records.removeLast();
      try {
        final f = await _audioFileFor(oldest.key);
        if (await f.exists()) await f.delete();
      } catch (_) {}
      _totalBytes -= oldest.sizeBytes;
    }
    if (_totalBytes < 0) _totalBytes = 0;
    await _saveIndex();
  }

  String formattedSize() {
    final mb = _totalBytes / (1024 * 1024);
    if (mb < 1) return '${mb.toStringAsFixed(1)} МБ';
    return '${mb.round()} МБ';
  }
}
