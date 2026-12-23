import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../data/models/koda_models.dart';

/// Shared styling utilities for KODA v5.3 Profile Customization:
/// - 8 Profile Accent Color Swatches
/// - 6 Nickname Fonts
/// - 7 Nickname Effects
/// - 4 Header Layouts
class KodaProfileStyle {
  static const List<(String hex, String label, Color? swatch)> accentSwatches = [
    ('', 'Авто', null),
    ('#C5FB06', 'Лайм', Color(0xFFC5FB06)),
    ('#A78BFA', 'Лаванда', Color(0xFFA78BFA)),
    ('#38BDF8', 'Небо', Color(0xFF38BDF8)),
    ('#34D399', 'Мята', Color(0xFF34D399)),
    ('#FF7EB6', 'Роза', Color(0xFFFF7EB6)),
    ('#FBBF24', 'Золото', Color(0xFFFBBF24)),
    ('#FF6B4A', 'Закат', Color(0xFFFF6B4A)),
  ];

  static const List<(String id, String label)> headerStyles = [
    ('avatar', 'С аватаром'),
    ('large', 'Большой'),
    ('banner', 'На баннере'),
    ('centered', 'По центру'),
  ];

  static const List<(String id, String label)> nickFonts = [
    ('default', 'Обычный'),
    ('mono', 'Моно'),
    ('italic', 'Курсив'),
    ('wide', 'Широкий'),
    ('thin', 'Тонкий'),
    ('heavy', 'Жирный'),
  ];

  static const List<(String id, String label)> nickEffects = [
    ('none', 'Обычный'),
    ('shimmer', 'Перелив'),
    ('neon', 'Неон'),
    ('lime', 'Акцент'),
    ('highlight', 'Выделение'),
    ('3d', '3D'),
    ('retro', 'Ретро'),
  ];

  static Color resolveAccent(KodaPalette p, String hex) {
    final clean = hex.trim().replaceFirst('#', '');
    if (clean.length == 6) {
      final parsed = int.tryParse('FF$clean', radix: 16);
      if (parsed != null) return Color(parsed);
    }
    return p.lime;
  }

  static TextStyle buildNickBaseStyle(
    KodaPalette p, {
    required String nickFont,
    double fontSize = 25,
    Color? colorOverride,
  }) {
    final col = colorOverride ?? p.text;
    return switch (nickFont) {
      'mono' => TextStyle(
          fontFamily: KodaType.mono,
          fontSize: fontSize - 2,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          height: 1.12,
          color: col,
        ),
      'italic' => TextStyle(
          fontFamily: KodaType.activeFontFamily,
          fontSize: fontSize,
          fontWeight: FontWeight.w700,
          fontStyle: FontStyle.italic,
          letterSpacing: -0.3,
          height: 1.12,
          color: col,
        ),
      'wide' => TextStyle(
          fontFamily: KodaType.activeFontFamily,
          fontSize: fontSize - 2.5,
          fontWeight: FontWeight.w700,
          letterSpacing: 2.4,
          height: 1.14,
          color: col,
        ),
      'thin' => TextStyle(
          fontFamily: KodaType.activeFontFamily,
          fontSize: fontSize + 1,
          fontWeight: FontWeight.w400,
          letterSpacing: 0.6,
          height: 1.12,
          color: col,
        ),
      'heavy' => TextStyle(
          fontFamily: KodaType.activeFontFamily,
          fontSize: fontSize + 1.5,
          fontWeight: FontWeight.w900,
          letterSpacing: -1.0,
          height: 1.08,
          color: col,
        ),
      _ => KodaType.screenTitle(col).copyWith(fontSize: fontSize),
    };
  }

  static Widget buildStyledNick(
    KodaPalette p, {
    required String displayName,
    required String nickFont,
    required String nickEffect,
    required String profileAccentHex,
    double fontSize = 25,
    TextAlign textAlign = TextAlign.left,
    Color? baseColorOverride,
  }) {
    final accent = resolveAccent(p, profileAccentHex);
    final base = buildNickBaseStyle(
      p,
      nickFont: nickFont,
      fontSize: fontSize,
      colorOverride: baseColorOverride,
    );

    switch (nickEffect) {
      case 'lime':
        return Text(
          displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: textAlign,
          style: base.copyWith(color: accent),
        );
      case 'neon':
        return Text(
          displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: textAlign,
          style: base.copyWith(
            color: accent,
            shadows: [
              Shadow(color: accent.withValues(alpha: 0.72), blurRadius: 12),
              Shadow(color: accent.withValues(alpha: 0.38), blurRadius: 24),
            ],
          ),
        );
      case 'shimmer':
        return ShaderMask(
          shaderCallback: (rect) => LinearGradient(
            colors: [baseColorOverride ?? p.text, accent, const Color(0xFF7B9BFF)],
          ).createShader(rect),
          child: Text(
            displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: textAlign,
            style: base.copyWith(color: Colors.white),
          ),
        );
      case 'highlight':
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.22),
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: accent.withValues(alpha: 0.50), width: 0.9),
          ),
          child: Text(
            displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: textAlign,
            style: base.copyWith(color: baseColorOverride ?? p.text),
          ),
        );
      case '3d':
        return Text(
          displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: textAlign,
          style: base.copyWith(
            shadows: [
              Shadow(color: accent.withValues(alpha: 0.85), offset: const Offset(1.5, 1.5)),
              Shadow(color: accent.withValues(alpha: 0.45), offset: const Offset(3.0, 3.0)),
              Shadow(color: Colors.black.withValues(alpha: 0.65), offset: const Offset(4.5, 4.5), blurRadius: 4),
            ],
          ),
        );
      case 'retro':
        return ShaderMask(
          shaderCallback: (rect) => const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFE066), Color(0xFFFF7A59), Color(0xFFFF4D8D)],
          ).createShader(rect),
          child: Text(
            displayName,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            textAlign: textAlign,
            style: base.copyWith(
              color: Colors.white,
              shadows: [
                Shadow(color: const Color(0xFFFF4D8D).withValues(alpha: 0.45), offset: const Offset(0, 2), blurRadius: 10),
              ],
            ),
          ),
        );
      default:
        return Text(
          displayName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: textAlign,
          style: base,
        );
    }
  }

  static String showcaseTypeLabel(String type) => switch (type) {
        'playlist' => 'Плейлист',
        'album' => 'Альбом',
        _ => 'Артист',
      };
}
