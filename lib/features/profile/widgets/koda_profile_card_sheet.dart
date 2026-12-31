import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_artwork.dart';
import '../../../core/ui/koda_dot_matrix_cover.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_logo.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../data/services/koda_secure_storage.dart';
import '../../../state/koda_store.dart';
import '../../social/widgets/koda_share_sheet.dart';

/// KODA v6.2 Musical Profile Business Card:
/// Exports an editorial 3x PNG card with avatar, handle, listening archetype, top-3 artists
/// and a real standards-compliant scannable QR code (Version 4-L, 33x33, GF(256) Reed-Solomon).
class KodaProfileCardSheet extends StatefulWidget {
  final KodaStore store;
  final KodaUserProfile profile;

  const KodaProfileCardSheet({
    super.key,
    required this.store,
    required this.profile,
  });

  @override
  State<KodaProfileCardSheet> createState() => _KodaProfileCardSheetState();
}

class _KodaProfileCardSheetState extends State<KodaProfileCardSheet> {
  final GlobalKey _cardKey = GlobalKey();
  int _styleIdx = 0; // 0: Dot-Matrix Lime, 1: Obsidian Glass, 2: Noir Light
  bool _exporting = false;
  late final String _profileUrl;
  late final List<List<bool>> _qrMatrix;
  late final int _totalMinutes;
  late final String _archetype;
  late final List<String> _topArtists;

  static const _styles = ['Dot-Matrix', 'Стекло', 'Светлая'];

  @override
  void initState() {
    super.initState();
    _profileUrl = KodaShareLinks.profileUrl(widget.profile.id);
    _qrMatrix = _KodaQrV4Encoder.encode(_profileUrl);
    _computeProfileSummary();
  }

  void _computeProfileSummary() {
    final genuine = widget.store.historyEntries
        .where((e) => !e.skipped && (e.listenedSec >= 25 || (e.completed && e.listenedSec >= 10)))
        .toList();
    int totalSec = 0;
    int nightCnt = 0;
    final artSec = <String, int>{};
    for (final e in genuine) {
      totalSec += e.listenedSec;
      final hr = DateTime.fromMillisecondsSinceEpoch(e.playedAtMs).hour;
      if (hr >= 23 || hr < 5) nightCnt++;
      final a = e.track.primaryArtist.trim();
      if (a.isNotEmpty) artSec[a] = (artSec[a] ?? 0) + e.listenedSec;
    }
    _totalMinutes = (totalSec / 60).round();

    final sortedArts = artSec.keys.toList()..sort((a, b) => (artSec[b] ?? 0).compareTo(artSec[a] ?? 0));
    final top = <String>[...sortedArts.take(3)];
    for (final fa in widget.store.favoriteArtists) {
      if (top.length >= 3) break;
      if (!top.any((x) => x.toLowerCase() == fa.name.toLowerCase())) top.add(fa.name);
    }
    for (final lt in widget.store.likes) {
      if (top.length >= 3) break;
      final pa = lt.primaryArtist.trim();
      if (pa.isNotEmpty && !top.any((x) => x.toLowerCase() == pa.toLowerCase())) top.add(pa);
    }
    _topArtists = top;

    if (genuine.isNotEmpty && nightCnt > genuine.length * 0.38) {
      _archetype = 'Ночной архитектор';
    } else if (artSec.length >= 16) {
      _archetype = 'Охотник за звуком';
    } else if (widget.store.likes.length >= 40) {
      _archetype = 'Коллекционер треков';
    } else {
      _archetype = 'Куратор вайба';
    }
  }

