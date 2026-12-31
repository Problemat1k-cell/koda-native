import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_surface.dart';

class KodaStickerDef {
  final String id;
  final String packId;
  final String title;
  final String tag;
  final Color color1;
  final Color color2;
  final String glyph;

  const KodaStickerDef({
    required this.id,
    required this.packId,
    required this.title,
    required this.tag,
    required this.color1,
    required this.color2,
    required this.glyph,
  });
}

class KodaStickerCatalog {
  static const packs = [
    (id: 'vibe', title: 'Вайб'),
    (id: 'rx', title: 'Реакции'),
    (id: 'sound', title: 'Звук'),
    (id: 'talk', title: 'Общение'),
  ];

  static const List<KodaStickerDef> all = [
    KodaStickerDef(id: 'vibe_imba', packId: 'vibe', title: 'ИМБА', tag: '10 / 10', color1: Color(0xFFC5FB06), color2: Color(0xFF00E5A0), glyph: 'bolt'),
    KodaStickerDef(id: 'vibe_chill', packId: 'vibe', title: 'ЧИЛЛ', tag: 'RELAX', color1: Color(0xFF38BDF8), color2: Color(0xFF6366F1), glyph: 'wave'),
    KodaStickerDef(id: 'vibe_night', packId: 'vibe', title: 'НОЧНОЙ', tag: '03:00 AM', color1: Color(0xFF818CF8), color2: Color(0xFF4C1D95), glyph: 'moon'),
    KodaStickerDef(id: 'vibe_repeat', packId: 'vibe', title: 'НА РЕПИТЕ', tag: 'LOOP', color1: Color(0xFFFF3D8B), color2: Color(0xFF7B2FFF), glyph: 'vinyl'),
    KodaStickerDef(id: 'vibe_bass', packId: 'vibe', title: 'БАС КАЧАЕТ', tag: '808 SUB', color1: Color(0xFFFF7A2F), color2: Color(0xFFF43F5E), glyph: 'bars'),
    KodaStickerDef(id: 'vibe_goose', packId: 'vibe', title: 'МУРАШКИ', tag: 'DEEP', color1: Color(0xFF2DD4BF), color2: Color(0xFF0EA5E9), glyph: 'rings'),
    KodaStickerDef(id: 'rx_hi', packId: 'rx', title: 'ХАЙ', tag: 'KODA ID', color1: Color(0xFFC5FB06), color2: Color(0xFF84CC16), glyph: 'star'),
    KodaStickerDef(id: 'rx_ok', packId: 'rx', title: 'ПРИНЯТО', tag: 'DONE', color1: Color(0xFF34D399), color2: Color(0xFF059669), glyph: 'check'),
    KodaStickerDef(id: 'rx_haha', packId: 'rx', title: 'ХАХАХ', tag: 'LOL', color1: Color(0xFFFBBF24), color2: Color(0xFFF97316), glyph: 'spark'),
    KodaStickerDef(id: 'rx_love', packId: 'rx', title: 'В СЕРДЦЕ', tag: 'LIKE', color1: Color(0xFFFF4D6D), color2: Color(0xFFE11D48), glyph: 'heart'),
    KodaStickerDef(id: 'rx_what', packId: 'rx', title: 'ЧТО?!', tag: 'SHOCK', color1: Color(0xFFA78BFA), color2: Color(0xFFEC4899), glyph: 'bolt'),
    KodaStickerDef(id: 'rx_legend', packId: 'rx', title: 'ЛЕГЕНДА', tag: 'GOAT', color1: Color(0xFFFDE047), color2: Color(0xFFF59E0B), glyph: 'crown'),
    KodaStickerDef(id: 'snd_vinyl', packId: 'sound', title: 'ВИНИЛ', tag: 'HI-FI', color1: Color(0xFFE2E8F0), color2: Color(0xFF64748B), glyph: 'vinyl'),
    KodaStickerDef(id: 'snd_drop', packId: 'sound', title: 'ДРОП', tag: 'BOOM', color1: Color(0xFFFF2E63), color2: Color(0xFFFF8C00), glyph: 'bars'),
    KodaStickerDef(id: 'snd_flow', packId: 'sound', title: 'В ПОТОКЕ', tag: 'FLOW', color1: Color(0xFF22D3EE), color2: Color(0xFF3B82F6), glyph: 'wave'),
    KodaStickerDef(id: 'snd_hit', packId: 'sound', title: 'ХИТ #1', tag: 'TOP', color1: Color(0xFFC5FB06), color2: Color(0xFF22D3EE), glyph: 'crown'),
    KodaStickerDef(id: 'snd_silent', packId: 'sound', title: 'ТИШИНА', tag: 'AMBIENT', color1: Color(0xFF94A3B8), color2: Color(0xFF334155), glyph: 'moon'),
    KodaStickerDef(id: 'snd_pulse', packId: 'sound', title: 'ПУЛЬС', tag: 'LIVE', color1: Color(0xFFF472B6), color2: Color(0xFF8B5CF6), glyph: 'rings'),
    KodaStickerDef(id: 'talk_jam', packId: 'talk', title: 'ГО В JAM', tag: 'ЭФИР', color1: Color(0xFFC5FB06), color2: Color(0xFF10B981), glyph: 'rings'),
    KodaStickerDef(id: 'talk_listen', packId: 'talk', title: 'СЛУШАЙ', tag: 'PLAY', color1: Color(0xFF60A5FA), color2: Color(0xFF6366F1), glyph: 'play'),
    KodaStickerDef(id: 'talk_sleep', packId: 'talk', title: 'СПАТЬ', tag: 'GN', color1: Color(0xFF818CF8), color2: Color(0xFF1E293B), glyph: 'moon'),
    KodaStickerDef(id: 'talk_top', packId: 'talk', title: 'ТОП ТРЕК', tag: 'FIRE', color1: Color(0xFFFB7185), color2: Color(0xFFF59E0B), glyph: 'star'),
    KodaStickerDef(id: 'talk_vibe', packId: 'talk', title: 'ВАЙБИМ', tag: 'TOGETHER', color1: Color(0xFF34D399), color2: Color(0xFF38BDF8), glyph: 'wave'),
    KodaStickerDef(id: 'talk_lvl', packId: 'talk', title: 'УРОВЕНЬ', tag: 'PRO', color1: Color(0xFFFACC15), color2: Color(0xFFEC4899), glyph: 'spark'),
  ];

