import 'package:flutter/material.dart';
import '../../../core/theme/koda_theme.dart';
import '../../../core/ui/koda_icons.dart';
import '../../../core/ui/koda_surface.dart';
import '../../../data/models/koda_models.dart';
import '../../../state/koda_store.dart';

Future<void> showKodaFxSheet(BuildContext context, KodaStore store) {
  store.hapticLight();
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: Colors.transparent,
    isScrollControlled: true,
    builder: (_) => _KodaFxSheet(store: store),
  );
}

class _KodaFxSheet extends StatefulWidget {
  final KodaStore store;
  const _KodaFxSheet({required this.store});

  @override
  State<_KodaFxSheet> createState() => _KodaFxSheetState();
}

class _KodaFxSheetState extends State<_KodaFxSheet> {
  void _openSavePresetDialog() {
    final p = KodaPalette.of(context);
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface2,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: Text('Сохранить звук', style: KodaType.title(p.text, size: 17, weight: FontWeight.w700)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: KodaType.body(p.text),
          decoration: InputDecoration(
            hintText: 'Например: Ночной Slowed',
            hintStyle: KodaType.body(p.text3),
            filled: true,
            fillColor: p.surface,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(13), borderSide: BorderSide.none),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text('Отмена', style: KodaType.caption(p.text2, size: 14)),
          ),
          TextButton(
            onPressed: () {
              widget.store.saveCurrentFxPreset(ctrl.text);
              Navigator.pop(ctx);
            },
            child: Text('Сохранить', style: KodaType.caption(p.liveAccent, size: 14, weight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return AnimatedBuilder(
      animation: widget.store,
      builder: (context, _) {
        final fx = widget.store.fx;
        final savedProfiles = widget.store.savedFxProfiles;
        final bottomInset = MediaQuery.of(context).padding.bottom;

        return Container(
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
          ),
          padding: EdgeInsets.fromLTRB(20, 10, 20, 16 + bottomInset),
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Grabber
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
                const SizedBox(height: 16),

                // ==================== 1. СКОРОСТЬ ====================
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Скорость', style: KodaType.title(p.text, size: 17, weight: FontWeight.w700)),
                    if (fx.isModified)
                      GestureDetector(
                        onTap: () {
                          widget.store.hapticSelection();
                          widget.store.updateFx(const KodaAudioFxState());
                        },
                        child: Text('Сбросить', style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600)),
                      ),
                  ],
                ),
                const SizedBox(height: 11),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      KodaPill(
                        label: 'Slowed',
                        icon: KodaIcon.moon,
                        active: fx.speedMode == 'slowed',
                        onTap: () {
                          widget.store.hapticSelection();
                          widget.store.updateFx(fx.copyWith(speedMode: 'slowed'));
                        },
                      ),
                      const SizedBox(width: 8),
                      KodaPill(
                        label: 'Default',
                        active: fx.speedMode == 'normal',
                        onTap: () {
                          widget.store.hapticSelection();
                          widget.store.updateFx(fx.copyWith(speedMode: 'normal'));
                        },
                      ),
                      const SizedBox(width: 8),
                      KodaPill(
                        label: 'Sped',
                        icon: KodaIcon.bolt,
                        active: fx.speedMode == 'sped',
                        onTap: () {
                          widget.store.hapticSelection();
                          widget.store.updateFx(fx.copyWith(speedMode: 'sped'));
                        },
                      ),
                      const SizedBox(width: 8),
                      KodaPill(
                        label: fx.speedMode == 'custom'
                            ? '${fx.customSpeed.toStringAsFixed(2)}×'
                            : 'Своя',
                        icon: KodaIcon.sliders,
                        active: fx.speedMode == 'custom',
                        onTap: () {
                          widget.store.hapticSelection();
                          widget.store.updateFx(fx.copyWith(speedMode: 'custom'));
                        },
                      ),
                    ],
                  ),
                ),

                // Smooth Custom Speed Bar when "Своя" selected
                if (fx.speedMode == 'custom') ...[
                  const SizedBox(height: 12),
                  _HorizontalCapsuleSlider(
                    label: 'Темп и питч',
                    valueText: '${fx.customSpeed.toStringAsFixed(2)}×',
                    fraction: ((fx.customSpeed - 0.65) / (1.50 - 0.65)).clamp(0.0, 1.0),
                    onChanged: (frac) {
                      final rate = double.parse((0.65 + frac * (1.50 - 0.65)).toStringAsFixed(2));
                      widget.store.updateFx(fx.copyWith(speedMode: 'custom', customSpeed: rate));
                    },
                  ),
                ],

