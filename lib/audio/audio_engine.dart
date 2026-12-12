import 'package:flutter/foundation.dart';
import 'package:flutter_soloud/flutter_soloud.dart';

/// Low-latency audio for the game, built on SoLoud (native mixer, no network).
///
/// All sounds are bundled assets synthesized by tool/gen_audio.py and are
/// decoded into memory once at start-up, so a tile tap triggers a voice
/// without any I/O.
class AudioEngine {
  AudioEngine({this.enabled = true});

  /// False in widget tests, where the native mixer is not available.
  final bool enabled;

  final SoLoud _s = SoLoud.instance;
  final Map<int, AudioSource> _piano = {};
  final Map<int, AudioSource> _bass = {};
  final Map<String, AudioSource> _perc = {};
  final Map<String, AudioSource> _sfx = {};
  AudioSource? _drone;
  SoundHandle? _droneHandle;

  bool ready = false;
  double musicVolume = 0.7;
  double pianoVolume = 1.0;
  bool _muted = false;

  static const pianoLow = 48;
  static const pianoHigh = 84;
  static const percIds = ['ge', 'dha', 'na', 'tin', 'ke', 'dhol_lo', 'dhol_hi', 'clap', 'shaker'];

  Future<void> init() async {
    if (ready || !enabled) return;
    try {
      // 48 kHz matches most phones, so Android grants the low-latency FAST track.
      await _s.init(sampleRate: 48000, bufferSize: 512, channels: Channels.stereo);
      _s.setMaxActiveVoiceCount(40);
      final futures = <Future<void>>[];
      for (var m = pianoLow; m <= pianoHigh; m++) {
        futures.add(_s.loadAsset('assets/audio/piano/p$m.wav').then((a) => _piano[m] = a));
      }
      for (var m = 36; m < 48; m++) {
        futures.add(_s.loadAsset('assets/audio/bass/b$m.wav').then((a) => _bass[m] = a));
      }
      for (final id in percIds) {
        futures.add(_s.loadAsset('assets/audio/perc/$id.wav').then((a) => _perc[id] = a));
      }
      for (final id in ['click', 'fail', 'star', 'whoosh']) {
        futures.add(_s.loadAsset('assets/audio/sfx/$id.wav').then((a) => _sfx[id] = a));
      }
      futures.add(_s.loadAsset('assets/audio/drone/tanpura.wav').then((a) => _drone = a));
      await Future.wait(futures);
      ready = true;
      _applyMute();
    } catch (e, st) {
      debugPrint('Audio init failed: $e\n$st');
      ready = false;
    }
  }

  bool get muted => _muted;
  set muted(bool v) {
    _muted = v;
    _applyMute();
  }

  void _applyMute() {
    if (!ready) return;
    _s.setGlobalVolume(_muted ? 0 : 1);
  }

  void setMusicVolume(double v) {
    musicVolume = v;
    final h = _droneHandle;
    if (ready && h != null) _s.setVolume(h, 0.32 * v);
  }

  /// Plays a piano note. Notes outside the sampled range are folded by octaves.
  void playNote(int midi, {double velocity = 1.0}) {
    if (!ready || pianoVolume <= 0) return;
    var m = midi;
    while (m < pianoLow) {
      m += 12;
    }
    while (m > pianoHigh) {
      m -= 12;
    }
    final src = _piano[m];
    if (src == null) return;
    _s.play(src, volume: 0.9 * velocity * pianoVolume);
  }

  /// Piano used as background music (menu theme), follows the music volume.
  void playMusicNote(int midi, double velocity) {
    if (!ready || musicVolume <= 0) return;
    var m = midi;
    while (m < pianoLow) {
      m += 12;
    }
    while (m > pianoHigh) {
      m -= 12;
    }
    final src = _piano[m];
    if (src != null) _s.play(src, volume: velocity * musicVolume);
  }

  void playChord(List<int> notes, {double velocity = 1.0}) {
    for (var i = 0; i < notes.length; i++) {
      // the melody (first note) leads; supporting notes are softer
      playNote(notes[i], velocity: i == 0 ? velocity : velocity * 0.55);
    }
  }

  void playPerc(String id, double volume) {
    if (!ready || musicVolume <= 0) return;
    final src = _perc[id];
    if (src != null) _s.play(src, volume: volume * musicVolume * 0.8);
  }

  void playBass(int midi, double volume) {
    if (!ready || musicVolume <= 0) return;
    var m = midi;
    while (m < 36) {
      m += 12;
    }
    while (m > 47) {
      m -= 12;
    }
    final src = _bass[m];
    if (src != null) _s.play(src, volume: volume * musicVolume * 0.7);
  }

  void sfx(String id, {double volume = 1.0}) {
    if (!ready) return;
    final src = _sfx[id];
    if (src != null) _s.play(src, volume: volume * (0.5 + 0.5 * pianoVolume));
  }

  void click() => sfx('click', volume: 0.5);

  void startDrone() {
    if (!ready || _drone == null || _droneHandle != null) return;
    _droneHandle = _s.play(_drone!, volume: 0.32 * musicVolume, looping: true);
  }

  void pauseDrone(bool paused) {
    final h = _droneHandle;
    if (ready && h != null) _s.setPause(h, paused);
  }

  void stopDrone() {
    final h = _droneHandle;
    _droneHandle = null;
    if (ready && h != null) _s.stop(h);
  }

  /// Silences everything (used when leaving gameplay or app goes to background).
  void stopAll() {
    if (!ready) return;
    _droneHandle = null;
    _s.stopAll();
  }

  void dispose() {
    if (ready) {
      _s.deinit();
      ready = false;
    }
  }
}
