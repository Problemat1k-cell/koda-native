import 'dart:ui';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/mini_player_bar.dart';
import 'feed_screen.dart';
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
        final hasCur = app.currentTrack != null;
        final avatarUrl = app.profile?.avatarUrl ?? '';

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
                      padding: const EdgeInsets.fromLTRB(20, 10, 16, 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          GestureDetector(
                            onTap: () => _setTab(0),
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
                          Row(
                            children: [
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
                              GestureDetector(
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
                                    color: KodaColors.surface2,
                                    shape: BoxShape.circle,
                                    border: Border.all(color: KodaColors.border),
                                  ),
                                  child: const Icon(Icons.settings_rounded, size: 17, color: Colors.white),
                                ),
                              ),
                              const SizedBox(width: 8),
                              GestureDetector(
                                onTap: () => _setTab(3),
                                child: Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    color: KodaColors.surface2,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: _tabIndex == 3 ? KodaColors.lime : KodaColors.border,
                                    ),
                                  ),
                                  child: ClipOval(
                                    child: avatarUrl.startsWith('http')
                                        ? CachedNetworkImage(imageUrl: avatarUrl, fit: BoxFit.cover, memCacheWidth: 100)
                                        : const Icon(CupertinoIcons.person_fill, size: 16, color: KodaColors.text2),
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
                        FeedScreen(appState: app),
                        SearchScreen(appState: app),
                        LibraryScreen(appState: app),
                        ProfileScreen(appState: app, onJumpToTab: _setTab),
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
                    filter: ImageFilter.blur(sigmaX: 20, sigmaY: 20),
                    child: Container(
                      padding: EdgeInsets.only(
                        top: 8,
                        bottom: 8 + MediaQuery.of(context).padding.bottom,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xDA0A0A0D),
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
        onTap: () => _setTab(idx),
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
