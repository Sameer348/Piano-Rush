import 'dart:io';
import 'dart:ui';

import 'package:bollywood_piano_rush/audio/audio_engine.dart';
import 'package:bollywood_piano_rush/core/constants.dart';
import 'package:bollywood_piano_rush/core/game_theme.dart';
import 'package:bollywood_piano_rush/data/challenges.dart';
import 'package:bollywood_piano_rush/data/progress.dart';
import 'package:bollywood_piano_rush/data/song.dart';
import 'package:bollywood_piano_rush/game/game_controller.dart';
import 'package:bollywood_piano_rush/game/game_result.dart';
import 'package:bollywood_piano_rush/game/tile_source.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

late SongLibrary lib;

GameController makeController(GameConfig cfg, List<GameResult> out) {
  final c = GameController(
    config: cfg,
    audio: AudioEngine(enabled: false),
    theme: GameTheme.byId('neon_purple'),
    library: lib.songs,
    haptics: false,
    showJudgment: true,
    onFinished: out.add,
    seed: 42,
  );
  c.setSize(const Size(400, 800));
  return c;
}

/// Taps every tile exactly when it reaches the judgment line.
void autoPlay(GameController c, {double maxSeconds = 400, bool Function(GameController)? stop}) {
  const dt = 1 / 120;
  var t = 0.0;
  var pointer = 1;
  while (t < maxSeconds && c.state != GameState.finished) {
    if (stop != null && stop(c)) return;
    final pending = c.tiles.where((x) => x.state == TileState.pending).toList()
      ..sort((a, b) => a.start.compareTo(b.start));
    if (pending.isNotEmpty) {
      final first = pending.first;
      if (c.state == GameState.ready || first.start <= c.currentRow + 0.0001) {
        for (final tile in pending.where((x) => x.start == first.start)) {
          final r = c.tileRect(tile);
          c.pointerDown(pointer, Offset(r.center.dx, r.bottom - 5));
          c.pointerUp(pointer);
          pointer++;
        }
      }
    }
    c.update(dt);
    t += dt;
  }
  // let the end-of-game banner run so the result is delivered
  for (var i = 0; i < 240; i++) {
    c.update(dt);
  }
}

