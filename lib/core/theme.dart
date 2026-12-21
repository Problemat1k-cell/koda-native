import 'package:flutter/material.dart';

class KodaPalette extends ThemeExtension<KodaPalette> {
  final Color bg;
  final Color surface;
  final Color surface2;
  final Color surface3;
  final Color lime;
  final Color danger;
  final Color text;
  final Color text2;
  final Color text3;
  final Color border;
  final Color borderHi;
  final Color glass;
  final Color tabBar;
  final bool isLight;

  const KodaPalette({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.surface3,
    required this.lime,
    required this.danger,
    required this.text,
    required this.text2,
    required this.text3,
    required this.border,
    required this.borderHi,
    required this.glass,
    required this.tabBar,
    required this.isLight,
  });

  static const KodaPalette dark = KodaPalette(
    bg: Color(0xFF10110F),
    surface: Color(0xFF191B18),
    surface2: Color(0xFF242622),
    surface3: Color(0xFF30332D),
    lime: Color(0xFFC4EF72),
    danger: Color(0xFFFF453A),
    text: Color(0xFFFFFFFF),
    text2: Color(0xFFC0C3BC),
    text3: Color(0xFF93998D),
    border: Color(0x14FFFFFF),
    borderHi: Color(0x28FFFFFF),
    glass: Color(0xF0191B18),
    tabBar: Color(0xFF10110F),
    isLight: false,
  );

  static const KodaPalette midnight = KodaPalette(
    bg: Color(0xFF101418),
    surface: Color(0xFF191E23),
    surface2: Color(0xFF222931),
    surface3: Color(0xFF303A43),
    lime: Color(0xFFC4EF72),
    danger: Color(0xFFFF453A),
    text: Color(0xFFFFFFFF),
    text2: Color(0xFFC1CAD2),
    text3: Color(0xFF919DA7),
    border: Color(0x16FFFFFF),
    borderHi: Color(0x24FFFFFF),
    glass: Color(0xF0191E23),
    tabBar: Color(0xFF101418),
    isLight: false,
  );

  static const KodaPalette light = KodaPalette(
    bg: Color(0xFFF4F5F7),
    surface: Color(0xFFFFFFFF),
    surface2: Color(0xFFE9EBF0),
    surface3: Color(0xFFDCDFE7),
    lime: Color(0xFF4B9800),
    danger: Color(0xFFE53935),
    text: Color(0xFF0E1015),
    text2: Color(0xFF535A53),
    text3: Color(0xFF626962),
    border: Color(0x140E1015),
    borderHi: Color(0x260E1015),
    glass: Color(0xE8FFFFFF),
    tabBar: Color(0xEBFFFFFF),
    isLight: true,
  );

  static KodaPalette of(BuildContext context) {
    return Theme.of(context).extension<KodaPalette>() ?? dark;
  }

  @override
  KodaPalette copyWith({
    Color? bg,
    Color? surface,
    Color? surface2,
    Color? surface3,
    Color? lime,
    Color? danger,
    Color? text,
    Color? text2,
    Color? text3,
    Color? border,
    Color? borderHi,
    Color? glass,
    Color? tabBar,
    bool? isLight,
  }) {
    return KodaPalette(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surface2: surface2 ?? this.surface2,
      surface3: surface3 ?? this.surface3,
      lime: lime ?? this.lime,
      danger: danger ?? this.danger,
      text: text ?? this.text,
      text2: text2 ?? this.text2,
      text3: text3 ?? this.text3,
      border: border ?? this.border,
      borderHi: borderHi ?? this.borderHi,
      glass: glass ?? this.glass,
      tabBar: tabBar ?? this.tabBar,
      isLight: isLight ?? this.isLight,
    );
  }

