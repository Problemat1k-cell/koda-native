import 'package:flutter/material.dart';

/// Signature KODA electric lime directly sampled from the official KODA emblem (#C5FB06)
const Color kKodaLime = Color(0xFFC5FB06);

enum KodaAccentPreset {
  mono('mono', 'Монохром', Color(0xFFFFFFFF)),
  adaptive('adaptive', 'Адаптивный', Color(0xFF9E8CFF)),
  ice('ice', 'Лёд', Color(0xFF7CC4FF)),
  violet('violet', 'Фиолетовый', Color(0xFFA78BFA)),
  crimson('crimson', 'Багровый', Color(0xFFFF4D6D)),
  rose('rose', 'Розовый', Color(0xFFFF7EB6)),
  gold('gold', 'Золото', Color(0xFFF3C669)),
  mint('mint', 'Мята', Color(0xFF34D399)),
  sunset('sunset', 'Закат', Color(0xFFFF8854)),
  lime('lime', 'Лайм KODA', Color(0xFFC5FB06)),
  custom('custom', 'Свой цвет', Color(0xFF60A5FA));

  final String id;
  final String label;
  final Color swatch;
  const KodaAccentPreset(this.id, this.label, this.swatch);

  static KodaAccentPreset fromId(String id) {
    return KodaAccentPreset.values.firstWhere(
      (e) => e.id == id,
      orElse: () => KodaAccentPreset.mono,
    );
  }
}

enum KodaColorPreset {
  track('track', 'Трек'),
  obsidian('obsidian', 'Нейтральная'),
  amoled('amoled', 'AMOLED'),
  sky('sky', 'Небо'),
  mint('mint', 'Мята'),
  lavender('lavender', 'Лаванда'),
  floral('floral', 'Цветочная'),
  sand('sand', 'Песочная'),
  aqua('aqua', 'Аква'),
  sunset('sunset', 'Закат'),
  graphite('graphite', 'Графит');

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
  final Color lime;
  final Color border;
  final Color borderHi;
  final Color glass;
  final Color danger;
  final bool isLight;

