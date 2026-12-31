import 'dart:io';
import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../state/koda_store.dart';

/// Shared flagship scaffold for every KODA v5.4 Settings sub-menu screen:
/// - Floating frosted-glass circular Back button (`<`) + wide frosted-glass Title pill
/// - Smooth scroll content passing beneath translucent top scrim
class KodaSettingsSubPage extends StatelessWidget {
  final String title;
  final KodaStore store;
  final List<Widget> Function(BuildContext context, KodaPalette p) bodyBuilder;
  final Widget? trailingAction;

  const KodaSettingsSubPage({
    super.key,
    required this.title,
    required this.store,
    required this.bodyBuilder,
    this.trailingAction,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final p = KodaPalette.of(context);
        final topPad = MediaQuery.of(context).padding.top;
        final headerTotalH = topPad + 64.0;
        final glassBlur = Platform.isAndroid
            ? (store.settings.glassTier == 'ultra' ? store.settings.effectiveGlassBlur.clamp(0.0, 8.0) : 0.0)
            : store.settings.effectiveGlassBlur.clamp(0.0, 24.0);
        final pillBg = (p.isLight ? Colors.white : const Color(0xFF16171C))
            .withValues(alpha: store.settings.glassEnabled ? 0.78 : 0.96);
        final rim = (p.isLight ? Colors.black : Colors.white)
            .withValues(alpha: p.isLight ? 0.09 : 0.12);

        Widget glassWrap({required BorderRadius radius, required Widget child}) {
          if (glassBlur <= 0.5) return child;
          return ClipRRect(
            borderRadius: radius,
            child: BackdropFilter(
              filter: ImageFilter.blur(sigmaX: glassBlur, sigmaY: glassBlur),
              child: child,
            ),
          );
        }

        return Scaffold(
          backgroundColor: p.bg,
          body: Stack(
            children: [
              ListView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(18, headerTotalH + 6, 18, 60),
                children: bodyBuilder(context, p),
              ),

              // Top gradient scrim so scrolled content dissolves softly behind capsule header
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: headerTotalH + 14,
                child: IgnorePointer(
                  child: Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          p.bg,
                          p.bg.withValues(alpha: 0.85),
                          p.bg.withValues(alpha: 0.0),
                        ],
                        stops: const [0.0, 0.58, 1.0],
                      ),
                    ),
                  ),
                ),
              ),

              // Floating Liquid-Glass Header (`[<]` + `[   Title   ]`)
              Positioned(
                top: topPad + 8,
                left: 16,
                right: 16,
                child: Row(
                  children: [
                    KodaTapScale(
                      scale: 0.88,
                      onTap: () => Navigator.of(context).pop(),
                      child: glassWrap(
                        radius: BorderRadius.circular(999),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: pillBg,
                            shape: BoxShape.circle,
                            border: Border.all(color: rim, width: 0.85),
                          ),
                          child: Center(
                            child: KodaVectorIcon(KodaIcon.chevronLeft, size: 20, color: p.text),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: glassWrap(
                        radius: BorderRadius.circular(999),
                        child: Container(
                          height: 44,
                          padding: const EdgeInsets.symmetric(horizontal: 18),
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: pillBg,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: rim, width: 0.85),
                          ),
                          child: Text(
                            title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KodaType.title(p.text, size: 16.5, weight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ),
                    if (trailingAction != null) ...[
                      const SizedBox(width: 10),
                      trailingAction!,
                    ],
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// Clean modern section header matching Dotify / iOS Settings clarity
class KodaSettingsGroupLabel extends StatelessWidget {
  final String text;
  final Widget? trailing;
  const KodaSettingsGroupLabel(this.text, {super.key, this.trailing});

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 20, 4, 9),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: KodaType.caption(p.text2, size: 13.5, weight: FontWeight.w600),
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

/// Sleek tinted glass icon badge so EVERY setting row has its own unmistakable visual anchor.
class KodaSettingsIconBadge extends StatelessWidget {
  final KodaIcon icon;
  final Color color;
  final double size;

  const KodaSettingsIconBadge({
    super.key,
    required this.icon,
    required this.color,
    this.size = 32,
  });

  static (KodaIcon, Color) resolveFor(String title, {KodaIcon? explicitIcon, Color? explicitColor, required Color fallbackAccent}) {
    final t = title.toLowerCase();
    KodaIcon ic = explicitIcon ?? KodaIcon.settings;
    Color col = explicitColor ?? fallbackAccent;

    if (explicitIcon == null || explicitColor == null) {
      final (autoIc, autoCol) = _semanticLookup(t, fallbackAccent);
      ic = explicitIcon ?? autoIc;
      col = explicitColor ?? autoCol;
    }
    return (ic, col);
  }

  static (KodaIcon, Color) _semanticLookup(String t, Color fallbackAccent) {
    if (t.contains('приват') || t.contains('инкогнит') || t.contains('видим') || t.contains('цензур') || t.contains('антиблюр')) {
      return (KodaIcon.shield, const Color(0xFF38BDF8));
    }
    if (t.contains('вкус') || t.contains('матриц') || t.contains('dot') || t.contains('стикер') || t.contains('анимац')) {
      return (KodaIcon.sparkles, const Color(0xFFA78BFA));
    }
    if (t.contains('статист') || t.contains('итог') || t.contains('чарт')) {
      return (KodaIcon.chartBar, const Color(0xFFC5FB06));
    }
    if (t.contains('сообщ') || t.contains('чат') || t.contains('друз') || t.contains('jam') || t.contains('совмест')) {
      return (KodaIcon.users, const Color(0xFFFF4D8D));
    }
    if (t.contains('аудио') || t.contains('звук') || t.contains('качеств') || t.contains('громк') || t.contains('нормал') || t.contains('фокус')) {
      return (KodaIcon.headphones, const Color(0xFF10B981));
    }
    if (t.contains('эквалайз') || t.contains('кроссфейд') || t.contains('гаплесс') || t.contains('плавн') || t.contains('интенсив') || t.contains('прозрач')) {
      return (KodaIcon.sliders, const Color(0xFF2DD4BF));
    }
    if (t.contains('кэш') || t.contains('скач') || t.contains('офлайн') || t.contains('лимит') || t.contains('импорт') || t.contains('перенос')) {
      return (KodaIcon.download, const Color(0xFFF59E0B));
    }
    if (t.contains('wi-fi') || t.contains('вайфай')) {
      return (KodaIcon.proxy, const Color(0xFF34D399));
    }
    if (t.contains('сеть') || t.contains('прокси') || t.contains('vless') || t.contains('шлюз') || t.contains('домен') || t.contains('soundcloud')) {
      return (KodaIcon.proxy, const Color(0xFF0EA5E9));
    }
    if (t.contains('обновл') || t.contains('сброс') || t.contains('повтор') || t.contains('восстан')) {
      return (KodaIcon.refresh, const Color(0xFF84CC16));
    }
    if (t.contains('вид') || t.contains('цвет') || t.contains('тем') || t.contains('акцент') || t.contains('палитр') || t.contains('обои') || t.contains('фон')) {
      return (KodaIcon.palette, const Color(0xFFFB7185));
    }
    if (t.contains('главн') || t.contains('блок') || t.contains('раздел')) {
      return (KodaIcon.home, const Color(0xFF6366F1));
    }
    if (t.contains('плеер') || t.contains('обложк') || t.contains('винил') || t.contains('скругл')) {
      return (KodaIcon.vinyl, const Color(0xFFFF7A2F));
    }
    if (t.contains('текст') || t.contains('шрифт') || t.contains('строк') || t.contains('заголов') || t.contains('выравн') || t.contains('цитат')) {
      return (KodaIcon.lyrics, const Color(0xFFC084FC));
    }
    if (t.contains('мини') || t.contains('панель') || t.contains('док') || t.contains('стекл') || t.contains('размыт')) {
      return (KodaIcon.layers, const Color(0xFF14B8A6));
    }
    if (t.contains('жест') || t.contains('свайп') || t.contains('тап')) {
      return (KodaIcon.gesture, const Color(0xFFFBBF24));
    }
    if (t.contains('кастом') || t.contains('фото') || t.contains('медиа')) {
      return (KodaIcon.customize, const Color(0xFFE879F9));
    }
    if (t.contains('очеред') || t.contains('плейлист') || t.contains('список')) {
      return (KodaIcon.queue, const Color(0xFF60A5FA));
    }
    if (t.contains('ползун') || t.contains('волн') || t.contains('перемот')) {
      return (KodaIcon.wave, const Color(0xFFC5FB06));
    }
    if (t.contains('вибр') || t.contains('отклик') || t.contains('авто')) {
      return (KodaIcon.bolt, const Color(0xFFFACC15));
    }
    if (t.contains('таймер') || t.contains('время') || t.contains('час') || t.contains('сон')) {
      return (KodaIcon.clock, const Color(0xFF818CF8));
    }
    if (t.contains('лайк') || t.contains('любим') || t.contains('сердц')) {
      return (KodaIcon.heartFilled, const Color(0xFFFF4D6D));
    }
    if (t.contains('удал') || t.contains('очист')) {
      return (KodaIcon.trash, const Color(0xFFEF4444));
    }
    return (KodaIcon.settings, fallbackAccent);
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withValues(alpha: p.isLight ? 0.22 : 0.24),
            color.withValues(alpha: p.isLight ? 0.10 : 0.10),
          ],
        ),
        borderRadius: BorderRadius.circular(size * 0.30),
        border: Border.all(color: color.withValues(alpha: p.isLight ? 0.36 : 0.38), width: 0.85),
      ),
      child: Center(
        child: KodaVectorIcon(icon, size: size * 0.54, color: color, strokeWidth: 2.0),
      ),
    );
  }
}

/// Settings menu row — ALWAYS shows a distinct colored icon badge so settings never blend together!
class KodaSettingsMenuTile extends StatelessWidget {
  final KodaIcon? icon;
  final Color? iconColor;
  final Widget? leading;
  final String title;
  final String? valueText;
  final String? subtitle;
  final Widget? trailing;
  final VoidCallback onTap;

  const KodaSettingsMenuTile({
    super.key,
    this.icon,
    this.iconColor,
    this.leading,
    required this.title,
    this.valueText,
    this.subtitle,
    this.trailing,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final (resolvedIcon, resolvedColor) = KodaSettingsIconBadge.resolveFor(
      title,
      explicitIcon: icon,
      explicitColor: iconColor,
      fallbackAccent: p.lime,
    );
    return KodaTapScale(
      scale: 0.985,
      onTap: onTap,
      child: Padding(
        padding: EdgeInsets.symmetric(
          vertical: (subtitle != null && subtitle!.isNotEmpty) ? 11.0 : 12.0,
          horizontal: 14,
        ),
        child: Row(
          children: [
            if (leading != null) ...[
              leading!,
              const SizedBox(width: 12),
            ] else ...[
              KodaSettingsIconBadge(icon: resolvedIcon, color: resolvedColor, size: 32),
              const SizedBox(width: 12),
            ],
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KodaType.title(p.text, size: 15.5, weight: FontWeight.w500),
                  ),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      subtitle!,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: KodaType.caption(p.text3, size: 12),
                    ),
                  ],
                ],
              ),
            ),
            if (trailing != null) ...[
              const SizedBox(width: 10),
              trailing!,
            ] else ...[
              if (valueText != null && valueText!.isNotEmpty) ...[
                const SizedBox(width: 8),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 132),
                  child: Text(
                    valueText!,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.right,
                    style: KodaType.caption(p.text3, size: 13.5, weight: FontWeight.w500),
                  ),
                ),
              ],
              const SizedBox(width: 6),
              KodaVectorIcon(KodaIcon.chevronRight, size: 15, color: p.text3.withValues(alpha: 0.72)),
            ],
          ],
        ),
      ),
    );
  }
}

