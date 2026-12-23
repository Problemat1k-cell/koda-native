import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../state/koda_store.dart';

/// Shared scaffold for every modular KODA v5.2 Settings sub-menu screen.
class KodaSettingsSubPage extends StatelessWidget {
  final String title;
  final KodaStore store;
  final List<Widget> Function(BuildContext context, KodaPalette p) bodyBuilder;
  final List<Widget>? actions;

  const KodaSettingsSubPage({
    super.key,
    required this.title,
    required this.store,
    required this.bodyBuilder,
    this.actions,
  });

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final p = KodaPalette.of(context);
        return Scaffold(
          backgroundColor: p.bg,
          appBar: AppBar(
            backgroundColor: p.bg,
            foregroundColor: p.text,
            leading: KodaTapScale(
              scale: 0.86,
              onTap: () => Navigator.of(context).pop(),
              child: Center(child: KodaVectorIcon(KodaIcon.chevronLeft, size: 22, color: p.text)),
            ),
            centerTitle: true,
            title: Text(title, style: KodaType.title(p.text, size: 17.5, weight: FontWeight.w700)),
            actions: actions,
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 56),
            children: bodyBuilder(context, p),
          ),
        );
      },
    );
  }
}

class KodaSettingsGroupLabel extends StatelessWidget {
  final String text;
  const KodaSettingsGroupLabel(this.text, {super.key});

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 18, 4, 8),
      child: Text(
        text.toUpperCase(),
        style: KodaType.monoStyle(p.text3, size: 10.5, weight: FontWeight.w700, spacing: 1.2),
      ),
    );
  }
}

class KodaSettingsMenuTile extends StatelessWidget {
  final KodaIcon icon;
  final Color? iconBg;
  final Color? iconColor;
  final String title;
  final String? valueText;
  final String? subtitle;
  final VoidCallback onTap;

  const KodaSettingsMenuTile({
    super.key,
    required this.icon,
    this.iconBg,
    this.iconColor,
    required this.title,
    this.valueText,
    this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return KodaTapScale(
      scale: 0.985,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 11, horizontal: 14),
        child: Row(
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: iconBg ?? p.surface2,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Center(
                child: KodaVectorIcon(icon, size: 17, color: iconColor ?? p.text),
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 15, weight: FontWeight.w600)),
                  if (subtitle != null && subtitle!.isNotEmpty) ...[
                    const SizedBox(height: 1),
                    Text(subtitle!, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 11.5)),
                  ],
                ],
              ),
            ),
            if (valueText != null && valueText!.isNotEmpty) ...[
              const SizedBox(width: 8),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 112),
                child: Text(
                  valueText!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.right,
                  style: KodaType.caption(p.text3, size: 12.5, weight: FontWeight.w500),
                ),
              ),
            ],
            const SizedBox(width: 6),
            KodaVectorIcon(KodaIcon.chevronRight, size: 15, color: p.text3),
          ],
        ),
      ),
    );
  }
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
                duration: const Duration(milliseconds: 160),
                height: 33,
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
                        fontFamily: KodaType.display,
                        fontSize: 12,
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
  final String title;
  final String? subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  const KodaSettingsSwitchRow({
    super.key,
    required this.title,
    this.subtitle,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, maxLines: 2, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
              if (subtitle != null && subtitle!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(subtitle!, maxLines: 2, overflow: TextOverflow.ellipsis, style: KodaType.caption(p.text2, size: 12)),
              ],
            ],
          ),
        ),
        const SizedBox(width: 10),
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
  final String title;
  final String valueLabel;
  final double value;
  final double min;
  final double max;
  final int? divisions;
  final ValueChanged<double> onChanged;

  const KodaSettingsSliderRow({
    super.key,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(title, style: KodaType.title(p.text, size: 14.5)),
            Text(valueLabel, style: KodaType.monoStyle(p.lime, size: 12, weight: FontWeight.w700)),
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
            value: value.clamp(min, max),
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
