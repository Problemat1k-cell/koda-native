import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../main.dart';
import 'koda_desktop_shell.dart';
import '../core/theme/koda_theme.dart';
import '../core/ui/koda_artwork.dart';
import '../core/ui/koda_icons.dart';
import '../core/ui/koda_splash.dart';
import '../data/models/koda_models.dart';
import '../features/artist/screens/koda_artist_screen.dart';
import '../features/library/screens/koda_playlist_screen.dart';
import '../features/profile/screens/koda_friend_profile_screen.dart';
import '../features/home/screens/koda_home_screen.dart';
import '../features/library/screens/koda_library_screen.dart';
import '../features/onboarding/screens/koda_onboarding_screen.dart';
import '../features/player/screens/koda_player_screen.dart';
import '../features/player/widgets/koda_mini_player.dart';
import '../features/profile/screens/koda_profile_screen.dart';
import '../features/search/screens/koda_search_screen.dart';
import '../features/settings/screens/koda_settings_screen.dart';
import '../state/koda_store.dart';

/// KODA v5.4 Shell:
/// - True Single-Instance Liquid Glass Spatial Morph Dock (zero double-ghosting, 120fps physics!):
///   One continuous AnimationController (`0.0 -> 1.0`) smoothly glides the SAME mini-player down
///   and narrows it right between two floating frosted-glass circular orbs (`[Active Tab] [Player] [Search]`),
///   while the full 4-icon Liquid Glass dock gracefully dissolves underneath.
/// - Clean icon-only modern flagship dock by default (optional labels toggle in Settings → Вид).
/// - Global Dynamic Island / status-bar top protection scrim across all tabs + clean iOS keyboard hide.
class KodaShell extends StatefulWidget {
  final KodaStore store;
  const KodaShell({super.key, required this.store});

  @override
  State<KodaShell> createState() => _KodaShellState();
}