/// Option data for sleek modal option sheets
class KodaSheetOption {
  final String id;
  final String title;
  final String? subtitle;
  final KodaIcon? icon;
  final Widget? preview;

  const KodaSheetOption({
    required this.id,
    required this.title,
    this.subtitle,
    this.icon,
    this.preview,
  });
}

/// Sleek Dotify-style option picker bottom sheet with checkmarks & optional visual previews
Future<void> showKodaOptionSheet({
  required BuildContext context,
  String? title,
  required List<KodaSheetOption> options,
  required String selectedId,
  required ValueChanged<String> onSelect,
  VoidCallback? onHaptic,
}) {
  final p = KodaPalette.of(context);
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (ctx) {
      return Container(
        decoration: BoxDecoration(
          color: p.surface,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border(top: BorderSide(color: p.borderHi, width: 0.85)),
        ),
        padding: EdgeInsets.fromLTRB(18, 10, 18, 18 + MediaQuery.of(ctx).padding.bottom),
        child: SafeArea(
          top: false,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(
                child: Container(
                  width: 38,
                  height: 4,
                  decoration: BoxDecoration(
                    color: p.text3.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ),
              if (title != null && title.isNotEmpty) ...[
                const SizedBox(height: 14),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Text(title, style: KodaType.title(p.text, size: 17, weight: FontWeight.w700)),
                ),
              ],
              const SizedBox(height: 10),
              ...options.map((opt) {
                final active = opt.id == selectedId;
                return KodaTapScale(
                  scale: 0.98,
                  onTap: () {
                    onHaptic?.call();
                    onSelect(opt.id);
                    Navigator.of(ctx).pop();
                  },
                  child: Container(
                    margin: const EdgeInsets.symmetric(vertical: 3),
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
                    decoration: BoxDecoration(
                      color: active ? p.surface2 : Colors.transparent,
                      borderRadius: BorderRadius.circular(16),
                      border: active ? Border.all(color: p.borderHi, width: 0.8) : null,
                    ),
                    child: Row(
                      children: [
                        if (opt.preview != null) ...[
                          opt.preview!,
                          const SizedBox(width: 14),
                        ] else if (opt.icon != null) ...[
                          KodaVectorIcon(opt.icon!, size: 19, color: active ? p.lime : p.text2),
                          const SizedBox(width: 14),
                        ],
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                opt.title,
                                style: KodaType.title(
                                  p.text,
                                  size: 15.5,
                                  weight: active ? FontWeight.w700 : FontWeight.w500,
                                ),
                              ),
                              if (opt.subtitle != null && opt.subtitle!.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  opt.subtitle!,
                                  style: KodaType.caption(p.text3, size: 12),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (active)
                          KodaVectorIcon(KodaIcon.check, size: 18, color: p.lime),
                      ],
                    ),
                  ),
                );
              }),
            ],
          ),
        ),
      );
    },
  );
}