  static KodaStickerDef? byId(String id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return null;
  }

  static List<KodaStickerDef> inPack(String packId) => all.where((s) => s.packId == packId).toList();
}

class KodaStickerWidget extends StatelessWidget {
  final String stickerId;
  final double size;

  const KodaStickerWidget({super.key, required this.stickerId, this.size = 122});

  @override
  Widget build(BuildContext context) {
    final def = KodaStickerCatalog.byId(stickerId) ?? KodaStickerCatalog.all.first;
    final darkInk = def.color1.computeLuminance() > 0.52 ? const Color(0xFF0A0B0E) : Colors.white;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(size * 0.24),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Color.lerp(const Color(0xFF131620), def.color1, 0.34)!,
            Color.lerp(const Color(0xFF090B10), def.color2, 0.26)!,
          ],
        ),
        border: Border.all(color: def.color1.withValues(alpha: 0.65), width: 1.4),
        boxShadow: [
          BoxShadow(color: def.color1.withValues(alpha: 0.24), blurRadius: 18, offset: const Offset(0, 6)),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(size * 0.24),
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(painter: _StickerGlyphPainter(glyph: def.glyph, c1: def.color1, c2: def.color2)),
            ),
            Padding(
              padding: EdgeInsets.all(size * 0.10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: size * 0.065, vertical: size * 0.025),
                    decoration: BoxDecoration(color: def.color1, borderRadius: BorderRadius.circular(999)),
                    child: Text(
                      def.tag,
                      style: KodaType.monoStyle(darkInk, size: (size * 0.072).clamp(7.5, 10.0).toDouble(), weight: FontWeight.w800, spacing: 0.8),
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.bottomLeft,
                    child: Text(
                      def.title,
                      style: TextStyle(
                        fontFamily: KodaType.display,
                        fontSize: (size * 0.165).clamp(13.0, 22.0).toDouble(),
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.6,
                        color: Colors.white,
                        shadows: const [Shadow(color: Colors.black87, blurRadius: 8)],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StickerGlyphPainter extends CustomPainter {
  final String glyph;
  final Color c1;
  final Color c2;
  const _StickerGlyphPainter({required this.glyph, required this.c1, required this.c2});

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.64;
    final cy = size.height * 0.44;
    final r = size.width * 0.30;

    canvas.drawCircle(
      Offset(cx, cy),
      r * 1.45,
      Paint()..shader = RadialGradient(colors: [c1.withValues(alpha: 0.28), Colors.transparent]).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r * 1.45)),
    );

    final stroke = Paint()
      ..shader = LinearGradient(colors: [c1, c2]).createShader(Offset.zero & size)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.042
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final fill = Paint()
      ..shader = LinearGradient(colors: [c1, c2]).createShader(Offset.zero & size)
      ..style = PaintingStyle.fill;

    switch (glyph) {
      case 'bolt':
        final p = Path()
          ..moveTo(cx + r * 0.1, cy - r)
          ..lineTo(cx - r * 0.55, cy + r * 0.1)
          ..lineTo(cx + r * 0.05, cy + r * 0.1)
          ..lineTo(cx - r * 0.15, cy + r)
          ..lineTo(cx + r * 0.6, cy - r * 0.12)
          ..lineTo(cx - r * 0.02, cy - r * 0.12)
          ..close();
        canvas.drawPath(p, fill);
        break;
      case 'vinyl':
        canvas.drawCircle(Offset(cx, cy), r, Paint()..color = const Color(0xFF0A0B0F));
        canvas.drawCircle(Offset(cx, cy), r, stroke..strokeWidth = size.width * 0.028);
        canvas.drawCircle(Offset(cx, cy), r * 0.62, Paint()..color = Colors.white.withValues(alpha: 0.20)..style = PaintingStyle.stroke..strokeWidth = 1.2);
        canvas.drawCircle(Offset(cx, cy), r * 0.34, fill);
        canvas.drawCircle(Offset(cx, cy), r * 0.11, Paint()..color = const Color(0xFF090B10));
        break;
      case 'moon':
        final p = Path()
          ..addOval(Rect.fromCircle(center: Offset(cx, cy), radius: r * 0.85))
          ..addOval(Rect.fromCircle(center: Offset(cx + r * 0.38, cy - r * 0.25), radius: r * 0.72))
          ..fillType = PathFillType.evenOdd;
        canvas.drawPath(p, fill);
        break;
      case 'bars':
        final hs = [0.45, 0.95, 0.68, 1.0, 0.55];
        for (int i = 0; i < hs.length; i++) {
          final bx = cx - r * 0.82 + i * (r * 0.40);
          final bh = r * 1.45 * hs[i];
          canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(bx, cy), width: r * 0.24, height: bh), Radius.circular(r * 0.12)), fill);
        }
        break;
      case 'heart':
        final p = Path()
          ..moveTo(cx, cy + r * 0.78)
          ..cubicTo(cx - r * 1.15, cy + r * 0.05, cx - r * 0.95, cy - r * 0.95, cx, cy - r * 0.28)
          ..cubicTo(cx + r * 0.95, cy - r * 0.95, cx + r * 1.15, cy + r * 0.05, cx, cy + r * 0.78)
          ..close();
        canvas.drawPath(p, fill);
        break;
      case 'crown':
        final p = Path()
          ..moveTo(cx - r * 0.85, cy + r * 0.52)
          ..lineTo(cx - r * 0.95, cy - r * 0.42)
          ..lineTo(cx - r * 0.32, cy + r * 0.05)
          ..lineTo(cx, cy - r * 0.72)
          ..lineTo(cx + r * 0.32, cy + r * 0.05)
          ..lineTo(cx + r * 0.95, cy - r * 0.42)
          ..lineTo(cx + r * 0.85, cy + r * 0.52)
          ..close();
        canvas.drawPath(p, fill);
        break;
      case 'check':
        final p = Path()
          ..moveTo(cx - r * 0.65, cy + r * 0.02)
          ..lineTo(cx - r * 0.15, cy + r * 0.52)
          ..lineTo(cx + r * 0.72, cy - r * 0.48);
        canvas.drawPath(p, stroke..strokeWidth = size.width * 0.07);
        break;
      case 'play':
        final p = Path()
          ..moveTo(cx - r * 0.45, cy - r * 0.65)
          ..lineTo(cx + r * 0.78, cy)
          ..lineTo(cx - r * 0.45, cy + r * 0.65)
          ..close();
        canvas.drawPath(p, fill);
        break;
      case 'rings':
        for (int i = 1; i <= 3; i++) {
          canvas.drawCircle(Offset(cx, cy), r * (i * 0.34), stroke..strokeWidth = size.width * 0.028);
        }
        break;
      case 'wave':
        final p = Path();
        for (int i = 0; i <= 24; i++) {
          final t = i / 24.0;
          final x = cx - r + t * r * 2.0;
          final y = cy + math.sin(t * math.pi * 2.6) * r * 0.45;
          if (i == 0) {
            p.moveTo(x, y);
          } else {
            p.lineTo(x, y);
          }
        }
        canvas.drawPath(p, stroke..strokeWidth = size.width * 0.055);
        break;
      default:
        final p = Path();
        for (int i = 0; i < 8; i++) {
          final ang = i * math.pi / 4;
          final rad = i.isEven ? r * 0.92 : r * 0.34;
          final x = cx + math.cos(ang) * rad;
          final y = cy + math.sin(ang) * rad;
          if (i == 0) {
            p.moveTo(x, y);
          } else {
            p.lineTo(x, y);
          }
        }
        p.close();
        canvas.drawPath(p, fill);
    }
  }

  @override
  bool shouldRepaint(covariant _StickerGlyphPainter old) => old.glyph != glyph || old.c1 != c1;
}

