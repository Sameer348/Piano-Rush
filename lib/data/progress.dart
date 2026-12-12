import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/constants.dart';
import '../core/game_theme.dart';
import '../game/game_result.dart';
import 'challenges.dart';

/// Best result for one song at one difficulty.
class SongRecord {
  SongRecord({this.bestScore = 0, this.stars = 0, this.bestAccuracy = 0, this.plays = 0});
  int bestScore;
  int stars;
  double bestAccuracy;
  int plays;

  Map<String, dynamic> toJson() =>
      {'s': bestScore, 'st': stars, 'a': bestAccuracy, 'p': plays};
  factory SongRecord.fromJson(Map<String, dynamic> j) => SongRecord(
        bestScore: j['s'] as int? ?? 0,
        stars: j['st'] as int? ?? 0,
        bestAccuracy: (j['a'] as num?)?.toDouble() ?? 0,
        plays: j['p'] as int? ?? 0,
      );
}

/// One finished game, shown in the High Scores history.
class HistoryEntry {
  HistoryEntry(this.mode, this.difficulty, this.title, this.score, this.accuracy, this.maxCombo,
      this.completed, this.time);
  final String mode;
  final String difficulty;
  final String title;
  final int score;
  final double accuracy;
  final int maxCombo;
  final bool completed;
  final DateTime time;

  Map<String, dynamic> toJson() => {
        'm': mode,
        'd': difficulty,
        't': title,
        's': score,
        'a': accuracy,
        'c': maxCombo,
        'ok': completed,
        'at': time.millisecondsSinceEpoch,
      };
  factory HistoryEntry.fromJson(Map<String, dynamic> j) => HistoryEntry(
        j['m'] as String,
        j['d'] as String,
        j['t'] as String,
        j['s'] as int,
        (j['a'] as num).toDouble(),
        j['c'] as int,
        j['ok'] as bool? ?? false,
        DateTime.fromMillisecondsSinceEpoch(j['at'] as int),
      );
}

class Achievement {
  const Achievement(this.id, this.title, this.description, this.icon, this.target, this.value);
  final String id;
  final String title;
  final String description;
  final IconData icon;
  final int target;
  final int Function(ProgressController p) value;
}

/// What a finished game changed, for the results screen.
class RecordOutcome {
  RecordOutcome({required this.newBest, required this.previousBest, required this.xpGained});
  final bool newBest;
  final int previousBest;
  final int xpGained;
  final List<Achievement> achievements = [];
  final List<GameTheme> themes = [];
  bool challengeCleared = false;
  bool levelUp = false;
}

/// All player progress. Lives in SharedPreferences on the device only.
class ProgressController extends ChangeNotifier {
  ProgressController(this._prefs) {
    _load();
  }

  final SharedPreferences _prefs;
  static const _key = 'progress_v1';

  final Map<String, SongRecord> songRecords = {};
  final Map<String, int> modeBest = {};
  final Map<String, int> achievementsUnlocked = {};
  final Set<String> challengesCompleted = {};
  final Set<String> categoriesPlayed = {};
  final Set<String> songsCompleted = {};
  final List<HistoryEntry> history = [];
  int gamesPlayed = 0;
  int tilesHit = 0;
  int perfectHits = 0;
  int maxCombo = 0;
  int xp = 0;
  int bestPerfectsInGame = 0;
  int longestArcadeSec = 0;
  int maxZenTiles = 0;
  int hardSongsCompleted = 0;
  int threeStarSongs = 0;

  // ------------------------------------------------------------- derived
  int get level => (math.sqrt(xp / 60.0)).floor() + 1;
  int xpForLevel(int l) => ((l - 1) * (l - 1) * 60);
  double get levelProgress {
    final a = xpForLevel(level);
    final b = xpForLevel(level + 1);
    return ((xp - a) / (b - a)).clamp(0.0, 1.0);
  }

  int get totalStars {
    // best stars per song across difficulties (Hard counts more)
    var sum = 0;
    for (final r in songRecords.values) {
      sum += r.stars;
    }
    return sum;
  }

  SongRecord record(String songId, Difficulty d) =>
      songRecords['$songId|${d.name}'] ?? SongRecord();

  int bestStars(String songId) {
    var b = 0;
    for (final d in Difficulty.values) {
      b = math.max(b, record(songId, d).stars);
    }
    return b;
  }

  int bestForMode(GameMode m, Difficulty d) => modeBest['${m.name}|${d.name}'] ?? 0;

  bool isThemeUnlocked(GameTheme t) => themeProgress(t) >= t.unlockValue;

  int themeProgress(GameTheme t) {
    switch (t.unlock) {
      case UnlockType.free:
        return 0;
      case UnlockType.level:
        return level;
      case UnlockType.stars:
        return totalStars;
      case UnlockType.combo:
        return maxCombo;
      case UnlockType.challenges:
        return challengesCompleted.length;
      case UnlockType.games:
        return gamesPlayed;
    }
  }

