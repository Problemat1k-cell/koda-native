import 'package:flutter/material.dart';

enum KodaColorPreset {
  amoled('amoled', 'AMOLED'),
  neutral('neutral', 'Нейтрал'),
  track('track', 'Трек'),
  sky('sky', 'Небо'),
  mint('mint', 'Мята'),
  lavender('lavender', 'Лаванда'),
  graphite('graphite', 'Графит'),
  sunset('sunset', 'Закат');

  final String id;
  final String label;
  const KodaColorPreset(this.id, this.label);

  static KodaColorPreset fromId(String id) {
    return KodaColorPreset.values.firstWhere(
      (e) => e.id == id,
      orElse: () => KodaColorPreset.amoled,
    );
  }
}

class KodaPalette extends ThemeExtension<KodaPalette> {
  final Color bg;
  final Color surface;
  final Color surface2;
  final Color surface3;
  final Color text;
  final Color text2;
  final Color text3;
  final Color accent;
  final Color onAccent;
  final Color liveAccent;
  final Color border;
  final Color borderHi;
  final Color glass;
  final Color danger;
  final bool isLight;

  const KodaPalette({
    required this.bg,
    required this.surface,
    required this.surface2,
    required this.surface3,
    required this.text,
    required this.text2,
    required this.text3,
    required this.accent,
    required this.onAccent,
    required this.liveAccent,
    required this.border,
    required this.borderHi,
    required this.glass,
    required this.danger,
    required this.isLight,
  });

  static KodaPalette resolve({
    required KodaColorPreset preset,
    required bool isLight,
    Color? trackTint,
  }) {
    return isLight ? _lightFor(preset, trackTint) : _darkFor(preset, trackTint);
  }

