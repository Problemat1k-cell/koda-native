import 'package:flutter/material.dart';

class KodaColors {
  static const Color bg = Color(0xFF000000);
  static const Color surface = Color(0xFF111114);
  static const Color surface2 = Color(0xFF1B1B1F);
  static const Color surface3 = Color(0xFF26262B);
  static const Color lime = Color(0xFFC8FF2E);
  static const Color danger = Color(0xFFFF453A);
  static const Color text = Color(0xFFFFFFFF);
  static const Color text2 = Color(0xA6EBEBF5);
  static const Color text3 = Color(0x5CEBEBF5);
  static const Color border = Color(0x14FFFFFF);
  static const Color borderHi = Color(0x26FFFFFF);
}

class BannerThemePreset {
  final String id;
  final String name;
  final List<Color> colors;
  const BannerThemePreset(this.id, this.name, this.colors);
}

const List<BannerThemePreset> kBannerThemes = [
  BannerThemePreset('obsidian', 'Обсидиан', [Color(0xFF252834), Color(0xFF0B0C10)]),
  BannerThemePreset('lime', 'Ночной лайм', [Color(0xFF263B14), Color(0xFF0B0E0A)]),
  BannerThemePreset('indigo', 'Индиго', [Color(0xFF1B2446), Color(0xFF090B14)]),
  BannerThemePreset('crimson', 'Бордо', [Color(0xFF3E1824), Color(0xFF0E090B)]),
  BannerThemePreset('slate', 'Графит', [Color(0xFF2E3138), Color(0xFF101115)]),
];

BannerThemePreset bannerThemeById(String id) {
  return kBannerThemes.firstWhere((b) => b.id == id, orElse: () => kBannerThemes.first);
}

class EqPreset {
  final String id;
  final String name;
  final List<double> bands;
  const EqPreset(this.id, this.name, this.bands);
}

const List<EqPreset> kEqPresets = [
  EqPreset('flat', 'Плоский', [0.50, 0.50, 0.50, 0.50, 0.50]),
  EqPreset('bass', 'Бас', [0.90, 0.74, 0.46, 0.54, 0.62]),
  EqPreset('vocal', 'Вокал', [0.36, 0.56, 0.88, 0.78, 0.48]),
  EqPreset('night', 'Ночной', [0.64, 0.56, 0.44, 0.36, 0.28]),
  EqPreset('club', 'Клуб', [0.84, 0.68, 0.42, 0.66, 0.82]),
];

EqPreset eqPresetById(String id) {
  return kEqPresets.firstWhere((e) => e.id == id, orElse: () => kEqPresets.first);
}

ThemeData buildKodaTheme() {
  return ThemeData(
    useMaterial3: true,
    brightness: Brightness.dark,
    scaffoldBackgroundColor: KodaColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: KodaColors.lime,
      onPrimary: Color(0xFF000000),
      secondary: KodaColors.lime,
      surface: KodaColors.surface,
      onSurface: KodaColors.text,
      error: KodaColors.danger,
    ),
    splashColor: KodaColors.lime.withValues(alpha: 0.08),
    highlightColor: Colors.white.withValues(alpha: 0.05),
    sliderTheme: SliderThemeData(
      activeTrackColor: KodaColors.lime,
      inactiveTrackColor: Colors.white.withValues(alpha: 0.16),
      thumbColor: Colors.white,
      overlayColor: KodaColors.lime.withValues(alpha: 0.18),
      trackHeight: 4.0,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.5),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 15.0),
    ),
  );
}

class KodaLogoMark extends StatelessWidget {
  final double size;
  const KodaLogoMark({super.key, this.size = 24});

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size(size, size),
      painter: _KodaLogoPainter(),
    );
  }
}

class _KodaLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 28.0;
    final sy = size.height / 28.0;
    final path = Path()
      ..moveTo(5 * sx, 4 * sy)
      ..lineTo(9.6 * sx, 4 * sy)
      ..lineTo(9.6 * sx, 12.5 * sy)
      ..lineTo(17.4 * sx, 4 * sy)
      ..lineTo(23 * sx, 4 * sy)
      ..lineTo(14.2 * sx, 13.4 * sy)
      ..lineTo(23.6 * sx, 24 * sy)
      ..lineTo(17.8 * sx, 24 * sy)
      ..lineTo(10.8 * sx, 16 * sy)
      ..lineTo(9.6 * sx, 17.3 * sy)
      ..lineTo(9.6 * sx, 24 * sy)
      ..lineTo(5 * sx, 24 * sy)
      ..close();

    canvas.drawPath(path, Paint()..color = Colors.white);
    canvas.drawCircle(
      Offset(22.5 * sx, 6.2 * sy),
      2.7 * sx,
      Paint()..color = KodaColors.lime,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

String formatDurationSec(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  final m = s ~/ 60;
  final r = s % 60;
  return '$m:${r < 10 ? '0' : ''}$r';
}

String pluralTracksRu(int n) {
  final m10 = n % 10;
  final m100 = n % 100;
  if (m10 == 1 && m100 != 11) return '$n трек';
  if (m10 >= 2 && m10 <= 4 && (m100 < 10 || m100 >= 20)) return '$n трека';
  return '$n треков';
}
