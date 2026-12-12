import 'dart:math' as math;

import '../core/constants.dart';
import '../data/song.dart';

enum TileState { pending, hit, missed }

class Tile {
  Tile({required this.start, required this.length, required this.lane, required this.notes, this.isStart = false});

  /// Row (unit) at which the tile's bottom edge reaches the judgment line.
  final double start;
  final double length;
  final int lane;
  final List<int> notes;
  final bool isStart;

  TileState state = TileState.pending;
  Judgment? judgment;
  double hitAt = 0; // game time (s) of the hit, for the fade animation

  // long-tile holding
  int? holdPointer;
  double holdRows = 0;
  bool holdDone = false;

  bool get isLong => length >= 2;
  double get end => start + length;
}

/// Produces tiles in order. Song sources are finite, endless sources are not.
abstract class TileSource {
  /// Returns the next tiles (one row; two for chords on Hard), or empty when done.
  List<Tile> next();
  bool get finite;
  double get totalRows;
}

/// Picks lanes so consecutive tiles never share a lane and the hand follows
/// the melody: rising pitch tends to move right, falling pitch moves left.
class LanePicker {
  LanePicker(int seed) : _rng = math.Random(seed);
  final math.Random _rng;
  int _prevLane = -1;
  int _prevPitch = 60;

  int pick(int pitch) {
    const lanes = GameConstants.lanes;
    final options = [for (var l = 0; l < lanes; l++) if (l != _prevLane) l];
    List<int> pref;
    if (_prevLane < 0) {
      pref = options;
    } else if (pitch > _prevPitch) {
      pref = options.where((l) => l > _prevLane).toList();
    } else if (pitch < _prevPitch) {
      pref = options.where((l) => l < _prevLane).toList();
    } else {
      pref = options;
    }
    // follow the contour 70% of the time so it never becomes predictable
    final pool = (pref.isEmpty || _rng.nextDouble() > 0.7) ? options : pref;
    final lane = pool[_rng.nextInt(pool.length)];
    _prevLane = lane;
    _prevPitch = pitch;
    return lane;
  }

  int other(int not1) {
    final options = [for (var l = 0; l < GameConstants.lanes; l++) if (l != not1 && l != _prevLane) l];
    return options[_rng.nextInt(options.length)];
  }

  int get lastLane => _prevLane;
}

/// Tiles from a song's beat map. Long notes become long (hold) tiles.
class SongTileSource implements TileSource {
  SongTileSource(this.song, this.difficulty) : _lanes = LanePicker(song.id.hashCode ^ difficulty.index);

  final Song song;
  final Difficulty difficulty;
  final LanePicker _lanes;
  int _i = 0;

  @override
  bool get finite => true;

  @override
  double get totalRows => song.totalUnits.toDouble();

  @override
  List<Tile> next() {
    if (_i >= song.notes.length) return const [];
    final e = song.notes[_i];
    final first = _i == 0;
    _i++;
    final melody = e.notes.first;
    final lane = _lanes.pick(melody);
    // Hard: a chord on a long note becomes a double tile (two lanes at once).
    if (difficulty == Difficulty.hard && e.notes.length > 1 && e.dur >= 2 && !first) {
      final lane2 = _lanes.other(lane);
      return [
        Tile(start: e.unit.toDouble(), length: e.dur.toDouble(), lane: lane, notes: [melody]),
        Tile(start: e.unit.toDouble(), length: 1, lane: lane2, notes: e.notes.sublist(1)),
      ];
    }
    return [
      Tile(start: e.unit.toDouble(), length: e.dur.toDouble(), lane: lane, notes: e.notes, isStart: first),
    ];
  }
}

/// Endless tiles for Classic / Arcade / Zen. Melodies are taken from the song
/// library one after another, so even endless play sounds like music.
class EndlessTileSource implements TileSource {
  EndlessTileSource(this.songs, int seed, {this.allowLong = false})
      : _rng = math.Random(seed),
        _lanes = LanePicker(seed) {
    _order = List.of(songs)..shuffle(_rng);
  }

  final List<Song> songs;
  final bool allowLong;
  final math.Random _rng;
  final LanePicker _lanes;
  late List<Song> _order;
  int _songIdx = 0;
  int _noteIdx = 0;
  double _row = 0;
  bool _first = true;

  @override
  bool get finite => false;

  @override
  double get totalRows => double.infinity;

  @override
  List<Tile> next() {
    if (_order.isEmpty) {
      // fallback scale if the library is empty
      final pitch = 60 + const [0, 2, 4, 7, 9, 12][_rng.nextInt(6)];
      final t = Tile(start: _row, length: 1, lane: _lanes.pick(pitch), notes: [pitch], isStart: _first);
      _first = false;
      _row += 1;
      return [t];
    }
    var song = _order[_songIdx % _order.length];
    if (_noteIdx >= song.notes.length) {
      _noteIdx = 0;
      _songIdx++;
      song = _order[_songIdx % _order.length];
    }
    final e = song.notes[_noteIdx++];
    final len = (allowLong && e.dur >= 4) ? 2.0 : 1.0;
    final t = Tile(start: _row, length: len, lane: _lanes.pick(e.notes.first), notes: e.notes, isStart: _first);
    _first = false;
    _row += len;
    return [t];
  }
}
