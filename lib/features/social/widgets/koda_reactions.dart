import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';

class KodaReactionSpec {
  final String key;
  final KodaIcon icon;
  final Color color;
  final String label;

  const KodaReactionSpec({
    required this.key,
    required this.icon,
    required this.color,
    required this.label,
  });
}

/// Sleek Editorial Hi-Fi KODA Vector Reactions (Telegram-style interactive pills, zero system emojis!)
class KodaReactionCatalog {
  static const List<KodaReactionSpec> all = [
    KodaReactionSpec(key: 'heart', icon: KodaIcon.heartFilled, color: Color(0xFFFF4D6D), label: 'Сердце'),
    KodaReactionSpec(key: 'fire', icon: KodaIcon.bolt, color: Color(0xFFFF8A00), label: 'Огонь'),
    KodaReactionSpec(key: 'spark', icon: KodaIcon.sparkles, color: Color(0xFFC5FB06), label: 'Имба'),
    KodaReactionSpec(key: 'music', icon: KodaIcon.musicNote, color: Color(0xFF38BDF8), label: 'Вайб'),
    KodaReactionSpec(key: 'like', icon: KodaIcon.check, color: Color(0xFF34D399), label: 'Чётко'),
    KodaReactionSpec(key: 'star', icon: KodaIcon.trophy, color: Color(0xFFFACC15), label: 'Топ'),
    KodaReactionSpec(key: 'night', icon: KodaIcon.moon, color: Color(0xFFA78BFA), label: 'Чилл'),
  ];

  static KodaReactionSpec byKey(String key) {
    for (final r in all) {
      if (r.key == key) return r;
    }
    return all.first;
  }
}

/// Floating horizontal reaction selector strip shown at top of long-press message menu.
class KodaReactionBar extends StatelessWidget {
  final ValueChanged<String> onSelect;
  final Set<String> activeKeys;

  const KodaReactionBar({
    super.key,
    required this.onSelect,
    this.activeKeys = const {},
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: p.surface2,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: p.borderHi, width: 0.8),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: KodaReactionCatalog.all.map((rx) {
          final isAct = activeKeys.contains(rx.key);
          return KodaTapScale(
            scale: 0.84,
            onTap: () => onSelect(rx.key),
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                color: isAct ? rx.color.withValues(alpha: 0.24) : Colors.transparent,
                shape: BoxShape.circle,
                border: isAct ? Border.all(color: rx.color.withValues(alpha: 0.72), width: 1.2) : null,
              ),
              child: Center(child: KodaVectorIcon(rx.icon, size: 19, color: rx.color, filled: true)),
            ),
          );
        }).toList(),
      ),
    );
  }
}

/// Interactive reaction chips rendered cleanly underneath any message bubble.
class KodaMessageReactionsRow extends StatelessWidget {
  final Map<String, List<int>> reactions;
  final int myTgId;
  final ValueChanged<String> onToggle;
  final bool alignRight;

  const KodaMessageReactionsRow({
    super.key,
    required this.reactions,
    required this.myTgId,
    required this.onToggle,
    required this.alignRight,
  });

  @override
  Widget build(BuildContext context) {
    if (reactions.isEmpty) return const SizedBox.shrink();
    final p = KodaPalette.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: 5),
      child: Wrap(
        alignment: alignRight ? WrapAlignment.end : WrapAlignment.start,
        spacing: 6,
        runSpacing: 5,
        children: reactions.entries.where((e) => e.value.isNotEmpty).map((e) {
          final spec = KodaReactionCatalog.byKey(e.key);
          final mine = myTgId > 0 && e.value.contains(myTgId);
          return KodaTapScale(
            scale: 0.90,
            onTap: () => onToggle(e.key),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
              decoration: BoxDecoration(
                color: mine ? spec.color.withValues(alpha: 0.20) : p.surface2.withValues(alpha: 0.85),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(
                  color: mine ? spec.color.withValues(alpha: 0.65) : p.border,
                  width: 0.85,
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  KodaVectorIcon(spec.icon, size: 12.5, color: spec.color, filled: true),
                  const SizedBox(width: 4),
                  Text(
                    '${e.value.length}',
                    style: KodaType.monoStyle(mine ? spec.color : p.text2, size: 10.5, weight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