void main() {
  setUpAll(() {
    lib = SongLibrary.parse(File('assets/songs/library.json').readAsStringSync());
  });

  group('song library', () {
    test('has 36 original songs, 4 per category', () {
      expect(lib.songs.length, 36);
      for (final c in SongCategory.all) {
        expect(lib.byCategory(c.id).length, 4, reason: c.id);
      }
    });

    test('beat maps are contiguous (no empty rows) and in piano range', () {
      for (final s in lib.songs) {
        expect(s.notes.first.unit, 0, reason: s.id);
        for (var i = 1; i < s.notes.length; i++) {
          final a = s.notes[i - 1], b = s.notes[i];
          expect(b.unit, a.unit + a.dur, reason: '${s.id} note $i');
        }
        for (final n in s.notes) {
          expect(n.dur, greaterThan(0));
          for (final m in n.notes) {
            expect(m, inInclusiveRange(36, 96));
          }
        }
        expect(s.license, contains('Original'));
      }
    });

    test('search finds by title, artist and raga', () {
      expect(lib.search('gulabi').single.id, 'gulabi_khat');
      expect(lib.search('malkauns').map((s) => s.id), contains('raat_ka_malkauns'));
      expect(lib.search('dance unit').length, greaterThanOrEqualTo(4));
      expect(lib.search('zzzz'), isEmpty);
    });

    test('challenge songs exist', () {
      for (final c in Challenge.all.where((c) => c.songId != null)) {
        expect(lib.byId(c.songId!), isNotNull, reason: c.id);
      }
    });
  });

  group('lanes', () {
    test('consecutive tiles never share a lane', () {
      for (final d in Difficulty.values) {
        final src = SongTileSource(lib.songs[8], d);
        var prev = -1;
        while (true) {
          final row = src.next();
          if (row.isEmpty) break;
          expect(row.first.lane, isNot(prev));
          if (row.length == 2) expect(row[1].lane, isNot(row[0].lane));
          prev = row.first.lane;
        }
      }
    });
  });

  group('gameplay', () {
    test('perfect auto-play completes a song with 3 stars', () {
      final out = <GameResult>[];
      final song = lib.byId('gulabi_khat')!;
      final c = makeController(GameConfig(mode: GameMode.bollywood, difficulty: Difficulty.normal, song: song), out);
      autoPlay(c);
      expect(out, hasLength(1));
      final r = out.single;
      expect(r.completed, isTrue);
      expect(r.failed, isFalse);
      expect(r.tilesHit, song.notes.length);
      expect(r.accuracy, 100);
      expect(r.stars, 3);
      expect(r.maxCombo, song.notes.length);
      expect(r.score, greaterThan(song.notes.length * 10));
    });

    test('hard mode adds double tiles and still completes', () {
      final out = <GameResult>[];
      final song = lib.byId('neon_dil')!;
      final c = makeController(GameConfig(mode: GameMode.bollywood, difficulty: Difficulty.hard, song: song), out);
      autoPlay(c);
      expect(out.single.completed, isTrue);
      expect(out.single.tilesHit, greaterThan(song.notes.length));
    });

    test('missing a tile ends Classic with a failure', () {
      final out = <GameResult>[];
      final c = makeController(const GameConfig(mode: GameMode.classic, difficulty: Difficulty.normal), out);
      autoPlay(c, stop: (c) => c.tilesHit >= 20);
      expect(c.tilesHit, 20);
      // stop tapping: the next tile must slip past and fail the run
      for (var i = 0; i < 600 && out.isEmpty; i++) {
        c.update(1 / 60);
      }
      expect(out.single.failed, isTrue);
      expect(out.single.tilesHit, 20);
      expect(out.single.misses, 1);
    });

    test('tapping an empty lane is a wrong tile', () {
      final out = <GameResult>[];
      final c = makeController(const GameConfig(mode: GameMode.classic, difficulty: Difficulty.easy), out);
      autoPlay(c, stop: (c) => c.tilesHit >= 5);
      final next = c.tiles.firstWhere((t) => t.state == TileState.pending);
      final emptyLane = (next.lane + 2) % 4;
      // tap near the bottom of the screen where no tile is in that lane
      final occupied = c.tiles.any((t) => t.lane == emptyLane && c.tileRect(t).inflate(80).contains(Offset(emptyLane * 100 + 50, 790)));
      if (!occupied) {
        c.pointerDown(99, Offset(emptyLane * 100 + 50, 790));
        expect(c.state, GameState.failing);
        expect(c.endTitle, 'Wrong Tile!');
      }
    });

    test('zen mode forgives misses', () {
      final out = <GameResult>[];
      final c = makeController(const GameConfig(mode: GameMode.zen, difficulty: Difficulty.normal), out);
      autoPlay(c, stop: (c) => c.tilesHit >= 3);
      for (var i = 0; i < 60 * 5; i++) {
        c.update(1 / 60);
      }
      expect(c.state, GameState.playing);
      expect(c.misses, greaterThan(0));
      expect(c.combo, 0);
      c.quitAndRecord();
      expect(out.single.failed, isFalse);
    });

    test('arcade speeds up as tiles are hit', () {
      final out = <GameResult>[];
      final c = makeController(const GameConfig(mode: GameMode.arcade, difficulty: Difficulty.normal), out);
      final start = c.speed;
      autoPlay(c, stop: (c) => c.tilesHit >= 120);
      expect(c.speed, greaterThan(start + 1.5));
    });

    test('combo multiplier reaches x4', () {
      final out = <GameResult>[];
      final c = makeController(const GameConfig(mode: GameMode.classic, difficulty: Difficulty.normal), out);
      autoPlay(c, stop: (c) => c.combo >= 70);
      expect(c.multiplier, 4);
    });

    test('tile challenge clears at its target', () {
      final out = <GameResult>[];
      final ch = Challenge.byId('warm_up')!;
      final c = makeController(GameConfig.forChallenge(ch, null), out);
      autoPlay(c);
      expect(out.single.completed, isTrue);
      expect(out.single.tilesHit, ch.target);
    });

    test('timed challenge fails when time runs out', () {
      final out = <GameResult>[];
      final ch = Challenge.byId('time_attack')!;
      final c = makeController(GameConfig.forChallenge(ch, null), out);
      autoPlay(c, stop: (c) => c.tilesHit >= 1);
      // keep the run alive by only hitting tiles slowly is not possible; instead
      // check the time limit by ticking a zen-like run: simulate elapsed time
      c.elapsed = ch.timeLimitSec!.toDouble();
      c.update(1 / 60);
      for (var i = 0; i < 120; i++) {
        c.update(1 / 60);
      }
      expect(out.single.completed, isFalse);
    });

    test('pause freezes the field and resume counts down', () {
      final out = <GameResult>[];
      final c = makeController(const GameConfig(mode: GameMode.classic, difficulty: Difficulty.normal), out);
      autoPlay(c, stop: (c) => c.tilesHit >= 4);
      c.pause();
      final row = c.currentRow;
      for (var i = 0; i < 120; i++) {
        c.update(1 / 60);
      }
      expect(c.currentRow, row);
      c.resume();
      expect(c.state, GameState.countdown);
      for (var i = 0; i < 200; i++) {
        c.update(1 / 60);
      }
      expect(c.state, isNot(GameState.countdown));
    });
  });

  group('progress', () {
    test('records stars, best scores, achievements and persists them', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final p = ProgressController(prefs);
      final out = <GameResult>[];
      final song = lib.byId('gulabi_khat')!;
      final c = makeController(GameConfig(mode: GameMode.bollywood, difficulty: Difficulty.easy, song: song), out);
      autoPlay(c);
      final o = p.recordGame(out.single);
      expect(o.newBest, isTrue);
      expect(p.record(song.id, Difficulty.easy).stars, 3);
      expect(p.totalStars, 3);
      expect(p.achievementsUnlocked.keys, containsAll(['first_game', 'three_stars']));
      expect(o.achievements.map((a) => a.id), contains('first_game'));

      final p2 = ProgressController(prefs);
      expect(p2.record(song.id, Difficulty.easy).bestScore, out.single.score);
      expect(p2.history, hasLength(1));
      expect(p2.gamesPlayed, 1);

      await p2.resetAll();
      expect(ProgressController(prefs).gamesPlayed, 0);
    });

    test('themes unlock from progress', () async {
      SharedPreferences.setMockInitialValues({});
      final p = ProgressController(await SharedPreferences.getInstance());
      expect(p.isThemeUnlocked(GameTheme.byId('classic')), isTrue);
      expect(p.isThemeUnlocked(GameTheme.byId('neon_purple')), isTrue);
      expect(p.isThemeUnlocked(GameTheme.byId('red_fire')), isFalse);
      p.maxCombo = 100;
      expect(p.isThemeUnlocked(GameTheme.byId('red_fire')), isTrue);
    });
  });
}
