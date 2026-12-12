import 'dart:async';

import 'audio_engine.dart';

/// A gentle, original piano loop for the menus, sequenced live from the
/// bundled piano samples (no music file needed).
class MenuMusic {
  MenuMusic(this.audio);
  final AudioEngine audio;
  Timer? _timer;
  int _step = 0;
  bool enabled = true;

  static const _bpm = 84;
  // 8 bars x 8 eighth-notes. Chords: I - vi - IV - V (twice, second time to I).
  static const _chords = [
    [48, 55, 60, 64],
    [45, 52, 57, 60],
    [41, 48, 53, 57],
    [43, 50, 55, 59],
    [48, 55, 60, 64],
    [45, 52, 57, 60],
    [41, 48, 53, 57],
    [43, 50, 55, 62],
  ];
  static const _arp = [0, 1, 2, 3, 2, 1, 2, 3];
  static const List<int?> _melody = [
    72, null, 71, null, 69, null, 67, null, //
    69, null, 72, null, 76, null, null, null,
    74, null, 72, null, 69, null, 66, 67,
    71, null, 74, null, 72, null, null, null,
    76, null, 74, null, 72, null, 74, 76,
    77, null, 76, null, 72, null, null, null,
    74, null, 72, 69, 67, null, 66, 67,
    71, null, 69, null, 67, null, null, null,
  ];

  void start() {
    if (!enabled || _timer != null) return;
    _step = 0;
    final ms = (60000 / _bpm / 2).round();
    _timer = Timer.periodic(Duration(milliseconds: ms), (_) => _tick());
  }

  void _tick() {
    if (!audio.ready) return;
    final bar = (_step ~/ 8) % _chords.length;
    final pos = _step % 8;
    final chord = _chords[bar];
    audio.playMusicNote(chord[_arp[pos]], pos == 0 ? 0.34 : 0.22);
    final m = _melody[_step % _melody.length];
    if (m != null) audio.playMusicNote(m, 0.3);
    _step++;
  }

  void stop() {
    _timer?.cancel();
    _timer = null;
  }

  bool get playing => _timer != null;
}
