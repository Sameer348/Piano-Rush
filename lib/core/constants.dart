import 'package:flutter/material.dart';

/// Game difficulty. Controls scroll speed, timing windows and extra tiles.
enum Difficulty {
  easy('Easy', 0.75, Color(0xFF3DDC97)),
  normal('Normal', 1.0, Color(0xFF4CC9F0)),
  hard('Hard', 1.3, Color(0xFFFF4D6D));

  const Difficulty(this.label, this.speed, this.color);
  final String label;
  final double speed;
  final Color color;

  static Difficulty byName(String? name) =>
      Difficulty.values.firstWhere((d) => d.name == name, orElse: () => Difficulty.normal);
}

enum GameMode {
  classic('Classic', 'Traditional tiles. Miss one and it is over.', Icons.piano_rounded,
      [Color(0xFF7B2FF7), Color(0xFF4A00E0)]),
  arcade('Arcade', 'Tiles keep getting faster. How long can you last?', Icons.bolt_rounded,
      [Color(0xFFFF006E), Color(0xFFFB5607)]),
  zen('Zen', 'Relaxing endless piano. No game over, just music.', Icons.spa_rounded,
      [Color(0xFF00BBF9), Color(0xFF00F5D4)]),
  challenge('Challenge', 'Clear special objectives to earn trophies.', Icons.emoji_events_rounded,
      [Color(0xFFFFBE0B), Color(0xFFF77F00)]),
  bollywood('Bollywood', 'Play original Indian songs tile by tile.', Icons.music_note_rounded,
      [Color(0xFFF72585), Color(0xFF7209B7)]);

  const GameMode(this.label, this.tagline, this.icon, this.colors);
  final String label;
  final String tagline;
  final IconData icon;
  final List<Color> colors;

  static GameMode byName(String? name) =>
      GameMode.values.firstWhere((m) => m.name == name, orElse: () => GameMode.classic);
}

enum Judgment {
  perfect('PERFECT', 10, 1.0, Color(0xFFFFD166)),
  great('GREAT', 7, 0.75, Color(0xFF4CC9F0)),
  good('GOOD', 4, 0.5, Color(0xFFB5E48C));

  const Judgment(this.label, this.points, this.accuracy, this.color);
  final String label;
  final int points;
  final double accuracy;
  final Color color;
}

class GameConstants {
  /// Number of tile rows visible on screen.
  static const double visibleRows = 4.0;

  /// Vertical position of the judgment line as a fraction of screen height.
  static const double judgeLine = 0.80;

  /// Timing windows in seconds (absolute error from the judgment line).
  static const double perfectWindow = 0.085;
  static const double greatWindow = 0.17;

  /// Combo steps for the score multiplier (x1..x4).
  static const int comboPerMultiplier = 20;
  static const int maxMultiplier = 4;

  static const int lanes = 4;
}

/// Song categories shown in the Indian Songs library.
class SongCategory {
  const SongCategory(this.id, this.name, this.icon, this.colors);
  final String id;
  final String name;
  final IconData icon;
  final List<Color> colors;

  static const all = <SongCategory>[
    SongCategory('romantic', 'Romantic', Icons.favorite_rounded, [Color(0xFFFF4D8D), Color(0xFF7B2FF7)]),
    SongCategory('old_classics', 'Old Classics', Icons.album_rounded, [Color(0xFFD4A373), Color(0xFF5C3D2E)]),
    SongCategory('new', 'New Bollywood', Icons.auto_awesome_rounded, [Color(0xFF00F5D4), Color(0xFF7B2FF7)]),
    SongCategory('sad', 'Sad Songs', Icons.water_drop_rounded, [Color(0xFF4B6CB7), Color(0xFF182848)]),
    SongCategory('party', 'Party', Icons.celebration_rounded, [Color(0xFFFFBE0B), Color(0xFFFB5607)]),
    SongCategory('dance', 'Dance', Icons.nightlife_rounded, [Color(0xFFEA3546), Color(0xFF662E9B)]),
    SongCategory('trending', 'Trending Hindi', Icons.trending_up_rounded, [Color(0xFFFC466B), Color(0xFF3F5EFB)]),
    SongCategory('instrumental', 'Instrumental Piano', Icons.piano_rounded, [Color(0xFF89F7FE), Color(0xFF66A6FF)]),
    SongCategory('classical', 'Classical Indian', Icons.self_improvement_rounded, [Color(0xFFF7971E), Color(0xFF8E0E00)]),
  ];

  static SongCategory byId(String id) =>
      all.firstWhere((c) => c.id == id, orElse: () => all.first);
}
