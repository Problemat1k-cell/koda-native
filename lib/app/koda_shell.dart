import 'dart:ui';
import 'package:flutter/material.dart';
import 'koda_desktop_shell.dart';
import '../core/theme/koda_theme.dart';
import '../core/ui/koda_artwork.dart';
import '../core/ui/koda_icons.dart';
import '../core/ui/koda_splash.dart';
import '../features/artist/screens/koda_artist_screen.dart';
import '../features/home/screens/koda_home_screen.dart';
import '../features/library/screens/koda_library_screen.dart';
import '../features/onboarding/screens/koda_onboarding_screen.dart';
import '../features/player/widgets/koda_mini_player.dart';
import '../features/profile/screens/koda_profile_screen.dart';
import '../features/search/screens/koda_search_screen.dart';
import '../features/settings/screens/koda_settings_screen.dart';
import '../state/koda_store.dart';

/// KODA v5.3 Shell:
/// - Signature Scroll-Collapsing Morph Dock (inspired by video_1.mov, stylized for KODA):
///   Scrolling down smoothly morphs the 2-row dock + mini-player into ONE unified row:
///   `[Active Tab Circle]  [Compact Mini-Player]  [Quick Search/Settings Circle]`!
///   Scrolling up or tapping the left circle smoothly expands back to the 4-tab dock.
/// - Clean iOS Keyboard Fix (`resizeToAvoidBottomInset: false` + auto-hide bottom bar when keyboard is open).
class KodaShell extends StatefulWidget {
  final KodaStore store;
  const KodaShell({super.key, required this.store});

  @override
  State<KodaShell> createState() => _KodaShellState();
}

class _KodaShellState extends State<KodaShell> {
  int _tabIndex = 0;
  bool _showSplash = true;
  bool _dockCollapsed = false;
  double _scrollAccum = 0.0;