  static KodaPalette _darkFor(KodaColorPreset preset, Color? trackTint) {
    switch (preset) {
      case KodaColorPreset.amoled:
        return const KodaPalette(
          bg: Color(0xFF000000),
          surface: Color(0xFF101012),
          surface2: Color(0xFF1A1A1E),
          surface3: Color(0xFF242429),
          text: Color(0xFFFFFFFF),
          text2: Color(0x9EEBEBF5),
          text3: Color(0x5AEBEBF5),
          accent: Color(0xFFFFFFFF),
          onAccent: Color(0xFF000000),
          liveAccent: Color(0xFFC8FF2E),
          border: Color(0x12FFFFFF),
          borderHi: Color(0x22FFFFFF),
          glass: Color(0xDD121215),
          danger: Color(0xFFFF453A),
          isLight: false,
        );
      case KodaColorPreset.neutral:
        return const KodaPalette(
          bg: Color(0xFF0D0D0F),
          surface: Color(0xFF17171A),
          surface2: Color(0xFF212126),
          surface3: Color(0xFF2B2B31),
          text: Color(0xFFF7F7F8),
          text2: Color(0xFFA0A3AC),
          text3: Color(0xFF63666F),
          accent: Color(0xFFFFFFFF),
          onAccent: Color(0xFF0B0B0D),
          liveAccent: Color(0xFFC8FF2E),
          border: Color(0x14FFFFFF),
          borderHi: Color(0x24FFFFFF),
          glass: Color(0xDF18181C),
          danger: Color(0xFFFF453A),
          isLight: false,
        );
      case KodaColorPreset.sky:
        return const KodaPalette(
          bg: Color(0xFF070B12),
          surface: Color(0xFF101723),
          surface2: Color(0xFF182233),
          surface3: Color(0xFF212F45),
          text: Color(0xFFF5F8FF),
          text2: Color(0xFF93A5C0),
          text3: Color(0xFF5A6B85),
          accent: Color(0xFFE8F1FF),
          onAccent: Color(0xFF070B12),
          liveAccent: Color(0xFF69B4FF),
          border: Color(0x188AB4FF),
          borderHi: Color(0x2C8AB4FF),
          glass: Color(0xDF111927),
          danger: Color(0xFFFF5A5F),
          isLight: false,
        );
      case KodaColorPreset.mint:
        return const KodaPalette(
          bg: Color(0xFF070E0B),
          surface: Color(0xFF101B16),
          surface2: Color(0xFF182720),
          surface3: Color(0xFF22362D),
          text: Color(0xFFF3FBF7),
          text2: Color(0xFF8EAE9E),
          text3: Color(0xFF557063),
          accent: Color(0xFFE6FFF2),
          onAccent: Color(0xFF070E0B),
          liveAccent: Color(0xFF54F0B4),
          border: Color(0x186DE8B8),
          borderHi: Color(0x2C6DE8B8),
          glass: Color(0xDF101D17),
          danger: Color(0xFFFF5A5F),
          isLight: false,
        );
      case KodaColorPreset.lavender:
        return const KodaPalette(
          bg: Color(0xFF0C0912),
          surface: Color(0xFF161121),
          surface2: Color(0xFF211A30),
          surface3: Color(0xFF2C2340),
          text: Color(0xFFF8F5FF),
          text2: Color(0xFFA799BF),
          text3: Color(0xFF6D6184),
          accent: Color(0xFFF2EBFF),
          onAccent: Color(0xFF0C0912),
          liveAccent: Color(0xFFC29BFF),
          border: Color(0x18B68CFF),
          borderHi: Color(0x2CB68CFF),
          glass: Color(0xDF171224),
          danger: Color(0xFFFF5A70),
          isLight: false,
        );
      case KodaColorPreset.graphite:
        return const KodaPalette(
          bg: Color(0xFF111215),
          surface: Color(0xFF1B1C21),
          surface2: Color(0xFF25272D),
          surface3: Color(0xFF30333B),
          text: Color(0xFFF4F5F7),
          text2: Color(0xFF9EA2AD),
          text3: Color(0xFF686C77),
          accent: Color(0xFFFFFFFF),
          onAccent: Color(0xFF111215),
          liveAccent: Color(0xFFC8FF2E),
          border: Color(0x16FFFFFF),
          borderHi: Color(0x26FFFFFF),
          glass: Color(0xE01C1D22),
          danger: Color(0xFFFF453A),
          isLight: false,
        );
      case KodaColorPreset.sunset:
        return const KodaPalette(
          bg: Color(0xFF120B09),
          surface: Color(0xFF1E1310),
          surface2: Color(0xFF2B1C17),
          surface3: Color(0xFF392620),
          text: Color(0xFFFFF6F2),
          text2: Color(0xFFBFA096),
          text3: Color(0xFF82665D),
          accent: Color(0xFFFFEFE8),
          onAccent: Color(0xFF120B09),
          liveAccent: Color(0xFFFF9666),
          border: Color(0x18FF9B70),
          borderHi: Color(0x2CFF9B70),
          glass: Color(0xDF201511),
          danger: Color(0xFFFF4D4D),
          isLight: false,
        );
      case KodaColorPreset.track:
        final tint = trackTint ?? const Color(0xFF6E8BFF);
        final bg = Color.lerp(const Color(0xFF070709), tint, 0.09)!;
        final surf = Color.lerp(const Color(0xFF121216), tint, 0.13)!;
        final surf2 = Color.lerp(const Color(0xFF1C1C22), tint, 0.16)!;
        final surf3 = Color.lerp(const Color(0xFF26262E), tint, 0.19)!;
        return KodaPalette(
          bg: bg,
          surface: surf,
          surface2: surf2,
          surface3: surf3,
          text: const Color(0xFFFFFFFF),
          text2: const Color(0xA6EBEBF5),
          text3: const Color(0x60EBEBF5),
          accent: const Color(0xFFFFFFFF),
          onAccent: const Color(0xFF000000),
          liveAccent: Color.lerp(tint, Colors.white, 0.35)!,
          border: Colors.white.withValues(alpha: 0.09),
          borderHi: Colors.white.withValues(alpha: 0.16),
          glass: surf.withValues(alpha: 0.88),
          danger: const Color(0xFFFF453A),
          isLight: false,
        );
    }
  }

