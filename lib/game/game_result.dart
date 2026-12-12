import '../core/constants.dart';
import '../data/challenges.dart';
import '../data/song.dart';

class GameConfig {
  const GameConfig({required this.mode, required this.difficulty, this.song, this.challenge});

  /// The mode actually simulated (a challenge runs on its base mode).
  final GameMode mode;
  final Difficulty difficulty;
  final Song? song;
  final Challenge? challenge;

  bool get isSongMode => song != null;
  GameMode get menuMode => challenge != null ? GameMode.challenge : mode;

  factory GameConfig.forChallenge(Challenge c, Song? song) =>
      GameConfig(mode: c.mode, difficulty: c.difficulty, song: song, challenge: c);
}

class GameResult {
  GameResult({
    required this.config,
    required this.score,
    required this.tilesHit,
    required this.perfect,
    required this.great,
    required this.good,
    required this.misses,
    required this.maxCombo,
    required this.durationSec,
    required this.completed,
    required this.failed,
  });

  final GameConfig config;
  final int score;
  final int tilesHit;
  final int perfect;
  final int great;
  final int good;
  final int misses;
  final int maxCombo;
  final double durationSec;

  /// Song finished or challenge objective reached.
  final bool completed;

  /// Ended by a missed / wrong tile.
  final bool failed;

  double get accuracy {
    final total = perfect + great + good + misses;
    if (total == 0) return 0;
    final sum = perfect * Judgment.perfect.accuracy +
        great * Judgment.great.accuracy +
        good * Judgment.good.accuracy;
    return sum / total * 100;
  }

  /// 0..3 stars. Songs: finish = 1, 85% = 2, 95% = 3.
  int get stars {
    if (config.isSongMode && config.challenge == null) {
      if (!completed) return 0;
      if (accuracy >= 95) return 3;
      if (accuracy >= 85) return 2;
      return 1;
    }
    if (config.challenge != null) return completed ? 3 : 0;
    // Endless modes: stars by tiles hit.
    if (tilesHit >= 300) return 3;
    if (tilesHit >= 150) return 2;
    if (tilesHit >= 50) return 1;
    return 0;
  }
}
