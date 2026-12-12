import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/game_theme.dart';
import '../../data/progress.dart';
import '../widgets/common.dart';

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProgressController>();
    final list = ProgressController.achievements;
    final done = list.where(p.isAchieved).length;
    return ScreenScaffold(
      title: 'Achievements',
      child: MaxWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            GlassCard(
              gradient: const LinearGradient(colors: [Color(0x55FFD166), Color(0x22F72585)]),
              child: Row(
                children: [
                  const Icon(Icons.emoji_events_rounded, size: 44, color: AppColors.gold),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('$done / ${list.length} unlocked',
                            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w900)),
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: done / list.length,
                          minHeight: 6,
                          borderRadius: BorderRadius.circular(3),
                          backgroundColor: Colors.white12,
                          color: AppColors.gold,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            for (final a in list) ...[
              _AchievementTile(a: a, p: p),
              const SizedBox(height: 8),
            ],
          ],
        ),
      ),
    );
  }
}

class _AchievementTile extends StatelessWidget {
  const _AchievementTile({required this.a, required this.p});
  final Achievement a;
  final ProgressController p;

  @override
  Widget build(BuildContext context) {
    final got = p.isAchieved(a);
    final v = a.value(p).clamp(0, a.target);
    return GlassCard(
      padding: const EdgeInsets.all(12),
      borderColor: got ? AppColors.gold.withValues(alpha: 0.5) : null,
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: got
                  ? const LinearGradient(colors: [AppColors.gold, Color(0xFFF77F00)])
                  : const LinearGradient(colors: [Color(0x22FFFFFF), Color(0x0FFFFFFF)]),
            ),
            child: Icon(a.icon, color: got ? Colors.black : Colors.white38),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(a.title, style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: got ? Colors.white : Colors.white70)),
                Text(a.description, style: const TextStyle(fontSize: 12.5, color: AppColors.textDim)),
                if (!got) ...[
                  const SizedBox(height: 6),
                  Row(children: [
                    Expanded(
                      child: LinearProgressIndicator(
                        value: v / a.target,
                        minHeight: 5,
                        borderRadius: BorderRadius.circular(3),
                        backgroundColor: Colors.white12,
                        color: AppColors.purple,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text('$v/${a.target}', style: const TextStyle(fontSize: 11, color: AppColors.textDim, fontWeight: FontWeight.w800)),
                  ]),
                ],
              ],
            ),
          ),
          if (got) const Icon(Icons.verified_rounded, color: AppColors.gold),
        ],
      ),
    );
  }
}
