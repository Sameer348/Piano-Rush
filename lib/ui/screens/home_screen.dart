import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants.dart';
import '../../core/game_theme.dart';
import '../../data/progress.dart';
import '../widgets/artwork.dart';
import '../widgets/common.dart';
import 'about_screen.dart';
import 'achievements_screen.dart';
import 'high_scores_screen.dart';
import 'mode_select_screen.dart';
import 'settings_screen.dart';
import 'song_library_screen.dart';
import 'themes_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProgressController>();
    void go(Widget w) => Navigator.of(context).push(fadeRoute(w));

    return Scaffold(
      body: AnimatedBackdrop(
        child: SafeArea(
          child: MaxWidth(
            child: LayoutBuilder(builder: (context, box) {
              final compact = box.maxHeight < 640;
              return SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: box.maxHeight - 36),
                  child: Column(
                    children: [
                      Row(
                        children: [
                          _LevelBadge(progress: p),
                          const Spacer(),
                          RoundIconButton(
                              icon: Icons.info_outline_rounded, tooltip: 'About', onTap: () => go(const AboutScreen())),
                          const SizedBox(width: 10),
                          RoundIconButton(
                              icon: Icons.settings_rounded, tooltip: 'Settings', onTap: () => go(const SettingsScreen())),
                        ],
                      ),
                      SizedBox(height: compact ? 16 : 34),
                      Hero(
                        tag: 'logo',
                        child: Container(
                          width: compact ? 104 : 132,
                          height: compact ? 104 : 132,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(34),
                            boxShadow: [BoxShadow(color: AppColors.violet.withValues(alpha: 0.55), blurRadius: 40)],
                          ),
                          child: ClipRRect(
                              borderRadius: BorderRadius.circular(34), child: CustomPaint(painter: LogoPainter())),
                        ),
                      ),
                      const SizedBox(height: 18),
                      ShaderMask(
                        shaderCallback: (r) => const LinearGradient(
                          colors: [Color(0xFFFFD166), Color(0xFFF72585), Color(0xFF4CC9F0)],
                        ).createShader(r),
                        child: const Text('BOLLYWOOD',
                            style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 6, color: Colors.white)),
                      ),
                      const Text('PIANO RUSH',
                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, letterSpacing: 9, color: AppColors.textDim)),
                      SizedBox(height: compact ? 18 : 30),
                      Row(
                        children: [
                          Expanded(
                              child: StatTile(
                                  label: 'Stars', value: '${p.totalStars}', icon: Icons.star_rounded, color: AppColors.gold)),
                          const SizedBox(width: 10),
                          Expanded(
                              child: StatTile(
                                  label: 'Combo',
                                  value: '${p.maxCombo}',
                                  icon: Icons.local_fire_department_rounded,
                                  color: const Color(0xFFFF6B35))),
                          const SizedBox(width: 10),
                          Expanded(
                              child: StatTile(
                                  label: 'Songs', value: '${p.songsCompleted.length}', icon: Icons.music_note_rounded,
                                  color: AppColors.blue)),
                        ],
                      ),
                      SizedBox(height: compact ? 18 : 28),
                      PremiumButton(
                        label: 'PLAY',
                        icon: Icons.play_arrow_rounded,
                        height: 66,
                        colors: const [AppColors.pink, AppColors.violet],
                        onTap: () => go(const ModeSelectScreen()),
                      ),
                      const SizedBox(height: 14),
                      PremiumButton(
                        label: 'Indian Songs',
                        icon: Icons.library_music_rounded,
                        colors: const [Color(0xFFFFBE0B), Color(0xFFF77F00)],
                        onTap: () => go(const SongLibraryScreen()),
                      ),
                      const SizedBox(height: 20),
                      GridView.count(
                        crossAxisCount: 4,
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        mainAxisSpacing: 10,
                        crossAxisSpacing: 10,
                        childAspectRatio: 0.9,
                        children: [
                          _MenuTile(icon: Icons.leaderboard_rounded, label: 'Scores', color: AppColors.blue,
                              onTap: () => go(const HighScoresScreen())),
                          _MenuTile(icon: Icons.emoji_events_rounded, label: 'Awards', color: AppColors.gold,
                              onTap: () => go(const AchievementsScreen())),
                          _MenuTile(icon: Icons.palette_rounded, label: 'Themes', color: AppColors.pink,
                              onTap: () => go(const ThemesScreen())),
                          _MenuTile(icon: Icons.tune_rounded, label: 'Settings', color: const Color(0xFF00F5D4),
                              onTap: () => go(const SettingsScreen())),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            }),
          ),
        ),
      ),
    );
  }
}

class _LevelBadge extends StatelessWidget {
  const _LevelBadge({required this.progress});
  final ProgressController progress;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      padding: const EdgeInsets.fromLTRB(8, 6, 14, 6),
      radius: 30,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 34,
            height: 34,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              shape: BoxShape.circle,
              gradient: LinearGradient(colors: [AppColors.gold, Color(0xFFF77F00)]),
            ),
            child: Text('${progress.level}',
                style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.black, fontSize: 15)),
          ),
          const SizedBox(width: 10),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('LEVEL', style: TextStyle(fontSize: 10, letterSpacing: 2, color: AppColors.textDim, fontWeight: FontWeight.w800)),
              const SizedBox(height: 3),
              SizedBox(
                width: 80,
                child: LinearProgressIndicator(
                  value: progress.levelProgress,
                  minHeight: 5,
                  borderRadius: BorderRadius.circular(3),
                  backgroundColor: Colors.white12,
                  color: AppColors.gold,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MenuTile extends StatelessWidget {
  const _MenuTile({required this.icon, required this.label, required this.color, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(8),
      radius: 20,
      child: FittedBox(
        fit: BoxFit.scaleDown,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(height: 6),
            Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

/// Shared label for a mode's best score.
String bestLabel(ProgressController p, GameMode m, Difficulty d) {
  final b = p.bestForMode(m, d);
  return b == 0 ? 'No score yet' : 'Best $b';
}
