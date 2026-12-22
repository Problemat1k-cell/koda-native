import 'dart:ui';
import 'package:flutter/material.dart';
import '../core/theme/koda_theme.dart';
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

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final p = KodaPalette.of(context);
        final needsOnboarding = store.needsOnboarding;
        final hasCur = store.currentTrack != null;
        final bottomPad = MediaQuery.of(context).padding.bottom;
        final miniStyle = store.settings.miniPlayerStyle;
        final miniHeight = switch (miniStyle) {
          'minimal' => 46.0,
          'standard' => 62.0,
          'deck' => 70.0,
          _ => 58.0,
        };
        final tabBarHeight = 60.0 + bottomPad;

        return Scaffold(
          backgroundColor: p.bg,
          body: Stack(
            children: [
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
                    bottom: tabBarHeight + (hasCur ? miniHeight + 22 : 16),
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

                // Floating Mini-Player (4 Styles: Capsule / Standard / Minimal / Deck)
                if (hasCur)
                  Positioned(
                    left: 12,
                    right: 12,
                    bottom: tabBarHeight + 10,
                    child: KodaMiniPlayer(
                      store: store,
                      onOpenArtist: _openArtist,
                      enableHero: true,
                    ),
                  ),

                // Frosted 4-Tab Obsidian Navigation Bar
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: ClipRect(
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                      child: Container(
                        height: tabBarHeight,
                        padding: EdgeInsets.only(top: 7, bottom: bottomPad + 4),
                        decoration: BoxDecoration(
                          color: p.bg.withValues(alpha: 0.90),
                          border: Border(top: BorderSide(color: p.border, width: 0.8)),
                        ),
                        child: Row(
                          children: [
                            _navItem(p, 0, KodaIcon.home, 'Эфир'),
                            _navItem(p, 1, KodaIcon.library, 'Медиатека'),
                            _navItem(p, 2, KodaIcon.search, 'Поиск'),
                            _navItem(p, 3, KodaIcon.profile, 'Профиль'),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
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

  Widget _navItem(KodaPalette p, int index, KodaIcon icon, String label) {
    final active = _tabIndex == index;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _setTab(index),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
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
                fontFamily: KodaType.display,
                fontSize: 10.5,
                fontWeight: active ? FontWeight.w700 : FontWeight.w500,
                color: active ? p.text : p.text3,
              ),
            ),
            const SizedBox(height: 3),
            AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: active ? 14 : 0,
              height: 2.0,
              decoration: BoxDecoration(
                color: active ? p.lime : Colors.transparent,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