class KodaStickerPickerPanel extends StatefulWidget {
  final ValueChanged<String> onSelectSticker;
  final Color accent;

  const KodaStickerPickerPanel({
    super.key,
    required this.onSelectSticker,
    required this.accent,
  });

  @override
  State<KodaStickerPickerPanel> createState() => _KodaStickerPickerPanelState();
}

class _KodaStickerPickerPanelState extends State<KodaStickerPickerPanel> {
  String _packId = 'vibe';

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final items = KodaStickerCatalog.inPack(_packId);
    final onAcc = widget.accent.computeLuminance() > 0.45 ? Colors.black : Colors.white;

    return Container(
      height: 270,
      decoration: BoxDecoration(
        color: p.surface,
        border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 10, 14, 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: KodaStickerCatalog.packs.map((pk) {
                  final sel = pk.id == _packId;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => setState(() => _packId = pk.id),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 6),
                        decoration: BoxDecoration(color: sel ? widget.accent : p.surface2, borderRadius: BorderRadius.circular(999)),
                        child: Text(pk.title, style: KodaType.caption(sel ? onAcc : p.text2, size: 12, weight: sel ? FontWeight.w700 : FontWeight.w500)),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Expanded(
            child: GridView.builder(
              padding: const EdgeInsets.fromLTRB(14, 4, 14, 14),
              physics: const BouncingScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 10, mainAxisSpacing: 10),
              itemCount: items.length,
              itemBuilder: (_, idx) {
                final st = items[idx];
                return KodaTapScale(
                  scale: 0.90,
                  onTap: () => widget.onSelectSticker(st.id),
                  child: Center(child: KodaStickerWidget(stickerId: st.id, size: 96)),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
