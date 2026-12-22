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
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: widget.child,
      ),
    );
  }
}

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
    final box = Container(
      padding: padding,
      decoration: BoxDecoration(
        color: color ?? p.surface,
        borderRadius: BorderRadius.circular(radius),
        border: Border.all(color: p.border, width: 0.8),
      ),
      child: child,
    );
    return onTap == null ? box : KodaTapScale(onTap: onTap, child: box);
  }
}

class KodaPill extends StatelessWidget {
  final String label;
  final KodaIcon? icon;
  final bool active;
  final VoidCallback? onTap;
  final double height;

  const KodaPill({
    super.key,
    required this.label,
    this.icon,
    this.active = false,
    this.onTap,
    this.height = 36,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final fg = active ? p.onAccent : p.text2;
    return KodaTapScale(
      scale: 0.94,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: height,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        decoration: BoxDecoration(
          color: active ? p.accent : p.surface2,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? p.accent : p.border, width: 0.8),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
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
                fontFamily: KodaType.display,
                fontSize: 13,
                fontWeight: active ? FontWeight.w700 : FontWeight.w600,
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