  bool isChallengeUnlocked(Challenge c) {
    final i = Challenge.all.indexOf(c);
    if (i <= 0) return true;
    // two challenges are always open ahead of the furthest one cleared
    var cleared = 0;
    for (final ch in Challenge.all) {
      if (challengesCompleted.contains(ch.id)) cleared++;
    }
    return i <= cleared + 1;
  }

  static final achievements = <Achievement>[
    Achievement('first_game', 'First Steps', 'Play your first game.', Icons.flag_rounded, 1, (p) => p.gamesPlayed),
    Achievement('tiles_500', 'Tile Tapper', 'Hit 500 tiles in total.', Icons.touch_app_rounded, 500, (p) => p.tilesHit),
    Achievement('tiles_5000', 'Tile Legend', 'Hit 5,000 tiles in total.', Icons.workspace_premium_rounded, 5000, (p) => p.tilesHit),
    Achievement('combo_50', 'On Fire', 'Reach a 50 combo.', Icons.local_fire_department_rounded, 50, (p) => p.maxCombo),
    Achievement('combo_150', 'Unstoppable', 'Reach a 150 combo.', Icons.whatshot_rounded, 150, (p) => p.maxCombo),
    Achievement('perfect_60', 'Perfect Touch', 'Land 60 Perfect hits in one game.', Icons.auto_awesome_rounded, 60, (p) => p.bestPerfectsInGame),
    Achievement('songs_5', 'Song Lover', 'Finish 5 different songs.', Icons.library_music_rounded, 5, (p) => p.songsCompleted.length),
    Achievement('songs_15', 'Bollywood Star', 'Finish 15 different songs.', Icons.star_rounded, 15, (p) => p.songsCompleted.length),
    Achievement('three_stars', 'Three Star Show', 'Get 3 stars on any song.', Icons.stars_rounded, 1, (p) => p.threeStarSongs),
    Achievement('hard_song', 'Hard Hitter', 'Finish a song on Hard.', Icons.fitness_center_rounded, 1, (p) => p.hardSongsCompleted),
    Achievement('arcade_60', 'Arcade Survivor', 'Survive 60 seconds in Arcade.', Icons.bolt_rounded, 60, (p) => p.longestArcadeSec),
    Achievement('zen_300', 'Zen Master', 'Play 300 tiles in one Zen session.', Icons.spa_rounded, 300, (p) => p.maxZenTiles),
    Achievement('challenges_5', 'Challenger', 'Complete 5 challenges.', Icons.emoji_events_rounded, 5, (p) => p.challengesCompleted.length),
    Achievement('challenges_all', 'Champion', 'Complete every challenge.', Icons.military_tech_rounded, Challenge.all.length, (p) => p.challengesCompleted.length),
    Achievement('explorer', 'Explorer', 'Play a song from every category.', Icons.explore_rounded, SongCategory.all.length, (p) => p.categoriesPlayed.length),
    Achievement('collector', 'Collector', 'Unlock every theme.', Icons.palette_rounded, GameTheme.all.length,
        (p) => GameTheme.all.where(p.isThemeUnlocked).length),
  ];

  bool isAchieved(Achievement a) => achievementsUnlocked.containsKey(a.id);

