import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker_android/image_picker_android.dart';
import 'package:image_picker_platform_interface/image_picker_platform_interface.dart';
import 'core/theme.dart';
import 'screens/shell_screen.dart';
import 'services/api_service.dart';
import 'services/audio_handler.dart';
import 'services/offline_service.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Use the system Photo Picker, including on Android 16.
  if (Platform.isAndroid) {
    final picker = ImagePickerPlatform.instance;
    if (picker is ImagePickerAndroid) {
      picker.useAndroidPhotoPicker = true;
    }
  }

  if (Platform.isIOS || Platform.isAndroid) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }

  late final KodaAudioHandler audioHandler;
  if (Platform.isIOS || Platform.isAndroid) {
    try {
      audioHandler = await AudioService.init(
        builder: () => KodaAudioHandler(),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.koda.player.audio',
          androidNotificationChannelName: 'KODA Music',
          androidNotificationOngoing: true,
          androidStopForegroundOnPause: true,
        ),
      );
    } catch (_) {
      audioHandler = KodaAudioHandler();
    }
  } else {
    audioHandler = KodaAudioHandler();
  }

  final appState = KodaAppState(
    api: KodaApiService(),
    offline: KodaOfflineService(),
    audio: audioHandler,
  );
  await appState.init();

  runApp(KodaNativeApp(appState: appState));
}

class KodaNativeApp extends StatelessWidget {
  final KodaAppState appState;
  const KodaNativeApp({super.key, required this.appState});

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: appState,
      builder: (_, __) {
        final pref = appState.settings.theme;
        final ThemeMode mode;
        final KodaPalette darkPal;
        if (pref == 'light') {
          mode = ThemeMode.light;
          darkPal = KodaPalette.dark;
        } else if (pref == 'midnight') {
          mode = ThemeMode.dark;
          darkPal = KodaPalette.midnight;
        } else if (pref == 'system') {
          mode = ThemeMode.system;
          darkPal = KodaPalette.dark;
        } else {
          mode = ThemeMode.dark;
          darkPal = KodaPalette.dark;
        }

        final isLightNow = mode == ThemeMode.light || (mode == ThemeMode.system && WidgetsBinding.instance.platformDispatcher.platformBrightness == Brightness.light);
        SystemChrome.setSystemUIOverlayStyle(SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: isLightNow ? Brightness.dark : Brightness.light,
          statusBarBrightness: isLightNow ? Brightness.light : Brightness.dark,
          systemNavigationBarColor: isLightNow ? KodaPalette.light.bg : darkPal.bg,
          systemNavigationBarIconBrightness: isLightNow ? Brightness.dark : Brightness.light,
        ));

        return MaterialApp(
          title: 'KODA Native',
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: buildKodaTheme(KodaPalette.light),
          darkTheme: buildKodaTheme(darkPal),
          home: ShellScreen(appState: appState),
        );
      },
    );
  }
}