  @override
  KodaPalette lerp(ThemeExtension<KodaPalette>? other, double t) {
    if (other is! KodaPalette) return this;
    return KodaPalette(
      bg: Color.lerp(bg, other.bg, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surface2: Color.lerp(surface2, other.surface2, t)!,
      surface3: Color.lerp(surface3, other.surface3, t)!,
      lime: Color.lerp(lime, other.lime, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      text: Color.lerp(text, other.text, t)!,
      text2: Color.lerp(text2, other.text2, t)!,
      text3: Color.lerp(text3, other.text3, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderHi: Color.lerp(borderHi, other.borderHi, t)!,
      glass: Color.lerp(glass, other.glass, t)!,
      tabBar: Color.lerp(tabBar, other.tabBar, t)!,
      isLight: t < 0.5 ? isLight : other.isLight,
    );
  }
}

class KodaColors {
  static const Color bg = Color(0xFF10110F);
  static const Color surface = Color(0xFF191B18);
  static const Color surface2 = Color(0xFF242622);
  static const Color surface3 = Color(0xFF30332D);
  static const Color lime = Color(0xFFC4EF72);
  static const Color danger = Color(0xFFFF453A);
  static const Color text = Color(0xFFFFFFFF);
  static const Color text2 = Color(0xFFC0C3BC);
  static const Color text3 = Color(0xFF93998D);
  static const Color border = Color(0x14FFFFFF);
  static const Color borderHi = Color(0x28FFFFFF);
}

class BannerThemePreset {
  final String id;
  final String name;
  final List<Color> colors;
  const BannerThemePreset(this.id, this.name, this.colors);
}

const List<BannerThemePreset> kBannerThemes = [
  BannerThemePreset('obsidian', 'Обсидиан', [Color(0xFF242736), Color(0xFF0A0B0F)]),
  BannerThemePreset('lime', 'Ночной лайм', [Color(0xFF233A13), Color(0xFF0A0D09)]),
  BannerThemePreset('indigo', 'Индиго', [Color(0xFF1B244A), Color(0xFF090B14)]),
  BannerThemePreset('crimson', 'Бордо', [Color(0xFF3E1826), Color(0xFF0E090C)]),
  BannerThemePreset('slate', 'Графит', [Color(0xFF2D3038), Color(0xFF0F1014)]),
];

BannerThemePreset bannerThemeById(String id) {
  return kBannerThemes.firstWhere((b) => b.id == id, orElse: () => kBannerThemes.first);
}

class EqPreset {
  final String id;
  final String name;
  final List<double> bands;
  final List<double> dbGains;
  const EqPreset(this.id, this.name, this.bands, this.dbGains);
}

const List<EqPreset> kEqPresets = [
  EqPreset('flat', 'Плоский', [0.50, 0.50, 0.50, 0.50, 0.50], [0.0, 0.0, 0.0, 0.0, 0.0]),
  EqPreset('bass', 'Бас', [0.92, 0.76, 0.48, 0.54, 0.62], [6.5, 4.0, -0.5, 0.5, 1.5]),
  EqPreset('vocal', 'Вокал', [0.36, 0.56, 0.88, 0.78, 0.48], [-2.5, 1.0, 5.5, 4.0, 0.0]),
  EqPreset('night', 'Ночной', [0.64, 0.56, 0.44, 0.36, 0.28], [2.0, 1.0, -1.0, -2.5, -3.5]),
  EqPreset('club', 'Клуб', [0.86, 0.70, 0.44, 0.66, 0.84], [5.5, 3.0, -1.0, 2.5, 5.0]),
];

EqPreset eqPresetById(String id) {
  return kEqPresets.firstWhere((e) => e.id == id, orElse: () => kEqPresets.first);
}

ThemeData buildKodaTheme(KodaPalette p) {
  return ThemeData(
    useMaterial3: true,
    brightness: p.isLight ? Brightness.light : Brightness.dark,
    scaffoldBackgroundColor: p.bg,
    extensions: [p],
    colorScheme: p.isLight
        ? ColorScheme.light(
            primary: p.lime,
            onPrimary: Colors.white,
            secondary: p.lime,
            surface: p.surface,
            onSurface: p.text,
            error: p.danger,
          )
        : ColorScheme.dark(
            primary: p.lime,
            onPrimary: const Color(0xFF10110F),
            secondary: p.lime,
            surface: p.surface,
            onSurface: p.text,
            error: p.danger,
          ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true, fillColor: p.surface2,
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.border)),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: p.lime)),
    ),
    appBarTheme: AppBarTheme(
      backgroundColor: p.bg,
      foregroundColor: p.text,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    textTheme: const TextTheme(
      headlineLarge: TextStyle(fontSize: 30, fontWeight: FontWeight.w700, letterSpacing: -0.8),
      headlineMedium: TextStyle(fontSize: 24, fontWeight: FontWeight.w700, letterSpacing: -0.5),
      titleLarge: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
      bodyMedium: TextStyle(fontSize: 14, height: 1.35, letterSpacing: 0),
      labelLarge: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, letterSpacing: 0),
    ).apply(bodyColor: p.text, displayColor: p.text),
    filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(
      minimumSize: const Size(0, 46),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
    )),
    splashColor: p.lime.withValues(alpha: 0.08),
    highlightColor: p.text.withValues(alpha: 0.05),
    sliderTheme: SliderThemeData(
      activeTrackColor: p.lime,
      inactiveTrackColor: p.text.withValues(alpha: 0.16),
      thumbColor: p.text,
      overlayColor: p.lime.withValues(alpha: 0.18),
      trackHeight: 4.0,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6.5),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 15.0),
    ),
  );
}

class KodaLogoMark extends StatelessWidget {
  final double size;
  final Color? letterColor;
  const KodaLogoMark({super.key, this.size = 24, this.letterColor});

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return CustomPaint(
      size: Size(size, size),
      painter: _KodaLogoPainter(letterColor: letterColor ?? p.text, dotColor: p.lime),
    );
  }
}

class _KodaLogoPainter extends CustomPainter {
  final Color letterColor;
  final Color dotColor;
  _KodaLogoPainter({required this.letterColor, required this.dotColor});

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

    canvas.drawPath(path, Paint()..color = letterColor);
    canvas.drawCircle(
      Offset(22.5 * sx, 6.2 * sy),
      2.7 * sx,
      Paint()..color = dotColor,
    );
  }

  @override
  bool shouldRepaint(covariant _KodaLogoPainter old) =>
      old.letterColor != letterColor || old.dotColor != dotColor;
}

String formatDurationSec(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  final m = s ~/ 60;
  final r = s % 60;
  return '$m:${r < 10 ? '0' : ''}$r';
}

String formatFansRu(int fans) {
  if (fans <= 0) return 'Исполнитель KODA';
  if (fans >= 1000000) return '${(fans / 1000000).toStringAsFixed(1)}M слушателей';
  if (fans >= 1000) return '${(fans / 1000).round()}K слушателей';
  return '$fans слушателей';
}

String formatStorageLimitRu(double gb) {
  if (gb <= 0) return 'Без лимита';
  if (gb < 1) return '${(gb * 1000).round()} МБ';
  return '${gb.round()} ГБ';
}

String pluralTracksRu(int n) {
  final m10 = n % 10;
  final m100 = n % 100;
  if (m10 == 1 && m100 != 11) return '$n трек';
  if (m10 >= 2 && m10 <= 4 && (m100 < 10 || m100 >= 20)) return '$n трека';
  return '$n треков';
}