class KodaSettingsSegmented extends StatelessWidget {
  final List<(String id, String label)> options;
  final String selected;
  final ValueChanged<String> onSelect;
  final VoidCallback? onHaptic;

  const KodaSettingsSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
    this.onHaptic,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return Container(
      padding: const EdgeInsets.all(3.5),
      decoration: BoxDecoration(
        color: p.surface2,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        children: options.map((opt) {
          final (id, label) = opt;
          final active = selected == id;
          return Expanded(
            child: KodaTapScale(
              scale: 0.95,
              onTap: () {
                onHaptic?.call();
                onSelect(id);
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                height: 34,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? p.accent : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Text(
                      label,
                      maxLines: 1,
                      softWrap: false,
                      style: TextStyle(
                        fontFamily: KodaType.activeFontFamily,
                        fontSize: 12.5,
                        fontWeight: active ? FontWeight.w700 : FontWeight.w600,
                        color: active ? p.onAccent : p.text2,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class KodaSettingsSwitchRow extends StatelessWidget {
  final KodaIcon? icon;
  final Color? iconColor;
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const KodaSettingsSwitchRow({
    super.key,
    this.icon,
    this.iconColor,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final (resolvedIcon, resolvedColor) = KodaSettingsIconBadge.resolveFor(
      title,
      explicitIcon: icon,
      explicitColor: iconColor,
      fallbackAccent: p.lime,
    );
    return Row(
      children: [
        KodaSettingsIconBadge(icon: resolvedIcon, color: resolvedColor, size: 30),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5, weight: FontWeight.w600)),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text3, size: 11.5)),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        Transform.scale(
          scale: 0.84,
          alignment: Alignment.centerRight,
          child: CupertinoSwitch(value: value, activeTrackColor: p.lime, onChanged: onChanged),
        ),
      ],
    );
  }
}

class KodaSettingsSliderRow extends StatelessWidget {
  final KodaIcon? icon;
  final Color? iconColor;
  final String title;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;

  const KodaSettingsSliderRow({
    super.key,
    this.icon,
    this.iconColor,
    required this.title,
    required this.valueLabel,
    required this.value,
    required this.min,
    required this.max,
    this.divisions,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final (resolvedIcon, resolvedColor) = KodaSettingsIconBadge.resolveFor(
      title,
      explicitIcon: icon,
      explicitColor: iconColor,
      fallbackAccent: p.lime,
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            KodaSettingsIconBadge(icon: resolvedIcon, color: resolvedColor, size: 26),
            const SizedBox(width: 9),
            Expanded(child: Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5, weight: FontWeight.w600))),
            Text(valueLabel, style: KodaType.monoStyle(resolvedColor, size: 12, weight: FontWeight.w700)),
          ],
        ),
        SliderTheme(
          data: SliderTheme.of(context).copyWith(
            activeTrackColor: p.lime,
            inactiveTrackColor: p.surface3,
            thumbColor: p.accent,
            trackHeight: 3,
          ),
          child: Slider(
            value: value.clamp(min, max).toDouble(),
            min: min,
            max: max,
            divisions: divisions,
            onChanged: onChanged,
          ),
        ),
      ],
    );
  }
}
