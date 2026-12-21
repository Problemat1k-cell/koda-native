import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/track_tile.dart';

class SettingsScreen extends StatelessWidget {
  final KodaAppState appState;
  const SettingsScreen({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (context, _) {
        final p = KodaPalette.of(context);
        final s = appState.settings;
        final eq = eqPresetById(s.eq);
        final prof = appState.profile;

        return Scaffold(
          backgroundColor: p.bg,
          appBar: AppBar(
            backgroundColor: p.bg,
            foregroundColor: p.text,
            elevation: 0,
            title: Text('Настройки', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: p.text)),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 14),
                child: Center(
                  child: GestureDetector(
                    onTap: () => Navigator.of(context).pop(),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: p.text,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Text('Готово', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.bg)),
                    ),
                  ),
                ),
              ),
            ],
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 60),
            children: [
              // 1. ЗВУК И ПОТОК (ALL Web Settings!)
              _card(
                p: p,
                label: 'ЗВУК И ПОТОК',
                badge: 'KODA NATIVE 2.0',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Качество аудио', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.text)),
                    const SizedBox(height: 10),
                    _segmented(
                      p: p,
                      items: const [('std', 'Стандарт'), ('high', 'Высокое'), ('lossless', 'Lossless')],
                      value: s.quality,
                      onSelect: (v) => appState.updateSettings(s.copyWith(quality: v)),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Кроссфейд', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.text)),
                        Text('${s.crossfade} сек', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w700, color: p.lime)),
                      ],
                    ),
                    Slider(
                      value: s.crossfade.toDouble(),
                      min: 0,
                      max: 8,
                      divisions: 8,
                      onChanged: (v) => appState.updateSettings(s.copyWith(crossfade: v.round())),
                    ),
                    const SizedBox(height: 8),
                    Text('Эквалайзер (EQ)', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.text)),
                    const SizedBox(height: 10),
                    Container(
                      height: 56,
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: p.isLight ? p.surface2 : const Color(0xFF0A0A0D),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: p.border),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        crossAxisAlignment: CrossAxisAlignment.end,
                        children: eq.bands.map((b) {
                          return AnimatedContainer(
                            duration: const Duration(milliseconds: 240),
                            curve: Curves.easeOutCubic,
                            width: 24,
                            height: (b * 34).clamp(8.0, 34.0),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [p.lime, p.lime.withValues(alpha: 0.25)],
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
                      children: kEqPresets.map((pr) {
                        final active = s.eq == pr.id;
                        return GestureDetector(
                          onTap: () => appState.updateSettings(s.copyWith(eq: pr.id)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                            decoration: BoxDecoration(
                              color: active ? p.text : p.surface2,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: active ? p.text : p.border),
                            ),
                            child: Text(
                              pr.name,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: active ? p.bg : p.text2,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Text('Audio FX (Varispeed)', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.text)),
                    const SizedBox(height: 10),
                    _segmented(
                      p: p,
                      items: const [('normal', 'Normal'), ('slowed', 'Slowed'), ('sped', 'Sped Up')],
                      value: appState.fxMode,
                      onSelect: (v) => appState.setFx(v),
                    ),
                    const SizedBox(height: 10),
                    _switchTile(
                      p: p,
                      icon: CupertinoIcons.speaker_2_fill,
                      title: 'Нормализация (Sound Check)',
                      subtitle: 'Единый уровень громкости',
                      value: s.soundCheck,
                      onChanged: (v) => appState.updateSettings(s.copyWith(soundCheck: v)),
                    ),
                    _switchTile(
                      p: p,
                      icon: CupertinoIcons.play_fill,
                      title: 'Автовоспроизведение',
                      subtitle: 'Продолжать поток после трека',
                      value: s.autoplay,
                      onChanged: (v) => appState.updateSettings(s.copyWith(autoplay: v)),
                    ),
                    _switchTile(
                      p: p,
                      icon: CupertinoIcons.waveform,
                      title: 'Без ИИ-треков в волне',
                      subtitle: 'Скрывать ИИ-музыку, спидапы и ремиксы',
                      value: appState.waveFilters.noAiTracks,
                      onChanged: (v) => appState.updateWaveFilters(
                        appState.waveFilters.copyWith(noAiTracks: v),
                        launchNow: false,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 2. КОНФИДЕНЦИАЛЬНОСТЬ (ALL 6 Web Toggles!)
              _card(
                p: p,
                label: 'КОНФИДЕНЦИАЛЬНОСТЬ',
                accentLabel: true,
                child: Column(
                  children: [
                    _switchTile(
                      p: p,
                      icon: CupertinoIcons.eye_slash,
                      title: 'Скрыть «Сейчас слушаю»',
                      subtitle: 'Друзья не увидят текущий трек',
                      value: s.hideNowPlaying,
                      onChanged: (v) => appState.updateSettings(s.copyWith(hideNowPlaying: v)),
                    ),
                    _switchTile(
                      p: p,
                      icon: CupertinoIcons.music_note_list,
                      title: 'Скрыть все плейлисты',
                      subtitle: 'Убрать из профиля и общей ленты',
                      value: s.hidePlaylists,
                      onChanged: (v) => appState.updateSettings(s.copyWith(hidePlaylists: v)),
                    ),
                    _switchTile(
                      p: p,
                      icon: CupertinoIcons.heart,
                      title: 'Скрыть «Мне нравится»',
                      subtitle: 'Любимые треки видны только вам',
                      value: s.hideLikes,
                      onChanged: (v) => appState.updateSettings(s.copyWith(hideLikes: v)),
                    ),
                    _switchTile(
                      p: p,
                      icon: CupertinoIcons.person_badge_minus,
                      title: 'Скрыть любимых артистов',
                      subtitle: 'Не показывать артистов в профиле',
                      value: s.hideFavArtists,
                      onChanged: (v) => appState.updateSettings(s.copyWith(hideFavArtists: v)),
                    ),
                    _switchTile(
                      p: p,
                      icon: CupertinoIcons.lock,
                      title: 'Скрыть из поиска друзей',
                      subtitle: 'Профиль не найдут в списке людей',
                      value: s.hideFromSearch,
                      onChanged: (v) => appState.updateSettings(s.copyWith(hideFromSearch: v)),
                    ),
                    _switchTile(
                      p: p,
                      icon: CupertinoIcons.lock_shield,
                      title: 'Приватная сессия',
                      subtitle: 'Не сохранять историю прослушиваний',
                      value: s.privateSession,
                      onChanged: (v) => appState.updateSettings(s.copyWith(privateSession: v)),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 3. ОФОРМЛЕНИЕ И ТЕМА (ALL 4 Themes Live!)
              _card(
                p: p,
                label: 'ОФОРМЛЕНИЕ И ТЕМА',
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Тема приложения', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.text)),
                    const SizedBox(height: 10),
                    _segmented(
                      p: p,
                      items: const [
                        ('system', 'Авто'),
                        ('dark', 'Тёмная'),
                        ('light', 'Светлая'),
                        ('midnight', 'Полночь'),
                      ],
                      value: s.theme,
                      onSelect: (v) => appState.updateSettings(s.copyWith(theme: v)),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 4. ОФЛАЙН И АВТОСКАЧИВАНИЕ (ALL Web Controls + Real LRU Memory Limit!)
              _card(
                p: p,
                label: 'ОФЛАЙН И АВТОСКАЧИВАНИЕ',
                accentLabel: true,
                badge: formatStorageLimitRu(s.offlineLimitGb),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _switchTile(
                      p: p,
                      icon: CupertinoIcons.arrow_down_to_line,
                      title: 'Автоскачивание «Мне нравится»',
                      subtitle: 'Сохранять каждый лайкнутый трек',
                      value: s.autoDownloadLikes,
                      onChanged: (v) => appState.updateSettings(s.copyWith(autoDownloadLikes: v)),
                    ),
                    _switchTile(
                      p: p,
                      icon: CupertinoIcons.arrow_2_circlepath,
                      title: 'Автоскачивание прослушанных',
                      subtitle: 'Сохранять треки при прослушивании',
                      value: s.autoDownloadPlayed,
                      onChanged: (v) => appState.updateSettings(s.copyWith(autoDownloadPlayed: v)),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Лимит памяти', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text)),
                        Text(formatStorageLimitRu(s.offlineLimitGb), style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: p.lime)),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: const [0.5, 1.0, 2.0, 5.0, 10.0, 0.0].map((lim) {
                        final active = s.offlineLimitGb == lim;
                        return GestureDetector(
                          onTap: () => appState.updateSettings(s.copyWith(offlineLimitGb: lim)),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                            decoration: BoxDecoration(
                              color: active ? p.text : p.surface2,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: active ? p.text : p.border),
                            ),
                            child: Text(
                              formatStorageLimitRu(lim),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: active ? p.bg : p.text2,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    Divider(color: p.border, height: 22),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Занято на устройстве', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text)),
                              const SizedBox(height: 2),
                              Text(
                                '${pluralTracksRu(appState.offline.records.length)} • ${appState.offline.formattedSize()}',
                                style: TextStyle(fontSize: 12, color: p.text2),
                              ),
                            ],
                          ),
                        ),
                        TextButton(
                          onPressed: appState.offline.records.isEmpty ? null : appState.clearOfflineStorage,
                          child: Text('Очистить', style: TextStyle(color: p.danger, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 14),

              // 5. ИНТЕРФЕЙС И ТАЙМЕР
              _card(
                p: p,
                label: 'ИНТЕРФЕЙС И ТАЙМЕР',
                badge: appState.sleepMinutes > 0 ? '${appState.sleepMinutes} мин' : null,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _switchTile(
                      p: p,
                      icon: Icons.auto_awesome_rounded,
                      title: 'Амбиент-подсветка',
                      subtitle: 'Свечение от обложки в плеере',
                      value: s.ambient,
                      onChanged: (v) => appState.updateSettings(s.copyWith(ambient: v)),
                    ),
                    _switchTile(
                      p: p,
                      icon: CupertinoIcons.device_phone_portrait,
                      title: 'Тактильный отклик',
                      subtitle: 'Haptics при нажатиях',
                      value: s.haptics,
                      onChanged: (v) => appState.updateSettings(s.copyWith(haptics: v)),
                    ),
                    const SizedBox(height: 10),
                    Text('Таймер сна', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: const [0, 15, 30, 45, 60].map((m) {
                        final active = appState.sleepMinutes == m;
                        return GestureDetector(
                          onTap: () => appState.setSleepTimer(m),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
                            decoration: BoxDecoration(
                              color: active ? p.text : p.surface2,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: active ? p.text : p.border),
                            ),
                            child: Text(
                              m == 0 ? 'Выкл' : '$m мин',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: active ? p.bg : p.text2,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              // 6. АККАУНТ И СИНХРОНИЗАЦИЯ
              if (appState.isLoggedIn && prof != null) ...[
                const SizedBox(height: 14),
                _card(
                  p: p,
                  label: 'АККАУНТ И СИНХРОНИЗАЦИЯ',
                  badge: 'Telegram',
                  child: Column(
                    children: [
                      Row(
                        children: [
                          ClipOval(
                            child: Container(
                              width: 44,
                              height: 44,
                              color: p.surface2,
                              child: prof.avatarUrl.startsWith('http')
                                  ? CachedNetworkImage(imageUrl: prof.avatarUrl, httpHeaders: kImageHeaders, fit: BoxFit.cover, memCacheWidth: 120)
                                  : Icon(CupertinoIcons.person_fill, size: 22, color: p.text2),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(prof.displayName, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700, color: p.text)),
                                if (prof.username.isNotEmpty)
                                  Text(prof.username, style: TextStyle(fontSize: 12.5, color: p.lime)),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 46),
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                            side: BorderSide(color: p.borderHi),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                          ),
                          onPressed: () {
                            appState.syncCloudLibrary();
                            appState.showStatus('Синхронизация с облаком...');
                          },
                          child: Text('Синхронизировать с облаком', textAlign: TextAlign.center, style: TextStyle(color: p.text, fontWeight: FontWeight.w600)),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton(
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 46),
                            padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
                            side: BorderSide(color: p.danger.withValues(alpha: 0.45)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                          ),
                          onPressed: () async {
                            await appState.logout();
                            if (context.mounted) Navigator.of(context).pop();
                          },
                          child: Text('Выйти из аккаунта', textAlign: TextAlign.center, style: TextStyle(color: p.danger, fontWeight: FontWeight.w600)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
        );
      },
    );
  }

  Widget _card({
    required KodaPalette p,
    required String label,
    String? badge,
    bool accentLabel = false,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: p.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.1,
                    color: accentLabel ? p.lime : p.text2,
                  ),
                ),
              ),
              if (badge != null) ...[
                const SizedBox(width: 10),
                Text(
                  badge,
                  style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: p.lime),
                ),
              ],
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }

  Widget _segmented({
    required KodaPalette p,
    required List<(String, String)> items,
    required String value,
    required ValueChanged<String> onSelect,
  }) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: p.text.withValues(alpha: 0.07),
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
                height: 35,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? (p.isLight ? Colors.white : const Color(0xFF2C2C32)) : Colors.transparent,
                  borderRadius: BorderRadius.circular(10),
                  boxShadow: active && p.isLight
                      ? [BoxShadow(color: Colors.black.withValues(alpha: 0.08), blurRadius: 6)]
                      : null,
                ),
                child: Text(
                  item.$2,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: active ? p.text : p.text2,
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
    required KodaPalette p,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: p.surface2,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.border),
            ),
            child: Icon(icon, size: 16, color: p.text),
          ),
          const SizedBox(width: 11),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, height: 1.25, color: p.text),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.5, height: 1.25, color: p.text2),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Transform.scale(
            scale: 0.85,
            alignment: Alignment.centerRight,
            child: CupertinoSwitch(
              value: value,
              activeTrackColor: p.lime,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}
