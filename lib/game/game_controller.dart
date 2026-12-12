import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';

import '../audio/audio_engine.dart';
import '../audio/backing_track.dart';
import '../core/constants.dart';
import '../core/game_theme.dart';
import '../data/challenges.dart';
import '../data/song.dart';
import 'effects.dart';
import 'game_result.dart';
import 'tile_source.dart';

enum GameState { ready, playing, paused, countdown, failing, finished }

/// The whole game simulation: scrolling, input judgment, scoring, audio
/// triggering and win / lose rules. Rendering lives in [GamePainter].
class GameController extends ChangeNotifier {
  GameController({
    required this.config,
    required this.audio,
    required this.theme,
    required List<Song> library,
    required this.haptics,
    required this.showJudgment,
    required this.onFinished,
    int? seed,
  }) {
    final rng = math.Random(seed ?? DateTime.now().millisecondsSinceEpoch);
    final song = config.song;
    if (song != null) {
      source = SongTileSource(song, config.difficulty);
      backing = BackingTrack(style: song.backing, meter: song.meter, roots: song.roots);
      useDrone = song.drone;
    } else {
      // endless modes take melodies from calm/romantic songs first, then all
      final pool = library.where((s) => const ['instrumental', 'romantic', 'old_classics', 'classical'].contains(s.category)).toList();
      source = EndlessTileSource(pool.isEmpty ? library : pool, rng.nextInt(1 << 30),
          allowLong: config.mode == GameMode.zen);
      switch (config.mode) {
        case GameMode.arcade:
          backing = BackingTrack(style: 'pop', meter: 8);
          break;
        case GameMode.zen:
          backing = null;
          useDrone = true;
          break;
        default:
          backing = BackingTrack(style: 'keherwa', meter: 8);
      }
    }
    speed = _baseSpeed();
  }

  final GameConfig config;
  final AudioEngine audio;
  final GameTheme theme;
  final bool haptics;
  final bool showJudgment;
  final void Function(GameResult result) onFinished;

  late final TileSource source;
  BackingTrack? backing;
  bool useDrone = false;
  final Effects effects = Effects();

  /// Notifies when the HUD (score, combo, state) changes. The controller
  /// itself notifies every frame for the painter.
  final ValueNotifier<int> hud = ValueNotifier(0);

  // ------------------------------------------------------------ layout
  Size size = Size.zero;
  double get rowH => size.height / GameConstants.visibleRows;
  double get laneW => size.width / GameConstants.lanes;
  double get judgeY => size.height * GameConstants.judgeLine;
  double get missRows => (size.height - judgeY) / rowH;

  // ------------------------------------------------------------ state
  GameState state = GameState.ready;
  GameState _stateBeforePause = GameState.ready;
  final List<Tile> tiles = [];
  bool _sourceDone = false;
  double _lastSpawnStart = -1;
  double currentRow = 0;
  double speed = 3;
  double elapsed = 0; // seconds of actual play
  double clock = 0; // seconds since creation (animations)
  double countdown = 0;

  int score = 0;
  int combo = 0;
  int maxCombo = 0;
  int tilesHit = 0;
  int perfect = 0, great = 0, good = 0, misses = 0;

  Tile? failTile;
  Rect? failRect;
  double failTimer = 0;
  double _failFromRow = 0, _failToRow = 0;
  String? endTitle;
  double _finishTimer = 0;
  GameResult? _result;

  Ticker? _ticker;
  Duration _lastTick = Duration.zero;

  Challenge? get challenge => config.challenge;
  int get multiplier => math.min(GameConstants.maxMultiplier, 1 + combo ~/ GameConstants.comboPerMultiplier);

  double get accuracy {
    final total = perfect + great + good + misses;
    if (total == 0) return 100;
    return (perfect + great * 0.75 + good * 0.5) / total * 100;
  }

  double get songProgress {
    final t = source.totalRows;
    if (!t.isFinite || t <= 0) return 0;
    return (currentRow / t).clamp(0.0, 1.0);
  }

  double? get timeLeft {
    final l = challenge?.timeLimitSec;
    if (l == null) return null;
    return math.max(0, l - elapsed);
  }

  double _baseSpeed() {
    final song = config.song;
    final d = config.difficulty;
    if (song != null) return song.unitsPerSecond(d.speed);
    switch (config.mode) {
      case GameMode.arcade:
        return const [2.4, 3.0, 3.8][d.index];
      case GameMode.zen:
        return const [1.9, 2.5, 3.2][d.index];
      default:
        return const [2.6, 3.6, 4.8][d.index];
    }
  }

