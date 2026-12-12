import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'app_services.dart';
import 'audio/audio_engine.dart';
import 'audio/menu_music.dart';
import 'core/game_theme.dart';
import 'data/progress.dart';
import 'data/settings.dart';
import 'ui/screens/splash_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
    systemNavigationBarColor: Colors.transparent,
  ));
  LicenseRegistry.addLicense(() async* {
    yield LicenseEntryWithLineBreaks(['Nunito font'], await rootBundle.loadString('assets/fonts/OFL.txt'));
  });
  final prefs = await SharedPreferences.getInstance();
  final audio = AudioEngine();
  final services = AppServices(
    settings: SettingsController(prefs),
    progress: ProgressController(prefs),
    audio: audio,
    menuMusic: MenuMusic(audio),
  );
  runApp(PianoRushApp(services: services));
}

class PianoRushApp extends StatefulWidget {
  const PianoRushApp({super.key, required this.services});
  final AppServices services;

  @override
  State<PianoRushApp> createState() => _PianoRushAppState();
}

class _PianoRushAppState extends State<PianoRushApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    widget.services.audio.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) => widget.services.onLifecycle(state);

  @override
  Widget build(BuildContext context) {
    final s = widget.services;
    return MultiProvider(
      providers: [
        Provider<AppServices>.value(value: s),
        ChangeNotifierProvider<SettingsController>.value(value: s.settings),
        ChangeNotifierProvider<ProgressController>.value(value: s.progress),
      ],
      child: MaterialApp(
        title: 'Bollywood Piano Rush',
        debugShowCheckedModeBanner: false,
        theme: buildAppTheme(),
        home: const SplashScreen(),
      ),
    );
  }
}
