import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../core/theme/koda_theme.dart';
import '../core/ui/koda_artwork.dart';
import '../core/ui/koda_icons.dart';
import '../core/ui/koda_logo.dart';
import '../core/ui/koda_marquee.dart';
import '../core/ui/koda_provider_icons.dart';
import '../core/ui/koda_wave_ribbon.dart';
import '../data/models/koda_models.dart';
import '../features/library/screens/koda_playlist_screen.dart';
import '../features/player/screens/koda_lyrics_screen.dart';
import '../features/player/screens/koda_player_screen.dart';
import '../features/player/widgets/koda_fx_sheet.dart';
import '../features/social/screens/koda_community_screen.dart';
import '../features/stats/screens/koda_stats_screen.dart';
import '../features/taste/screens/koda_taste_screen.dart';
import '../state/koda_store.dart';

/// Full Native Windows / Desktop Studio Shell for KODA Music v5.7.0.
class KodaDesktopShell extends StatefulWidget {
  final KodaStore store;
  final int tabIndex;
  final ValueChanged<int> onSelectTab;
  final VoidCallback onOpenSettings;
  final void Function(String artistName, String picture) onOpenArtist;
  final Widget Function(KodaPalette p) backgroundBuilder;
  final List<Widget> tabViews;

  const KodaDesktopShell({
    super.key,
    required this.store,
    required this.tabIndex,
    required this.onSelectTab,
    required this.onOpenSettings,
    required this.onOpenArtist,
    required this.backgroundBuilder,
    required this.tabViews,
  });

  @override
  State<KodaDesktopShell> createState() => _KodaDesktopShellState();
}

class _KodaDesktopShellState extends State<KodaDesktopShell> {
  String _rightPanel = 'queue'; // 'queue' | 'lyrics' | 'none'
  bool _userToggledRightPanel = false;
  double? _scrubOverride;

  String _lyricsTrackKey = '';
  bool _loadingLyrics = false;
  KodaLyricsResult? _lyricsResult;

  final FocusNode _shortcutFocusNode = FocusNode(debugLabel: 'koda_desktop_shortcuts');

  @override
  void initState() {
    super.initState();
    widget.store.addListener(_onStoreUpdate);
    _syncLyricsIfNeeded();
  }

  @override
  void dispose() {
    widget.store.removeListener(_onStoreUpdate);
    _shortcutFocusNode.dispose();
    super.dispose();
  }

  void _onStoreUpdate() {
    _syncLyricsIfNeeded();
  }

  void _syncLyricsIfNeeded() {
    if (_rightPanel != 'lyrics') return;
    final cur = widget.store.currentTrack;
    if (cur == null) return;
    if (cur.trackKey == _lyricsTrackKey && (_lyricsResult != null || _loadingLyrics)) return;
    _loadLyricsFor(cur);
  }

  Future<void> _loadLyricsFor(KodaTrack track) async {
    setState(() {
      _lyricsTrackKey = track.trackKey;
      _loadingLyrics = true;
      _lyricsResult = null;
    });
    try {
      final dur = widget.store.durationNotifier.value.inSeconds;
      final res = await widget.store.api.fetchLyrics(track, actualDurationSec: dur > 20 ? dur : track.duration);
      if (!mounted || track.trackKey != _lyricsTrackKey) return;
      setState(() {
        _lyricsResult = res;
        _loadingLyrics = false;
      });
    } catch (_) {
      if (!mounted || track.trackKey != _lyricsTrackKey) return;
      setState(() {
        _lyricsResult = const KodaLyricsResult();
        _loadingLyrics = false;
      });
    }
  }