  // ------------------------------------------------------------ lifecycle
  void attach(TickerProvider vsync) {
    _ticker = vsync.createTicker(_onTick)..start();
  }

  void setSize(Size s) {
    if (s == size) return;
    size = s;
    _spawn();
  }

  @override
  void dispose() {
    _ticker?.dispose();
    hud.dispose();
    super.dispose();
  }

  void _onTick(Duration now) {
    var dt = (now - _lastTick).inMicroseconds / 1e6;
    _lastTick = now;
    if (dt <= 0 || size.isEmpty) return;
    dt = math.min(dt, 1 / 20); // never jump more than 50 ms
    update(dt);
    notifyListeners();
  }

  /// Advances the simulation. Public so tests can drive it without a ticker.
  void update(double dt) {
    clock += dt;
    effects.update(dt);
    switch (state) {
      case GameState.playing:
        _updatePlaying(dt);
        break;
      case GameState.countdown:
        countdown -= dt;
        if (countdown <= 0) {
          state = GameState.playing;
          if (useDrone) audio.pauseDrone(false);
          _bumpHud();
        }
        break;
      case GameState.failing:
        failTimer += dt;
        final t = (failTimer / 0.45).clamp(0.0, 1.0);
        final e = 1 - math.pow(1 - t, 3).toDouble();
        currentRow = _failFromRow + (_failToRow - _failFromRow) * e;
        if (failTimer >= 1.5 && _result != null) {
          final r = _result!;
          _result = null;
          state = GameState.finished;
          onFinished(r);
        }
        break;
      case GameState.finished:
        if (_result != null) {
          _finishTimer += dt;
          if (_finishTimer > 1.1) {
            final r = _result!;
            _result = null;
            onFinished(r);
          }
        }
        break;
      default:
        break;
    }
  }

  void _updatePlaying(double dt) {
    if (config.mode == GameMode.arcade) {
      final target = math.min(11.0, _baseSpeed() + tilesHit * 0.025);
      speed += (target - speed) * math.min(1, dt * 2);
    }
    currentRow += speed * dt;
    elapsed += dt;
    if (failRect != null) {
      // Zen: the red "oops" cell flashes briefly, then clears
      failTimer += dt;
      if (failTimer > 0.4) failRect = null;
    }
    backing?.advance(currentRow, audio, volume: config.mode == GameMode.zen ? 0.6 : 1.0);
    _spawn();

    // holds
    for (final t in tiles) {
      if (t.holdPointer != null && !t.holdDone) {
        t.holdRows = (currentRow - t.start).clamp(0.0, t.length);
        if (currentRow >= t.end - 0.02) _finishHold(t);
      }
    }

    // misses
    for (final t in tiles) {
      if (t.state == TileState.pending && currentRow - t.start > missRows) {
        _onMiss(t);
        if (state != GameState.playing) return;
      }
    }
    tiles.removeWhere((t) => t.state != TileState.pending && currentRow - t.end > missRows + 1.5);

    _checkObjectives();
    if (state != GameState.playing) return;

    if (_sourceDone && tiles.every((t) => t.state != TileState.pending)) {
      final lastEnd = tiles.isEmpty ? currentRow : tiles.map((t) => t.end).reduce(math.max);
      if (currentRow >= lastEnd + 0.4) _songFinished();
    }
  }

  void _spawn() {
    if (_sourceDone || size.isEmpty) return;
    final horizon = currentRow + judgeY / rowH + 1.5;
    var guard = 0;
    while (_lastSpawnStart < horizon && guard++ < 32) {
      final next = source.next();
      if (next.isEmpty) {
        _sourceDone = true;
        break;
      }
      tiles.addAll(next);
      _lastSpawnStart = next.first.start;
    }
  }

  // ------------------------------------------------------------ geometry
  double tileBottom(Tile t) => judgeY - (t.start - currentRow) * rowH;
  Rect tileRect(Tile t) {
    final b = tileBottom(t);
    return Rect.fromLTRB(t.lane * laneW, b - t.length * rowH, (t.lane + 1) * laneW, b);
  }