class _KodaShellState extends State<KodaShell> with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  bool _wasBackgrounded = false;
  DateTime? _inactiveSince;
  bool _playerRouteActive = false;
  DateTime _lastSystemActionAt = DateTime.fromMillisecondsSinceEpoch(0);
  DateTime _lastAutoOpenAt = DateTime.fromMillisecondsSinceEpoch(0);
  int _tabIndex = 0;
  bool _showSplash = true;
  bool _dockCollapsed = false;
  double _scrollAccum = 0.0;

  late final AnimationController _morphCtrl;
  late final Animation<double> _morphAnim;

  @override
  void initState() {
    super.initState();
    _morphCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
      reverseDuration: const Duration(milliseconds: 300),
    );
    _morphAnim = CurvedAnimation(
      parent: _morphCtrl,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeOutQuart,
    );
    WidgetsBinding.instance.addObserver(this);
    _initNativeSystemChannel();
  }

  void _initNativeSystemChannel() {
    if (!Platform.isIOS && !Platform.isAndroid) return;
    const ch = MethodChannel('com.koda.player/system');
    ch.setMethodCallHandler((call) async {
      if (call.method == 'onSystemAction' && call.arguments is String) {
        _handleSystemAction(call.arguments as String);
      }
    });
    unawaited(
      ch.invokeMethod<String>('getInitialAction').then((act) {
        if (act != null && act.isNotEmpty && mounted) {
          Future.delayed(const Duration(milliseconds: 500), () {
            if (mounted) _handleSystemAction(act);
          });
        }
      }).catchError((_) {}),
    );
  }

  void _handleSystemAction(String action) {
    if (action != 'resume_from_island') {
      _lastSystemActionAt = DateTime.now();
    }
    final store = widget.store;
    if (action.startsWith('auth_linked:')) {
      final tok = action.substring('auth_linked:'.length).trim();
      if (tok.isNotEmpty) {
        unawaited(store.loginWithSessionToken(tok, providerLabel: 'Google', linked: true));
      }
      return;
    }
    if (action.startsWith('auth_token:')) {
      final tok = action.substring('auth_token:'.length).trim();
      if (tok.isNotEmpty) {
        unawaited(store.loginWithSessionToken(tok, providerLabel: 'Google'));
      }
      return;
    }
    if (action.startsWith('deep_link:')) {
      final rawUrl = action.substring('deep_link:'.length).trim();
      unawaited(_handleKodaDeepLink(rawUrl));
      return;
    }
    switch (action) {
      case 'wave':
        _setTab(0);
        if (store.waveTracks.isNotEmpty) {
          unawaited(store.playTracks(store.waveTracks, 0, contextLabel: 'Моя волна · ${store.waveConfig.scenario.label}'));
        } else {
          unawaited(store.refreshWave(startPlayback: true));
        }
        break;
      case 'search':
        _setTab(2);
        break;
      case 'likes':
        _setTab(1);
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => KodaPlaylistScreen(
              title: 'Мне нравится',
              subtitle: pluralTracksRu(store.likes.length),
              cover: store.likes.isNotEmpty ? store.likes.first.cover : '',
              initialTracks: store.likes,
              store: store,
              isLikesCollection: true,
              onOpenArtist: _openArtist,
            ),
          ),
        );
        break;
      case 'downloads':
        _setTab(1);
        final saved = store.offline.entries.map((e) => e.track).toList();
        Navigator.of(context).push(
          MaterialPageRoute<void>(
            builder: (_) => KodaPlaylistScreen(
              title: 'Скачанное',
              subtitle: pluralTracksRu(saved.length),
              cover: saved.isNotEmpty ? saved.first.cover : '',
              initialTracks: saved,
              store: store,
              onOpenArtist: _openArtist,
            ),
          ),
        );
        break;
      case 'open_player':
      case 'player':
        _openFullPlayerFromSystem();
        break;
      case 'resume_from_island':
        _maybeAutoOpenPlayerFromIsland();
        break;
      case 'widget_toggle':
        unawaited(store.togglePlayPause());
        break;
      case 'widget_next':
        unawaited(store.nextTrack(userInitiated: true));
        break;
      case 'widget_prev':
        unawaited(store.previousTrack());
        break;
      case 'recent_0':
      case 'recent_1':
      case 'recent_2':
      case 'recent_3':
        final idx = int.tryParse(action.split('_').last) ?? 0;
        final list = store.recentTracks.isNotEmpty
            ? store.recentTracks
            : (store.likes.isNotEmpty ? store.likes : store.waveTracks);
        if (list.isNotEmpty) {
          final safeIdx = idx.clamp(0, list.length - 1);
          unawaited(store.playTracks(list, safeIdx, contextLabel: 'Недавнее'));
          _openFullPlayerFromSystem();
        }
        break;
      default:
        break;
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden ||
        state == AppLifecycleState.detached) {
      _wasBackgrounded = true;
      _inactiveSince ??= DateTime.now();
      unawaited(widget.store.persistSnapshotNow());
      return;
    }
    if (state == AppLifecycleState.inactive) {
      _inactiveSince ??= DateTime.now();
      unawaited(widget.store.persistSnapshotNow());
      return;
    }
    if (state == AppLifecycleState.resumed) {
      final awayMs = _inactiveSince != null ? DateTime.now().difference(_inactiveSince!).inMilliseconds : 0;
      final cameFromOutside = _wasBackgrounded || awayMs >= 45;
      _wasBackgrounded = false;
      _inactiveSince = null;

      if (cameFromOutside) {
        _maybeAutoOpenPlayerFromIsland();
        unawaited(widget.store.refreshHandoffOnResume());
      }
    }
  }

  void _maybeAutoOpenPlayerFromIsland() {
    if (!Platform.isIOS || !mounted) return;
    final store = widget.store;
    if (!store.settings.autoOpenPlayerOnResume || !store.hasLiveIslandSession || store.currentTrack == null) return;
    if (_playerRouteActive || KodaPlayerScreen.isOpen) return;
    final now = DateTime.now();
    if (now.difference(_lastAutoOpenAt).inMilliseconds < 1000) return;
    if (now.difference(_lastSystemActionAt).inMilliseconds < 1000) return;
    _lastAutoOpenAt = now;
    Future.delayed(const Duration(milliseconds: 80), () {
      if (!mounted || _playerRouteActive || KodaPlayerScreen.isOpen) return;
      if (DateTime.now().difference(_lastSystemActionAt).inMilliseconds < 1000) return;
      if (widget.store.currentTrack != null) {
        _openFullPlayerFromSystem();
      }
    });
  }

  void _openFullPlayerFromSystem() {
    if (_playerRouteActive || KodaPlayerScreen.isOpen || widget.store.currentTrack == null) return;
    final nav = kodaNavigatorKey.currentState ?? Navigator.maybeOf(context, rootNavigator: true);
    if (nav == null) return;
    _playerRouteActive = true;
    nav
        .push(
          PageRouteBuilder<void>(
            opaque: false,
            barrierColor: Colors.black.withValues(alpha: 0.52),
            transitionDuration: const Duration(milliseconds: 320),
            reverseTransitionDuration: const Duration(milliseconds: 250),
            pageBuilder: (_, __, ___) => KodaPlayerScreen(
              store: widget.store,
              onOpenArtist: _openArtist,
            ),
            transitionsBuilder: (_, anim, __, child) {
              final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
              return SlideTransition(
                position: Tween<Offset>(begin: const Offset(0, 0.14), end: Offset.zero).animate(curved),
                child: FadeTransition(opacity: curved, child: child),
              );
            },
          ),
        )
        .whenComplete(() => _playerRouteActive = false);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _morphCtrl.dispose();
    super.dispose();
  }

  void _setCollapsed(bool collapsed) {
    if (_dockCollapsed == collapsed) return;
    _dockCollapsed = collapsed;
    if (collapsed) {
      _morphCtrl.forward();
    } else {
      _morphCtrl.reverse();
    }
  }

  void _setTab(int index) {
    if (_tabIndex == index) {
      if (_dockCollapsed) _setCollapsed(false);
      return;
    }
    widget.store.hapticSelection();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _tabIndex = index;
      _scrollAccum = 0.0;
    });
    _setCollapsed(false);
  }

  void _openSettings() {
    widget.store.hapticLight();
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => KodaSettingsScreen(store: widget.store)),
    );
  }

  Future<void> _handleKodaDeepLink(String rawUrl) async {
    final uri = Uri.tryParse(rawUrl);
    if (uri == null || !mounted) return;
    final host = uri.host.toLowerCase();
    final store = widget.store;

    if (host == 'profile') {
      final id = int.tryParse(uri.queryParameters['id'] ?? '') ?? 0;
      if (id <= 0) return;
      final placeholder = KodaFriend(tgId: id, displayName: 'Профиль KODA');
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => KodaFriendProfileScreen(store: store, initialFriend: placeholder, onOpenArtist: _openArtist),
        ),
      );
      return;
    }

    if (host == 'track') {
      final title = (uri.queryParameters['title'] ?? '').trim();
      final artist = (uri.queryParameters['artist'] ?? '').trim();
      final cover = (uri.queryParameters['cover'] ?? '').trim();
      final sec = int.tryParse(uri.queryParameters['sec'] ?? '') ?? 0;
      if (title.isEmpty) return;
      store.showToast('Открываем $artist — $title...');
      final sr = await store.api.search('$artist $title'.trim());
      if (!mounted) return;
      final track = sr.tracks.isNotEmpty
          ? sr.tracks.first
          : KodaTrack(
              id: 'dl_${DateTime.now().millisecondsSinceEpoch}',
              title: title,
              artist: artist.isNotEmpty ? artist : 'KODA Music',
              artists: KodaTrack.splitArtists(artist),
              cover: cover,
            );
      await store.playTracks(
        [track],
        0,
        contextLabel: 'Ссылка KODA',
        startAt: sec > 0 ? Duration(seconds: sec) : null,
      );
      return;
    }

    if (host == 'playlist') {
      final plId = (uri.queryParameters['id'] ?? '').trim();
      if (plId.isEmpty) return;
      store.showToast('Загружаем плейлист...');
      final pl = await store.fetchSharedPlaylist(plId);
      if (!mounted) return;
      if (pl == null) {
        store.showToast('Плейлист не найден или скрыт автором');
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => KodaPlaylistScreen(
            title: pl.title,
            subtitle: pl.authorName.isNotEmpty ? 'От ${pl.authorName}' : 'Общий плейлист KODA',
            cover: pl.cover,
            initialTracks: pl.tracks,
            store: store,
            saveablePlaylist: pl,
            onOpenArtist: _openArtist,
          ),
        ),
      );
      return;
    }

    if (host == 'likes') {
      final targetId = int.tryParse(uri.queryParameters['id'] ?? '') ?? 0;
      if (targetId <= 0) return;
      store.showToast('Загружаем любимые треки...');
      final res = await store.fetchSharedLikes(targetId);
      if (!mounted) return;
      if (res == null || res.tracks.isEmpty) {
        store.showToast('Коллекция скрыта или пуста');
        return;
      }
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => KodaPlaylistScreen(
            title: 'Любимые · ${res.authorName}',
            subtitle: 'Коллекция «Мне нравится»',
            initialTracks: res.tracks,
            store: store,
            onOpenArtist: _openArtist,
          ),
        ),
      );
    }
  }

  void _openArtist(String artistName, String picture) {
    if (artistName.trim().isEmpty) return;
    widget.store.hapticLight();
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => KodaArtistScreen(
          artistName: artistName,
          initialPicture: picture,
          store: widget.store,
        ),
      ),
    );
  }

  bool _handleScrollNotification(ScrollNotification notif) {
    final s = widget.store.settings;
    if (!s.dockAutoCollapse || widget.store.currentTrack == null) {
      if (_dockCollapsed) _setCollapsed(false);
      return false;
    }
    if (notif.metrics.axis != Axis.vertical) return false;
    if (notif is ScrollUpdateNotification) {
      final delta = notif.scrollDelta ?? 0.0;
      final px = notif.metrics.pixels;

      if (px <= 16.0) {
        if (_dockCollapsed) {
          _scrollAccum = 0.0;
          _setCollapsed(false);
        }
        return false;
      }

      if ((delta > 0 && _scrollAccum < 0) || (delta < 0 && _scrollAccum > 0)) {
        _scrollAccum = 0.0;
      }
      _scrollAccum += delta;

      if (!_dockCollapsed && _scrollAccum > 26.0 && px > 48.0) {
        _scrollAccum = 0.0;
        _setCollapsed(true);
      } else if (_dockCollapsed && _scrollAccum < -20.0) {
        _scrollAccum = 0.0;
        _setCollapsed(false);
      }
    }
    return false;
  }

  Widget _buildGlobalCustomAppBg(KodaPalette p) {
    final s = widget.store.settings;
    if (s.customAppBg.isEmpty) return const SizedBox.shrink();
    Widget img = KodaSmartImage(
      source: s.customAppBg,
      fit: BoxFit.cover,
      memCacheWidth: 900,
    );
    if (s.customBgBlur > 0.5) {
      img = ImageFiltered(
        imageFilter: ImageFilter.blur(sigmaX: s.customBgBlur, sigmaY: s.customBgBlur),
        child: img,
      );
    }
    return Positioned.fill(
      child: IgnorePointer(
        child: Stack(
          fit: StackFit.expand,
          children: [
            img,
            Container(color: p.bg.withValues(alpha: s.customBgDim.clamp(0.0, 0.88))),
          ],
        ),
      ),
    );
  }

  KodaIcon _iconForTab(int idx) => switch (idx) {
        1 => KodaIcon.library,
        2 => KodaIcon.search,
        3 => KodaIcon.profile,
        _ => KodaIcon.home,
      };

  /// Frosted Liquid-Glass Circular Orb for Collapsed Morph Dock (`54x54` specular glass)
  Widget _buildGlassOrb(KodaPalette p, {required Widget child, required VoidCallback onTap}) {
    final s = widget.store.settings;
    final glassAlpha = s.glassEnabled ? (s.glassTier == 'ultra' ? (s.glassOpacity * 0.84).clamp(0.45, 0.92) : 0.90) : 0.96;
    final useLiveBlur = s.glassEnabled &&
        ((Platform.isIOS && !_morphCtrl.isAnimating) || (s.glassTier == 'ultra' && !Platform.isAndroid));
    final blurSigma = useLiveBlur ? s.effectiveGlassBlur.clamp(0.0, 14.0) : 0.0;

    Widget orb = Container(
      width: 54,
      height: 54,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: (p.isLight ? Colors.white : const Color(0xFF141519)).withValues(alpha: glassAlpha),
        border: Border.all(
          color: (p.isLight ? Colors.black : Colors.white).withValues(alpha: p.isLight ? 0.10 : 0.14),
          width: 0.9,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isLight ? 0.14 : 0.55),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(child: child),
    );

    if (blurSigma > 0.5) {
      orb = ClipOval(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: orb,
        ),
      );
    }

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: orb,
    );
  }

  /// Sleek Liquid Glass 4-Tab Dock (Floating / Compact / Rounded / Classic)
  Widget _buildFullDockBar(KodaPalette p, double bottomPad) {
    final s = widget.store.settings;
    final avatarUrl = widget.store.profile?.avatarUrl ?? '';
    final glassAlpha = s.glassEnabled ? (s.glassTier == 'ultra' ? (s.glassOpacity * 0.86).clamp(0.45, 0.94) : 0.91) : 0.96;
    final useLiveBlur = s.glassEnabled &&
        ((Platform.isIOS && !_morphCtrl.isAnimating) || (s.glassTier == 'ultra' && !Platform.isAndroid));
    final blurSigma = useLiveBlur ? s.effectiveGlassBlur.clamp(0.0, 14.0) : 0.0;
    final dockStyle = s.dockStyle;
    final showLabels = s.dockShowLabels;

    final Color dockBaseColor = (p.isLight ? Colors.white : const Color(0xFF121317)).withValues(alpha: glassAlpha);
    final Color specularRim = (p.isLight ? Colors.black : Colors.white).withValues(alpha: p.isLight ? 0.10 : 0.14);

    if (dockStyle == 'classic' || dockStyle == 'rounded') {
      final isRounded = dockStyle == 'rounded';
      final barH = (showLabels ? 62.0 : 56.0) + bottomPad;
      final topRadius = isRounded ? const BorderRadius.vertical(top: Radius.circular(26)) : BorderRadius.zero;

      Widget bar = Container(
        height: barH,
        padding: EdgeInsets.only(top: 6, bottom: bottomPad + 4),
        decoration: BoxDecoration(
          color: dockBaseColor,
          borderRadius: topRadius,
          border: Border(top: BorderSide(color: specularRim, width: 0.85)),
        ),
        child: Row(
          children: [
            _dockTabItem(p, 0, KodaIcon.home, 'Эфир', showLabel: showLabels),
            _dockTabItem(p, 1, KodaIcon.library, 'Медиатека', showLabel: showLabels),
            _dockTabItem(p, 2, KodaIcon.search, 'Поиск', showLabel: showLabels),
            _dockTabItem(p, 3, KodaIcon.profile, 'Профиль', showLabel: showLabels, avatarUrl: avatarUrl),
          ],
        ),
      );
      if (blurSigma > 0.5) {
        bar = ClipRRect(
          borderRadius: topRadius,
          child: BackdropFilter(filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma), child: bar),
        );
      }
      return bar;
    }

    // Floating & Compact Liquid-Glass Island Capsule (signature flagship look!)
    final isCompact = dockStyle == 'compact';
    final capsuleH = isCompact ? 54.0 : (showLabels ? 62.0 : 58.0);
    final hMargin = isCompact ? 34.0 : 14.0;
    final bottomOffset = (bottomPad > 0 ? bottomPad : 10.0) + 4.0;

    Widget capsule = Container(
      height: capsuleH,
      decoration: BoxDecoration(
        color: dockBaseColor,
        borderRadius: BorderRadius.circular(29),
        border: Border.all(color: specularRim, width: 0.9),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isLight ? 0.14 : 0.58),
            blurRadius: 26,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (_, cons) {
          final slotW = cons.maxWidth / 4.0;
          return Stack(
            children: [
              // Subtle top specular glass sheen
              Positioned(
                top: 0,
                left: 24,
                right: 24,
                height: 1.0,
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      colors: [
                        Colors.transparent,
                        (p.isLight ? Colors.white : Colors.white).withValues(alpha: p.isLight ? 0.65 : 0.16),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              // Soft sliding ambient glow behind the active icon (NO chunky outline pill!)
              AnimatedPositioned(
                duration: const Duration(milliseconds: 340),
                curve: Curves.easeOutBack,
                left: _tabIndex * slotW + slotW * 0.18,
                top: 6,
                bottom: 6,
                width: slotW * 0.64,
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(22),
                    gradient: RadialGradient(
                      radius: 0.95,
                      colors: [
                        (p.isLight ? p.lime : Colors.white).withValues(alpha: p.isLight ? 0.22 : 0.11),
                        Colors.transparent,
                      ],
                    ),
                  ),
                ),
              ),
              Row(
                children: [
                  _dockTabItem(p, 0, KodaIcon.home, 'Эфир', showLabel: showLabels && !isCompact),
                  _dockTabItem(p, 1, KodaIcon.library, 'Медиатека', showLabel: showLabels && !isCompact),
                  _dockTabItem(p, 2, KodaIcon.search, 'Поиск', showLabel: showLabels && !isCompact),
                  _dockTabItem(p, 3, KodaIcon.profile, 'Профиль', showLabel: showLabels && !isCompact, avatarUrl: avatarUrl),
                ],
              ),
            ],
          );
        },
      ),
    );

    if (blurSigma > 0.5) {
      capsule = ClipRRect(
        borderRadius: BorderRadius.circular(29),
        child: BackdropFilter(filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma), child: capsule),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(hMargin, 0, hMargin, bottomOffset),
      child: capsule,
    );
  }

  Widget _dockTabItem(
    KodaPalette p,
    int index,
    KodaIcon icon,
    String label, {
    required bool showLabel,
    String avatarUrl = '',
  }) {
    final active = _tabIndex == index;
    final activeIconColor = p.isLight ? p.text : Colors.white;
    final idleIconColor = (p.isLight ? p.text : Colors.white).withValues(alpha: 0.40);

    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _setTab(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: active ? 1.12 : 0.96,
              duration: const Duration(milliseconds: 240),
              curve: Curves.easeOutBack,
              child: (index == 3 && avatarUrl.isNotEmpty)
                  ? Container(
                      width: showLabel ? 23 : 26,
                      height: showLabel ? 23 : 26,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: active ? activeIconColor : idleIconColor.withValues(alpha: 0.45),
                          width: active ? 1.9 : 0.9,
                        ),
                      ),
                      child: ClipOval(child: KodaSmartImage(source: avatarUrl, fit: BoxFit.cover, memCacheWidth: 80)),
                    )
                  : KodaVectorIcon(
                      icon,
                      size: showLabel ? 21 : 24,
                      color: active ? activeIconColor : idleIconColor,
                      strokeWidth: active ? 2.0 : 1.75,
                      filled: active,
                    ),
            ),
            if (showLabel) ...[
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 180),
                style: TextStyle(
                  fontFamily: KodaType.activeFontFamily,
                  fontSize: 9.5,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? activeIconColor : idleIconColor,
                ),
                child: Text(label, maxLines: 1, softWrap: false, overflow: TextOverflow.clip),
              ),
            ] else ...[
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 240),
                curve: Curves.easeOutCubic,
                width: active ? 4.5 : 0.0,
                height: 4.5,
                decoration: BoxDecoration(
                  color: active ? p.lime : Colors.transparent,
                  shape: BoxShape.circle,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  /// Continuous 120fps Spatial Morph Overlay (ONE Mini-Player instance -> ZERO double-ghosting!)
  Widget _buildMorphDockLayer(KodaPalette p, double bottomPad, bool hasCur, bool keyboardOpen) {
    final s = widget.store.settings;
    final avatarUrl = widget.store.profile?.avatarUrl ?? '';
    final dockStyle = s.dockStyle;
    final showLabels = s.dockShowLabels;
    final bottomOffset = (bottomPad > 0 ? bottomPad : 10.0) + 4.0;

    final double expandedDockFootprint = switch (dockStyle) {
      'classic' || 'rounded' => (showLabels ? 62.0 : 56.0) + bottomPad + 8.0,
      'compact' => 54.0 + bottomOffset + 8.0,
      _ => (showLabels ? 62.0 : 58.0) + bottomOffset + 8.0,
    };

    return Positioned(
      left: 0,
      right: 0,
      bottom: 0,
      height: expandedDockFootprint + 90.0,
      child: IgnorePointer(
        ignoring: keyboardOpen,
        child: AnimatedSlide(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          offset: keyboardOpen ? const Offset(0, 1.35) : Offset.zero,
          child: AnimatedOpacity(
            duration: const Duration(milliseconds: 180),
            opacity: keyboardOpen ? 0.0 : 1.0,
            child: RepaintBoundary(
              child: AnimatedBuilder(
                animation: _morphAnim,
              builder: (context, _) {
                final t = (hasCur && s.dockAutoCollapse) ? _morphAnim.value.clamp(0.0, 1.0) : 0.0;
                final dockOpacity = (1.0 - t * 1.65).clamp(0.0, 1.0);
                final orbOpacity = ((t - 0.25) / 0.75).clamp(0.0, 1.0);
                final orbScale = 0.72 + 0.28 * orbOpacity;

                final miniBottom = lerpDouble(expandedDockFootprint, bottomOffset, t)!;
                final miniSideInset = lerpDouble(14.0, 14.0 + 54.0 + 8.0, t)!;
                final isCompactPlayer = t > 0.55;

                return Stack(
                  clipBehavior: Clip.none,
                  children: [
                    // 1. Full 4-tab Liquid Glass Dock (smoothly fades & tucks downward as t -> 1)
                    if (dockOpacity > 0.01)
                      Positioned(
                        left: 0,
                        right: 0,
                        bottom: 0,
                        child: IgnorePointer(
                          ignoring: t > 0.45,
                          child: Transform.translate(
                            offset: Offset(0, t * 24.0),
                            child: Transform.scale(
                              scale: 1.0 - t * 0.06,
                              alignment: Alignment.bottomCenter,
                              child: Opacity(
                                opacity: dockOpacity,
                                child: _buildFullDockBar(p, bottomPad),
                              ),
                            ),
                          ),
                        ),
                      ),

                    // 2. Left Glass Orb (Active Tab Icon / Avatar) — slides out smoothly when collapsed
                    if (orbOpacity > 0.01)
                      Positioned(
                        left: 14.0 - (1.0 - orbOpacity) * 18.0,
                        bottom: bottomOffset,
                        child: IgnorePointer(
                          ignoring: orbOpacity < 0.5,
                          child: Opacity(
                            opacity: orbOpacity,
                            child: Transform.scale(
                              scale: orbScale,
                              child: _buildGlassOrb(
                                p,
                                onTap: () {
                                  widget.store.hapticLight();
                                  _setCollapsed(false);
                                },
                                child: (_tabIndex == 3 && avatarUrl.isNotEmpty)
                                    ? Container(
                                        width: 30,
                                        height: 30,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          border: Border.all(color: p.isLight ? p.text : Colors.white, width: 1.6),
                                        ),
                                        child: ClipOval(child: KodaSmartImage(source: avatarUrl, fit: BoxFit.cover, memCacheWidth: 80)),
                                      )
                                    : KodaVectorIcon(
                                        _iconForTab(_tabIndex),
                                        size: 23,
                                        color: p.isLight ? p.text : Colors.white,
                                        filled: true,
                                      ),
                              ),
                            ),
                          ),
                        ),
                      ),

                    // 3. Right Glass Orb (Quick Search / Settings) — slides out smoothly when collapsed
                    if (orbOpacity > 0.01)
                      Positioned(
                        right: 14.0 - (1.0 - orbOpacity) * 18.0,
                        bottom: bottomOffset,
                        child: IgnorePointer(
                          ignoring: orbOpacity < 0.5,
                          child: Opacity(
                            opacity: orbOpacity,
                            child: Transform.scale(
                              scale: orbScale,
                              child: _buildGlassOrb(
                                p,
                                onTap: () {
                                  if (_tabIndex == 2) {
                                    _openSettings();
                                  } else {
                                    _setTab(2);
                                  }
                                },
                                child: KodaVectorIcon(
                                  _tabIndex == 2 ? KodaIcon.settings : KodaIcon.search,
                                  size: 22,
                                  color: p.isLight ? p.text : Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),

                    // 4. SINGLE Persistent Mini-Player — physically glides & narrows into center slot!
                    if (hasCur)
                      Positioned(
                        left: miniSideInset,
                        right: miniSideInset,
                        bottom: miniBottom,
                        child: KodaMiniPlayer(
                          store: widget.store,
                          onOpenArtist: _openArtist,
                          enableHero: true,
                          compactMorph: isCompactPlayer,
                        ),
                      ),
                  ],
                );
              },
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final p = KodaPalette.of(context);
        final needsOnboarding = store.needsOnboarding;
        final hasCur = store.currentTrack != null;
        final mq = MediaQuery.of(context);
        final isDesktopLayout = mq.size.width >= 860.0;

        if (isDesktopLayout && !needsOnboarding) {
          final desktopTabs = <Widget>[
            KodaHomeScreen(
              store: store,
              onOpenSettings: _openSettings,
              onOpenProfile: () => _setTab(3),
              onOpenArtist: _openArtist,
              isVisible: _tabIndex == 0 && !_showSplash,
            ),
            KodaLibraryScreen(
              store: store,
              onOpenArtist: _openArtist,
            ),
            KodaSearchScreen(
              store: store,
              onOpenArtist: _openArtist,
            ),
            KodaProfileScreen(
              store: store,
              onOpenSettings: _openSettings,
              onJumpToTab: _setTab,
              onOpenArtist: _openArtist,
            ),
          ];
          return Stack(
            fit: StackFit.expand,
            children: [
              KodaDesktopShell(
                store: store,
                tabIndex: _tabIndex,
                onSelectTab: _setTab,
                onOpenSettings: _openSettings,
                onOpenArtist: _openArtist,
                backgroundBuilder: _buildGlobalCustomAppBg,
                tabViews: desktopTabs,
              ),
              if (_showSplash)
                Positioned.fill(
                  child: KodaSplashOverlay(
                    onFinished: () {
                      if (mounted) setState(() => _showSplash = false);
                    },
                  ),
                ),
            ],
          );
        }

        final bottomPad = mq.padding.bottom;
        final topPad = mq.padding.top;
        final keyboardOpen = mq.viewInsets.bottom > 80.0;
        if ((!hasCur || !store.settings.dockAutoCollapse) && _dockCollapsed) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _setCollapsed(false);
          });
        }

        return Scaffold(
          primary: false,
          backgroundColor: p.bg,
          resizeToAvoidBottomInset: false,
          body: Stack(
            children: [
              _buildGlobalCustomAppBg(p),

              if (needsOnboarding)
                KodaOnboardingScreen(
                  onLoginCode: store.loginWithCode,
                  onLoginGoogle: store.startGoogleLogin,
                  onComplete: store.completeOnboarding,
                )
              else ...[
                NotificationListener<ScrollNotification>(
                  onNotification: _handleScrollNotification,
                  child: IndexedStack(
                    index: _tabIndex,
                    children: [
                      RepaintBoundary(
                        child: KodaHomeScreen(
                          store: store,
                          onOpenSettings: _openSettings,
                          onOpenProfile: () => _setTab(3),
                          onOpenArtist: _openArtist,
                          isVisible: _tabIndex == 0 && !_showSplash,
                        ),
                      ),
                      RepaintBoundary(
                        child: KodaLibraryScreen(
                          store: store,
                          onOpenArtist: _openArtist,
                        ),
                      ),
                      RepaintBoundary(
                        child: KodaSearchScreen(
                          store: store,
                          onOpenArtist: _openArtist,
                        ),
                      ),
                      RepaintBoundary(
                        child: KodaProfileScreen(
                          store: store,
                          onOpenSettings: _openSettings,
                          onJumpToTab: _setTab,
                          onOpenArtist: _openArtist,
                        ),
                      ),
                    ],
                  ),
                ),

                // Global top Dynamic Island / clock protection gradient across ALL 4 tabs
                if (topPad > 0)
                  Positioned(
                    top: 0,
                    left: 0,
                    right: 0,
                    height: topPad + 14,
                    child: IgnorePointer(
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              p.bg,
                              p.bg.withValues(alpha: 0.78),
                              p.bg.withValues(alpha: 0.0),
                            ],
                            stops: const [0.0, 0.55, 1.0],
                          ),
                        ),
                      ),
                    ),
                  ),

                // iPhone Dynamic Island / top-bar tap-zone -> jumps directly into Full Player when music is active
                if (Platform.isIOS &&
                    topPad >= 40 &&
                    store.settings.autoOpenPlayerOnResume &&
                    store.currentTrack != null &&
                    !_playerRouteActive &&
                    !KodaPlayerScreen.isOpen)
                  Positioned(
                    top: 0,
                    left: 64,
                    right: 64,
                    height: topPad > 4 ? topPad - 2 : topPad,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () {
                        store.hapticLight();
                        _openFullPlayerFromSystem();
                      },
                      child: const SizedBox.expand(),
                    ),
                  ),

                // Non-blocking Status Toast
                if (store.statusMessage != null)
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: keyboardOpen
                        ? mq.viewInsets.bottom + 14
                        : (_dockCollapsed ? 76 + bottomPad : 150 + bottomPad),
                    child: IgnorePointer(
                      child: Center(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                          decoration: BoxDecoration(
                            color: p.surface2,
                            borderRadius: BorderRadius.circular(999),
                            border: Border.all(color: p.borderHi, width: 0.8),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(alpha: p.isLight ? 0.14 : 0.45),
                                blurRadius: 18,
                                offset: const Offset(0, 6),
                              ),
                            ],
                          ),
                          child: Text(
                            store.statusMessage!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: KodaType.caption(p.text, size: 12.5, weight: FontWeight.w600),
                          ),
                        ),
                      ),
                    ),
                  ),

                // True Zero-Ghost Single-Instance Liquid Glass Morph Dock
                _buildMorphDockLayer(p, bottomPad, hasCur, keyboardOpen),
              ],

              if (_showSplash)
                Positioned.fill(
                  child: KodaSplashOverlay(
                    onFinished: () {
                      if (mounted) setState(() => _showSplash = false);
                    },
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
