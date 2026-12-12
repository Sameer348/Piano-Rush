import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_services.dart';
import '../../core/constants.dart';
import '../../core/game_theme.dart';
import '../../data/challenges.dart';
import '../../data/progress.dart';
import '../../data/settings.dart';
import '../../game/game_result.dart';
import '../widgets/common.dart';
import 'gameplay_screen.dart';
import 'home_screen.dart';
import 'song_library_screen.dart';

/// Opens the gameplay screen for a configuration.
Future<void> launchGame(BuildContext context, GameConfig config, {bool replace = false}) {
  final s = context.read<AppServices>();
  s.stopMenuMusic();
  final route = fadeRoute<void>(GameplayScreen(config: config));
  final nav = Navigator.of(context);
  return replace ? nav.pushReplacement(route) : nav.push(route);
}

class ModeSelectScreen extends StatelessWidget {
  const ModeSelectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final p = context.watch<ProgressController>();
    final d = settings.difficulty;
    return ScreenScaffold(
      title: 'Game Modes',
      child: MaxWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            DifficultySelector(value: d, onChanged: (v) => settings.difficulty = v),
            const SizedBox(height: 16),
            for (final m in GameMode.values) ...[
              _ModeCard(
                mode: m,
                subtitle: switch (m) {
                  GameMode.challenge => '${p.challengesCompleted.length}/${Challenge.all.length} cleared',
                  GameMode.bollywood => '${p.songsCompleted.length} songs finished · ${p.totalStars} stars',
                  _ => bestLabel(p, m, d),
                },
                onTap: () {
                  switch (m) {
                    case GameMode.challenge:
                      Navigator.of(context).push(fadeRoute(const ChallengesScreen()));
                      break;
                    case GameMode.bollywood:
                      Navigator.of(context).push(fadeRoute(const SongLibraryScreen()));
                      break;
                    default:
                      launchGame(context, GameConfig(mode: m, difficulty: d));
                  }
                },
              ),
              const SizedBox(height: 12),
            ],
          ],
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({required this.mode, required this.subtitle, required this.onTap});
  final GameMode mode;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      gradient: LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [mode.colors.first.withValues(alpha: 0.55), mode.colors.last.withValues(alpha: 0.18)],
      ),
      child: Row(
        children: [
          Container(
            width: 58,
            height: 58,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(colors: mode.colors),
              boxShadow: [BoxShadow(color: mode.colors.first.withValues(alpha: 0.5), blurRadius: 16)],
            ),
            child: Icon(mode.icon, size: 32, color: Colors.white),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(mode.label, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                const SizedBox(height: 2),
                Text(mode.tagline, style: const TextStyle(fontSize: 13, color: AppColors.textDim, height: 1.3)),
                const SizedBox(height: 6),
                Text(subtitle, style: const TextStyle(fontSize: 12, color: AppColors.gold, fontWeight: FontWeight.w800)),
              ],
            ),
          ),
          const Icon(Icons.chevron_right_rounded, color: Colors.white54),
        ],
      ),
    );
  }
}

class ChallengesScreen extends StatelessWidget {
  const ChallengesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProgressController>();
    final lib = context.read<AppServices>().library;
    return ScreenScaffold(
      title: 'Challenges',
      child: MaxWidth(
        child: ListView.separated(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          itemCount: Challenge.all.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, i) {
            final c = Challenge.all[i];
            final done = p.challengesCompleted.contains(c.id);
            final open = p.isChallengeUnlocked(c);
            return Opacity(
              opacity: open ? 1 : 0.5,
              child: GlassCard(
                onTap: () {
                  if (!open) {
                    ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Clear the earlier challenges to unlock this one.')));
                    return;
                  }
                  final song = c.songId == null ? null : lib.byId(c.songId!);
                  launchGame(context, GameConfig.forChallenge(c, song));
                },
                borderColor: done ? AppColors.gold.withValues(alpha: 0.6) : null,
                child: Row(
                  children: [
                    Container(
                      width: 46,
                      height: 46,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: done
                            ? const LinearGradient(colors: [AppColors.gold, Color(0xFFF77F00)])
                            : const LinearGradient(colors: [Color(0x33FFFFFF), Color(0x11FFFFFF)]),
                      ),
                      child: Icon(
                        done ? Icons.emoji_events_rounded : (open ? Icons.flag_rounded : Icons.lock_rounded),
                        color: done ? Colors.black : Colors.white,
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${i + 1}. ${c.title}', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                          const SizedBox(height: 3),
                          Text(c.description, style: const TextStyle(color: AppColors.textDim, fontSize: 13)),
                          const SizedBox(height: 4),
                          Text('${c.mode.label} · ${c.difficulty.label}${c.timeLimitSec != null ? ' · ${c.timeLimitSec}s limit' : ''}',
                              style: TextStyle(color: c.difficulty.color, fontSize: 12, fontWeight: FontWeight.w800)),
                        ],
                      ),
                    ),
                    if (open) const Icon(Icons.play_circle_fill_rounded, size: 34, color: Colors.white),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