  bool _isTypingInTextField() {
    final primary = FocusManager.instance.primaryFocus;
    if (primary == null) return false;
    final ctx = primary.context;
    if (ctx == null) return false;
    if (ctx.widget is EditableText) return true;
    return ctx.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;
    final ctrl = HardwareKeyboard.instance.isControlPressed || HardwareKeyboard.instance.isMetaPressed;

    if (ctrl) {
      if (key == LogicalKeyboardKey.arrowRight) {
        unawaited(widget.store.nextTrack());
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowLeft) {
        unawaited(widget.store.previousTrack());
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowUp) {
        unawaited(widget.store.setVolume((widget.store.volume + 0.08).clamp(0.0, 1.0)));
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.arrowDown) {
        unawaited(widget.store.setVolume((widget.store.volume - 0.08).clamp(0.0, 1.0)));
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyM) {
        unawaited(widget.store.toggleMute());
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyL) {
        final cur = widget.store.currentTrack;
        if (cur != null) unawaited(widget.store.toggleLike(cur));
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.keyK || key == LogicalKeyboardKey.keyF) {
        widget.onSelectTab(2);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.digit1) {
        widget.onSelectTab(0);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.digit2) {
        widget.onSelectTab(1);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.digit3) {
        widget.onSelectTab(2);
        return KeyEventResult.handled;
      }
      if (key == LogicalKeyboardKey.digit4) {
        widget.onSelectTab(3);
        return KeyEventResult.handled;
      }
    }

    if (!_isTypingInTextField() && key == LogicalKeyboardKey.space) {
      unawaited(widget.store.togglePlayPause());
      return KeyEventResult.handled;
    }

    return KeyEventResult.ignored;
  }

  void _toggleRightPanel(String target) {
    setState(() {
      _userToggledRightPanel = true;
      _rightPanel = (_rightPanel == target) ? 'none' : target;
    });
    if (_rightPanel == 'lyrics') {
      _syncLyricsIfNeeded();
    }
  }

  void _openFullPlayer() {
    if (widget.store.currentTrack == null) return;
    Navigator.of(context).push(
      PageRouteBuilder<void>(
        transitionDuration: const Duration(milliseconds: 280),
        reverseTransitionDuration: const Duration(milliseconds: 220),
        pageBuilder: (ctx, anim, secAnim) => KodaPlayerScreen(
          store: widget.store,
          onOpenArtist: widget.onOpenArtist,
        ),
        transitionsBuilder: (ctx, anim, secAnim, child) {
          return FadeTransition(
            opacity: CurvedAnimation(parent: anim, curve: Curves.easeOutCubic),
            child: child,
          );
        },
      ),
    );
  }

