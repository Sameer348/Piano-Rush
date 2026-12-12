import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_services.dart';
import '../../core/constants.dart';
import '../../core/game_theme.dart';
import '../../data/progress.dart';
import '../widgets/artwork.dart';
import '../widgets/common.dart';
import 'song_details_screen.dart';

class HighScoresScreen extends StatefulWidget {
  const HighScoresScreen({super.key});

  @override
  State<HighScoresScreen> createState() => _HighScoresScreenState();
}

class _HighScoresScreenState extends State<HighScoresScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProgressController>();
    return ScreenScaffold(
      title: 'High Scores',
      child: MaxWidth(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: const Color(0x14FFFFFF),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.stroke),
                ),
                child: Row(
                  children: [
                    for (final (i, label) in const [(0, 'Modes'), (1, 'Songs'), (2, 'Recent')].indexed)
                      Expanded(
                        child: PressScale(
                          onTap: () => setState(() => _tab = i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(14),
                              gradient: _tab == i ? const LinearGradient(colors: [AppColors.violet, AppColors.pink]) : null,
                            ),
                            child: Text(label.$2, style: const TextStyle(fontWeight: FontWeight.w900)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: switch (_tab) {
                0 => _ModesTab(p: p),
                1 => _SongsTab(p: p),
                _ => _HistoryTab(p: p),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ModesTab extends StatelessWidget {
  const _ModesTab({required this.p});
  final ProgressController p;

  @override
  Widget build(BuildContext context) {
    final modes = [GameMode.classic, GameMode.arcade, GameMode.zen];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      children: [
        Row(children: [
          Expanded(child: StatTile(label: 'Games', value: '${p.gamesPlayed}', icon: Icons.sports_esports_rounded)),
          const SizedBox(width: 10),
          Expanded(child: StatTile(label: 'Tiles Hit', value: '${p.tilesHit}', icon: Icons.touch_app_rounded, color: AppColors.blue)),
          const SizedBox(width: 10),
          Expanded(child: StatTile(label: 'Perfects', value: '${p.perfectHits}', icon: Icons.auto_awesome_rounded, color: AppColors.gold)),
        ]),
        const SizedBox(height: 12),
        for (final m in modes) ...[
          GlassCard(
            child: Column(
              children: [
                Row(children: [
                  Icon(m.icon, color: m.colors.first),
                  const SizedBox(width: 8),
                  Text(m.label, style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 17)),
                ]),
                const SizedBox(height: 10),
                Row(
                  children: [
                    for (final d in Difficulty.values)
                      Expanded(
                        child: Column(children: [
                          Text(d.label, style: TextStyle(color: d.color, fontWeight: FontWeight.w800, fontSize: 12)),
                          const SizedBox(height: 2),
                          Text(p.bestForMode(m, d) == 0 ? '—' : '${p.bestForMode(m, d)}',
                              style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 20)),
                        ]),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
        ],
        GlassCard(
          child: Row(children: [
            const Icon(Icons.emoji_events_rounded, color: AppColors.gold),
            const SizedBox(width: 8),
            const Expanded(child: Text('Challenges', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 17))),
            Text('${p.challengesCompleted.length} cleared', style: const TextStyle(fontWeight: FontWeight.w900)),
          ]),
        ),
      ],
    );
  }
}

class _SongsTab extends StatelessWidget {
  const _SongsTab({required this.p});
  final ProgressController p;

  @override
  Widget build(BuildContext context) {
    final songs = context.read<AppServices>().library.songs;
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      itemCount: songs.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (context, i) {
        final s = songs[i];
        return GlassCard(
          padding: const EdgeInsets.all(10),
          onTap: () => Navigator.of(context).push(fadeRoute(SongDetailsScreen(song: s))),
          child: Row(
            children: [
              SongArtwork(song: s, size: 44, radius: 12),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(s.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900)),
                    StarsRow(stars: p.bestStars(s.id), size: 14),
                  ],
                ),
              ),
              for (final d in Difficulty.values)
                SizedBox(
                  width: 52,
                  child: Column(children: [
                    Text(d.label[0], style: TextStyle(color: d.color, fontWeight: FontWeight.w900, fontSize: 11)),
                    Text(p.record(s.id, d).bestScore == 0 ? '—' : '${p.record(s.id, d).bestScore}',
                        style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
                  ]),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab({required this.p});
  final ProgressController p;

  @override
  Widget build(BuildContext context) {
    if (p.history.isEmpty) {
      return const Center(
          child: Text('Play a game and your results will show up here.', style: TextStyle(color: AppColors.textDim)));
    }
    return ListView.separated(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
      itemCount: p.history.length,
      separatorBuilder: (_, _) => const SizedBox(height: 8),
      itemBuilder: (_, i) {
        final h = p.history[i];
        final t = h.time;
        final date = '${t.day}/${t.month} ${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';
        return GlassCard(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Row(
            children: [
              Icon(h.completed ? Icons.check_circle_rounded : Icons.cancel_rounded,
                  color: h.completed ? const Color(0xFF3DDC97) : Colors.white38),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(h.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w900)),
                    Text('${h.mode} · ${h.difficulty} · $date',
                        style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text('${h.score}', style: const TextStyle(fontWeight: FontWeight.w900, fontSize: 18)),
                  Text('${h.accuracy.toStringAsFixed(0)}% · x${h.maxCombo}',
                      style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