  void _setTab(int index) {
    if (_tabIndex == index) {
      if (_dockCollapsed) setState(() => _dockCollapsed = false);
      return;
    }
    widget.store.hapticSelection();
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _tabIndex = index;
      _dockCollapsed = false;
      _scrollAccum = 0.0;
    });
  }

  void _openSettings() {
    widget.store.hapticLight();
    FocusManager.instance.primaryFocus?.unfocus();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => KodaSettingsScreen(store: widget.store)),
    );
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
      if (_dockCollapsed) setState(() => _dockCollapsed = false);
      return false;
    }
    if (notif.metrics.axis != Axis.vertical) return false;
    if (notif is ScrollUpdateNotification) {
      final delta = notif.scrollDelta ?? 0.0;
      final px = notif.metrics.pixels;

      if (px <= 14.0) {
        if (_dockCollapsed) {
          setState(() {
            _dockCollapsed = false;
            _scrollAccum = 0.0;
          });
        }
        return false;
      }

      if ((delta > 0 && _scrollAccum < 0) || (delta < 0 && _scrollAccum > 0)) {
        _scrollAccum = 0.0;
      }
      _scrollAccum += delta;

      if (!_dockCollapsed && _scrollAccum > 28.0 && px > 48.0) {
        setState(() {
          _dockCollapsed = true;
          _scrollAccum = 0.0;
        });
      } else if (_dockCollapsed && _scrollAccum < -24.0) {
        setState(() {
          _dockCollapsed = false;
          _scrollAccum = 0.0;
        });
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

  Widget _circleMorphButton(KodaPalette p, {required Widget child, required VoidCallback onTap}) {
    final s = widget.store.settings;
    final glassAlpha = s.glassEnabled ? s.glassOpacity.clamp(0.32, 0.96) : 0.96;
    final blurSigma = s.effectiveGlassBlur;
    Widget btn = Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: p.surface.withValues(alpha: glassAlpha),
        shape: BoxShape.circle,
        border: Border.all(color: p.borderHi, width: 0.9),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isLight ? 0.14 : 0.48),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Center(child: child),
    );
    if (blurSigma > 0.5) {
      btn = ClipOval(
        child: BackdropFilter(filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma), child: btn),
      );
    }
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: btn,
    );
  }

  /// Collapsed single-row Morph Bar (`[Active Tab Orb]  [Compact Mini-Player]  [Quick Search Orb]`)
  Widget _buildCollapsedMorphRow(KodaPalette p, double bottomPad) {
    final avatarUrl = widget.store.profile?.avatarUrl ?? '';
    final bottomOffset = (bottomPad > 0 ? bottomPad : 10.0) + 4.0;

    return Padding(
      key: const ValueKey<String>('dock_collapsed'),
      padding: EdgeInsets.fromLTRB(12, 0, 12, bottomOffset),
      child: Row(
        children: [
          _circleMorphButton(
            p,
            onTap: () {
              widget.store.hapticLight();
              setState(() => _dockCollapsed = false);
            },
            child: (_tabIndex == 3 && avatarUrl.isNotEmpty)
                ? Container(
                    width: 28,
                    height: 28,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: p.lime, width: 1.6),
                    ),
                    child: ClipOval(child: KodaSmartImage(source: avatarUrl, fit: BoxFit.cover, memCacheWidth: 80)),
                  )
                : KodaVectorIcon(_iconForTab(_tabIndex), size: 22, color: p.lime, filled: true),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: KodaMiniPlayer(
              store: widget.store,
              onOpenArtist: _openArtist,
              enableHero: true,
              compactMorph: true,
            ),
          ),
          const SizedBox(width: 8),
          _circleMorphButton(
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
              size: 21,
              color: p.text,
            ),
          ),
        ],
      ),
    );
  }

  /// Expanded 2-row Stack: Mini-Player on top + 4-Tab Dock below (Classic / Rounded / Floating / Compact)
  Widget _buildExpandedDockStack(KodaPalette p, double bottomPad, bool hasCur) {
    final s = widget.store.settings;
    final avatarUrl = widget.store.profile?.avatarUrl ?? '';
    final glassAlpha = s.glassEnabled ? s.glassOpacity.clamp(0.32, 0.96) : 0.96;
    final blurSigma = s.effectiveGlassBlur;
    final dockStyle = s.dockStyle;

    Widget dockWidget;
    if (dockStyle == 'classic' || dockStyle == 'rounded') {
      final isRounded = dockStyle == 'rounded';
      final barH = 60.0 + bottomPad;
      final topRadius = isRounded ? const BorderRadius.vertical(top: Radius.circular(24)) : BorderRadius.zero;
      Widget bar = Container(
        height: barH,
        padding: EdgeInsets.only(top: 6, bottom: bottomPad + 4),
        decoration: BoxDecoration(
          color: p.bg.withValues(alpha: glassAlpha),
          borderRadius: topRadius,
          border: Border(top: BorderSide(color: p.border, width: 0.85)),
        ),
        child: Row(
          children: [
            _classicItem(p, 0, KodaIcon.home, 'Эфир'),
            _classicItem(p, 1, KodaIcon.library, 'Медиатека'),
            _classicItem(p, 2, KodaIcon.search, 'Поиск'),
            _classicItem(p, 3, KodaIcon.profile, 'Профиль', avatarUrl: avatarUrl),
          ],
        ),
      );
      if (blurSigma > 0.5) {
        bar = ClipRRect(
          borderRadius: topRadius,
          child: BackdropFilter(filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma), child: bar),
        );
      }
      dockWidget = bar;
    } else {
      final isCompact = dockStyle == 'compact';
      final capsuleH = isCompact ? 54.0 : 60.0;
      final hMargin = isCompact ? 34.0 : 14.0;
      final bottomOffset = (bottomPad > 0 ? bottomPad : 10.0) + 4.0;

      Widget capsule = Container(
        height: capsuleH,
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: p.surface.withValues(alpha: glassAlpha),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: p.borderHi, width: 0.9),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: p.isLight ? 0.14 : 0.52),
              blurRadius: 24,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: LayoutBuilder(
          builder: (_, cons) {
            final slotW = cons.maxWidth / 4.0;
            return Stack(
              children: [
                AnimatedPositioned(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutBack,
                  left: _tabIndex * slotW,
                  top: 0,
                  bottom: 0,
                  width: slotW,
                  child: Container(
                    decoration: BoxDecoration(
                      color: p.lime.withValues(alpha: p.isLight ? 0.16 : 0.13),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: p.lime.withValues(alpha: 0.28), width: 0.8),
                    ),
                  ),
                ),
                Row(
                  children: [
                    _floatingItem(p, 0, KodaIcon.home, 'Эфир', compact: isCompact),
                    _floatingItem(p, 1, KodaIcon.library, 'Медиатека', compact: isCompact),
                    _floatingItem(p, 2, KodaIcon.search, 'Поиск', compact: isCompact),
                    _floatingItem(p, 3, KodaIcon.profile, 'Профиль', compact: isCompact, avatarUrl: avatarUrl),
                  ],
                ),
              ],
            );
          },
        ),
      );

      if (blurSigma > 0.5) {
        capsule = ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: BackdropFilter(filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma), child: capsule),
        );
      }

      dockWidget = Padding(
        padding: EdgeInsets.fromLTRB(hMargin, 0, hMargin, bottomOffset),
        child: capsule,
      );
    }

    return Column(
      key: const ValueKey<String>('dock_expanded'),
      mainAxisSize: MainAxisSize.min,
      children: [
        if (hasCur)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
            child: KodaMiniPlayer(
              store: widget.store,
              onOpenArtist: _openArtist,
              enableHero: true,
            ),
          ),
        dockWidget,
      ],
    );
  }

  Widget _floatingItem(KodaPalette p, int index, KodaIcon icon, String label, {required bool compact, String avatarUrl = ''}) {
    final active = _tabIndex == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _setTab(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            AnimatedScale(
              scale: active ? 1.12 : 0.94,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              child: (index == 3 && avatarUrl.isNotEmpty)
                  ? Container(
                      width: 23,
                      height: 23,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: active ? p.lime : p.borderHi,
                          width: active ? 1.6 : 0.9,
                        ),
                      ),
                      child: ClipOval(child: KodaSmartImage(source: avatarUrl, fit: BoxFit.cover, memCacheWidth: 72)),
                    )
                  : KodaVectorIcon(
                      icon,
                      size: compact ? 22 : 20,
                      color: active ? p.lime : p.text3,
                      strokeWidth: active ? 2.0 : 1.75,
                      filled: active,
                    ),
            ),
            if (!compact) ...[
              const SizedBox(height: 2.5),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 180),
                style: TextStyle(
                  fontFamily: KodaType.activeFontFamily,
                  fontSize: 9.6,
                  fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                  color: active ? p.text : p.text3,
                ),
                child: Text(label, maxLines: 1, softWrap: false, overflow: TextOverflow.clip),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _classicItem(KodaPalette p, int index, KodaIcon icon, String label, {String avatarUrl = ''}) {
    final active = _tabIndex == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _setTab(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (index == 3 && avatarUrl.isNotEmpty)
              Container(
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: active ? p.lime : p.borderHi, width: active ? 1.6 : 0.8),
                ),
                child: ClipOval(child: KodaSmartImage(source: avatarUrl, fit: BoxFit.cover, memCacheWidth: 72)),
              )
            else
              KodaVectorIcon(
                icon,
                size: 22,
                color: active ? p.text : p.text3,
                strokeWidth: active ? 2.05 : 1.75,
                filled: active,
              ),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              softWrap: false,
              style: TextStyle(
                fontFamily: KodaType.activeFontFamily,
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? p.text : p.text3,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: active ? 14 : 0,
              height: 2.0,
              decoration: BoxDecoration(color: active ? p.lime : Colors.transparent, borderRadius: BorderRadius.circular(2)),
            ),
          ],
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
        final s = store.settings;
        final needsOnboarding = store.needsOnboarding;
        final hasCur = store.currentTrack != null;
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
        final mq = MediaQuery.of(context);
        final bottomPad = mq.padding.bottom;
        final keyboardOpen = mq.viewInsets.bottom > 80.0;
        final isCollapsed = _dockCollapsed && hasCur && s.dockAutoCollapse && !keyboardOpen;

        return Scaffold(
          backgroundColor: p.bg,
          resizeToAvoidBottomInset: false, // Prevents iOS keyboard from pushing Dock & Mini-Player up!
          body: Stack(
            children: [
              _buildGlobalCustomAppBg(p),

              if (needsOnboarding)
                KodaOnboardingScreen(
                  onLoginCode: store.loginWithCode,
                  onComplete: store.completeOnboarding,
                )
              else ...[
                NotificationListener<ScrollNotification>(
                  onNotification: _handleScrollNotification,
                  child: IndexedStack(
                    index: _tabIndex,
                    children: [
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
                    ],
                  ),
                ),

                // Non-blocking Status Toast
                if (store.statusMessage != null)
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: keyboardOpen
                        ? mq.viewInsets.bottom + 14
                        : (isCollapsed ? 76 + bottomPad : 148 + bottomPad),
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

                // Unified Animated Morph Bottom Dock (hides cleanly under iOS keyboard!)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    ignoring: keyboardOpen,
                    child: AnimatedSlide(
                      duration: const Duration(milliseconds: 220),
                      curve: Curves.easeOutCubic,
                      offset: keyboardOpen ? const Offset(0, 1.35) : Offset.zero,
                      child: AnimatedOpacity(
                        duration: const Duration(milliseconds: 180),
                        opacity: keyboardOpen ? 0.0 : 1.0,
                        child: AnimatedSwitcher(
                          duration: const Duration(milliseconds: 280),
                          switchInCurve: Curves.easeOutCubic,
                          switchOutCurve: Curves.easeInCubic,
                          transitionBuilder: (child, anim) {
                            return FadeTransition(
                              opacity: anim,
                              child: ScaleTransition(
                                scale: Tween<double>(begin: 0.94, end: 1.0).animate(anim),
                                alignment: Alignment.bottomCenter,
                                child: child,
                              ),
                            );
                          },
                          child: isCollapsed
                              ? _buildCollapsedMorphRow(p, bottomPad)
                              : _buildExpandedDockStack(p, bottomPad, hasCur),
                        ),
                      ),
                    ),
                  ),
                ),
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