  // ------------------------------------------------------------- record
  RecordOutcome recordGame(GameResult r) {
    final cfg = r.config;
    final levelBefore = level;
    final themesBefore = GameTheme.all.where(isThemeUnlocked).map((t) => t.id).toSet();
    final gained = (r.score / 8).round() + (r.completed ? 25 : 0);
    xp += gained;
    gamesPlayed++;
    tilesHit += r.tilesHit;
    perfectHits += r.perfect;
    maxCombo = math.max(maxCombo, r.maxCombo);
    bestPerfectsInGame = math.max(bestPerfectsInGame, r.perfect);
    if (cfg.mode == GameMode.arcade) longestArcadeSec = math.max(longestArcadeSec, r.durationSec.floor());
    if (cfg.mode == GameMode.zen) maxZenTiles = math.max(maxZenTiles, r.tilesHit);

    var previousBest = 0;
    var newBest = false;
    final song = cfg.song;
    if (song != null) {
      categoriesPlayed.add(song.category);
      final key = '${song.id}|${cfg.difficulty.name}';
      final rec = songRecords[key] ?? SongRecord();
      previousBest = rec.bestScore;
      rec.plays++;
      if (r.score > rec.bestScore) {
        rec.bestScore = r.score;
        newBest = previousBest > 0 || r.score > 0;
      }
      if (cfg.challenge == null) {
        if (r.stars > rec.stars) {
          if (r.stars == 3 && rec.stars < 3) threeStarSongs++;
          rec.stars = r.stars;
        }
      }
      if (r.completed) {
        rec.bestAccuracy = math.max(rec.bestAccuracy, r.accuracy);
        songsCompleted.add(song.id);
        if (cfg.difficulty == Difficulty.hard) hardSongsCompleted++;
      }
      songRecords[key] = rec;
    } else {
      final key = '${cfg.menuMode.name}|${cfg.difficulty.name}';
      previousBest = modeBest[key] ?? 0;
      if (r.score > previousBest) {
        modeBest[key] = r.score;
        newBest = true;
      }
    }

    final out = RecordOutcome(newBest: newBest && r.score > 0, previousBest: previousBest, xpGained: gained);
    final ch = cfg.challenge;
    if (ch != null && r.completed && !challengesCompleted.contains(ch.id)) {
      challengesCompleted.add(ch.id);
      out.challengeCleared = true;
    }

    history.insert(
      0,
      HistoryEntry(cfg.menuMode.label, cfg.difficulty.label, ch?.title ?? song?.title ?? '${cfg.mode.label} run',
          r.score, r.accuracy, r.maxCombo, r.completed, DateTime.now()),
    );
    if (history.length > 40) history.removeRange(40, history.length);

    for (final a in achievements) {
      if (!isAchieved(a) && a.value(this) >= a.target) {
        achievementsUnlocked[a.id] = DateTime.now().millisecondsSinceEpoch;
        out.achievements.add(a);
      }
    }
    for (final t in GameTheme.all) {
      if (!themesBefore.contains(t.id) && isThemeUnlocked(t)) out.themes.add(t);
    }
    out.levelUp = level > levelBefore;
    _save();
    notifyListeners();
    return out;
  }

  // ------------------------------------------------------------- storage
  void _load() {
    final raw = _prefs.getString(_key);
    if (raw == null) return;
    try {
      final j = jsonDecode(raw) as Map<String, dynamic>;
      (j['songs'] as Map? ?? {}).forEach((k, v) {
        songRecords[k as String] = SongRecord.fromJson((v as Map).cast<String, dynamic>());
      });
      (j['modes'] as Map? ?? {}).forEach((k, v) => modeBest[k as String] = v as int);
      (j['ach'] as Map? ?? {}).forEach((k, v) => achievementsUnlocked[k as String] = v as int);
      challengesCompleted.addAll(((j['ch'] as List?) ?? []).cast<String>());
      categoriesPlayed.addAll(((j['cats'] as List?) ?? []).cast<String>());
      songsCompleted.addAll(((j['done'] as List?) ?? []).cast<String>());
      history.addAll(((j['hist'] as List?) ?? [])
          .map((e) => HistoryEntry.fromJson((e as Map).cast<String, dynamic>())));
      final s = (j['stats'] as Map?)?.cast<String, dynamic>() ?? {};
      gamesPlayed = s['games'] as int? ?? 0;
      tilesHit = s['tiles'] as int? ?? 0;
      perfectHits = s['perfects'] as int? ?? 0;
      maxCombo = s['combo'] as int? ?? 0;
      xp = s['xp'] as int? ?? 0;
      bestPerfectsInGame = s['bpg'] as int? ?? 0;
      longestArcadeSec = s['arcade'] as int? ?? 0;
      maxZenTiles = s['zen'] as int? ?? 0;
      hardSongsCompleted = s['hard'] as int? ?? 0;
      threeStarSongs = s['three'] as int? ?? 0;
    } catch (e) {
      debugPrint('progress load failed: $e');
    }
  }

  void _save() {
    final j = {
      'songs': songRecords.map((k, v) => MapEntry(k, v.toJson())),
      'modes': modeBest,
      'ach': achievementsUnlocked,
      'ch': challengesCompleted.toList(),
      'cats': categoriesPlayed.toList(),
      'done': songsCompleted.toList(),
      'hist': history.map((h) => h.toJson()).toList(),
      'stats': {
        'games': gamesPlayed,
        'tiles': tilesHit,
        'perfects': perfectHits,
        'combo': maxCombo,
        'xp': xp,
        'bpg': bestPerfectsInGame,
        'arcade': longestArcadeSec,
        'zen': maxZenTiles,
        'hard': hardSongsCompleted,
        'three': threeStarSongs,
      },
    };
    _prefs.setString(_key, jsonEncode(j));
  }

  Future<void> resetAll() async {
    songRecords.clear();
    modeBest.clear();
    achievementsUnlocked.clear();
    challengesCompleted.clear();
    categoriesPlayed.clear();
    songsCompleted.clear();
    history.clear();
    gamesPlayed = tilesHit = perfectHits = maxCombo = xp = 0;
    bestPerfectsInGame = longestArcadeSec = maxZenTiles = hardSongsCompleted = threeStarSongs = 0;
    await _prefs.remove(_key);
    notifyListeners();
  }
}
