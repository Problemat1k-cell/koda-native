import 'dart:ui';
import 'package:flutter/material.dart';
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

class KodaShell extends StatefulWidget {
  final KodaStore store;
  const KodaShell({super.key, required this.store});

  @override
  State<KodaShell> createState() => _KodaShellState();
}

class _KodaShellState extends State<KodaShell> {
  int _tabIndex = 0;
  bool _showSplash = true;

  void _setTab(int index) {
    if (_tabIndex == index) return;
    widget.store.hapticSelection();
    setState(() => _tabIndex = index);
  }

  void _openSettings() {
    widget.store.hapticLight();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => KodaSettingsScreen(store: widget.store)),
    );
  }

  void _openArtist(String artistName, String picture) {
    if (artistName.trim().isEmpty) return;
    widget.store.hapticLight();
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

  Widget _buildBottomDock(KodaPalette p, double bottomPad) {
    final s = widget.store.settings;
    final avatarUrl = widget.store.profile?.avatarUrl ?? '';
    final glassAlpha = s.glassEnabled ? s.glassOpacity.clamp(0.28, 0.96) : 0.96;
    final blurSigma = s.glassEnabled ? s.glassBlur.clamp(0.0, 32.0) : 0.0;
    final dockStyle = s.dockStyle;

    // 1) Classic full-width bottom bar
    if (dockStyle == 'classic') {
      final barH = 60.0 + bottomPad;
      Widget bar = Container(
        height: barH,
        padding: EdgeInsets.only(top: 6, bottom: bottomPad + 4),
        decoration: BoxDecoration(
          color: p.bg.withValues(alpha: glassAlpha),
          border: Border(top: BorderSide(color: p.border, width: 0.8)),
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
        bar = ClipRect(
          child: BackdropFilter(filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma), child: bar),
        );
      }
      return Positioned(left: 0, right: 0, bottom: 0, child: bar);
    }

    // 2) Floating & Compact Animated Frosted Capsule Dock (Dotify-inspired + KODA sliding indicator!)
    final isCompact = dockStyle == 'compact';
    final capsuleH = isCompact ? 54.0 : 62.0;
    final hMargin = isCompact ? 34.0 : 16.0;
    final bottomOffset = (bottomPad > 0 ? bottomPad : 10.0) + 4.0;
    final dockBg = (p.isLight ? p.surface : p.surface).withValues(alpha: glassAlpha);

    Widget capsule = Container(
      height: capsuleH,
      padding: const EdgeInsets.all(5),
      decoration: BoxDecoration(
        color: dockBg,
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
              // Smooth spring-gliding liquid pill indicator behind the active tab!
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
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: capsule,
        ),
      );
    }

    return Positioned(
      left: hMargin,
      right: hMargin,
      bottom: bottomOffset,
      child: capsule,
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
              scale: active ? 1.12 : 0.95,
              duration: const Duration(milliseconds: 220),
              curve: Curves.easeOutBack,
              child: (index == 3 && avatarUrl.isNotEmpty)
                  ? Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: active ? p.lime : p.borderHi,
                          width: active ? 1.6 : 0.9,
                        ),
                      ),
                      child: ClipOval(
                        child: KodaSmartImage(source: avatarUrl, fit: BoxFit.cover, memCacheWidth: 72),
                      ),
                    )
                  : KodaVectorIcon(
                      icon,
                      size: compact ? 22 : 20.5,
                      color: active ? p.lime : p.text3,
                      strokeWidth: active ? 2.0 : 1.75,
                      filled: active,
                    ),
            ),
            if (!compact) ...[
              const SizedBox(height: 3),
              AnimatedDefaultTextStyle(
                duration: const Duration(milliseconds: 180),
                style: TextStyle(
                  fontFamily: KodaType.activeFontFamily,
                  fontSize: 9.8,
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
        final bottomPad = MediaQuery.of(context).padding.bottom;

        final miniHeight = switch (s.miniPlayerStyle) {
          'minimal' => 46.0,
          'standard' => 62.0,
          'deck' => 70.0,
          _ => 58.0,
        };
        final dockReserve = switch (s.dockStyle) {
          'classic' => 60.0 + bottomPad,
          'compact' => 54.0 + (bottomPad > 0 ? bottomPad : 10.0) + 12.0,
          _ => 62.0 + (bottomPad > 0 ? bottomPad : 10.0) + 12.0,
        };

        return Scaffold(
          backgroundColor: p.bg,
          body: Stack(
            children: [
              // Optional user-selected Custom App Background behind tabs!
              _buildGlobalCustomAppBg(p),

              if (needsOnboarding)
                KodaOnboardingScreen(
                  onLoginCode: store.loginWithCode,
                  onComplete: store.completeOnboarding,
                )
              else ...[
                // 4 Primary Tabs: Эфир | Медиатека | Поиск | Профиль
                IndexedStack(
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

                // Non-blocking Status Toast
                if (store.statusMessage != null)
                  Positioned(
                    left: 24,
                    right: 24,
                    bottom: dockReserve + (hasCur ? miniHeight + 18 : 14),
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

                // Floating Mini-Player (4 Styles + Full Customization)
                if (hasCur)
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: dockReserve + 6,
                    child: KodaMiniPlayer(
                      store: store,
                      onOpenArtist: _openArtist,
                      enableHero: true,
                    ),
                  ),

                // Animated Floating / Compact / Classic Bottom Dock
                _buildBottomDock(p, bottomPad),
              ],

              // Signature Pure OLED KODA Splash Overlay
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
