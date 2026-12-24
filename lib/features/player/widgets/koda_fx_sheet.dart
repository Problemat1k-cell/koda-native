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
  int _tab = 0; // 0 = Настройка (Manual Console), 1 = Пресеты (6 Official Combos + User Saved)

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
          keyboardAppearance: p.isLight ? Brightness.light : Brightness.dark,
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
            child: Text('Сохранить', style: KodaType.caption(p.lime, size: 14, weight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }

  bool _matchesCombo(KodaAudioFxState fx, KodaFxComboPreset combo) {
    final c = combo.state;
    return fx.speedMode == c.speedMode &&
        fx.eqPreset == c.eqPreset &&
        fx.spaceMode == c.spaceMode &&
        (fx.reverbMix - c.reverbMix).abs() < 2.0;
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
          constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.86),
          decoration: BoxDecoration(
            color: p.surface,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: p.borderHi, width: 0.8)),
          ),
          padding: EdgeInsets.fromLTRB(20, 10, 20, 16 + bottomInset),
          child: Column(
            mainAxisSize: MainAxisSize.min,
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
              const SizedBox(height: 14),

              // Header + 2-Tab Segmented Switch (Пульт | Пресеты)
              Row(
                children: [
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(3.5),
                      decoration: BoxDecoration(
                        color: p.surface2,
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: p.border, width: 0.8),
                      ),
                      child: Row(
                        children: [
                          _tabBtn(p, 'Пульт FX', _tab == 0, () => setState(() => _tab = 0)),
                          _tabBtn(p, 'Пресеты', _tab == 1, () => setState(() => _tab = 1)),
                        ],
                      ),
                    ),
                  ),
                  if (fx.isModified) ...[
                    const SizedBox(width: 10),
                    KodaTapScale(
                      scale: 0.90,
                      onTap: () {
                        widget.store.hapticSelection();
                        widget.store.updateFx(const KodaAudioFxState());
                      },
                      child: Container(
                        height: 36,
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: p.surface2,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: p.border, width: 0.8),
                        ),
                        child: Text('Сброс', style: KodaType.caption(p.text2, size: 12, weight: FontWeight.w600)),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),

              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: _tab == 0
                      ? _buildConsoleTab(p, fx)
                      : _buildPresetsTab(p, fx, savedProfiles),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _tabBtn(KodaPalette p, String label, bool active, VoidCallback onTap) {
    return Expanded(
      child: KodaTapScale(
        scale: 0.96,
        onTap: () {
          widget.store.hapticSelection();
          onTap();
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          height: 34,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active ? p.accent : Colors.transparent,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            label,
            maxLines: 1,
            softWrap: false,
            style: TextStyle(
              fontFamily: KodaType.display,
              fontSize: 13,
              fontWeight: active ? FontWeight.w700 : FontWeight.w600,
              color: active ? p.onAccent : p.text2,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPresetsTab(KodaPalette p, KodaAudioFxState fx, List<KodaSavedFxProfile> saved) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Официальные комбо KODA', style: KodaType.title(p.text, size: 16, weight: FontWeight.w700)),
        const SizedBox(height: 10),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: kOfficialFxCombos.length,
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: 1.92,
          ),
          itemBuilder: (_, idx) {
            final combo = kOfficialFxCombos[idx];
            final active = _matchesCombo(fx, combo);
            return KodaTapScale(
              scale: 0.96,
              onTap: () => widget.store.applyFxCombo(combo),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 160),
                padding: const EdgeInsets.all(13),
                decoration: BoxDecoration(
                  color: active ? p.lime.withValues(alpha: 0.13) : p.surface2,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: active ? p.lime.withValues(alpha: 0.65) : p.border,
                    width: active ? 1.2 : 0.8,
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Flexible(
                          child: Text(
                            combo.label,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KodaType.title(active ? p.lime : p.text, size: 14.5, weight: FontWeight.w700),
                          ),
                        ),
                        if (active) KodaVectorIcon(KodaIcon.check, size: 15, color: p.lime),
                      ],
                    ),
                    Text(
                      combo.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: KodaType.caption(p.text2, size: 11),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        const SizedBox(height: 20),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Мои сохранённые', style: KodaType.title(p.text, size: 16, weight: FontWeight.w700)),
            KodaPill(
              label: 'Запомнить текущий',
              icon: KodaIcon.bookmark,
              height: 32,
              onTap: _openSavePresetDialog,
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (saved.isEmpty)
          KodaCard(
            padding: const EdgeInsets.all(14),
            child: Text(
              'Накрутите скорость, EQ или реверб на вкладке «Пульт FX» и нажмите «Запомнить» — ваш пресет появится здесь.',
              style: KodaType.body(p.text2, size: 13),
            ),
          )
        else
          Column(
            children: saved.map((sp) {
              return Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: KodaCard(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                  onTap: () => widget.store.applySavedFxProfile(sp),
                  child: Row(
                    children: [
                      KodaVectorIcon(KodaIcon.bookmark, size: 17, color: p.lime),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(sp.name, maxLines: 1, overflow: TextOverflow.ellipsis, style: KodaType.title(p.text, size: 14.5)),
                            Text(
                              '${sp.speedMode == 'custom' ? '${sp.customSpeed.toStringAsFixed(2)}×' : sp.speedMode} · Реверб ${sp.reverbMix.round()}% · ${sp.spaceMode.toUpperCase()}',
                              style: KodaType.monoStyle(p.text3, size: 10.5),
                            ),
                          ],
                        ),
                      ),
                      KodaTapScale(
                        scale: 0.86,
                        onTap: () => widget.store.deleteSavedFxProfile(sp.id),
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: KodaVectorIcon(KodaIcon.trash, size: 16, color: p.text3),
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        const SizedBox(height: 8),
      ],
    );
  }

  Widget _buildConsoleTab(KodaPalette p, KodaAudioFxState fx) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // 1. Скорость (Slowed / Default / Sped / Своя — zero truncation!)
        Text('Скорость и питч', style: KodaType.title(p.text, size: 16, weight: FontWeight.w700)),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: [
              KodaPill(
                label: 'Slowed',
                icon: KodaIcon.moon,
                active: fx.speedMode == 'slowed',
                limeActive: true,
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
                limeActive: true,
                onTap: () {
                  widget.store.hapticSelection();
                  widget.store.updateFx(fx.copyWith(speedMode: 'sped'));
                },
              ),
              const SizedBox(width: 8),
              KodaPill(
                label: fx.speedMode == 'custom' ? '${fx.customSpeed.toStringAsFixed(2)}×' : 'Своя',
                icon: KodaIcon.sliders,
                active: fx.speedMode == 'custom',
                limeActive: true,
                onTap: () {
                  widget.store.hapticSelection();
                  widget.store.updateFx(fx.copyWith(speedMode: 'custom'));
                },
              ),
            ],
          ),
        ),

        if (fx.speedMode == 'custom') ...[
          const SizedBox(height: 12),
          _HorizontalCapsuleSlider(
            label: 'Темп',
            valueText: '${fx.customSpeed.toStringAsFixed(2)}×',
            fraction: ((fx.customSpeed - 0.65) / (1.50 - 0.65)).clamp(0.0, 1.0),
            onChanged: (frac) {
              final rate = double.parse((0.65 + frac * (1.50 - 0.65)).toStringAsFixed(2));
              widget.store.updateFx(fx.copyWith(speedMode: 'custom', customSpeed: rate));
            },
          ),
        ],

        const SizedBox(height: 20),

        // 2. 6-Band Capsule Equalizer
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Эквалайзер', style: KodaType.title(p.text, size: 16, weight: FontWeight.w700)),
            KodaTapScale(
              scale: 0.85,
              onTap: _openSavePresetDialog,
              child: Padding(
                padding: const EdgeInsets.all(4),
                child: KodaVectorIcon(KodaIcon.plus, size: 19, color: p.text2),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: kBuiltInEqPresets.map((preset) {
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: KodaPill(
                  label: preset.label,
                  height: 34,
                  active: fx.eqPreset == preset.id,
                  onTap: () => widget.store.applyEqPreset(preset),
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 16),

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

        const SizedBox(height: 20),

        // 3. Пространство (Обычный / 8D / 16D)
        Text('Пространство', style: KodaType.title(p.text, size: 16, weight: FontWeight.w700)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _SpaceBtn(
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
              child: _SpaceBtn(
                label: '8D',
                active: fx.spaceMode == '8d',
                lime: true,
                onTap: () {
                  widget.store.hapticSelection();
                  widget.store.updateFx(fx.copyWith(spaceMode: '8d'));
                },
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _SpaceBtn(
                label: '16D',
                active: fx.spaceMode == '16d',
                lime: true,
                onTap: () {
                  widget.store.hapticSelection();
                  widget.store.updateFx(fx.copyWith(spaceMode: '16d'));
                },
              ),
            ),
          ],
        ),

        const SizedBox(height: 14),

        // 4. Реверб % (zero text overlap even at 0%!)
        _HorizontalCapsuleSlider(
          label: 'Реверб',
          valueText: '${fx.reverbMix.round()}%',
          fraction: (fx.reverbMix / 100.0).clamp(0.0, 1.0),
          onChanged: (frac) {
            widget.store.updateFx(fx.copyWith(reverbMix: (frac * 100.0).roundToDouble()));
          },
        ),

        const SizedBox(height: 16),

        // 5. Запомнить CTA
        KodaTapScale(
          scale: 0.97,
          onTap: _openSavePresetDialog,
          child: Container(
            width: double.infinity,
            height: 48,
            decoration: BoxDecoration(
              color: p.surface2,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(color: p.borderHi, width: 0.8),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                KodaVectorIcon(KodaIcon.bookmark, size: 17, color: p.lime),
                const SizedBox(width: 8),
                Text('Запомнить пресет', style: KodaType.title(p.text, size: 14.5, weight: FontWeight.w600)),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _SpaceBtn extends StatelessWidget {
  final String label;
  final bool active;
  final bool lime;
  final VoidCallback onTap;

  const _SpaceBtn({required this.label, required this.active, this.lime = false, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final bg = active ? (lime ? p.lime.withValues(alpha: 0.16) : p.accent) : p.surface2;
    final fg = active ? (lime ? p.lime : p.onAccent) : p.text2;
    final bd = active ? (lime ? p.lime.withValues(alpha: 0.55) : p.accent) : p.border;

    return KodaTapScale(
      scale: 0.95,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        height: 40,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: bd, width: 0.9),
        ),
        child: Text(
          label,
          maxLines: 1,
          softWrap: false,
          style: TextStyle(fontFamily: KodaType.display, fontSize: 13.5, fontWeight: active ? FontWeight.w700 : FontWeight.w600, color: fg),
        ),
      ),
    );
  }
}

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
  static const double _capsuleH = 126.0;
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
          style: KodaType.monoStyle(
            intDb != 0 ? p.lime : p.text2,
            size: 11,
            weight: intDb != 0 ? FontWeight.w700 : FontWeight.w500,
          ),
        ),
        const SizedBox(height: 7),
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
                    color: intDb != 0 ? p.accent : p.accent.withValues(alpha: 0.65),
                    borderRadius: const BorderRadius.vertical(bottom: Radius.circular(16)),
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 7),
        Text(widget.freqLabel, style: KodaType.monoStyle(p.text2, size: 10.5)),
      ],
    );
  }
}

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
        final fillW = w * fraction.clamp(0.0, 1.0);
        final leftOnFill = fraction > 0.28;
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
                        Text(label, style: KodaType.title(leftOnFill ? p.onAccent : p.text, size: 14, weight: FontWeight.w600)),
                        Text(valueText, style: KodaType.monoStyle(rightOnFill ? p.onAccent : p.text2, size: 12.5, weight: FontWeight.w700)),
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
