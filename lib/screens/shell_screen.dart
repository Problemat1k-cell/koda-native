import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/track_tile.dart';
import '../widgets/koda_icons.dart';
import '../widgets/koda_splash.dart';
import '../widgets/mini_player_bar.dart';
import 'feed_screen.dart';
import 'connect_screen.dart';
import 'library_screen.dart';
import 'profile_screen.dart';
import 'search_screen.dart';
import 'settings_screen.dart';

class ShellScreen extends StatefulWidget {
  final KodaAppState appState;
  const ShellScreen({super.key, required this.appState});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _tabIndex = 0;
  bool _showSplash = true;

  void _setTab(int i) {
    if (_tabIndex == i) return;
    widget.appState.hapticSelection();
    setState(() => _tabIndex = i);
  }

  @override
  Widget build(BuildContext context) {
    final app = widget.appState;
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final p = KodaPalette.of(context);
        final hasCur = app.currentTrack != null;
        final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
        final avatarUrl = app.profile?.avatarUrl ?? '';

        return Scaffold(
          backgroundColor: p.bg,
          body: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 180,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment.topCenter,
                        radius: 1.1,
                        colors: [
                          KodaColors.lime.withValues(alpha: 0.025),
                          Colors.transparent,
                        ],
                      ),
                    ),
                  ),
                ),
              ),

              Column(
                children: [
                  SafeArea(
                    bottom: false,
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(18, 4, 12, 4),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          KodaTapScale(
                            onTap: () => _setTab(0),
                            child: Row(
                              children: [
                                const KodaLogoMark(size: 24),
                                const SizedBox(width: 9),
                                Text(
                                  'KODA',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 1.5,
                                    color: p.text,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          Row(
                            children: [
                              IconButton(tooltip: 'KODA Connect', onPressed: () => openKodaConnect(context, app), icon: Icon(Icons.devices_rounded, color: p.text2, size: 21)),
                              if (app.isOfflineMode)
                                Padding(
                                  padding: const EdgeInsets.only(right: 8),
                                  child: GestureDetector(
                                    onTap: () => _setTab(2),
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                                      decoration: BoxDecoration(
                                        color: KodaColors.lime.withValues(alpha: 0.14),
                                        borderRadius: BorderRadius.circular(999),
                                        border: Border.all(color: KodaColors.lime.withValues(alpha: 0.35)),
                                      ),
                                      child: const Text(
                                        'Офлайн',
                                        style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700, color: KodaColors.lime),
                                      ),
                                    ),
                                  ),
                                ),
                              KodaTapScale(
                                scale: 0.90,
                                onTap: () {
                                  app.hapticLight();
                                  Navigator.of(context).push(
                                    MaterialPageRoute<void>(builder: (_) => SettingsScreen(appState: app)),
                                  );
                                },
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: p.surface2,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: p.border),
                                  ),
                                  child: Center(
                                    child: KodaVectorIcon(KodaIconType.settings, size: 17, color: p.text),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              KodaTapScale(
                                scale: 0.90,
                                onTap: () => _setTab(3),
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: p.surface2,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: _tabIndex == 3 ? p.lime : p.border,
                                    ),
                                  ),
                                  child: ClipOval(
                                    child: avatarUrl.isNotEmpty
                                        ? KodaSmartImage(source: avatarUrl, fit: BoxFit.cover, memCacheWidth: 100)
                                        : Icon(CupertinoIcons.person_fill, size: 16, color: p.text2),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),

                  Expanded(
                    child: IndexedStack(
                      index: _tabIndex,
                      children: [
                        TickerMode(enabled: _tabIndex == 0, child: FeedScreen(appState: app)),
                        TickerMode(enabled: _tabIndex == 1, child: SearchScreen(appState: app)),
                        TickerMode(enabled: _tabIndex == 2, child: LibraryScreen(appState: app)),
                        TickerMode(enabled: _tabIndex == 3, child: ProfileScreen(appState: app, onJumpToTab: _setTab)),
                      ],
                    ),
                  ),
                  if (hasCur && !keyboardOpen)
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 4),
                      child: KodaMiniPlayerBar(appState: app),
                    ),
                  if (!keyboardOpen)
                    SafeArea(
                      top: false,
                      minimum: const EdgeInsets.fromLTRB(12, 4, 12, 8),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(26),
                        child: BackdropFilter(
                          filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
                          child: Container(
                            height: 66,
                            decoration: BoxDecoration(
                              color: p.tabBar.withValues(alpha: .88),
                              borderRadius: BorderRadius.circular(26),
                              border: Border.all(color: p.borderHi),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: .22),
                                  blurRadius: 22,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 5),
                            child: Row(
                              children: [
                                _navItem(0, KodaIconType.pulse, 'Главная'),
                                _navItem(1, KodaIconType.search, 'Поиск'),
                                _navItem(2, KodaIconType.library, 'Медиатека'),
                                _navItem(3, KodaIconType.profile, 'Профиль'),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),

              if (app.statusMessage != null)
                Positioned(
                  left: 24,
                  right: 24,
                  bottom: (hasCur ? 156 : 86) + MediaQuery.of(context).padding.bottom,
                  child: IgnorePointer(
                    child: Center(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
                        decoration: BoxDecoration(
                          color: p.surface2,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: p.borderHi),
                        ),
                        child: Text(
                          app.statusMessage!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.text),
                        ),
                      ),
                    ),
                  ),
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
          ),
        );
      },
    );
  }

  Widget _navItem(int idx, KodaIconType icon, String label) {
    final active = _tabIndex == idx;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _setTab(idx),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOutCubic,
          margin: const EdgeInsets.symmetric(horizontal: 2),
          padding: const EdgeInsets.symmetric(vertical: 7),
          decoration: const BoxDecoration(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              KodaVectorIcon(
                icon,
                size: 21,
                color: active ? KodaPalette.of(context).lime : KodaPalette.of(context).text2,
                strokeWidth: active ? 2.1 : 1.75,
              ),
              const SizedBox(height: 3),
              AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: active ? 4 : 0,
                height: 4,
                decoration: BoxDecoration(
                  color: KodaPalette.of(context).lime,
                  shape: BoxShape.circle,
                ),
              ),
              const SizedBox(height: 2),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  label,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 10.5, letterSpacing: 0,
                    fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                    color: active ? KodaPalette.of(context).text : KodaPalette.of(context).text2,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
