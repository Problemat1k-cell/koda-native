import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/track_tile.dart';
import 'admin_screen.dart';
import 'artist_studio_screen.dart';
import 'import_screen.dart';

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
                badge: 'KODA 3.0',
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
                        Text('Плавное начало трека', style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.w600, color: p.text)),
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
                      height: 86,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      decoration: BoxDecoration(
                        color: p.surface2,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: p.border),
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: CustomPaint(
                          painter: _EqCurvePainter(eq.bands, p.lime, p.text.withValues(alpha: .08)),
                          child: const SizedBox.expand(),
                        ),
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
                              color: active ? p.surface3 : p.surface2,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: active ? p.text.withValues(alpha: .14) : p.border),
                            ),
                            child: Text(
                              pr.name,
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: active ? p.text : p.text2,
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
                      title: 'Запас громкости',
                      subtitle: 'Снижает уровень до 92% (не анализирует LUFS)',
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
                              color: active ? p.surface3 : p.surface2,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: active ? p.text.withValues(alpha: .14) : p.border),
                            ),
                            child: Text(
                              formatStorageLimitRu(lim),
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: active ? p.text : p.text2,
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
                              color: active ? p.surface3 : p.surface2,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: active ? p.text.withValues(alpha: .14) : p.border),
                            ),
                            child: Text(
                              m == 0 ? 'Выкл' : '$m мин',
                              style: TextStyle(
                                fontSize: 12.5,
                                fontWeight: FontWeight.w600,
                                color: active ? p.text : p.text2,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),

              // 5B. АДМИНИСТРИРОВАНИЕ (Only for Admin!)
              if (appState.isAdmin) ...[
                const SizedBox(height: 14),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [p.lime.withValues(alpha: 0.12), p.surface],
                    ),
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: p.lime.withValues(alpha: 0.34)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('АДМИНИСТРИРОВАНИЕ', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800, letterSpacing: 1.2, color: p.lime)),
                      const SizedBox(height: 12),
                      _navRow(
                        p: p,
                        icon: CupertinoIcons.lock,
                        iconColor: p.lime,
                        title: 'Панель администратора',
                        subtitle: 'Техработы, верификация артистов и модерация треков',
                        onTap: () => Navigator.of(context).push(
                          MaterialPageRoute<void>(builder: (_) => AdminScreen(appState: appState)),
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // 5C. ДЛЯ АРТИСТОВ И ДАННЫЕ (100% Parity with Web Settings!)
              const SizedBox(height: 14),
              _card(
                p: p,
                label: 'ДЛЯ АРТИСТОВ И ДАННЫЕ',
                child: Column(
                  children: [
                    _navRow(
                      p: p,
                      icon: CupertinoIcons.music_mic,
                      iconColor: p.lime,
                      title: 'KODA для артистов',
                      subtitle: 'Верификация и загрузка своих треков',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => ArtistStudioScreen(appState: appState)),
                      ),
                    ),
                    Divider(color: p.border, height: 14),
                    _navRow(
                      p: p,
                      icon: CupertinoIcons.arrow_down_to_line,
                      title: 'Импорт плейлистов',
                      subtitle: 'Яндекс Музыка, Spotify, ссылки и списки',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => ImportScreen(appState: appState)),
                      ),
                    ),
                    Divider(color: p.border, height: 14),
                    _navRow(
                      p: p,
                      icon: CupertinoIcons.share,
                      title: 'Экспорт медиатеки (JSON)',
                      subtitle: 'Скопировать полный бэкап лайков и плейлистов',
                      onTap: () {
                        final jsonStr = appState.exportBackupJson();
                        Clipboard.setData(ClipboardData(text: jsonStr));
                        appState.hapticLight();
                        appState.showStatus('Бэкап медиатеки (JSON) скопирован в буфер');
                      },
                    ),
                    Divider(color: p.border, height: 14),
                    _navRow(
                      p: p,
                      icon: CupertinoIcons.doc_on_clipboard,
                      title: 'Импорт бэкапа (JSON)',
                      subtitle: 'Восстановить треки и плейлисты из JSON',
                      onTap: () => _openJsonImportDialog(context, p),
                    ),
                    if (prof != null && prof.id > 0) ...[
                      Divider(color: p.border, height: 14),
                      Row(
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: p.surface2,
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: p.border),
                            ),
                            child: Icon(CupertinoIcons.person_crop_rectangle, size: 16, color: p.text),
                          ),
                          const SizedBox(width: 11),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('Ваш Telegram ID', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text)),
                                Text(
                                  '${prof.id}${appState.isAdmin ? ' • Администратор' : ''}',
                                  style: TextStyle(fontSize: 12, color: p.text2),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Clipboard.setData(ClipboardData(text: '${prof.id}'));
                              appState.hapticLight();
                              appState.showStatus('Telegram ID скопирован');
                            },
                            child: Text('Копировать', style: TextStyle(color: p.lime, fontWeight: FontWeight.w700)),
                          ),
                        ],
                      ),
                    ],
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
                              child: prof.avatarUrl.isNotEmpty
                                  ? KodaSmartImage(source: prof.avatarUrl, fit: BoxFit.cover, memCacheWidth: 120)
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
        gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [p.surface2.withValues(alpha: .72), p.surface]),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: p.borderHi),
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
                  color: active ? const Color(0xFF2A2E3A) : Colors.transparent,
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, height: 1.2, color: p.text),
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
            scale: 0.78,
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

  Widget _navRow({
    required KodaPalette p,
    required IconData icon,
    Color? iconColor,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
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
              child: Icon(icon, size: 16, color: iconColor ?? p.text),
            ),
            const SizedBox(width: 11),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text)),
                  const SizedBox(height: 1),
                  Text(subtitle, style: TextStyle(fontSize: 11.5, color: p.text2)),
                ],
              ),
            ),
            Icon(CupertinoIcons.chevron_right, size: 15, color: p.text3),
          ],
        ),
      ),
    );
  }

  void _openJsonImportDialog(BuildContext context, KodaPalette p) {
    final ctrl = TextEditingController();
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: p.surface,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) {
        return Padding(
          padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(ctx).viewInsets.bottom + 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Center(child: Container(width: 38, height: 4, decoration: BoxDecoration(color: p.text3, borderRadius: BorderRadius.circular(4)))),
              const SizedBox(height: 14),
              Text('Импорт бэкапа (JSON)', style: TextStyle(fontSize: 19, fontWeight: FontWeight.w800, color: p.text)),
              const SizedBox(height: 10),
              TextField(
                controller: ctrl,
                maxLines: 6,
                style: TextStyle(color: p.text, fontSize: 12.5),
                decoration: InputDecoration(
                  hintText: 'Вставьте JSON-бэкап KODA сюда...',
                  hintStyle: TextStyle(color: p.text3),
                  filled: true,
                  fillColor: p.surface2,
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: p.text,
                    foregroundColor: p.bg,
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  onPressed: () async {
                    if (ctrl.text.trim().isEmpty) return;
                    await appState.importBackupJson(ctrl.text);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: const Text('Восстановить медиатеку', style: TextStyle(fontWeight: FontWeight.w700)),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

}

class _EqCurvePainter extends CustomPainter {
  final List<double> bands;
  final Color accent;
  final Color grid;

  const _EqCurvePainter(this.bands, this.accent, this.grid);

  @override
  void paint(Canvas canvas, Size size) {
    final gridPaint = Paint()
      ..color = grid
      ..strokeWidth = 1
      ..style = PaintingStyle.stroke;
    for (var i = 1; i < 4; i++) {
      final y = size.height * i / 4;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), gridPaint);
    }
    for (var i = 1; i < 5; i++) {
      final x = size.width * i / 5;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), gridPaint);
    }

    final points = <Offset>[];
    for (var i = 0; i < bands.length; i++) {
      final x = bands.length == 1 ? size.width / 2 : size.width * i / (bands.length - 1);
      final y = size.height * (1 - bands[i].clamp(0.08, 0.92));
      points.add(Offset(x, y));
    }
    if (points.length < 2) return;

    final path = Path()..moveTo(points.first.dx, points.first.dy);
    for (var i = 0; i < points.length - 1; i++) {
      final current = points[i];
      final next = points[i + 1];
      final midX = (current.dx + next.dx) / 2;
      path.cubicTo(midX, current.dy, midX, next.dy, next.dx, next.dy);
    }
    final glow = Paint()
      ..color = accent.withValues(alpha: .18)
      ..strokeWidth = 8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7);
    canvas.drawPath(path, glow);
    final line = Paint()
      ..color = accent
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawPath(path, line);
    final dot = Paint()..color = accent;
    for (final point in points) {
      canvas.drawCircle(point, 3.5, dot);
    }
  }

  @override
  bool shouldRepaint(covariant _EqCurvePainter oldDelegate) {
    return oldDelegate.bands != bands || oldDelegate.accent != accent || oldDelegate.grid != grid;
  }
}