  Color get onLime => lime.computeLuminance() > 0.45 ? Colors.black : Colors.white;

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
    required this.lime,
    required this.border,
    required this.borderHi,
    required this.glass,
    required this.danger,
    required this.isLight,
  });

  static Color? parseHexColor(String hex) {
    final clean = hex.trim().replaceFirst('#', '');
    if (clean.length == 6) {
      final parsed = int.tryParse('FF$clean', radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return null;
  }

  static Color resolveAccentColor({
    required String accentColorId,
    required String customAccentHex,
    required bool isLight,
    required Color fallbackColor,
    Color? trackTint,
  }) {
    switch (accentColorId) {
      case 'mono':
        return isLight ? const Color(0xFF0B0C0E) : const Color(0xFFFFFFFF);
      case 'adaptive':
        final base = trackTint ?? const Color(0xFF9E8CFF);
        final hsl = HSLColor.fromColor(base);
        if (isLight) {
          return hsl.withSaturation(hsl.saturation.clamp(0.45, 0.85)).withLightness(hsl.lightness.clamp(0.32, 0.48)).toColor();
        }
        return hsl.withSaturation(hsl.saturation.clamp(0.42, 0.88)).withLightness(hsl.lightness.clamp(0.62, 0.80)).toColor();
      case 'ice':
        return isLight ? const Color(0xFF2563EB) : const Color(0xFF7CC4FF);
      case 'violet':
        return isLight ? const Color(0xFF7C3AED) : const Color(0xFFA78BFA);
      case 'crimson':
        return isLight ? const Color(0xFFE11D48) : const Color(0xFFFF4D6D);
      case 'rose':
        return isLight ? const Color(0xFFDB2777) : const Color(0xFFFF7EB6);
      case 'gold':
        return isLight ? const Color(0xFFB45309) : const Color(0xFFF3C669);
      case 'mint':
        return isLight ? const Color(0xFF059669) : const Color(0xFF34D399);
      case 'sunset':
        return isLight ? const Color(0xFFEA580C) : const Color(0xFFFF8854);
      case 'lime':
        return isLight ? const Color(0xFF4B8E00) : kKodaLime;
      case 'custom':
        final c = parseHexColor(customAccentHex);
        if (c != null) return c;
        return fallbackColor;
      default:
        return isLight ? const Color(0xFF0B0C0E) : const Color(0xFFFFFFFF);
    }
  }

  static KodaPalette resolve({
    required KodaColorPreset preset,
    required bool isLight,
    Color? trackTint,
    String accentColorId = 'mono',
    String customAccentHex = '#FFFFFF',
  }) {
    final base = isLight ? _lightFor(preset, trackTint) : _darkFor(preset, trackTint);
    // If user chose a specific tinted theme AND left accent on 'mono' or changed accent,
    // accentColorId ALWAYS wins so user has 100% control (zero forced neon lime!).
    final resolvedAccent = resolveAccentColor(
      accentColorId: accentColorId,
      customAccentHex: customAccentHex,
      isLight: isLight,
      fallbackColor: base.lime,
      trackTint: trackTint,
    );
    return base.copyWith(lime: resolvedAccent);
  }

  static KodaPalette _darkFor(KodaColorPreset preset, Color? trackTint) {
    switch (preset) {
      case KodaColorPreset.amoled:
        return const KodaPalette(
          bg: Color(0xFF000000),
          surface: Color(0xFF0E0F11),
          surface2: Color(0xFF17181C),
          surface3: Color(0xFF222429),
          text: Color(0xFFFFFFFF),
          text2: Color(0xA6EBEBF5),
          text3: Color(0x5EEBEBF5),
          accent: Color(0xFFFFFFFF),
          onAccent: Color(0xFF000000),
          lime: kKodaLime,
          border: Color(0x14FFFFFF),
          borderHi: Color(0x26FFFFFF),
          glass: Color(0xE00E0F12),
          danger: Color(0xFFFF453A),
          isLight: false,
        );
      case KodaColorPreset.obsidian:
        return const KodaPalette(
          bg: Color(0xFF090A0D),
          surface: Color(0xFF13151A),
          surface2: Color(0xFF1C1F26),
          surface3: Color(0xFF272B34),
          text: Color(0xFFF7F8FA),
          text2: Color(0xFF9EA3B0),
          text3: Color(0xFF626774),
          accent: Color(0xFFFFFFFF),
          onAccent: Color(0xFF090A0D),
          lime: kKodaLime,
          border: Color(0x16FFFFFF),
          borderHi: Color(0x28FFFFFF),
          glass: Color(0xE213151B),
          danger: Color(0xFFFF453A),
          isLight: false,
        );
      case KodaColorPreset.sky:
        return const KodaPalette(
          bg: Color(0xFF060A11),
          surface: Color(0xFF0F1622),
          surface2: Color(0xFF172132),
          surface3: Color(0xFF212E45),
          text: Color(0xFFF5F8FF),
          text2: Color(0xFF93A5C0),
          text3: Color(0xFF5A6B85),
          accent: Color(0xFFEAF2FF),
          onAccent: Color(0xFF060A11),
          lime: Color(0xFF68B5FF),
          border: Color(0x1A8AB4FF),
          borderHi: Color(0x2E8AB4FF),
          glass: Color(0xE0101826),
          danger: Color(0xFFFF5A5F),
          isLight: false,
        );
      case KodaColorPreset.mint:
        return const KodaPalette(
          bg: Color(0xFF060D0A),
          surface: Color(0xFF0F1A15),
          surface2: Color(0xFF17261F),
          surface3: Color(0xFF21352C),
          text: Color(0xFFF3FBF7),
          text2: Color(0xFF8EAE9E),
          text3: Color(0xFF557063),
          accent: Color(0xFFE8FFF3),
          onAccent: Color(0xFF060D0A),
          lime: Color(0xFF52F2B5),
          border: Color(0x1A6DE8B8),
          borderHi: Color(0x2E6DE8B8),
          glass: Color(0xE00F1C16),
          danger: Color(0xFFFF5A5F),
          isLight: false,
        );
      case KodaColorPreset.lavender:
        return const KodaPalette(
          bg: Color(0xFF0B0812),
          surface: Color(0xFF151020),
          surface2: Color(0xFF20192F),
          surface3: Color(0xFF2B223E),
          text: Color(0xFFF8F5FF),
          text2: Color(0xFFA799BF),
          text3: Color(0xFF6D6184),
          accent: Color(0xFFF3ECFF),
          onAccent: Color(0xFF0B0812),
          lime: Color(0xFFC49CFF),
          border: Color(0x1AB68CFF),
          borderHi: Color(0x2EB68CFF),
          glass: Color(0xE0161123),
          danger: Color(0xFFFF5A70),
          isLight: false,
        );
      case KodaColorPreset.graphite:
        return const KodaPalette(
          bg: Color(0xFF111216),
          surface: Color(0xFF1A1C21),
          surface2: Color(0xFF24272E),
          surface3: Color(0xFF2F333C),
          text: Color(0xFFF4F5F7),
          text2: Color(0xFF9EA2AD),
          text3: Color(0xFF686C77),
          accent: Color(0xFFFFFFFF),
          onAccent: Color(0xFF111216),
          lime: kKodaLime,
          border: Color(0x16FFFFFF),
          borderHi: Color(0x28FFFFFF),
          glass: Color(0xE21B1D22),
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
          lime: Color(0xFFFF9666),
          border: Color(0x1AFF9B70),
          borderHi: Color(0x2EFF9B70),
          glass: Color(0xE0201410),
          danger: Color(0xFFFF4D4D),
          isLight: false,
        );
      case KodaColorPreset.floral:
        return const KodaPalette(
          bg: Color(0xFF120A10),
          surface: Color(0xFF1E121B),
          surface2: Color(0xFF2B1A26),
          surface3: Color(0xFF392433),
          text: Color(0xFFFFF4FA),
          text2: Color(0xFFC29DB5),
          text3: Color(0xFF836278),
          accent: Color(0xFFFFECF6),
          onAccent: Color(0xFF120A10),
          lime: Color(0xFFFF7EB6),
          border: Color(0x1AFF8EC1),
          borderHi: Color(0x2EFF8EC1),
          glass: Color(0xE021131D),
          danger: Color(0xFFFF4D4D),
          isLight: false,
        );
      case KodaColorPreset.sand:
        return const KodaPalette(
          bg: Color(0xFF110F0B),
          surface: Color(0xFF1C1912),
          surface2: Color(0xFF282319),
          surface3: Color(0xFF363022),
          text: Color(0xFFFCF8EE),
          text2: Color(0xFFBEB59F),
          text3: Color(0xFF807864),
          accent: Color(0xFFF9F1DE),
          onAccent: Color(0xFF110F0B),
          lime: Color(0xFFE9C46A),
          border: Color(0x1AE9C46A),
          borderHi: Color(0x2EE9C46A),
          glass: Color(0xE01F1B13),
          danger: Color(0xFFFF4D4D),
          isLight: false,
        );
      case KodaColorPreset.aqua:
        return const KodaPalette(
          bg: Color(0xFF071113),
          surface: Color(0xFF0E1D21),
          surface2: Color(0xFF162B30),
          surface3: Color(0xFF203A40),
          text: Color(0xFFF0FCFF),
          text2: Color(0xFF94BBC4),
          text3: Color(0xFF5A7F88),
          accent: Color(0xFFE6FAFF),
          onAccent: Color(0xFF071113),
          lime: Color(0xFF3CE3F0),
          border: Color(0x1A52E8F5),
          borderHi: Color(0x2E52E8F5),
          glass: Color(0xE0102126),
          danger: Color(0xFFFF4D4D),
          isLight: false,
        );
      case KodaColorPreset.track:
        final tint = trackTint ?? const Color(0xFF6E8BFF);
        final bg = Color.lerp(const Color(0xFF050608), tint, 0.10)!;
        final surf = Color.lerp(const Color(0xFF101116), tint, 0.14)!;
        final surf2 = Color.lerp(const Color(0xFF1A1C22), tint, 0.17)!;
        final surf3 = Color.lerp(const Color(0xFF242730), tint, 0.20)!;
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
          lime: Color.lerp(tint, kKodaLime, 0.35)!,
          border: Colors.white.withValues(alpha: 0.10),
          borderHi: Colors.white.withValues(alpha: 0.18),
          glass: surf.withValues(alpha: 0.88),
          danger: const Color(0xFFFF453A),
          isLight: false,
        );
    }
  }

  static KodaPalette _lightFor(KodaColorPreset preset, Color? trackTint) {
    Color tint = const Color(0xFF121316);
    Color live = const Color(0xFF4B8E00);
    if (preset == KodaColorPreset.sky) {
      tint = const Color(0xFF3B82F6);
      live = const Color(0xFF2563EB);
    } else if (preset == KodaColorPreset.mint) {
      tint = const Color(0xFF10B981);
      live = const Color(0xFF059669);
    } else if (preset == KodaColorPreset.lavender) {
      tint = const Color(0xFF8B5CF6);
      live = const Color(0xFF7C3AED);
    } else if (preset == KodaColorPreset.floral) {
      tint = const Color(0xFFEC4899);
      live = const Color(0xFFDB2777);
    } else if (preset == KodaColorPreset.sand) {
      tint = const Color(0xFFD97706);
      live = const Color(0xFFB45309);
    } else if (preset == KodaColorPreset.aqua) {
      tint = const Color(0xFF06B6D4);
      live = const Color(0xFF0891B2);
    } else if (preset == KodaColorPreset.sunset) {
      tint = const Color(0xFFF97316);
      live = const Color(0xFFEA580C);
    } else if (preset == KodaColorPreset.track && trackTint != null) {
      tint = trackTint;
      live = trackTint;
    }

    final useTint = preset != KodaColorPreset.amoled &&
        preset != KodaColorPreset.obsidian &&
        preset != KodaColorPreset.graphite;

    final bg = useTint ? Color.lerp(const Color(0xFFF5F6F8), tint, 0.05)! : const Color(0xFFF5F6F8);
    final surf = useTint ? Color.lerp(const Color(0xFFFFFFFF), tint, 0.03)! : const Color(0xFFFFFFFF);
    final surf2 = useTint ? Color.lerp(const Color(0xFFECEEF2), tint, 0.07)! : const Color(0xFFECEEF2);
    final surf3 = useTint ? Color.lerp(const Color(0xFFE0E3EA), tint, 0.09)! : const Color(0xFFE0E3EA);

    return KodaPalette(
      bg: bg,
      surface: surf,
      surface2: surf2,
      surface3: surf3,
      text: const Color(0xFF0B0C0E),
      text2: const Color(0xFF60646E),
      text3: const Color(0xFF9095A0),
      accent: const Color(0xFF0B0C0E),
      onAccent: const Color(0xFFFFFFFF),
      lime: live,
      border: const Color(0x140B0C0E),
      borderHi: const Color(0x260B0C0E),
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
    Color? lime,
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
      lime: lime ?? this.lime,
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
      lime: Color.lerp(lime, other.lime, t)!,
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
  static String? activeFontFamily = 'KodaDisplay';

  static TextStyle heroDisplay(Color c) => TextStyle(
        fontFamily: activeFontFamily,
        fontSize: 32,
        fontWeight: FontWeight.w800,
        letterSpacing: -1.0,
        height: 1.06,
        color: c,
      );

  static TextStyle screenTitle(Color c) => TextStyle(
        fontFamily: activeFontFamily,
        fontSize: 27,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.65,
        height: 1.12,
        color: c,
      );

  static TextStyle section(Color c) => TextStyle(
        fontFamily: activeFontFamily,
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.35,
        height: 1.18,
        color: c,
      );

  static TextStyle title(Color c, {double size = 15.5, FontWeight weight = FontWeight.w600}) =>
      TextStyle(
        fontFamily: activeFontFamily,
        fontSize: size,
        fontWeight: weight,
        letterSpacing: -0.2,
        height: 1.24,
        color: c,
      );

  static TextStyle body(Color c, {double size = 14.5, FontWeight weight = FontWeight.w400}) =>
      TextStyle(
        fontFamily: activeFontFamily,
        fontSize: size,
        fontWeight: weight,
        height: 1.38,
        color: c,
      );

  static TextStyle caption(Color c, {double size = 12.5, FontWeight weight = FontWeight.w500}) =>
      TextStyle(
        fontFamily: activeFontFamily,
        fontSize: size,
        fontWeight: weight,
        height: 1.24,
        color: c,
      );

  static TextStyle monoStyle(Color c, {double size = 11.5, FontWeight weight = FontWeight.w500, double spacing = 0.2}) =>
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
  BannerThemePreset('obsidian', 'Обсидиан', [Color(0xFF1B1D24), Color(0xFF060709)]),
  BannerThemePreset('lime', 'Кислотный лайм', [Color(0xFF1E2D0B), Color(0xFF070907)]),
  BannerThemePreset('indigo', 'Индиго', [Color(0xFF151D38), Color(0xFF070910)]),
  BannerThemePreset('crimson', 'Бордо', [Color(0xFF30131E), Color(0xFF090608)]),
  BannerThemePreset('slate', 'Графит', [Color(0xFF252830), Color(0xFF0A0B0D)]),
];

BannerThemePreset bannerThemeById(String id) =>
    kBannerThemes.firstWhere((b) => b.id == id, orElse: () => kBannerThemes.first);

ThemeData buildKodaTheme(KodaPalette p, {String? fontFamily}) {
  return ThemeData(
    useMaterial3: true,
    fontFamily: fontFamily,
    brightness: p.isLight ? Brightness.light : Brightness.dark,
    scaffoldBackgroundColor: p.bg,
    extensions: [p],
    colorScheme: p.isLight
        ? ColorScheme.light(
            primary: p.accent,
            onPrimary: p.onAccent,
            secondary: p.lime,
            surface: p.surface,
            onSurface: p.text,
            error: p.danger,
          )
        : ColorScheme.dark(
            primary: p.accent,
            onPrimary: p.onAccent,
            secondary: p.lime,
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