  // ------------------------------------------------------------ input
  void pointerDown(int pointer, Offset p) {
    if (size.isEmpty) return;
    final lane = (p.dx / laneW).floor().clamp(0, GameConstants.lanes - 1);
    if (state == GameState.ready) {
      final start = tiles.where((t) => t.state == TileState.pending).fold<Tile?>(
          null, (a, t) => a == null || t.start < a.start ? t : a);
      if (start != null && start.lane == lane && tileRect(start).inflate(rowH * 0.25).contains(p)) {
        state = GameState.playing;
        if (useDrone) audio.startDrone();
        _hit(start, pointer, p);
      }
      return;
    }
    if (state != GameState.playing) return;

    double? minPending;
    for (final t in tiles) {
      if (t.state == TileState.pending && (minPending == null || t.start < minPending)) minPending = t.start;
    }

    Tile? candidate;
    var touchesAny = false;
    for (final t in tiles) {
      if (t.lane != lane) continue;
      final r = tileRect(t);
      final hitBox = Rect.fromLTRB(r.left, r.top - rowH * 0.15, r.right, r.bottom + rowH * 0.35);
      if (!hitBox.contains(p)) continue;
      touchesAny = true;
      if (t.state == TileState.pending && (candidate == null || t.start < candidate.start)) candidate = t;
    }

    if (candidate != null && minPending != null && candidate.start <= minPending + 0.001) {
      _hit(candidate, pointer, p);
    } else if (!touchesAny) {
      _wrongTap(lane, p);
    }
    // a pending tile that is not next yet: ignore the tap (no penalty)
  }

  void pointerUp(int pointer) {
    for (final t in tiles) {
      if (t.holdPointer == pointer && !t.holdDone) _finishHold(t);
    }
  }

  void _hit(Tile t, int pointer, Offset p) {
    final err = (currentRow - t.start) / speed; // seconds, + = late
    final a = err.abs();
    final j = t.isStart
        ? Judgment.perfect
        : a <= GameConstants.perfectWindow
            ? Judgment.perfect
            : a <= GameConstants.greatWindow
                ? Judgment.great
                : Judgment.good;
    final mult = multiplier;
    t.state = TileState.hit;
    t.judgment = j;
    t.hitAt = clock;
    combo++;
    maxCombo = math.max(maxCombo, combo);
    tilesHit++;
    switch (j) {
      case Judgment.perfect:
        perfect++;
        break;
      case Judgment.great:
        great++;
        break;
      case Judgment.good:
        good++;
        break;
    }
    score += j.points * mult;
    audio.playChord(t.notes);
    if (haptics) HapticFeedback.lightImpact();

    final r = tileRect(t);
    final cx = r.center.dx;
    final cy = math.min(r.bottom - rowH * 0.5, size.height - rowH * 0.5);
    effects.burst(cx, cy, j == Judgment.perfect ? theme.accent2 : theme.accent, count: j == Judgment.perfect ? 16 : 10);
    effects.ripple(cx, cy, theme.accent);
    if (showJudgment) effects.popup(j.label, j.color, cx, cy - rowH * 0.3);
    if (combo > 0 && combo % 50 == 0) {
      audio.sfx('star', volume: 0.6);
      effects.popup('$combo COMBO!', theme.accent2, size.width / 2, size.height * 0.35);
    }
    if (t.isLong) {
      t.holdPointer = pointer;
      t.holdRows = 0;
    }
    _bumpHud();
    _checkObjectives();
  }

  void _finishHold(Tile t) {
    if (t.holdDone) return;
    t.holdDone = true;
    t.holdPointer = null;
    final held = t.holdRows.clamp(0.0, t.length);
    if (held >= 0.5) {
      final bonus = (held * 3).round() * multiplier;
      score += bonus;
      final r = tileRect(t);
      if (showJudgment) effects.popup('HOLD +$bonus', theme.accent2, r.center.dx, math.max(rowH, r.top + rowH * 0.3));
      _bumpHud();
    }
  }

  void _wrongTap(int lane, Offset p) {
    // the row cell under the finger, aligned with the scrolling tile grid
    final k = (currentRow + (judgeY - p.dy) / rowH).floor();
    final bottom = judgeY - (k - currentRow) * rowH;
    final rect = Rect.fromLTRB(lane * laneW, bottom - rowH, (lane + 1) * laneW, bottom);
    if (_isZenForgiving) {
      combo = 0;
      misses++;
      failRect = rect;
      failTimer = 0;
      effects.popup('OOPS', const Color(0xFFFF4D6D), rect.center.dx, rect.center.dy);
      if (haptics) HapticFeedback.mediumImpact();
      _bumpHud();
      return;
    }
    failRect = rect;
    _fail(scrollBack: false, title: 'Wrong Tile!');
  }

