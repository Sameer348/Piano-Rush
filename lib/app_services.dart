import 'package:flutter/widgets.dart';

import 'audio/audio_engine.dart';
import 'audio/menu_music.dart';
import 'data/progress.dart';
import 'data/settings.dart';
import 'data/song.dart';

/// Long-lived app services, created once in main() and shared with Provider.
class AppServices {
  AppServices({required this.settings, required this.progress, required this.audio, required this.menuMusic});

  final SettingsController settings;
  final ProgressController progress;
  final AudioEngine audio;
  final MenuMusic menuMusic;
  SongLibrary library = SongLibrary(const []);

  /// True while the gameplay screen is showing (menu music stays off).
  bool inGame = false;
  bool _warm = false;

  /// Splash screen calls this; loads songs and decodes all audio into memory.
  Future<void> warmUp() async {
    if (_warm) return;
    library = await SongLibrary.load();
    _warm = true;
    await audio.init();
    applyAudioSettings();
  }

  void applyAudioSettings() {
    audio
      ..muted = settings.muted
      ..pianoVolume = settings.pianoVolume
      ..setMusicVolume(settings.musicVolume);
    menuMusic.enabled = settings.menuMusic;
  }

  void startMenuMusic() {
    if (settings.menuMusic && !settings.muted) menuMusic.start();
  }

  void stopMenuMusic() => menuMusic.stop();

  /// Pause / resume audio with the app lifecycle.
  void onLifecycle(AppLifecycleState s) {
    if (s == AppLifecycleState.paused || s == AppLifecycleState.inactive || s == AppLifecycleState.hidden) {
      menuMusic.stop();
    } else if (s == AppLifecycleState.resumed && !inGame) {
      startMenuMusic();
    }
  }
}
