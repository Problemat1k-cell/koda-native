import 'dart:math' as math;
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/koda_icons.dart';
import '../widgets/track_tile.dart';
import 'artist_screen.dart';

class TasteDnaScreen extends StatefulWidget {
  final KodaAppState appState;
  const TasteDnaScreen({super.key, required this.appState});

  @override
  State<TasteDnaScreen> createState() => _TasteDnaScreenState();
}

class _TasteDnaScreenState extends State<TasteDnaScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _anim;

  @override
  void initState() {
    super.initState();
    _anim = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..forward();
  }

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final app = widget.appState;
    final dna = app.computeTasteDna();
    final labels = dna.axes.keys.toList();
    final values = dna.axes.values.toList();

    return Scaffold(
      backgroundColor: p.bg,
      appBar: AppBar(
        backgroundColor: p.bg,
        foregroundColor: p.text,
        elevation: 0,
        title: Text('Музыкальный ДНК', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
        actions: [
          IconButton(
            onPressed: () {
              final summary = 'Мой KODA ДНК: ${dna.vibeTitle} (${dna.dnaCode})\nТоп артисты: ${dna.topArtists.join(', ')}';
              Clipboard.setData(ClipboardData(text: summary));
              app.hapticLight();
              app.showStatus('Карточка ДНК скопирована');
            },
            icon: KodaVectorIcon(KodaIconType.share, size: 19, color: p.text),
          ),
        ],
      ),
      body: ListView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(18, 6, 18, 48),
        children: [
          // Hero Archetype Card with Animated 5-Axis Sonic Radar
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: p.isLight
                    ? [const Color(0xFFFFFFFF), const Color(0xFFEFF3F8)]
                    : [const Color(0xFF1A1F18), p.surface],
              ),
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: p.lime.withValues(alpha: 0.30)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: p.lime.withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.lime.withValues(alpha: 0.40)),
                      ),
                      child: Text(
                        dna.dnaCode,
                        style: TextStyle(fontSize: 10.5, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: p.lime),
                      ),
                    ),
                    Text(
                      '${dna.totalAnalyzed} треков',
                      style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: p.text2),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                Text(
                  dna.vibeTitle,
                  style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: -0.6, color: p.text),
                ),
                const SizedBox(height: 6),
                Text(
                  dna.vibeDescription,
                  style: TextStyle(fontSize: 13.5, height: 1.4, color: p.text2),
                ),
                const SizedBox(height: 18),

                // Animated 5-Axis Sonic Radar Chart
                SizedBox(
                  height: 230,
                  width: double.infinity,
                  child: AnimatedBuilder(
                    animation: _anim,
                    builder: (_, __) {
                      final ease = Curves.easeOutCubic.transform(_anim.value);
                      return CustomPaint(
                        painter: _SonicRadarPainter(
                          labels: labels,
                          values: values.map((v) => v * ease).toList(),
                          lime: p.lime,
                          gridColor: p.borderHi,
                          labelColor: p.text2,
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(height: 16),

                // RU vs Global Balance
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: SizedBox(
                    height: 8,
                    child: Row(
                      children: [
                        Expanded(flex: dna.ruPercent, child: Container(color: p.lime)),
                        Expanded(flex: dna.globalPercent, child: Container(color: const Color(0xFF6E8BFF))),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 7),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('RU сцена • ${dna.ruPercent}%', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.text)),
                    Text('Global • ${dna.globalPercent}%', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700, color: p.text2)),
                  ],
                ),
                const SizedBox(height: 18),

                // Launch Personalized DNA Wave CTA
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: p.text,
                      foregroundColor: p.bg,
                      minimumSize: const Size(double.infinity, 48),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    ),
                    onPressed: () {
                      Navigator.of(context).pop();
                      app.launchLikesWave();
                    },
                    icon: KodaVectorIcon(KodaIconType.play, size: 16, color: p.bg),
                    label: const Text('Запустить волну по моему ДНК', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5)),
                  ),
                ),
              ],
            ),
          ),

          // Top Artists Ranking Breakdown
          if (dna.artistBreakdown.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text('Ядро вашего вкуса', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: p.text)),
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: p.border),
              ),
              child: Column(
                children: List.generate(dna.artistBreakdown.length, (idx) {
                  final item = dna.artistBreakdown[idx];
                  return Padding(
                    padding: EdgeInsets.only(bottom: idx == dna.artistBreakdown.length - 1 ? 0 : 12),
                    child: KodaTapScale(
                      onTap: () {
                        Navigator.of(context).push(
                          MaterialPageRoute<void>(
                            builder: (_) => ArtistScreen(
                              artistName: item.name,
                              initialPicture: item.picture,
                              appState: app,
                            ),
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          SizedBox(
                            width: 22,
                            child: Text(
                              '${idx + 1}',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: idx == 0 ? p.lime : p.text3,
                              ),
                            ),
                          ),
                          ClipOval(
                            child: Container(
                              width: 42,
                              height: 42,
                              color: p.surface2,
                              child: item.picture.startsWith('http')
                                  ? KodaSmartImage(source: item.picture, memCacheWidth: 120)
                                  : Center(
                                      child: Text(
                                        item.name.substring(0, 1).toUpperCase(),
                                        style: TextStyle(fontWeight: FontWeight.w800, color: p.text2),
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Expanded(
                                      child: Text(
                                        item.name,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w700, color: p.text),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      pluralTracksRu(item.count),
                                      style: TextStyle(fontSize: 11.5, color: p.text2),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 6),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(999),
                                  child: LinearProgressIndicator(
                                    value: item.share,
                                    minHeight: 5,
                                    backgroundColor: p.surface2,
                                    valueColor: AlwaysStoppedAnimation<Color>(idx == 0 ? p.lime : p.text2),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 6),
                          Icon(CupertinoIcons.chevron_right, size: 15, color: p.text3),
                        ],
                      ),
                    ),
                  );
                }),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SonicRadarPainter extends CustomPainter {
  final List<String> labels;
  final List<double> values;
  final Color lime;
  final Color gridColor;
  final Color labelColor;

  _SonicRadarPainter({
    required this.labels,
    required this.values,
    required this.lime,
    required this.gridColor,
    required this.labelColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width * 0.5, size.height * 0.52);
    final radius = math.min(size.width, size.height) * 0.36;
    final n = values.length;
    if (n < 3) return;

    final gridPaint = Paint()
      ..color = gridColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    // Draw 3 concentric pentagons
    for (int ring = 1; ring <= 3; ring++) {
      final r = radius * (ring / 3.0);
      final p = Path();
      for (int i = 0; i < n; i++) {
        final angle = -math.pi / 2 + (i * 2 * math.pi / n);
        final pt = Offset(center.dx + r * math.cos(angle), center.dy + r * math.sin(angle));
        if (i == 0) {
          p.moveTo(pt.dx, pt.dy);
        } else {
          p.lineTo(pt.dx, pt.dy);
        }
      }
      p.close();
      canvas.drawPath(p, gridPaint);
    }

    // Draw radial spokes + axis labels
    for (int i = 0; i < n; i++) {
      final angle = -math.pi / 2 + (i * 2 * math.pi / n);
      final outer = Offset(center.dx + radius * math.cos(angle), center.dy + radius * math.sin(angle));
      canvas.drawLine(center, outer, gridPaint);

      final lblPt = Offset(center.dx + (radius + 22) * math.cos(angle), center.dy + (radius + 20) * math.sin(angle));
      final tp = TextPainter(
        text: TextSpan(
          text: labels[i],
          style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: labelColor),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(lblPt.dx - tp.width * 0.5, lblPt.dy - tp.height * 0.5));
    }

    // Draw filled sonic DNA polygon
    final poly = Path();
    final pts = <Offset>[];
    for (int i = 0; i < n; i++) {
      final angle = -math.pi / 2 + (i * 2 * math.pi / n);
      final r = radius * values[i].clamp(0.08, 1.0);
      final pt = Offset(center.dx + r * math.cos(angle), center.dy + r * math.sin(angle));
      pts.add(pt);
      if (i == 0) {
        poly.moveTo(pt.dx, pt.dy);
      } else {
        poly.lineTo(pt.dx, pt.dy);
      }
    }
    poly.close();

    canvas.drawPath(
      poly,
      Paint()
        ..shader = RadialGradient(
          colors: [lime.withValues(alpha: 0.42), lime.withValues(alpha: 0.14)],
        ).createShader(Rect.fromCircle(center: center, radius: radius))
        ..style = PaintingStyle.fill,
    );
    canvas.drawPath(
      poly,
      Paint()
        ..color = lime
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeJoin = StrokeJoin.round,
    );

    for (final pt in pts) {
      canvas.drawCircle(pt, 4.0, Paint()..color = lime);
    }
  }

  @override
  bool shouldRepaint(covariant _SonicRadarPainter old) => true;
}
