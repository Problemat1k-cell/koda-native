import 'dart:io';
import 'package:audio_service/audio_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'core/theme.dart';
import 'screens/shell_screen.dart';
import 'services/api_service.dart';
import 'services/audio_handler.dart';
import 'services/offline_service.dart';
import 'state/app_state.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    statusBarBrightness: Brightness.dark,
    systemNavigationBarColor: Colors.black,
    systemNavigationBarIconBrightness: Brightness.light,
  ));

  if (Platform.isIOS || Platform.isAndroid) {
    await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  }

  late final KodaAudioHandler audioHandler;
  if (Platform.isIOS || Platform.isAndroid) {
    try {
      audioHandler = await AudioService.init(
        builder: () => KodaAudioHandler(),
        config: const AudioServiceConfig(
          androidNotificationChannelId: 'com.koda.native.audio',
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
    return MaterialApp(
      title: 'KODA Native',
      debugShowCheckedModeBanner: false,
      theme: buildKodaTheme(),
      home: ShellScreen(appState: appState),
    );
  }
}
