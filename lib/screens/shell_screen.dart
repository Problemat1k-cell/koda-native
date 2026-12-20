import 'dart:ui';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/mini_player_bar.dart';
import 'feed_screen.dart';
import 'library_screen.dart';
import 'profile_screen.dart';
import 'search_screen.dart';

class ShellScreen extends StatefulWidget {
  final KodaAppState appState;
  const ShellScreen({super.key, required this.appState});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> {
  int _tabIndex = 0;

  @override
  Widget build(BuildContext context) {
    final app = widget.appState;
    return AnimatedBuilder(
      animation: app,
      builder: (context, _) {
        final hasCur = app.currentTrack != null;

        return Scaffold(
          backgroundColor: KodaColors.bg,
          body: Stack(
            children: [
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                height: 260,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(
                        center: Alignment.topCenter,
                        radius: 1.1,
                        colors: [
                          KodaColors.lime.withValues(alpha: 0.08),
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
                      padding: const EdgeInsets.fromLTRB(20, 10, 20, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GestureDetector(
                            onTap: () => setState(() => _tabIndex = 0),
                            child: Row(
                              children: const [
                                KodaLogoMark(size: 24),
                                SizedBox(width: 9),
                                Text(
                                  'KODA',
                                  style: TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 1.8,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (app.isOfflineMode)
                            GestureDetector(
                              onTap: () => setState(() => _tabIndex = 2),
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
                        ],
                      ),
                    ),
                  ),

                  Expanded(
                    child: IndexedStack(
                      index: _tabIndex,
                      children: [
                        FeedScreen(appState: app),
                        SearchScreen(appState: app),
                        LibraryScreen(appState: app),
                        ProfileScreen(appState: app),
                      ],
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
                          color: const Color(0xEE1E1E24),
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: KodaColors.borderHi),
                        ),
                        child: Text(
                          app.statusMessage!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
                        ),
                      ),
                    ),
                  ),
                ),

              if (hasCur)
                Positioned(
                  left: 14,
                  right: 14,
                  bottom: 72 + MediaQuery.of(context).padding.bottom,
                  child: KodaMiniPlayerBar(appState: app),
                ),

              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: ClipRect(
                  child: BackdropFilter(
                    filter: ImageFilter.blur(sigmaX: 18, sigmaY: 18),
                    child: Container(
                      padding: EdgeInsets.only(
                        top: 8,
                        bottom: 8 + MediaQuery.of(context).padding.bottom,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xD80A0A0C),
                        border: Border(top: BorderSide(color: Colors.white.withValues(alpha: 0.08))),
                      ),
                      child: Row(
                        children: [
                          _navItem(0, CupertinoIcons.waveform_path, 'Эфир'),
                          _navItem(1, CupertinoIcons.search, 'Поиск'),
                          _navItem(2, CupertinoIcons.music_albums, 'Медиатека'),
                          _navItem(3, CupertinoIcons.person, 'Профиль'),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _navItem(int idx, IconData icon, String label) {
    final active = _tabIndex == idx;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => setState(() => _tabIndex = idx),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 22, color: active ? Colors.white : KodaColors.text2),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: active ? Colors.white : KodaColors.text2,
              ),
            ),
            const SizedBox(height: 3),
            Container(
              width: 4,
              height: 4,
              decoration: BoxDecoration(
                color: active ? KodaColors.lime : Colors.transparent,
                shape: BoxShape.circle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
