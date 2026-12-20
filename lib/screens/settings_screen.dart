import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../state/app_state.dart';

class SettingsScreen extends StatelessWidget {
  final KodaAppState appState;
  const SettingsScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final s = appState.settings;
        final eq = eqPresetById(s.eq);

        return Scaffold(
          backgroundColor: KodaColors.bg,
          appBar: AppBar(
            backgroundColor: KodaColors.bg,
            elevation: 0,
            title: const Text('Настройки', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 60),
            children: [
              // 1. Audio & Sound
              _card(
                label: 'ЗВУК И ПОТОК',
                badge: 'KODA NATIVE 1.1',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('Качество аудио', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    _segmented3(
                      items: const [('std', 'Стандарт'), ('high', 'Высокое'), ('lossless', 'Lossless')],
                      value: s.quality,
                      onSelect: (v) => appState.updateSettings(s.copyWith(quality: v)),
                    ),
                    const SizedBox(height: 18),
                    const Text('Эквалайзер (EQ)', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    Container(
                      height: 60,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFF0A0A0D),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: KodaColors.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: eq.bands.map((b) {
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            width: 24,
                            height: (b * 38).clamp(8.0, 38.0),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [KodaColors.lime, KodaColors.lime.withValues(alpha: 0.25)],
                              ),
                              borderRadius: BorderRadius.circular(6),
                            ),
                          );
                        }).toList(),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: kEqPresets.map((p) {
                        final active = s.eq == p.id;
                        return GestureDetector(
                          onTap: () => appState.updateSettings(s.copyWith(eq: p.id)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                            decoration: BoxDecoration(
                              color: active ? Colors.white : KodaColors.surface2,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: active ? Colors.white : KodaColors.border),
                            ),
                            child: Text(
                              p.name,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: active ? Colors.black : KodaColors.text2,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 18),
                    const Text('Audio FX', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    const SizedBox(height: 10),
                    _segmented3(
                      items: const [('normal', 'Normal'), ('slowed', 'Slowed'), ('sped', 'Sped Up')],
                      value: appState.fxMode,
                      onSelect: (v) => appState.setFx(v),
                    ),
                    const SizedBox(height: 10),
                    _switchTile(
                      icon: CupertinoIcons.play_fill,
                      title: 'Автовоспроизведение',
                      subtitle: 'Автоматически включать следующий трек',
                      value: s.autoplay,
                      onChanged: (v) => appState.updateSettings(s.copyWith(autoplay: v)),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 2. Sleep timer
              _card(
                label: 'ТАЙМЕР СНА',
                badge: appState.sleepMinutes > 0 ? '${appState.sleepMinutes} мин' : 'Выкл',
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: const [0, 15, 30, 45, 60].map((m) {
                    final active = appState.sleepMinutes == m;
                    return GestureDetector(
                      onTap: () => appState.setSleepTimer(m),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                        decoration: BoxDecoration(
                          color: active ? Colors.white : KodaColors.surface2,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: active ? Colors.white : KodaColors.border),
                        ),
                        child: Text(
                          m == 0 ? 'Выкл' : '$m мин',
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w600,
                            color: active ? Colors.black : KodaColors.text2,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 14),

              // 3. Offline & Cache
              _card(
                label: 'ОФЛАЙН И ПАМЯТЬ',
                badge: appState.offline.formattedSize(),
                child: Column(
                  children: [
                    _switchTile(
                      icon: CupertinoIcons.arrow_down_to_line,
                      title: 'Автозагрузка «Мне нравится»',
                      subtitle: 'Сохранять лайкнутые треки на устройство',
                      value: s.autoDownloadLikes,
                      onChanged: (v) => appState.updateSettings(s.copyWith(autoDownloadLikes: v)),
                    ),
                    const Divider(color: KodaColors.border, height: 18),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text('Скачанные файлы', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                            const SizedBox(height: 2),
                            Text(
                              '${pluralTracksRu(appState.offline.records.length)} • ${appState.offline.formattedSize()}',
                              style: const TextStyle(fontSize: 12.5, color: KodaColors.text2),
                            ),
                          ],
                        ),
                        TextButton(
                          onPressed: appState.offline.records.isEmpty ? null : appState.clearOfflineStorage,
                          child: const Text('Очистить', style: TextStyle(color: KodaColors.danger, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 4. Interface & Privacy
              _card(
                label: 'ИНТЕРФЕЙС И ПРИВАТНОСТЬ',
                child: Column(
                  children: [
                    _switchTile(
                      icon: Icons.auto_awesome_rounded,
                      title: 'Динамическое свечение',
                      subtitle: 'Мягкий блюр обложки в полноэкранном плеере',
                      value: s.ambient,
                      onChanged: (v) => appState.updateSettings(s.copyWith(ambient: v)),
                    ),
                    _switchTile(
                      icon: CupertinoIcons.waveform,
                      title: 'Тактильный отклик',
                      subtitle: 'Лёгкая вибрация при нажатиях',
                      value: s.haptics,
                      onChanged: (v) => appState.updateSettings(s.copyWith(haptics: v)),
                    ),
                    _switchTile(
                      icon: Icons.lock_outline_rounded,
                      title: 'Приватная сессия',
                      subtitle: 'Не записывать прослушивания в историю',
                      value: s.privateSession,
                      onChanged: (v) => appState.updateSettings(s.copyWith(privateSession: v)),
                    ),
                    _switchTile(
                      icon: CupertinoIcons.heart,
                      title: 'Скрыть «Мне нравится»',
                      subtitle: 'Закрыть доступ к любимым трекам другим',
                      value: s.hideLikes,
                      onChanged: (v) => appState.updateSettings(s.copyWith(hideLikes: v)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _card({required String label, String? badge, required Widget child}) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: KodaColors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: KodaColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                label,
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.4,
                  color: KodaColors.text2,
                ),
              ),
              if (badge != null)
                Text(
                  badge,
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700, color: KodaColors.lime),
                ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _segmented3({
    required List<(String, String)> items,
    required String value,
    required ValueChanged<String> onSelect,
  }) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(13),
      ),
      child: Row(
        children: items.map((item) {
          final active = value == item.$1;
          return Expanded(
            child: GestureDetector(
              onTap: () => onSelect(item.$1),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                height: 36,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? const Color(0xFF2C2C30) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  item.$2,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: active ? Colors.white : KodaColors.text2,
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _switchTile({
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: KodaColors.surface2,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: KodaColors.border),
            ),
            child: Icon(icon, size: 17, color: Colors.white),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600)),
                const SizedBox(height: 1),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: KodaColors.text2)),
              ],
            ),
          ),
          CupertinoSwitch(
            value: value,
            activeTrackColor: KodaColors.lime,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
