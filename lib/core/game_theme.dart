import 'package:flutter/material.dart';

/// How a theme is unlocked. Checked against local player progress.
enum UnlockType { free, level, stars, combo, challenges, games }

class GameTheme {
  const GameTheme({
    required this.id,
    required this.name,
    required this.bgTop,
    required this.bgBottom,
    required this.tileTop,
    required this.tileBottom,
    required this.tileEdge,
    required this.accent,
    required this.accent2,
    required this.laneLine,
    required this.hitTile,
    this.unlock = UnlockType.free,
    this.unlockValue = 0,
  });

  final String id;
  final String name;
  final Color bgTop;
  final Color bgBottom;
  final Color tileTop;
  final Color tileBottom;
  final Color tileEdge;
  final Color accent;
  final Color accent2;
  final Color laneLine;
  final Color hitTile;
  final UnlockType unlock;
  final int unlockValue;

  String get unlockText {
    switch (unlock) {
      case UnlockType.free:
        return 'Unlocked';
      case UnlockType.level:
        return 'Reach player level $unlockValue';
      case UnlockType.stars:
        return 'Collect $unlockValue song stars';
      case UnlockType.combo:
        return 'Hit a $unlockValue combo';
      case UnlockType.challenges:
        return 'Complete $unlockValue challenges';
      case UnlockType.games:
        return 'Play $unlockValue games';
    }
  }

  static const classic = GameTheme(
    id: 'classic',
    name: 'Classic Black & White',
    bgTop: Color(0xFFF4F4F6),
    bgBottom: Color(0xFFDADCE3),
    tileTop: Color(0xFF2A2A2E),
    tileBottom: Color(0xFF050505),
    tileEdge: Color(0xFF55555C),
    accent: Color(0xFF6C63FF),
    accent2: Color(0xFF2EC4B6),
    laneLine: Color(0x33000000),
    hitTile: Color(0x33000000),
  );

  static const all = <GameTheme>[
    classic,
    GameTheme(
      id: 'neon_purple',
      name: 'Neon Purple',
      bgTop: Color(0xFF1A0B2E),
      bgBottom: Color(0xFF07020F),
      tileTop: Color(0xFF9D4EDD),
      tileBottom: Color(0xFF3C096C),
      tileEdge: Color(0xFFE0AAFF),
      accent: Color(0xFFC77DFF),
      accent2: Color(0xFFF72585),
      laneLine: Color(0x22E0AAFF),
      hitTile: Color(0x33C77DFF),
    ),
    GameTheme(
      id: 'electric_blue',
      name: 'Electric Blue',
      bgTop: Color(0xFF020B26),
      bgBottom: Color(0xFF000510),
      tileTop: Color(0xFF4CC9F0),
      tileBottom: Color(0xFF3A0CA3),
      tileEdge: Color(0xFFA0E9FF),
      accent: Color(0xFF4CC9F0),
      accent2: Color(0xFF4361EE),
      laneLine: Color(0x224CC9F0),
      hitTile: Color(0x334CC9F0),
      unlock: UnlockType.level,
      unlockValue: 3,
    ),
    GameTheme(
      id: 'golden_piano',
      name: 'Golden Piano',
      bgTop: Color(0xFF231A0A),
      bgBottom: Color(0xFF0B0803),
      tileTop: Color(0xFFFFD166),
      tileBottom: Color(0xFF9A6A08),
      tileEdge: Color(0xFFFFF1C1),
      accent: Color(0xFFFFD166),
      accent2: Color(0xFFF4A261),
      laneLine: Color(0x22FFD166),
      hitTile: Color(0x33FFD166),
      unlock: UnlockType.stars,
      unlockValue: 15,
    ),
    GameTheme(
      id: 'red_fire',
      name: 'Red Fire',
      bgTop: Color(0xFF2B0505),
      bgBottom: Color(0xFF0D0101),
      tileTop: Color(0xFFFF6B35),
      tileBottom: Color(0xFF9D0208),
      tileEdge: Color(0xFFFFBA08),
      accent: Color(0xFFFF6B35),
      accent2: Color(0xFFFFBA08),
      laneLine: Color(0x22FF6B35),
      hitTile: Color(0x33FF6B35),
      unlock: UnlockType.combo,
      unlockValue: 100,
    ),
    GameTheme(
      id: 'ocean_blue',
      name: 'Ocean Blue',
      bgTop: Color(0xFF03256C),
      bgBottom: Color(0xFF001233),
      tileTop: Color(0xFF00B4D8),
      tileBottom: Color(0xFF023E8A),
      tileEdge: Color(0xFF90E0EF),
      accent: Color(0xFF48CAE4),
      accent2: Color(0xFF00F5D4),
      laneLine: Color(0x2290E0EF),
      hitTile: Color(0x3348CAE4),
      unlock: UnlockType.challenges,
      unlockValue: 5,
    ),
    GameTheme(
      id: 'pink_dream',
      name: 'Pink Dream',
      bgTop: Color(0xFF2E0A26),
      bgBottom: Color(0xFF12030F),
      tileTop: Color(0xFFFF8FAB),
      tileBottom: Color(0xFFC9184A),
      tileEdge: Color(0xFFFFE5EC),
      accent: Color(0xFFFF8FAB),
      accent2: Color(0xFFFFC2D1),
      laneLine: Color(0x22FF8FAB),
      hitTile: Color(0x33FF8FAB),
      unlock: UnlockType.games,
      unlockValue: 20,
    ),
  ];

  static GameTheme byId(String? id) =>
      all.firstWhere((t) => t.id == id, orElse: () => all[1]);

  bool get isLight => bgTop.computeLuminance() > 0.5;
}

/// App-wide colors for menus (menus always use the premium dark look).
class AppColors {
  static const bg = Color(0xFF0B0618);
  static const bg2 = Color(0xFF140A2B);
  static const surface = Color(0x1AFFFFFF);
  static const stroke = Color(0x26FFFFFF);
  static const purple = Color(0xFF8B5CF6);
  static const violet = Color(0xFF7B2FF7);
  static const blue = Color(0xFF4CC9F0);
  static const pink = Color(0xFFF72585);
  static const gold = Color(0xFFFFD166);
  static const textDim = Color(0xB3FFFFFF);
  static const textFaint = Color(0x73FFFFFF);
}

ThemeData buildAppTheme() {
  const font = 'Nunito';
  final base = ThemeData(
    brightness: Brightness.dark,
    fontFamily: font,
    scaffoldBackgroundColor: AppColors.bg,
    colorScheme: const ColorScheme.dark(
      primary: AppColors.purple,
      secondary: AppColors.blue,
      surface: AppColors.bg2,
    ),
    useMaterial3: true,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: font, bodyColor: Colors.white, displayColor: Colors.white),
    sliderTheme: const SliderThemeData(
      activeTrackColor: AppColors.purple,
      thumbColor: Colors.white,
      inactiveTrackColor: Color(0x33FFFFFF),
      overlayColor: Color(0x338B5CF6),
    ),
    switchTheme: SwitchThemeData(
      thumbColor: WidgetStateProperty.resolveWith((s) => Colors.white),
      trackColor: WidgetStateProperty.resolveWith(
          (s) => s.contains(WidgetState.selected) ? AppColors.purple : const Color(0x33FFFFFF)),
      trackOutlineColor: WidgetStateProperty.all(Colors.transparent),
    ),
    pageTransitionsTheme: const PageTransitionsTheme(builders: {
      TargetPlatform.android: FadeForwardsPageTransitionsBuilder(),
    }),
  );
}