  void _onMiss(Tile t) {
    if (_isZenForgiving) {
      t.state = TileState.missed;
      combo = 0;
      misses++;
      effects.popup('MISS', const Color(0xFFFF4D6D), tileRect(t).center.dx, size.height - rowH * 0.6);
      _bumpHud();
      return;
    }
    t.state = TileState.missed;
    failTile = t;
    misses++;
    _fail(scrollBack: true, title: 'Missed a Tile!');
  }

  bool get _isZenForgiving => config.mode == GameMode.zen && !(challenge?.failOnMiss ?? false);

  void _fail({required bool scrollBack, required String title}) {
    state = GameState.failing;
    failTimer = 0;
    endTitle = title;
    _failFromRow = currentRow;
    // scroll back so the missed tile is fully visible near the bottom
    _failToRow = scrollBack && failTile != null
        ? failTile!.start + ((size.height - rowH * 0.1) - judgeY) / rowH
        : currentRow;
    audio.stopDrone();
    audio.sfx('fail');
    if (haptics) HapticFeedback.heavyImpact();
    _result = _buildResult(completed: false, failed: true);
    _bumpHud();
  }

  void _songFinished() {
    final ch = challenge;
    if (ch != null && ch.type == ObjectiveType.completeSong) {
      if (accuracy >= ch.minAccuracy) {
        _succeed('Challenge Cleared!');
      } else {
        _end(completed: false, title: 'Accuracy too low');
      }
      return;
    }
    _succeed('Song Complete!');
  }

  void _checkObjectives() {
    final ch = challenge;
    if (ch == null || state != GameState.playing) return;
    final met = objectiveValue >= ch.target && ch.type != ObjectiveType.completeSong;
    if (met && ch.type != ObjectiveType.survive) {
      _succeed('Challenge Cleared!');
      return;
    }
    if (ch.type == ObjectiveType.survive && elapsed >= ch.target) {
      _succeed('Challenge Cleared!');
      return;
    }
    final limit = ch.timeLimitSec;
    if (limit != null && elapsed >= limit) {
      _end(completed: false, title: "Time's Up!");
    }
  }

  int get objectiveValue {
    final ch = challenge;
    if (ch == null) return 0;
    switch (ch.type) {
      case ObjectiveType.tiles:
        return tilesHit;
      case ObjectiveType.combo:
        return maxCombo;
      case ObjectiveType.perfects:
        return perfect;
      case ObjectiveType.survive:
        return elapsed.floor();
      case ObjectiveType.score:
        return score;
      case ObjectiveType.completeSong:
        return (songProgress * 100).round();
    }
  }

  void _succeed(String title) {
    audio.sfx('star');
    effects.burst(size.width / 2, size.height * 0.4, theme.accent2, count: 40, speed: 420);
    _end(completed: true, title: title);
  }

  void _end({required bool completed, required String title}) {
    state = GameState.finished;
    endTitle = title;
    _finishTimer = 0;
    for (final t in tiles) {
      if (t.holdPointer != null) _finishHold(t);
    }
    audio.stopDrone();
    _result = _buildResult(completed: completed, failed: false);
    _bumpHud();
  }

  GameResult _buildResult({required bool completed, required bool failed}) => GameResult(
        config: config,
        score: score,
        tilesHit: tilesHit,
        perfect: perfect,
        great: great,
        good: good,
        misses: misses,
        maxCombo: maxCombo,
        durationSec: elapsed,
        completed: completed,
        failed: failed,
      );

  // ------------------------------------------------------------ pause
  void pause() {
    if (state == GameState.playing || state == GameState.countdown || state == GameState.ready) {
      _stateBeforePause = state == GameState.countdown ? GameState.playing : state;
      state = GameState.paused;
      for (final t in tiles) {
        if (t.holdPointer != null) _finishHold(t);
      }
      if (useDrone) audio.pauseDrone(true);
      _bumpHud();
    }
  }

  void resume() {
    if (state != GameState.paused) return;
    if (_stateBeforePause == GameState.ready) {
      state = GameState.ready;
    } else {
      state = GameState.countdown;
      countdown = 3;
    }
    _bumpHud();
  }

  /// Ends a run from the pause menu so it still counts (Zen has no game over).
  void quitAndRecord() {
    if (state == GameState.finished) return;
    _result = null;
    state = GameState.finished;
    audio.stopDrone();
    onFinished(_buildResult(completed: false, failed: false));
  }

  bool get hasStarted => tilesHit > 0;

  void _bumpHud() => hud.value++;
}
