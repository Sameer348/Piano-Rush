import '../core/constants.dart';

enum ObjectiveType { tiles, combo, perfects, survive, score, completeSong }

class Challenge {
  const Challenge({
    required this.id,
    required this.title,
    required this.description,
    required this.mode,
    required this.difficulty,
    required this.type,
    required this.target,
    this.timeLimitSec,
    this.songId,
    this.minAccuracy = 0,
    this.failOnMiss = true,
  });

  final String id;
  final String title;
  final String description;

  /// The underlying game mode the challenge is played in.
  final GameMode mode;
  final Difficulty difficulty;
  final ObjectiveType type;
  final int target;
  final int? timeLimitSec;
  final String? songId;
  final double minAccuracy;
  final bool failOnMiss;

  static const all = <Challenge>[
    Challenge(
      id: 'warm_up',
      title: 'Warm Up',
      description: 'Hit 50 tiles in Classic on Easy.',
      mode: GameMode.classic,
      difficulty: Difficulty.easy,
      type: ObjectiveType.tiles,
      target: 50,
    ),
    Challenge(
      id: 'combo_starter',
      title: 'Combo Starter',
      description: 'Reach a 40 combo in Classic on Normal.',
      mode: GameMode.classic,
      difficulty: Difficulty.normal,
      type: ObjectiveType.combo,
      target: 40,
    ),
    Challenge(
      id: 'first_song',
      title: 'First Song',
      description: 'Finish "Gulabi Khat" on Easy.',
      mode: GameMode.bollywood,
      difficulty: Difficulty.easy,
      type: ObjectiveType.completeSong,
      target: 1,
      songId: 'gulabi_khat',
    ),
    Challenge(
      id: 'sprint_30',
      title: 'Sprint',
      description: 'Hit 90 tiles within 30 seconds in Arcade.',
      mode: GameMode.arcade,
      difficulty: Difficulty.normal,
      type: ObjectiveType.tiles,
      target: 90,
      timeLimitSec: 30,
    ),
    Challenge(
      id: 'perfect_50',
      title: 'Perfectionist',
      description: 'Land 50 Perfect hits in one Classic run.',
      mode: GameMode.classic,
      difficulty: Difficulty.normal,
      type: ObjectiveType.perfects,
      target: 50,
    ),
    Challenge(
      id: 'survive_45',
      title: 'Speed Demon',
      description: 'Survive 45 seconds in Arcade on Normal.',
      mode: GameMode.arcade,
      difficulty: Difficulty.normal,
      type: ObjectiveType.survive,
      target: 45,
    ),
    Challenge(
      id: 'time_attack',
      title: 'Time Attack',
      description: 'Score 1500 points in 40 seconds.',
      mode: GameMode.classic,
      difficulty: Difficulty.normal,
      type: ObjectiveType.score,
      target: 1500,
      timeLimitSec: 40,
    ),
    Challenge(
      id: 'zen_focus',
      title: 'Zen Focus',
      description: 'Play 150 Zen tiles without a single miss.',
      mode: GameMode.zen,
      difficulty: Difficulty.normal,
      type: ObjectiveType.tiles,
      target: 150,
    ),
    Challenge(
      id: 'party_star',
      title: 'Party Star',
      description: 'Finish "Nachle Saari Raat" on Normal with 85% accuracy.',
      mode: GameMode.bollywood,
      difficulty: Difficulty.normal,
      type: ObjectiveType.completeSong,
      target: 1,
      songId: 'nachle_saari_raat',
      minAccuracy: 85,
    ),
    Challenge(
      id: 'combo_100',
      title: 'Flawless Hundred',
      description: 'Reach a 100 combo in Classic on Normal.',
      mode: GameMode.classic,
      difficulty: Difficulty.normal,
      type: ObjectiveType.combo,
      target: 100,
    ),
    Challenge(
      id: 'hard_hitter',
      title: 'Hard Hitter',
      description: 'Hit 150 tiles in Classic on Hard.',
      mode: GameMode.classic,
      difficulty: Difficulty.hard,
      type: ObjectiveType.tiles,
      target: 150,
    ),
    Challenge(
      id: 'raag_master',
      title: 'Raag Master',
      description: 'Finish "Bhor Ka Raag" on Hard.',
      mode: GameMode.bollywood,
      difficulty: Difficulty.hard,
      type: ObjectiveType.completeSong,
      target: 1,
      songId: 'bhor_ka_raag',
    ),
  ];

  static Challenge? byId(String? id) {
    for (final c in all) {
      if (c.id == id) return c;
    }
    return null;
  }

  String get objectiveLabel {
    switch (type) {
      case ObjectiveType.tiles:
        return 'Tiles';
      case ObjectiveType.combo:
        return 'Combo';
      case ObjectiveType.perfects:
        return 'Perfects';
      case ObjectiveType.survive:
        return 'Seconds';
      case ObjectiveType.score:
        return 'Score';
      case ObjectiveType.completeSong:
        return 'Song';
    }
  }
}