  Future<void> _exportAndShare() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    widget.store.hapticMedium();
    try {
      final boundary = _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw StateError('No boundary');
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw StateError('PNG encode failed');
      final dir = await getTemporaryDirectory();
      final outFile = File('${dir.path}/koda_card_${DateTime.now().millisecondsSinceEpoch}.png');
      await outFile.writeAsBytes(byteData.buffer.asUint8List(), flush: true);

      final caption = '${widget.profile.displayName} в KODA Music · $_profileUrl';
      final shared = await KodaSecureStorage.shareImageFile(outFile.path, text: caption);
      if (!shared) {
        await Clipboard.setData(ClipboardData(text: caption));
        widget.store.showToast('Визитка сохранена, ссылка скопирована');
      }
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      widget.store.showToast('Не удалось сохранить визитку');
    } finally {
      if (mounted) setState(() => _exporting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final prof = widget.profile;
    final isLight = _styleIdx == 2;
    final fg = isLight ? const Color(0xFF0A0B0E) : Colors.white;
    final fg2 = isLight ? Colors.black.withValues(alpha: 0.60) : Colors.white.withValues(alpha: 0.64);
    final accent = _styleIdx == 0 ? p.lime : (_styleIdx == 1 ? const Color(0xFF8B9DFF) : const Color(0xFF14161D));

    final List<Color> bgGrad = switch (_styleIdx) {
      0 => const [Color(0xFF13161E), Color(0xFF07080B)],
      1 => [Color.lerp(const Color(0xFF161926), p.lime, 0.14)!, const Color(0xFF090A0F)],
      _ => const [Color(0xFFF6F7FA), Color(0xFFE5E8F0)],
    };

    return Container(
      padding: EdgeInsets.fromLTRB(20, 14, 20, 20 + MediaQuery.of(context).padding.bottom),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: 14),
              decoration: BoxDecoration(color: p.borderHi, borderRadius: BorderRadius.circular(999)),
            ),
            Row(
              children: [
                KodaVectorIcon(KodaIcon.qrCode, size: 19, color: p.lime),
                const SizedBox(width: 9),
                Text('Музыкальная визитка', style: KodaType.title(p.text, size: 17, weight: FontWeight.w700)),
              ],
            ),
            const SizedBox(height: 16),

            RepaintBoundary(
              key: _cardKey,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(26),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: bgGrad),
                    borderRadius: BorderRadius.circular(26),
                    border: Border.all(
                      color: isLight ? Colors.black.withValues(alpha: 0.08) : Colors.white.withValues(alpha: 0.15),
                      width: 1.0,
                    ),
                  ),
                  child: Stack(
                    children: [
                      if (!isLight)
                        Positioned(
                          top: 0,
                          left: 0,
                          right: 0,
                          child: KodaDotMatrixAura(color: accent, height: 112, step: 8.5),
                        ),
                      Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                KodaLogoMark(
                                  size: 17,
                                  letterColor: fg,
                                  dotColor: isLight ? Colors.black : accent,
                                ),
                                const SizedBox(width: 7),
                                Text(
                                  'KODA ID · PASS',
                                  style: KodaType.monoStyle(fg2, size: 10, weight: FontWeight.w700, spacing: 2.0),
                                ),
                                const Spacer(),
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3.5),
                                  decoration: BoxDecoration(
                                    color: (isLight ? Colors.black : accent).withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(999),
                                  ),
                                  child: Text(
                                    _archetype,
                                    style: KodaType.caption(isLight ? fg : accent, size: 10.5, weight: FontWeight.w700),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 18),
                            Row(
                              children: [
                                Container(
                                  width: 66,
                                  height: 66,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: (isLight ? Colors.black : accent).withValues(alpha: 0.55), width: 2.0),
                                    color: isLight ? Colors.black12 : Colors.white10,
                                  ),
                                  child: ClipOval(
                                    child: prof.avatarUrl.isNotEmpty
                                        ? KodaSmartImage(source: prof.avatarUrl, memCacheWidth: 200)
                                        : Center(child: KodaVectorIcon(KodaIcon.profile, size: 28, color: fg2)),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        prof.displayName,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: KodaType.section(fg).copyWith(fontSize: 22),
                                      ),
                                      if (prof.username.isNotEmpty)
                                        Text(prof.username, style: KodaType.caption(fg2, size: 13, weight: FontWeight.w600)),
                                      const SizedBox(height: 4),
                                      Text(
                                        '${widget.store.likes.length} любимых · $_totalMinutes мин в KODA',
                                        style: KodaType.monoStyle(fg2, size: 10.5, weight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            if (_topArtists.isNotEmpty) ...[
                              const SizedBox(height: 16),
                              Text('ГЛАВНЫЕ АРТИСТЫ', style: KodaType.monoStyle(fg2, size: 9.5, weight: FontWeight.w700, spacing: 1.4)),
                              const SizedBox(height: 7),
                              Wrap(
                                spacing: 7,
                                runSpacing: 6,
                                children: _topArtists.map((a) {
                                  return Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                    decoration: BoxDecoration(
                                      color: (isLight ? Colors.black : Colors.white).withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(999),
                                      border: Border.all(
                                        color: (isLight ? Colors.black : Colors.white).withValues(alpha: 0.14),
                                        width: 0.7,
                                      ),
                                    ),
                                    child: Text(a, style: KodaType.caption(fg, size: 11.5, weight: FontWeight.w600)),
                                  );
                                }).toList(),
                              ),
                            ],
                            const SizedBox(height: 18),
                            Divider(height: 1, color: (isLight ? Colors.black : Colors.white).withValues(alpha: 0.12)),
                            const SizedBox(height: 16),
                            Row(
                              children: [
                                // Real scannable QR code on crisp white tile with 4-module quiet zone!
                                Container(
                                  width: 86,
                                  height: 86,
                                  padding: const EdgeInsets.all(6),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(14),
                                  ),
                                  child: CustomPaint(
                                    painter: _KodaQrPainter(matrix: _qrMatrix),
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text('Сканируй в камеру', style: KodaType.title(fg, size: 14, weight: FontWeight.w700)),
                                      const SizedBox(height: 3),
                                      Text(
                                        'Открой профиль, сравни совпадение вкуса и создай общий Blend в KODA Music.',
                                        style: KodaType.caption(fg2, size: 11.5),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 14),
            Row(
              children: List.generate(_styles.length, (i) {
                return Expanded(
                  child: Padding(
                    padding: EdgeInsets.only(right: i == _styles.length - 1 ? 0 : 8),
                    child: KodaPill(
                      label: _styles[i],
                      height: 34,
                      active: _styleIdx == i,
                      limeActive: true,
                      onTap: () {
                        widget.store.hapticSelection();
                        setState(() => _styleIdx = i);
                      },
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: KodaTapScale(
                    scale: 0.96,
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: '${prof.displayName} в KODA Music: $_profileUrl'));
                      widget.store.hapticLight();
                      widget.store.showToast('Ссылка на профиль скопирована');
                    },
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: p.surface2,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.border),
                      ),
                      child: Text('Копировать ссылку', style: KodaType.caption(p.text, size: 13.5, weight: FontWeight.w600)),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: KodaTapScale(
                    scale: 0.96,
                    onTap: _exporting ? null : _exportAndShare,
                    child: Container(
                      height: 48,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(color: p.accent, borderRadius: BorderRadius.circular(14)),
                      child: _exporting
                          ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: p.onAccent))
                          : Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                KodaVectorIcon(KodaIcon.share, size: 16, color: p.onAccent),
                                const SizedBox(width: 7),
                                Text('Поделиться PNG', style: KodaType.title(p.onAccent, size: 13.5, weight: FontWeight.w700)),
                              ],
                            ),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _KodaQrPainter extends CustomPainter {
  final List<List<bool>> matrix;
  const _KodaQrPainter({required this.matrix});

  @override
  void paint(Canvas canvas, Size size) {
    final n = matrix.length;
    if (n == 0) return;
    final cell = size.width / n;
    final paint = Paint()..color = const Color(0xFF0A0B0E);
    for (int r = 0; r < n; r++) {
      for (int c = 0; c < n; c++) {
        if (matrix[r][c]) {
          canvas.drawRect(
            Rect.fromLTWH(c * cell, r * cell, cell + 0.15, cell + 0.15),
            paint,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _KodaQrPainter old) => old.matrix != matrix;
}

/// Pure-Dart ISO/IEC 18004 QR Code Version 4-L Encoder (33x33 modules, Byte mode, up to 78 UTF-8 bytes).
class _KodaQrV4Encoder {
  static List<List<bool>> encode(String text) {
    final raw = utf8.encode(text);
    final dataBytes = raw.length > 78 ? raw.sublist(0, 78) : raw;
    final bits = <int>[0, 1, 0, 0];
    final len = dataBytes.length;
    for (int i = 7; i >= 0; i--) {
      bits.add((len >> i) & 1);
    }
    for (final b in dataBytes) {
      for (int i = 7; i >= 0; i--) {
        bits.add((b >> i) & 1);
      }
    }
    const totalDataBits = 80 * 8;
    final term = (totalDataBits - bits.length).clamp(0, 4).toInt();
    for (int i = 0; i < term; i++) {
      bits.add(0);
    }
    while (bits.length % 8 != 0) {
      bits.add(0);
    }

    final codewords = <int>[];
    for (int i = 0; i < bits.length; i += 8) {
      int v = 0;
      for (int j = 0; j < 8; j++) {
        v = (v << 1) | bits[i + j];
      }
      codewords.add(v);
    }
    const padBytes = [0xEC, 0x11];
    int pi = 0;
    while (codewords.length < 80) {
      codewords.add(padBytes[pi & 1]);
      pi++;
    }

    // GF(256) tables with primitive polynomial 0x11D
    final expTbl = List<int>.filled(512, 0);
    final logTbl = List<int>.filled(256, 0);
    int x = 1;
    for (int i = 0; i < 255; i++) {
      expTbl[i] = x;
      logTbl[x] = i;
      x <<= 1;
      if ((x & 0x100) != 0) x ^= 0x11D;
    }
    for (int i = 255; i < 512; i++) {
      expTbl[i] = expTbl[i - 255];
    }
    int gfMul(int a, int b) => (a == 0 || b == 0) ? 0 : expTbl[logTbl[a] + logTbl[b]];

    var gen = <int>[1];
    for (int i = 0; i < 20; i++) {
      final nxt = List<int>.filled(gen.length + 1, 0);
      final alphaI = expTbl[i];
      for (int j = 0; j < gen.length; j++) {
        nxt[j] ^= gen[j];
        nxt[j + 1] ^= gfMul(gen[j], alphaI);
      }
      gen = nxt;
    }

    final rem = <int>[...codewords, ...List<int>.filled(20, 0)];
    for (int i = 0; i < 80; i++) {
      final coef = rem[i];
      if (coef != 0) {
        for (int j = 0; j < 21; j++) {
          rem[i + j] ^= gfMul(gen[j], coef);
        }
      }
    }
    final allCw = <int>[...codewords, ...rem.sublist(80)];

    const size = 33;
    final mat = List.generate(size, (_) => List<bool>.filled(size, false));
    final res = List.generate(size, (_) => List<bool>.filled(size, false));

    void setMod(int r, int c, bool v) {
      if (r >= 0 && r < size && c >= 0 && c < size) {
        mat[r][c] = v;
        res[r][c] = true;
      }
    }

    void drawFinder(int r0, int c0) {
      for (int r = -1; r <= 7; r++) {
        for (int c = -1; c <= 7; c++) {
          final inBox = r >= 0 && r <= 6 && c >= 0 && c <= 6;
          final dark = inBox && (r == 0 || r == 6 || c == 0 || c == 6 || (r >= 2 && r <= 4 && c >= 2 && c <= 4));
          setMod(r0 + r, c0 + c, dark);
        }
      }
    }

    drawFinder(0, 0);
    drawFinder(0, size - 7);
    drawFinder(size - 7, 0);

    // Alignment pattern for Version 4 at (26, 26)
    for (int r = -2; r <= 2; r++) {
      for (int c = -2; c <= 2; c++) {
        final d = r.abs() > c.abs() ? r.abs() : c.abs();
        setMod(26 + r, 26 + c, d != 1);
      }
    }

    for (int i = 8; i < size - 8; i++) {
      setMod(6, i, i % 2 == 0);
      setMod(i, 6, i % 2 == 0);
    }
    setMod(25, 8, true);

    for (int i = 0; i < 9; i++) {
      if (i != 6) {
        res[8][i] = true;
        res[i][8] = true;
      }
    }
    for (int i = 0; i < 8; i++) {
      res[8][size - 1 - i] = true;
      res[size - 1 - i][8] = true;
    }

    final allBits = <int>[];
    for (final cw in allCw) {
      for (int i = 7; i >= 0; i--) {
        allBits.add((cw >> i) & 1);
      }
    }
    for (int i = 0; i < 7; i++) {
      allBits.add(0);
    }

    int bi = 0;
    bool upward = true;
    int col = size - 1;
    while (col > 0) {
      if (col == 6) col--;
      for (int step = 0; step < size; step++) {
        final r = upward ? (size - 1 - step) : step;
        for (int dc = 0; dc >= -1; dc--) {
          final c = col + dc;
          if (!res[r][c]) {
            int b = bi < allBits.length ? allBits[bi] : 0;
            bi++;
            if ((r + c) % 2 == 0) b ^= 1;
            mat[r][c] = b == 1;
          }
        }
      }
      upward = !upward;
      col -= 2;
    }

    // Format info for ECC-L + Mask 0 = 0x77C4
    const fmt = 0x77C4;
    bool fmtBit(int idx) => ((fmt >> idx) & 1) == 1;
    for (int i = 0; i < 6; i++) {
      mat[8][i] = fmtBit(14 - i);
    }
    mat[8][7] = fmtBit(8);
    mat[8][8] = fmtBit(7);
    mat[7][8] = fmtBit(6);
    for (int i = 0; i < 6; i++) {
      mat[5 - i][8] = fmtBit(5 - i);
    }
    for (int i = 0; i < 7; i++) {
      mat[size - 1 - i][8] = fmtBit(14 - i);
    }
    for (int i = 0; i < 8; i++) {
      mat[8][size - 8 + i] = fmtBit(7 - i);
    }

    return mat;
  }
}