                const SizedBox(height: 22),

                // ==================== 2. ЭКВАЛАЙЗЕР (6 CAPSULE FADERS!) ====================
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text('Эквалайзер', style: KodaType.title(p.text, size: 17, weight: FontWeight.w700)),
                    KodaTapScale(
                      scale: 0.85,
                      onTap: _openSavePresetDialog,
                      child: Padding(
                        padding: const EdgeInsets.all(4),
                        child: KodaVectorIcon(KodaIcon.plus, size: 20, color: p.text2),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 11),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  child: Row(
                    children: [
                      ...kBuiltInEqPresets.map((preset) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: KodaPill(
                            label: preset.label,
                            height: 34,
                            active: fx.eqPreset == preset.id,
                            onTap: () => widget.store.applyEqPreset(preset),
                          ),
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // 6 iOS Control-Center Vertical Capsule Sliders (60, 150, 400, 1k, 2.4k, 15k)
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: List.generate(6, (idx) {
                    final db = idx < fx.eqBands.length ? fx.eqBands[idx] : 0.0;
                    return Expanded(
                      child: _VerticalCapsuleFader(
                        freqLabel: kEqBandLabels[idx],
                        dbValue: db,
                        onChanged: (val) => widget.store.setEqBand(idx, val),
                        onTickHaptic: widget.store.hapticSelection,
                      ),
                    );
                  }),
                ),

                const SizedBox(height: 22),

                // ==================== 3. ПРОСТРАНСТВО (Обычный / 8D / 16D) ====================
                Text('Пространство', style: KodaType.title(p.text, size: 17, weight: FontWeight.w700)),
                const SizedBox(height: 11),
                Row(
                  children: [
                    Expanded(
                      child: _SpaceSegmentBtn(
                        label: 'Обычный',
                        active: fx.spaceMode == 'normal',
                        onTap: () {
                          widget.store.hapticSelection();
                          widget.store.updateFx(fx.copyWith(spaceMode: 'normal'));
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SpaceSegmentBtn(
                        label: '8D',
                        active: fx.spaceMode == '8d',
                        onTap: () {
                          widget.store.hapticSelection();
                          widget.store.updateFx(fx.copyWith(spaceMode: '8d'));
                        },
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _SpaceSegmentBtn(
                        label: '16D',
                        active: fx.spaceMode == '16d',
                        onTap: () {
                          widget.store.hapticSelection();
                          widget.store.updateFx(fx.copyWith(spaceMode: '16d'));
                        },
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 14),

                // ==================== 4. РЕВЕРБ (Zero Text Overlap Capsule Slider!) ====================
                _HorizontalCapsuleSlider(
                  label: 'Реверб',
                  valueText: '${fx.reverbMix.round()}%',
                  fraction: (fx.reverbMix / 100.0).clamp(0.0, 1.0),
                  onChanged: (frac) {
                    widget.store.updateFx(fx.copyWith(reverbMix: (frac * 100.0).roundToDouble()));
                  },
                ),

                // Saved user FX presets strip (if any)
                if (savedProfiles.isNotEmpty) ...[
                  const SizedBox(height: 14),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const BouncingScrollPhysics(),
                    child: Row(
                      children: savedProfiles.map((sp) {
                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: KodaTapScale(
                            scale: 0.94,
                            onTap: () => widget.store.applySavedFxProfile(sp),
                            onLongPress: () => widget.store.deleteSavedFxProfile(sp.id),
                            child: Container(
                              height: 32,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: p.surface2,
                                borderRadius: BorderRadius.circular(999),
                                border: Border.all(color: p.borderHi),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  KodaVectorIcon(KodaIcon.bookmark, size: 12.5, color: p.liveAccent),
                                  const SizedBox(width: 6),
                                  Text(sp.name, style: KodaType.caption(p.text, size: 12, weight: FontWeight.w600)),
                                ],
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ],

                const SizedBox(height: 16),

                // ==================== 5. ЗАПОМНИТЬ CTA ====================
                KodaTapScale(
                  scale: 0.97,
                  onTap: _openSavePresetDialog,
                  child: Container(
                    width: double.infinity,
                    height: 50,
                    decoration: BoxDecoration(
                      color: p.surface2,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: p.border, width: 0.8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        KodaVectorIcon(KodaIcon.bookmark, size: 17, color: p.text),
                        const SizedBox(width: 8),
                        Text('Запомнить', style: KodaType.title(p.text, size: 15, weight: FontWeight.w600)),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SpaceSegmentBtn extends StatelessWidget {
  final String label;
  final bool active;
  final VoidCallback onTap;

  const _SpaceSegmentBtn({required this.label, required this.active, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return KodaTapScale(
      scale: 0.95,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? p.accent : p.surface2,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: active ? p.accent : p.border, width: 0.8),
        ),
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(
            fontFamily: KodaType.display,
            fontSize: 13.5,
            fontWeight: active ? FontWeight.w700 : FontWeight.w600,
            color: active ? p.onAccent : p.text2,
          ),
        ),
      ),
    );
  }
}

/// Thick iOS Control-Center style vertical capsule slider for EQ bands (-12..+12 dB)
class _VerticalCapsuleFader extends StatefulWidget {
  final String freqLabel;
  final double dbValue;
  final ValueChanged<double> onChanged;
  final VoidCallback onTickHaptic;

  const _VerticalCapsuleFader({
    required this.freqLabel,
    required this.dbValue,
    required this.onChanged,
    required this.onTickHaptic,
  });

  @override
  State<_VerticalCapsuleFader> createState() => _VerticalCapsuleFaderState();
}

class _VerticalCapsuleFaderState extends State<_VerticalCapsuleFader> {
  static const double _capsuleH = 132.0;
  static const double _capsuleW = 34.0;
  int _lastIntDb = 0;

  void _handleDy(double localDy) {
    final norm = (1.0 - (localDy / _capsuleH)).clamp(0.0, 1.0);
    final rawDb = -12.0 + norm * 24.0;
    final snapped = rawDb.abs() < 0.7 ? 0.0 : rawDb.roundToDouble();
    final intVal = snapped.round();
    if (intVal != _lastIntDb) {
      _lastIntDb = intVal;
      if (intVal == 0 || intVal % 3 == 0) widget.onTickHaptic();
    }
    widget.onChanged(snapped);
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final norm = ((widget.dbValue + 12.0) / 24.0).clamp(0.0, 1.0);
    final intDb = widget.dbValue.round();
    final dbLabel = intDb > 0 ? '+$intDb' : '$intDb';

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          dbLabel,
          style: KodaType.tabular(
            intDb != 0 ? p.text : p.text2,
            size: 11.5,
            weight: intDb != 0 ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        const SizedBox(height: 8),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => _handleDy(d.localPosition.dy),
          onVerticalDragStart: (d) => _handleDy(d.localPosition.dy),
          onVerticalDragUpdate: (d) => _handleDy(d.localPosition.dy),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(17),
            child: Container(
              width: _capsuleW,
              height: _capsuleH,
              decoration: BoxDecoration(
                color: p.surface2,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(color: p.border, width: 0.7),
              ),
              child: Align(
                alignment: Alignment.bottomCenter,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 55),
                  width: _capsuleW,
                  height: (_capsuleH * norm).clamp(6.0, _capsuleH),
                  decoration: BoxDecoration(
                    color: p.accent.withValues(alpha: intDb != 0 ? 0.94 : 0.78),
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        Text(
          widget.freqLabel,
          style: KodaType.tabular(p.text2, size: 11),
        ),
      ],
    );
  }
}

/// Full-width capsule slider (Reverb / Custom Speed) with ZERO text overlap even at 0%!
class _HorizontalCapsuleSlider extends StatelessWidget {
  final String label;
  final String valueText;
  final double fraction;
  final ValueChanged<double> onChanged;

  const _HorizontalCapsuleSlider({
    required this.label,
    required this.valueText,
    required this.fraction,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final fillW = (w * fraction.clamp(0.0, 1.0));
        final onLightFill = fraction > 0.28;
        final rightOnFill = fraction > 0.84;

        void updateDx(double dx) {
          if (w <= 0) return;
          onChanged((dx / w).clamp(0.0, 1.0));
        }

        return GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) => updateDx(d.localPosition.dx),
          onHorizontalDragStart: (d) => updateDx(d.localPosition.dx),
          onHorizontalDragUpdate: (d) => updateDx(d.localPosition.dx),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: Container(
              height: 46,
              width: w,
              decoration: BoxDecoration(
                color: p.surface2,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.border, width: 0.7),
              ),
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  if (fillW > 0)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 50),
                      width: fillW,
                      height: 46,
                      decoration: BoxDecoration(
                        color: p.accent.withValues(alpha: 0.92),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 18),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          label,
                          style: KodaType.title(
                            onLightFill ? p.onAccent : p.text,
                            size: 14,
                            weight: FontWeight.w600,
                          ),
                        ),
                        Text(
                          valueText,
                          style: KodaType.tabular(
                            rightOnFill ? p.onAccent : p.text2,
                            size: 13,
                            weight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
