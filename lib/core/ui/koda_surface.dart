import 'package:flutter/material.dart';
import '../theme/koda_theme.dart';
import 'koda_icons.dart';

class KodaTapScale extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double scale;

  const KodaTapScale({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
    this.scale = 0.96,
  });

  @override
  State<KodaTapScale> createState() => _KodaTapScaleState();
}

class _KodaTapScaleState extends State<KodaTapScale> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: widget.onTap != null || widget.onLongPress != null ? (_) => setState(() => _pressed = true) : null,
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _pressed ? widget.scale : 1.0,
        duration: const Duration(milliseconds: 105),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

/// Obsidian Editorial Card with crisp 1px top directional highlight on dark OLED surfaces
class KodaCard extends StatelessWidget {
  final Widget child;
  final double radius;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final VoidCallback? onTap;

  const KodaCard({
    super.key,
    required this.child,
    this.radius = 20,
    this.padding = const EdgeInsets.all(16),
    this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final fill = color ?? p.surface;
    final box = Container(
      padding: const EdgeInsets.all(1),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: p.isLight
            ? null
            : LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [p.borderHi, p.border, const Color(0x06FFFFFF)],
                stops: const [0.0, 0.35, 1.0],
              ),
        border: p.isLight ? Border.all(color: p.border, width: 0.8) : null,
      ),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          color: fill,
          borderRadius: BorderRadius.circular(radius - 1),
        ),
        child: child,
      ),
    );
    return onTap == null ? box : KodaTapScale(onTap: onTap, child: box);
  }
}

/// Crisp single-line pill button (never wraps mid-word!)
class KodaPill extends StatelessWidget {
  final String label;
  final KodaIcon? icon;
  final bool active;
  final bool limeActive;
  final VoidCallback? onTap;
  final double height;
  final bool expand;

  const KodaPill({
    super.key,
    required this.label,
    this.icon,
    this.active = false,
    this.limeActive = false,
    this.onTap,
    this.height = 36,
    this.expand = false,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final onLime = p.lime.computeLuminance() > 0.45 ? Colors.black : Colors.white;
    final Color bg;
    final Color fg;
    final Color? bd;
    if (active && limeActive) {
      bg = p.lime.withValues(alpha: 0.16);
      fg = p.lime;
      bd = p.lime.withValues(alpha: 0.42);
    } else if (active) {
      bg = p.lime;
      fg = onLime;
      bd = null;
    } else {
      bg = p.surface2.withValues(alpha: p.isLight ? 0.92 : 0.78);
      fg = p.text2;
      bd = null;
    }

    return KodaTapScale(
      scale: 0.94,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOutCubic,
        height: height,
        alignment: expand ? Alignment.center : null,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: bd != null ? Border.all(color: bd, width: 0.85) : null,
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (icon != null) ...[
              KodaVectorIcon(icon!, size: 15, color: fg, strokeWidth: 1.8),
              const SizedBox(width: 6),
            ],
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontFamily: KodaType.activeFontFamily,
                fontSize: 13.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: fg,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class KodaSectionHeader extends StatelessWidget {
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  const KodaSectionHeader({
    super.key,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return Row(
      children: [
        Expanded(
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onAction,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(
                  child: Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: KodaType.section(p.text),
                  ),
                ),
                if (onAction != null && actionLabel == null) ...[
                  const SizedBox(width: 4),
                  KodaVectorIcon(KodaIcon.chevronRight, size: 18, color: p.text2),
                ],
              ],
            ),
          ),
        ),
        if (actionLabel != null && onAction != null)
          GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: onAction,
            child: Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Text(
                actionLabel!,
                style: KodaType.caption(p.text2, size: 13, weight: FontWeight.w600),
              ),
            ),
          ),
      ],
    );
  }
}
