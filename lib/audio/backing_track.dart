import 'audio_engine.dart';

/// One percussion / bass hit of a pattern step.
class BeatHit {
  const BeatHit(this.id, this.volume, {this.bass = false});
  final String id;
  final double volume;
  final bool bass;
}

/// Rhythm accompaniment that is driven by the game's own row clock, so the
/// beat can never drift from the falling tiles (it even speeds up in Arcade).
class BackingTrack {
  BackingTrack({required this.style, required this.meter, this.roots = const []});

  final String style;
  final int meter;
  final List<int> roots;
  int _nextUnit = 0;

  static const _keherwa = [
    [BeatHit('dha', 0.9)],
    [BeatHit('ge', 0.35)],
    [BeatHit('na', 0.55)],
    [BeatHit('tin', 0.45)],
    [BeatHit('na', 0.6)],
    [BeatHit('ke', 0.4)],
    [BeatHit('dha', 0.7)],
    [BeatHit('na', 0.5)],
  ];
  static const _dadra = [
    [BeatHit('dha', 0.9)],
    [BeatHit('tin', 0.5)],
    [BeatHit('na', 0.55)],
    [BeatHit('dha', 0.7)],
    [BeatHit('tin', 0.45)],
    [BeatHit('na', 0.5)],
  ];
  static const _teentaal = [
    [BeatHit('dha', 0.9)],
    [BeatHit('dha', 0.5)],
    [BeatHit('tin', 0.5)],
    [BeatHit('dha', 0.6)],
    [BeatHit('dha', 0.7)],
    [BeatHit('dha', 0.45)],
    [BeatHit('tin', 0.5)],
    [BeatHit('dha', 0.55)],
    [BeatHit('na', 0.8)],
    [BeatHit('tin', 0.45)],
    [BeatHit('tin', 0.45)],
    [BeatHit('na', 0.5)],
    [BeatHit('na', 0.6)],
    [BeatHit('dha', 0.5)],
    [BeatHit('dha', 0.5)],
    [BeatHit('dha', 0.6)],
  ];
  static const _dhol = [
    [BeatHit('dhol_lo', 1.0), BeatHit('shaker', 0.25), BeatHit('ge', 0.0, bass: true)],
    [BeatHit('shaker', 0.2)],
    [BeatHit('dhol_hi', 0.7), BeatHit('clap', 0.6)],
    [BeatHit('dhol_lo', 0.8), BeatHit('shaker', 0.2)],
    [BeatHit('shaker', 0.25), BeatHit('ge', 0.0, bass: true)],
    [BeatHit('dhol_hi', 0.6)],
    [BeatHit('dhol_lo', 0.9), BeatHit('clap', 0.6)],
    [BeatHit('dhol_hi', 0.55), BeatHit('shaker', 0.2)],
  ];
  static const _pop = [
    [BeatHit('dhol_lo', 0.9), BeatHit('ge', 0.0, bass: true)],
    [BeatHit('shaker', 0.3)],
    [BeatHit('clap', 0.65), BeatHit('shaker', 0.2)],
    [BeatHit('dhol_lo', 0.6), BeatHit('ge', 0.0, bass: true)],
    [BeatHit('shaker', 0.3)],
    [BeatHit('dhol_lo', 0.7), BeatHit('shaker', 0.2)],
    [BeatHit('clap', 0.65), BeatHit('ge', 0.0, bass: true)],
    [BeatHit('shaker', 0.3)],
  ];

  List<List<BeatHit>> get _pattern {
    switch (style) {
      case 'keherwa':
        return _keherwa;
      case 'dadra':
        return _dadra;
      case 'teentaal':
        return _teentaal;
      case 'dhol':
        return _dhol;
      case 'pop':
        return _pop;
      default:
        return const [];
    }
  }

  void reset([int unit = 0]) => _nextUnit = unit;

  /// Plays every pattern step whose unit has been reached by [currentRow].
  void advance(double currentRow, AudioEngine audio, {double volume = 1.0}) {
    final p = _pattern;
    if (p.isEmpty) return;
    var guard = 0;
    while (_nextUnit <= currentRow && guard++ < 8) {
      final step = p[_nextUnit % p.length];
      for (final h in step) {
        if (h.bass) {
          final bar = _nextUnit ~/ meter;
          final root = roots.isEmpty ? 48 : roots[bar.clamp(0, roots.length - 1)];
          audio.playBass(root - 12, 0.8 * volume);
        } else {
          audio.playPerc(h.id, h.volume * volume);
        }
      }
      // tabla styles also get a soft bass on the downbeat
      if ((style == 'keherwa' || style == 'dadra' || style == 'teentaal') && _nextUnit % meter == 0) {
        final bar = _nextUnit ~/ meter;
        final root = roots.isEmpty ? 48 : roots[bar.clamp(0, roots.length - 1)];
        audio.playBass(root - 12, 0.45 * volume);
      }
      _nextUnit++;
    }
    // if the game skipped far ahead (e.g. after a hitch), resync instead of machine-gunning
    if (_nextUnit < currentRow - 1) _nextUnit = currentRow.floor() + 1;
  }
}
