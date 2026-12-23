import 'dart:ui';
import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'app/koda_shell.dart';
import 'core/theme/koda_theme.dart';
import 'core/ui/koda_artwork.dart';
import 'data/services/koda_api.dart';
import 'data/services/koda_audio_engine.dart';
import 'data/services/koda_offline.dart';
import 'state/koda_store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (Platform.isIOS || Platform.isAndroid) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }

  late final KodaAudioEngine audioEngine;
  if (Platform.isIOS || Platform.isAndroid) {
    try {
      audioEngine = await AudioService.init(
        builder: () => KodaAudioEngine(),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.koda.player.audio',
          androidNotificationChannelName: 'KODA Music',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: true,
        ),
      );
    } catch (_) {
      audioEngine = KodaAudioEngine();
    }
  } else {
    audioEngine = KodaAudioEngine();
  }

  final store = KodaStore(
    api: KodaApiClient(),
    audio: audioEngine,
    offline: KodaOfflineService(),
  );
  await store.init();

  runApp(KodaApp(store: store));
}

class KodaApp extends StatelessWidget {
  final KodaStore store;
  const KodaApp({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final s = store.settings;
        final mode = store.resolvedThemeMode;
        final lightPal = store.paletteForBrightness(Brightness.light);
        final darkPal = store.paletteForBrightness(Brightness.dark);

        // Apply global user typography & custom cover fallback settings live!
        final resolvedFont = s.appFontFamily == 'System' ? null : s.appFontFamily;
        KodaType.activeFontFamily = resolvedFont;
        KodaCoverArt.customFallbackUri = s.customCoverFallback;
        KodaCoverArt.customFallbackMode = s.customCoverMode;

        final platformBright = WidgetsBinding.instance.platformDispatcher.platformBrightness;
        final activeIsLight = mode == ThemeMode.light ||
            (mode == ThemeMode.system && platformBright == Brightness.light);
        final activePal = activeIsLight ? lightPal : darkPal;

        SystemChrome.setSystemUIOverlayStyle(
          SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: activeIsLight ? Brightness.dark : Brightness.light,
            statusBarBrightness: activeIsLight ? Brightness.light : Brightness.dark,
            systemNavigationBarColor: activePal.bg,
            systemNavigationBarIconBrightness: activeIsLight ? Brightness.dark : Brightness.light,
          ),
        );

        return MaterialApp(
          title: 'KODA Music',
          scrollBehavior: const _KodaDesktopScrollBehavior(),
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: buildKodaTheme(lightPal, fontFamily: resolvedFont),
          darkTheme: buildKodaTheme(darkPal, fontFamily: resolvedFont),
          builder: (ctx, child) {
            final mq = MediaQuery.of(ctx);
            return MediaQuery(
              data: mq.copyWith(textScaler: TextScaler.linear(s.appTextScale)),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: KodaShell(store: store),
        );
      },
    );
  }
}

class _KodaDesktopScrollBehavior extends MaterialScrollBehavior {
  const _KodaDesktopScrollBehavior();

  @override
  Set<PointerDeviceKind> get dragDevices => const {
        PointerDeviceKind.touch,
        PointerDeviceKind.mouse,
        PointerDeviceKind.trackpad,
        PointerDeviceKind.stylus,
        PointerDeviceKind.unknown,
      };
}