  static KodaPalette _lightFor(KodaColorPreset preset, Color? trackTint) {
    Color tint = const Color(0xFF141518);
    Color live = const Color(0xFF3E7D00);
    if (preset == KodaColorPreset.sky) {
      tint = const Color(0xFF3B82F6);
      live = const Color(0xFF2563EB);
    } else if (preset == KodaColorPreset.mint) {
      tint = const Color(0xFF10B981);
      live = const Color(0xFF059669);
    } else if (preset == KodaColorPreset.lavender) {
      tint = const Color(0xFF8B5CF6);
      live = const Color(0xFF7C3AED);
    } else if (preset == KodaColorPreset.sunset) {
      tint = const Color(0xFFF97316);
      live = const Color(0xFFEA580C);
    } else if (preset == KodaColorPreset.track && trackTint != null) {
      tint = trackTint;
      live = trackTint;
    }

    final useTint = preset != KodaColorPreset.amoled &&
        preset != KodaColorPreset.neutral &&
        preset != KodaColorPreset.graphite;

    final bg = useTint ? Color.lerp(const Color(0xFFF5F6F8), tint, 0.055)! : const Color(0xFFF5F6F8);
    final surf = useTint ? Color.lerp(const Color(0xFFFFFFFF), tint, 0.03)! : const Color(0xFFFFFFFF);
    final surf2 = useTint ? Color.lerp(const Color(0xFFEBECEF), tint, 0.07)! : const Color(0xFFEBECEF);
    final surf3 = useTint ? Color.lerp(const Color(0xFFDFE2E8), tint, 0.09)! : const Color(0xFFDFE2E8);

    return KodaPalette(
      bg: bg,
      surface: surf,
      surface2: surf2,
      surface3: surf3,
      text: const Color(0xFF0B0C0E),
      text2: const Color(0xFF63666F),
      text3: const Color(0xFF9195A0),
      accent: const Color(0xFF0B0C0E),
      onAccent: const Color(0xFFFFFFFF),
      liveAccent: live,
      border: const Color(0x140B0C0E),
      borderHi: const Color(0x240B0C0E),
      glass: surf.withValues(alpha: 0.90),
      danger: const Color(0xFFD93025),
      isLight: true,
    );
  }

  static KodaPalette of(BuildContext context) {
    return Theme.of(context).extension<KodaPalette>() ??
        resolve(preset: KodaColorPreset.amoled, isLight: false);
  }

  @override
  KodaPalette copyWith({
    Color? bg,
    Color? surface,
    Color? surface2,
    Color? surface3,
    Color? text,
    Color? text2,
    Color? text3,
    Color? accent,
    Color? onAccent,
    Color? liveAccent,
    Color? border,
    Color? borderHi,
    Color? glass,
    Color? danger,
    bool? isLight,
  }) {
    return KodaPalette(
      bg: bg ?? this.bg,
      surface: surface ?? this.surface,
      surface2: surface2 ?? this.surface2,
      surface3: surface3 ?? this.surface3,
      text: text ?? this.text,
      text2: text2 ?? this.text2,
      text3: text3 ?? this.text3,
      accent: accent ?? this.accent,
      onAccent: onAccent ?? this.onAccent,
      liveAccent: liveAccent ?? this.liveAccent,
      border: border ?? this.border,
      borderHi: borderHi ?? this.borderHi,
      glass: glass ?? this.glass,
      danger: danger ?? this.danger,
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
      text: Color.lerp(text, other.text, t)!,
      text2: Color.lerp(text2, other.text2, t)!,
      text3: Color.lerp(text3, other.text3, t)!,
      accent: Color.lerp(accent, other.accent, t)!,
      onAccent: Color.lerp(onAccent, other.onAccent, t)!,
      liveAccent: Color.lerp(liveAccent, other.liveAccent, t)!,
      border: Color.lerp(border, other.border, t)!,
      borderHi: Color.lerp(borderHi, other.borderHi, t)!,
      glass: Color.lerp(glass, other.glass, t)!,
      danger: Color.lerp(danger, other.danger, t)!,
      isLight: t < 0.5 ? isLight : other.isLight,
    );
  }
}

