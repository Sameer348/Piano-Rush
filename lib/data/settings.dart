import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../core/game_theme.dart';

/// User settings, stored only on this device.
class SettingsController extends ChangeNotifier {
  SettingsController(this._prefs) {
    _musicVolume = _prefs.getDouble('musicVolume') ?? 0.7;
    _pianoVolume = _prefs.getDouble('pianoVolume') ?? 1.0;
    _muted = _prefs.getBool('muted') ?? false;
    _haptics = _prefs.getBool('haptics') ?? true;
    _menuMusic = _prefs.getBool('menuMusic') ?? true;
    _showJudgment = _prefs.getBool('showJudgment') ?? true;
    _themeId = _prefs.getString('theme') ?? 'neon_purple';
    _difficulty = Difficulty.byName(_prefs.getString('difficulty'));
    _onboardingDone = _prefs.getBool('onboardingDone') ?? false;
  }

  final SharedPreferences _prefs;

  late double _musicVolume;
  late double _pianoVolume;
  late bool _muted;
  late bool _haptics;
  late bool _menuMusic;
  late bool _showJudgment;
  late String _themeId;
  late Difficulty _difficulty;
  late bool _onboardingDone;

  double get musicVolume => _musicVolume;
  double get pianoVolume => _pianoVolume;
  bool get muted => _muted;
  bool get haptics => _haptics;
  bool get menuMusic => _menuMusic;
  bool get showJudgment => _showJudgment;
  String get themeId => _themeId;
  GameTheme get theme => GameTheme.byId(_themeId);
  Difficulty get difficulty => _difficulty;
  bool get onboardingDone => _onboardingDone;

  set musicVolume(double v) {
    _musicVolume = v;
    _prefs.setDouble('musicVolume', v);
    notifyListeners();
  }

  set pianoVolume(double v) {
    _pianoVolume = v;
    _prefs.setDouble('pianoVolume', v);
    notifyListeners();
  }

  set muted(bool v) {
    _muted = v;
    _prefs.setBool('muted', v);
    notifyListeners();
  }

  set haptics(bool v) {
    _haptics = v;
    _prefs.setBool('haptics', v);
    notifyListeners();
  }

  set menuMusic(bool v) {
    _menuMusic = v;
    _prefs.setBool('menuMusic', v);
    notifyListeners();
  }

  set showJudgment(bool v) {
    _showJudgment = v;
    _prefs.setBool('showJudgment', v);
    notifyListeners();
  }

  set themeId(String v) {
    _themeId = v;
    _prefs.setString('theme', v);
    notifyListeners();
  }

  set difficulty(Difficulty d) {
    _difficulty = d;
    _prefs.setString('difficulty', d.name);
    notifyListeners();
  }

  void completeOnboarding() {
    _onboardingDone = true;
    _prefs.setBool('onboardingDone', true);
    notifyListeners();
  }

  Future<void> resetAll() async {
    for (final k in ['musicVolume', 'pianoVolume', 'muted', 'haptics', 'menuMusic', 'showJudgment', 'theme', 'difficulty']) {
      await _prefs.remove(k);
    }
    _musicVolume = 0.7;
    _pianoVolume = 1.0;
    _muted = false;
    _haptics = true;
    _menuMusic = true;
    _showJudgment = true;
    _themeId = 'neon_purple';
    _difficulty = Difficulty.normal;
    notifyListeners();
  }
}