  void _openFullLyrics() {
    if (widget.store.currentTrack == null) return;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (ctx) => KodaLyricsScreen(store: widget.store)),
    );
  }

  void _openCreatePlaylistDialog(KodaPalette p) {
    final ctrl = TextEditingController();
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: p.borderHi, width: 0.8),
        ),
        title: Text('Новый плейлист', style: KodaType.title(p.text, size: 18, weight: FontWeight.w700)),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          style: KodaType.body(p.text),
          decoration: InputDecoration(
            hintText: 'Название плейлиста...',
            hintStyle: KodaType.body(p.text3),
            filled: true,
            fillColor: p.surface2,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: p.border),
            ),
          ),
          onSubmitted: (val) {
            if (val.trim().isNotEmpty) {
              widget.store.createPlaylist(val.trim());
              Navigator.of(ctx).pop();
            }
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text('Отмена', style: KodaType.body(p.text2)),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: p.lime,
              foregroundColor: Colors.black,
            ),
            onPressed: () {
              final val = ctrl.text.trim();
              if (val.isNotEmpty) {
                widget.store.createPlaylist(val);
                Navigator.of(ctx).pop();
              }
            },
            child: const Text('Создать'),
          ),
        ],
      ),
    );
  }

  void _openPlaylist(KodaPlaylist pl) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => KodaPlaylistScreen(
          title: pl.title,
          subtitle: '${pluralTracksRu(pl.tracks.length)} · KODA',
          cover: pl.cover,
          initialTracks: pl.tracks,
          store: widget.store,
          ownPlaylistId: pl.id,
          onOpenArtist: widget.onOpenArtist,
        ),
      ),
    );
  }

  void _openLikesPlaylist() {
    final likes = widget.store.likes;
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (ctx) => KodaPlaylistScreen(
          title: 'Избранное',
          subtitle: pluralTracksRu(likes.length),
          cover: likes.isNotEmpty ? likes.first.cover : '',
          initialTracks: likes,
          store: widget.store,
          onOpenArtist: widget.onOpenArtist,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = KodaPalette.of(context);
    final width = MediaQuery.of(context).size.width;
    final showRightPanel = _userToggledRightPanel
        ? (_rightPanel != 'none' && width >= 1020)
        : (width >= 1160);
    final effectiveRightMode = _rightPanel == 'none' ? 'queue' : _rightPanel;

    return Focus(
      focusNode: _shortcutFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: Scaffold(
        backgroundColor: p.bg,
        body: Stack(
          fit: StackFit.expand,
          children: [
            widget.backgroundBuilder(p),
            Column(
              children: [
                Expanded(
                  child: Row(
                    children: [
                      _buildSidebar(p),
                      VerticalDivider(width: 1, thickness: 1, color: p.border),
                      Expanded(
                        child: Column(
                          children: [
                            _buildTopDesktopBar(p, showRightPanel, effectiveRightMode),
                            Expanded(
                              child: Center(
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(maxWidth: 1160),
                                  child: IndexedStack(
                                    index: widget.tabIndex,
                                    children: widget.tabViews,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      if (showRightPanel) ...[
                        VerticalDivider(width: 1, thickness: 1, color: p.border),
                        _buildRightPanel(p, effectiveRightMode),
                      ],
                    ],
                  ),
                ),
                Divider(height: 1, thickness: 1, color: p.border),
                _buildBottomDesktopBar(p, showRightPanel, effectiveRightMode),
              ],
            ),
            if (widget.store.statusMessage != null)
              Positioned(
                right: showRightPanel ? 344 : 24,
                bottom: 98,
                child: IgnorePointer(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    decoration: BoxDecoration(
                      color: p.surface2,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: p.borderHi, width: 0.9),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: p.isLight ? 0.14 : 0.45),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: Text(
                      widget.store.statusMessage!,
                      style: KodaType.caption(p.text, size: 12.5, weight: FontWeight.w600),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildSidebar(KodaPalette p) {
    final store = widget.store;
    final prof = store.profile;
    final s = store.settings;
    final sidebarBg = p.surface.withValues(alpha: s.glassEnabled ? 0.88 : 0.98);
    final onLimeColor = p.lime.computeLuminance() > 0.45 ? Colors.black : Colors.white;

    Widget navItem({
      required int idx,
      required String label,
      required KodaIcon icon,
      required String shortcut,
    }) {
      final active = widget.tabIndex == idx;
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        child: Material(
          color: active ? p.lime : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            hoverColor: active ? p.lime : p.surface2,
            onTap: () => widget.onSelectTab(idx),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              child: Row(
                children: [
                  KodaVectorIcon(
                    icon,
                    size: 19,
                    color: active ? onLimeColor : p.text2,
                    filled: active,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      label,
                      style: KodaType.body(
                        active ? onLimeColor : p.text,
                        size: 13.5,
                        weight: active ? FontWeight.w700 : FontWeight.w600,
                      ),
                    ),
                  ),
                  if (!active)
                    Text(shortcut, style: KodaType.monoStyle(p.text3, size: 10)),
                ],
              ),
            ),
          ),
        ),
      );
    }

    Widget quickLink({
      required String label,
      required KodaIcon icon,
      required VoidCallback onTap,
    }) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 1.5),
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(10),
          child: InkWell(
            borderRadius: BorderRadius.circular(10),
            hoverColor: p.surface2,
            onTap: onTap,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              child: Row(
                children: [
                  KodaVectorIcon(icon, size: 16, color: p.text3),
                  const SizedBox(width: 11),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KodaType.caption(p.text2, size: 12.5, weight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      width: 244,
      color: sidebarBg,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 16, 14),
            child: Row(
              children: [
                KodaLogoMark(size: 28, dotGlow: store.isPlaying ? 0.85 : 0.25),
                const SizedBox(width: 10),
                Text('KODA', style: KodaType.title(p.text, size: 18, weight: FontWeight.w800)),
                const SizedBox(width: 6),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: p.lime.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(6),
                    border: Border.all(color: p.lime.withValues(alpha: 0.35), width: 0.7),
                  ),
                  child: Text(
                    'PC',
                    style: KodaType.monoStyle(p.lime, size: 9.5, weight: FontWeight.w700),
                  ),
                ),
              ],
            ),
          ),
          navItem(idx: 0, label: 'Эфир', icon: KodaIcon.home, shortcut: 'Ctrl+1'),
          navItem(idx: 2, label: 'Поиск', icon: KodaIcon.search, shortcut: 'Ctrl+K'),
          navItem(idx: 1, label: 'Медиатека', icon: KodaIcon.library, shortcut: 'Ctrl+2'),
          navItem(idx: 3, label: 'Профиль', icon: KodaIcon.profile, shortcut: 'Ctrl+4'),
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Divider(height: 1, color: p.border),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 16, 4),
            child: Text('СТУДИЯ', style: KodaType.monoStyle(p.text3, size: 10, weight: FontWeight.w700)),
          ),
          quickLink(
            label: 'Вкус и волна',
            icon: KodaIcon.wave,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (ctx) => KodaTasteScreen(store: store)),
            ),
          ),
          quickLink(
            label: 'Статистика',
            icon: KodaIcon.chartBar,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (ctx) => KodaStatsScreen(store: store, onOpenArtist: widget.onOpenArtist),
              ),
            ),
          ),
          quickLink(
            label: 'Сообщество',
            icon: KodaIcon.users,
            onTap: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (ctx) => KodaCommunityScreen(store: store, onOpenArtist: widget.onOpenArtist),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Divider(height: 1, color: p.border),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 12, 4),
            child: Row(
              children: [
                Expanded(
                  child: Text('ПЛЕЙЛИСТЫ', style: KodaType.monoStyle(p.text3, size: 10, weight: FontWeight.w700)),
                ),
                Tooltip(
                  message: 'Создать плейлист',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => _openCreatePlaylistDialog(p),
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: KodaVectorIcon(KodaIcon.plus, size: 15, color: p.text2),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(vertical: 2),
              children: [
                quickLink(
                  label: 'Избранное (${store.likes.length})',
                  icon: KodaIcon.heartFilled,
                  onTap: _openLikesPlaylist,
                ),
                for (final pl in store.playlists)
                  quickLink(
                    label: pl.title,
                    icon: KodaIcon.musicNote,
                    onTap: () => _openPlaylist(pl),
                  ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 6, 12, 8),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => _openCreatePlaylistDialog(p),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: p.border, width: 0.8),
                      ),
                      child: Row(
                        children: [
                          KodaVectorIcon(KodaIcon.plus, size: 14, color: p.lime),
                          const SizedBox(width: 8),
                          Text(
                            'Создать плейлист',
                            style: KodaType.caption(p.text2, size: 12, weight: FontWeight.w600),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          Divider(height: 1, color: p.border),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 10, 10),
            child: Row(
              children: [
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(12),
                    onTap: () => widget.onSelectTab(3),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
                      child: Row(
                        children: [
                          Stack(
                            clipBehavior: Clip.none,
                            children: [
                              ClipOval(
                                child: SizedBox(
                                  width: 32,
                                  height: 32,
                                  child: (prof != null && prof.avatarUrl.isNotEmpty)
                                      ? KodaSmartImage(source: prof.avatarUrl, fit: BoxFit.cover, memCacheWidth: 96)
                                      : Container(
                                          color: p.lime.withValues(alpha: 0.16),
                                          alignment: Alignment.center,
                                          child: Text(
                                            (prof?.displayName.isNotEmpty == true)
                                                ? prof!.displayName[0].toUpperCase()
                                                : 'K',
                                            style: KodaType.caption(p.lime, size: 13, weight: FontWeight.w800),
                                          ),
                                        ),
                                ),
                              ),
                              Positioned(
                                right: -1,
                                bottom: -1,
                                child: Container(
                                  width: 9,
                                  height: 9,
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF34D399),
                                    shape: BoxShape.circle,
                                    border: Border.all(color: p.surface, width: 1.5),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  prof?.displayName ?? 'Слушатель KODA',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: KodaType.caption(p.text, size: 12.5, weight: FontWeight.w700),
                                ),
                                Text(
                                  'KODA v${KodaStore.appVersion}',
                                  style: KodaType.monoStyle(p.text3, size: 9.5),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                Tooltip(
                  message: 'Настройки',
                  child: IconButton(
                    icon: KodaVectorIcon(KodaIcon.settings, size: 18, color: p.text2),
                    onPressed: widget.onOpenSettings,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTopDesktopBar(KodaPalette p, bool showRightPanel, String rightMode) {
    final store = widget.store;
    final isRu = store.chartRegion == 'RU';
    return Container(
      height: 54,
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: p.bg.withValues(alpha: 0.72),
        border: Border(bottom: BorderSide(color: p.border, width: 0.8)),
      ),
      child: Row(
        children: [
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => widget.onSelectTab(2),
            child: Container(
              width: 300,
              height: 36,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.border, width: 0.8),
              ),
              child: Row(
                children: [
                  KodaVectorIcon(KodaIcon.search, size: 15, color: p.text3),
                  const SizedBox(width: 9),
                  Expanded(
                    child: Text(
                      'Исполнители, треки, альбомы...',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: KodaType.caption(p.text3, size: 12.5),
                    ),
                  ),
                  Text('Ctrl+K', style: KodaType.monoStyle(p.text3, size: 10)),
                ],
              ),
            ),
          ),
          const Spacer(),
          InkWell(
            borderRadius: BorderRadius.circular(999),
            onTap: () => store.loadChart(isRu ? 'GLOBAL' : 'RU'),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: p.border, width: 0.8),
              ),
              child: Row(
                children: [
                  KodaVectorIcon(KodaIcon.globe, size: 13, color: p.lime),
                  const SizedBox(width: 6),
                  Text(
                    isRu ? 'RU / GLOBAL' : 'GLOBAL / RU',
                    style: KodaType.monoStyle(p.text2, size: 10.5, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          _topChip(
            p,
            icon: KodaIcon.lyrics,
            label: 'Текст',
            active: showRightPanel && rightMode == 'lyrics',
            onTap: () => _toggleRightPanel('lyrics'),
          ),
          const SizedBox(width: 6),
          _topChip(
            p,
            icon: KodaIcon.queue,
            label: 'Очередь',
            active: showRightPanel && rightMode == 'queue',
            onTap: () => _toggleRightPanel('queue'),
          ),
        ],
      ),
    );
  }

  Widget _topChip(
    KodaPalette p, {
    required KodaIcon icon,
    required String label,
    required bool active,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: active ? p.lime.withValues(alpha: 0.14) : p.surface,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: active ? p.lime.withValues(alpha: 0.45) : p.border,
            width: 0.8,
          ),
        ),
        child: Row(
          children: [
            KodaVectorIcon(icon, size: 14, color: active ? p.lime : p.text2),
            const SizedBox(width: 6),
            Text(
              label,
              style: KodaType.caption(active ? p.lime : p.text2, size: 12, weight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRightPanel(KodaPalette p, String mode) {
    final store = widget.store;
    final s = store.settings;
    return Container(
      width: 320,
      color: p.surface.withValues(alpha: s.glassEnabled ? 0.88 : 0.98),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 14, 12, 10),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        mode == 'lyrics' ? 'Текст песни' : 'Очередь',
                        style: KodaType.title(p.text, size: 16, weight: FontWeight.w700),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        mode == 'lyrics'
                            ? (store.currentTrack?.title ?? 'Нет активного трека')
                            : pluralTracksRu(store.queue.length),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: KodaType.caption(p.text3, size: 11.5),
                      ),
                    ],
                  ),
                ),
                if (mode == 'queue' && store.queue.length > 1)
                  TextButton(
                    onPressed: store.clearUpcomingQueue,
                    style: TextButton.styleFrom(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      minimumSize: Size.zero,
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      backgroundColor: p.surface2,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                    child: Text('Очистить', style: KodaType.caption(p.text2, size: 11.5, weight: FontWeight.w600)),
                  ),
                if (mode == 'lyrics' && store.currentTrack != null)
                  IconButton(
                    tooltip: 'Открыть на весь экран',
                    icon: KodaVectorIcon(KodaIcon.externalLink, size: 16, color: p.text2),
                    onPressed: _openFullLyrics,
                  ),
              ],
            ),
          ),
          Divider(height: 1, color: p.border),
          Expanded(
            child: mode == 'lyrics' ? _buildSideLyrics(p) : _buildSideQueue(p),
          ),
        ],
      ),
    );
  }

  Widget _buildSideQueue(KodaPalette p) {
    final store = widget.store;
    final q = store.queue;
    if (q.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              KodaVectorIcon(KodaIcon.queue, size: 34, color: p.text3),
              const SizedBox(height: 10),
              Text('Очередь пуста', style: KodaType.body(p.text2, weight: FontWeight.w600)),
              const SizedBox(height: 4),
              Text(
                'Запустите «Мою волну» или выберите любой трек',
                textAlign: TextAlign.center,
                style: KodaType.caption(p.text3, size: 12),
              ),
            ],
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 10),
      itemCount: q.length,
      itemBuilder: (ctx, i) {
        final t = q[i];
        final isCur = i == store.queueIndex;
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Material(
            color: isCur ? p.surface2 : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            child: InkWell(
              borderRadius: BorderRadius.circular(12),
              hoverColor: p.surface2.withValues(alpha: 0.7),
              onTap: () => store.playQueueAt(i),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                decoration: isCur
                    ? BoxDecoration(
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: p.lime.withValues(alpha: 0.35), width: 0.8),
                      )
                    : null,
                child: Row(
                  children: [
                    KodaCoverArt(
                      url: t.cover,
                      size: 42,
                      radius: 8,
                      fallbackArtist: t.primaryArtist,
                      fallbackTitle: t.title,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            t.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KodaType.caption(
                              isCur ? p.lime : p.text,
                              size: 12.5,
                              weight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            t.artist,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KodaType.caption(p.text3, size: 11.5),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    if (isCur)
                      KodaMiniWaveBars(playing: store.isPlaying, color: p.lime)
                    else ...[
                      Text(
                        t.duration > 0 ? formatDurationSec(t.duration) : '',
                        style: KodaType.monoStyle(p.text3, size: 10.5),
                      ),
                      const SizedBox(width: 4),
                      InkWell(
                        borderRadius: BorderRadius.circular(8),
                        onTap: () => store.removeFromQueue(i),
                        child: Padding(
                          padding: const EdgeInsets.all(4),
                          child: KodaVectorIcon(KodaIcon.close, size: 13, color: p.text3),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildSideLyrics(KodaPalette p) {
    final store = widget.store;
    final cur = store.currentTrack;
    if (cur == null) {
      return Center(
        child: Text('Включите трек, чтобы увидеть текст', style: KodaType.caption(p.text3, size: 12.5)),
      );
    }
    if (_loadingLyrics) {
      return Center(child: CircularProgressIndicator(strokeWidth: 2, color: p.lime));
    }
    final res = _lyricsResult;
    if (res == null || res.lines.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              KodaVectorIcon(KodaIcon.lyrics, size: 32, color: p.text3),
              const SizedBox(height: 10),
              Text('Текст не найден', style: KodaType.body(p.text2, weight: FontWeight.w600)),
              const SizedBox(height: 8),
              TextButton(
                onPressed: () => _loadLyricsFor(cur),
                child: Text('Повторить поиск', style: KodaType.caption(p.lime, weight: FontWeight.w700)),
              ),
            ],
          ),
        ),
      );
    }

    return ValueListenableBuilder<Duration>(
      valueListenable: store.positionNotifier,
      builder: (ctx, pos, child) {
        final offsetMs = store.lyricOffsetMs(cur.trackKey);
        final adjMs = pos.inMilliseconds + offsetMs;
        int activeIdx = -1;
        if (res.synced) {
          for (int i = 0; i < res.lines.length; i++) {
            if (adjMs >= res.lines[i].time.inMilliseconds) {
              activeIdx = i;
            } else {
              break;
            }
          }
        }
        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          itemCount: res.lines.length,
          itemBuilder: (c, i) {
            final line = res.lines[i];
            final active = res.synced && i == activeIdx;
            final past = res.synced && activeIdx >= 0 && i < activeIdx;
            return InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: res.synced ? () => store.seekTo(line.time) : null,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
                child: AnimatedDefaultTextStyle(
                  duration: const Duration(milliseconds: 220),
                  style: KodaType.body(
                    active ? p.text : (past ? p.text3 : p.text2),
                    size: active ? 15.5 : 13.5,
                    weight: active ? FontWeight.w800 : FontWeight.w500,
                  ),
                  child: Text(line.text),
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildBottomDesktopBar(KodaPalette p, bool showRightPanel, String rightMode) {
    final store = widget.store;
    final cur = store.currentTrack;
    final liked = cur != null && store.isLiked(cur);
    final s = store.settings;
    final onLimeColor = p.lime.computeLuminance() > 0.45 ? Colors.black : Colors.white;

    return Container(
      height: 84,
      padding: const EdgeInsets.symmetric(horizontal: 18),
      color: p.surface.withValues(alpha: s.glassEnabled ? 0.94 : 1.0),
      child: Row(
        children: [
          // LEFT: Track Cover & Info
          Expanded(
            flex: 3,
            child: cur == null
                ? Row(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          color: p.surface2,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: p.border),
                        ),
                        child: Center(child: KodaVectorIcon(KodaIcon.musicNote, size: 22, color: p.text3)),
                      ),
                      const SizedBox(width: 12),
                      Text('Ничего не играет', style: KodaType.caption(p.text3, size: 13)),
                    ],
                  )
                : Row(
                    children: [
                      Tooltip(
                        message: 'Открыть полноэкранный плеер',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(10),
                          onTap: _openFullPlayer,
                          child: Hero(
                            tag: 'koda_active_cover',
                            child: KodaCoverArt(
                              url: cur.cover,
                              size: 54,
                              radius: 10,
                              fallbackArtist: cur.primaryArtist,
                              fallbackTitle: cur.title,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: InkWell(
                                    onTap: _openFullPlayer,
                                    child: KodaMarqueeText(
                                      text: cur.title,
                                      style: KodaType.body(p.text, size: 13.5, weight: FontWeight.w700),
                                    ),
                                  ),
                                ),
                                if (s.showProviderBadges) ...[
                                  const SizedBox(width: 6),
                                  KodaProviderIcon(cur.provider, size: 15),
                                ],
                              ],
                            ),
                            const SizedBox(height: 2),
                            InkWell(
                              onTap: () => widget.onOpenArtist(cur.primaryArtist, cur.cover),
                              child: Text(
                                cur.artist,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: KodaType.caption(p.text2, size: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Tooltip(
                        message: liked ? 'Убрать из избранного (Ctrl+L)' : 'Нравится (Ctrl+L)',
                        child: IconButton(
                          icon: KodaVectorIcon(
                            liked ? KodaIcon.heartFilled : KodaIcon.heart,
                            size: 19,
                            color: liked ? p.lime : p.text2,
                          ),
                          onPressed: () => store.toggleLike(cur),
                        ),
                      ),
                    ],
                  ),
          ),

          // CENTER: Transport + Scrubber
          Expanded(
            flex: 4,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Tooltip(
                      message: 'Перемешать',
                      child: IconButton(
                        iconSize: 18,
                        constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                        padding: EdgeInsets.zero,
                        icon: KodaVectorIcon(
                          KodaIcon.shuffle,
                          size: 16,
                          color: store.shuffle ? p.lime : p.text3,
                        ),
                        onPressed: store.toggleShuffle,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'Предыдущий (Ctrl+←)',
                      child: IconButton(
                        iconSize: 20,
                        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
                        padding: EdgeInsets.zero,
                        icon: KodaVectorIcon(KodaIcon.prev, size: 19, color: p.text),
                        onPressed: () => store.previousTrack(),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Tooltip(
                      message: 'Воспроизведение / Пауза (Space)',
                      child: Material(
                        color: p.lime,
                        shape: const CircleBorder(),
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => store.togglePlayPause(),
                          child: SizedBox(
                            width: 38,
                            height: 38,
                            child: Center(
                              child: store.loadingTrack
                                  ? SizedBox(
                                      width: 16,
                                      height: 16,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: onLimeColor,
                                      ),
                                    )
                                  : KodaVectorIcon(
                                      store.isPlaying ? KodaIcon.pause : KodaIcon.play,
                                      size: 18,
                                      color: onLimeColor,
                                    ),
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Tooltip(
                      message: 'Следующий (Ctrl+→)',
                      child: IconButton(
                        iconSize: 20,
                        constraints: const BoxConstraints.tightFor(width: 36, height: 36),
                        padding: EdgeInsets.zero,
                        icon: KodaVectorIcon(KodaIcon.next, size: 19, color: p.text),
                        onPressed: () => store.nextTrack(),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Tooltip(
                      message: 'Повтор',
                      child: IconButton(
                        iconSize: 18,
                        constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                        padding: EdgeInsets.zero,
                        icon: KodaVectorIcon(
                          store.repeatMode == KodaRepeatMode.one ? KodaIcon.repeatOne : KodaIcon.repeat,
                          size: 16,
                          color: store.repeatMode == KodaRepeatMode.off ? p.text3 : p.lime,
                        ),
                        onPressed: store.cycleRepeatMode,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 2),
                ValueListenableBuilder<Duration>(
                  valueListenable: store.positionNotifier,
                  builder: (ctx1, pos, child1) {
                    return ValueListenableBuilder<Duration>(
                      valueListenable: store.durationNotifier,
                      builder: (ctx2, dur, child2) {
                        final totalMs = dur.inMilliseconds > 0
                            ? dur.inMilliseconds
                            : ((cur?.duration ?? 0) * 1000);
                        final maxMs = totalMs > 0 ? totalMs.toDouble() : 1.0;
                        final curFrac = _scrubOverride ??
                            (totalMs > 0 ? (pos.inMilliseconds / maxMs).clamp(0.0, 1.0) : 0.0);
                        final dispSec = _scrubOverride != null
                            ? ((_scrubOverride! * maxMs) / 1000).round()
                            : pos.inSeconds;

                        return Row(
                          children: [
                            SizedBox(
                              width: 38,
                              child: Text(
                                formatDurationSec(dispSec),
                                textAlign: TextAlign.right,
                                style: KodaType.monoStyle(p.text3, size: 10.5),
                              ),
                            ),
                            Expanded(
                              child: SliderTheme(
                                data: SliderTheme.of(context).copyWith(
                                  trackHeight: 3.2,
                                  thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5.5),
                                  overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
                                  activeTrackColor: p.lime,
                                  inactiveTrackColor: p.borderHi,
                                  thumbColor: p.lime,
                                ),
                                child: Slider(
                                  value: curFrac.clamp(0.0, 1.0),
                                  onChanged: cur == null
                                      ? null
                                      : (v) => setState(() => _scrubOverride = v),
                                  onChangeEnd: cur == null
                                      ? null
                                      : (v) {
                                          setState(() => _scrubOverride = null);
                                          if (totalMs > 0) {
                                            store.seekTo(Duration(milliseconds: (v * maxMs).round()));
                                          }
                                        },
                                ),
                              ),
                            ),
                            SizedBox(
                              width: 38,
                              child: Text(
                                formatDurationSec((totalMs / 1000).round()),
                                style: KodaType.monoStyle(p.text3, size: 10.5),
                              ),
                            ),
                          ],
                        );
                      },
                    );
                  },
                ),
              ],
            ),
          ),

          // RIGHT: EQ/FX, Lyrics, Queue, Real Volume Slider, Fullscreen
          Expanded(
            flex: 3,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                Tooltip(
                  message: 'Эквалайзер и эффекты',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => showKodaFxSheet(context, store),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: store.fx.isModified ? p.lime.withValues(alpha: 0.14) : p.surface2,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: store.fx.isModified ? p.lime.withValues(alpha: 0.45) : p.border,
                          width: 0.8,
                        ),
                      ),
                      child: Text(
                        'EQ / FX',
                        style: KodaType.monoStyle(
                          store.fx.isModified ? p.lime : p.text2,
                          size: 10.5,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                Tooltip(
                  message: 'Текст песни',
                  child: IconButton(
                    constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                    padding: EdgeInsets.zero,
                    icon: KodaVectorIcon(
                      KodaIcon.lyrics,
                      size: 17,
                      color: (showRightPanel && rightMode == 'lyrics') ? p.lime : p.text2,
                    ),
                    onPressed: () => _toggleRightPanel('lyrics'),
                  ),
                ),
                Tooltip(
                  message: 'Очередь',
                  child: IconButton(
                    constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                    padding: EdgeInsets.zero,
                    icon: KodaVectorIcon(
                      KodaIcon.queue,
                      size: 17,
                      color: (showRightPanel && rightMode == 'queue') ? p.lime : p.text2,
                    ),
                    onPressed: () => _toggleRightPanel('queue'),
                  ),
                ),
                const SizedBox(width: 4),
                Tooltip(
                  message: store.isMuted ? 'Включить звук (Ctrl+M)' : 'Без звука (Ctrl+M)',
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: () => store.toggleMute(),
                    child: Padding(
                      padding: const EdgeInsets.all(6),
                      child: Icon(
                        store.isMuted || store.volume <= 0.01
                            ? Icons.volume_off_rounded
                            : (store.volume < 0.5 ? Icons.volume_down_rounded : Icons.volume_up_rounded),
                        size: 18,
                        color: store.isMuted ? p.text3 : p.text2,
                      ),
                    ),
                  ),
                ),
                SizedBox(
                  width: 96,
                  child: SliderTheme(
                    data: SliderTheme.of(context).copyWith(
                      trackHeight: 3.0,
                      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5.0),
                      overlayShape: const RoundSliderOverlayShape(overlayRadius: 10),
                      activeTrackColor: p.text,
                      inactiveTrackColor: p.borderHi,
                      thumbColor: p.text,
                    ),
                    child: Slider(
                      value: store.volume.clamp(0.0, 1.0),
                      onChanged: (v) => store.setVolume(v),
                    ),
                  ),
                ),
                Tooltip(
                  message: 'Полноэкранный плеер',
                  child: IconButton(
                    constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                    padding: EdgeInsets.zero,
                    icon: KodaVectorIcon(KodaIcon.focus, size: 17, color: p.text2),
                    onPressed: cur == null ? null : _openFullPlayer,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