class KodaType {
  static const String display = 'KodaDisplay';
  static const String mono = 'KodaMono';

  static TextStyle heroDisplay(Color c) => TextStyle(
        fontFamily: display,
        fontSize: 34,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.1,
        height: 1.05,
        color: c,
      );

  static TextStyle screenTitle(Color c) => TextStyle(
        fontFamily: display,
        fontSize: 28,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.7,
        height: 1.12,
        color: c,
      );

  static TextStyle section(Color c) => TextStyle(
        fontFamily: display,
        fontSize: 21,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        height: 1.18,
        color: c,
      );

  static TextStyle title(Color c, {double size = 15.5, FontWeight weight = FontWeight.w600}) =>
      TextStyle(
        fontFamily: display,
        fontSize: size,
        fontWeight: weight,
        letterSpacing: -0.2,
        height: 1.25,
        color: c,
      );

  static TextStyle body(Color c, {double size = 14.5, FontWeight weight = FontWeight.w400}) =>
      TextStyle(
        fontFamily: display,
        fontSize: size,
        fontWeight: weight,
        height: 1.38,
        color: c,
      );

  static TextStyle caption(Color c, {double size = 12.5, FontWeight weight = FontWeight.w500}) =>
      TextStyle(
        fontFamily: display,
        fontSize: size,
        fontWeight: weight,
        height: 1.25,
        color: c,
      );

  static TextStyle tabular(Color c, {double size = 11.5, FontWeight weight = FontWeight.w500, double spacing = 0.1}) =>
      TextStyle(
        fontFamily: mono,
        fontSize: size,
        fontWeight: weight,
        letterSpacing: spacing,
        fontFeatures: const [FontFeature.tabularFigures()],
        color: c,
      );
}

class BannerThemePreset {
  final String id;
  final String name;
  final List<Color> colors;
  const BannerThemePreset(this.id, this.name, this.colors);
}

const List<BannerThemePreset> kBannerThemes = [
  BannerThemePreset('obsidian', 'Обсидиан', [Color(0xFF1C1D22), Color(0xFF070709)]),
  BannerThemePreset('lime', 'Ночной лайм', [Color(0xFF1B2B10), Color(0xFF070907)]),
  BannerThemePreset('indigo', 'Индиго', [Color(0xFF161E38), Color(0xFF070910)]),
  BannerThemePreset('crimson', 'Бордо', [Color(0xFF30131E), Color(0xFF090608)]),
  BannerThemePreset('slate', 'Графит', [Color(0xFF25272E), Color(0xFF0A0B0D)]),
];

BannerThemePreset bannerThemeById(String id) {
  return kBannerThemes.firstWhere((b) => b.id == id, orElse: () => kBannerThemes.first);
}

ThemeData buildKodaTheme(KodaPalette p) {
  return ThemeData(
    useMaterial3: true,
    fontFamily: KodaType.display,
    brightness: p.isLight ? Brightness.light : Brightness.dark,
    scaffoldBackgroundColor: p.bg,
    extensions: [p],
    colorScheme: p.isLight
        ? ColorScheme.light(
            primary: p.accent,
            onPrimary: p.onAccent,
            secondary: p.liveAccent,
            surface: p.surface,
            onSurface: p.text,
            error: p.danger,
          )
        : ColorScheme.dark(
            primary: p.accent,
            onPrimary: p.onAccent,
            secondary: p.liveAccent,
            surface: p.surface,
            onSurface: p.text,
            error: p.danger,
          ),
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      foregroundColor: p.text,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    splashFactory: NoSplash.splashFactory,
    highlightColor: Colors.transparent,
  );
}

String formatDurationSec(int seconds) {
  final s = seconds < 0 ? 0 : seconds;
  final m = s ~/ 60;
  final r = s % 60;
  return '$m:${r < 10 ? '0' : ''}$r';
}

String formatFansRu(int fans) {
  if (fans <= 0) return 'Исполнитель';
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
