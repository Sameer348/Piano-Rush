import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_services.dart';
import '../../core/constants.dart';
import '../../core/game_theme.dart';
import '../../data/progress.dart';
import '../../data/settings.dart';
import '../../data/song.dart';
import '../../game/game_result.dart';
import '../widgets/artwork.dart';
import '../widgets/common.dart';
import 'mode_select_screen.dart';
import 'song_details_screen.dart';

class SongLibraryScreen extends StatefulWidget {
  const SongLibraryScreen({super.key});

  @override
  State<SongLibraryScreen> createState() => _SongLibraryScreenState();
}

class _SongLibraryScreenState extends State<SongLibraryScreen> {
  String? _category;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final lib = context.read<AppServices>().library;
    final songs = lib.search(_search.text, category: _category);
    return ScreenScaffold(
      title: 'Indian Songs',
      child: MaxWidth(
        width: 640,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 10),
              child: TextField(
                controller: _search,
                onChanged: (_) => setState(() {}),
                style: const TextStyle(fontWeight: FontWeight.w700),
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  hintText: 'Search songs, artists or ragas',
                  hintStyle: const TextStyle(color: AppColors.textFaint),
                  prefixIcon: const Icon(Icons.search_rounded, color: Colors.white70),
                  suffixIcon: _search.text.isEmpty
                      ? null
                      : IconButton(
                          tooltip: 'Clear search',
                          icon: const Icon(Icons.close_rounded, color: Colors.white70),
                          onPressed: () => setState(_search.clear),
                        ),
                  filled: true,
                  fillColor: const Color(0x1AFFFFFF),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
                ),
              ),
            ),
            SizedBox(
              height: 44,
              child: ListView(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                children: [
                  _Chip(
                    label: 'All',
                    icon: Icons.apps_rounded,
                    colors: const [AppColors.violet, AppColors.blue],
                    selected: _category == null,
                    onTap: () => setState(() => _category = null),
                  ),
                  for (final c in SongCategory.all)
                    _Chip(
                      label: c.name,
                      icon: c.icon,
                      colors: c.colors,
                      selected: _category == c.id,
                      onTap: () => setState(() => _category = c.id),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: songs.isEmpty
                  ? const Center(
                      child: Text('No songs match your search.', style: TextStyle(color: AppColors.textDim)))
                  : ListView.separated(
                      padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
                      itemCount: songs.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 10),
                      itemBuilder: (_, i) => SongCard(song: songs[i]),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({required this.label, required this.icon, required this.colors, required this.selected, required this.onTap});
  final String label;
  final IconData icon;
  final List<Color> colors;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: PressScale(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 14),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(22),
            gradient: selected ? LinearGradient(colors: colors) : null,
            color: selected ? null : const Color(0x14FFFFFF),
            border: Border.all(color: selected ? Colors.white38 : AppColors.stroke),
          ),
          child: Row(
            children: [
              Icon(icon, size: 16, color: Colors.white),
              const SizedBox(width: 6),
              Text(label, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
            ],
          ),
        ),
      ),
    );
  }
}

class SongCard extends StatelessWidget {
  const SongCard({super.key, required this.song});
  final Song song;

  @override
  Widget build(BuildContext context) {
    final p = context.watch<ProgressController>();
    final d = context.watch<SettingsController>().difficulty;
    final rec = p.record(song.id, d);
    final cat = SongCategory.byId(song.category);
    return GlassCard(
      padding: const EdgeInsets.all(10),
      onTap: () => Navigator.of(context).push(fadeRoute(SongDetailsScreen(song: song))),
      child: Row(
        children: [
          Hero(tag: 'art_${song.id}', child: SongArtwork(song: song, size: 66)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(song.title,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
                Text(song.artist,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 12.5, color: AppColors.textDim)),
                const SizedBox(height: 5),
                Row(
                  children: [
                    _DifficultyDots(level: song.difficulty),
                    const SizedBox(width: 8),
                    Icon(Icons.schedule_rounded, size: 13, color: Colors.white.withValues(alpha: 0.6)),
                    const SizedBox(width: 2),
                    Text(song.durationLabel, style: const TextStyle(fontSize: 12, color: AppColors.textDim)),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(cat.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: cat.colors.first, fontWeight: FontWeight.w800)),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Row(children: [
                  StarsRow(stars: rec.stars, size: 15),
                  const SizedBox(width: 6),
                  Text(rec.bestScore > 0 ? 'Best ${rec.bestScore}' : 'Not played',
                      style: const TextStyle(fontSize: 12, color: AppColors.gold, fontWeight: FontWeight.w800)),
                ]),
              ],
            ),
          ),
          PressScale(
            onTap: () => launchGame(context, GameConfig(mode: GameMode.bollywood, difficulty: d, song: song)),
            child: Container(
              width: 46,
              height: 46,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(colors: [AppColors.pink, AppColors.violet]),
                boxShadow: [BoxShadow(color: AppColors.pink.withValues(alpha: 0.45), blurRadius: 12)],
              ),
              child: Semantics(
                label: 'Play ${song.title}',
                child: const Icon(Icons.play_arrow_rounded, color: Colors.white, size: 28),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _DifficultyDots extends StatelessWidget {
  const _DifficultyDots({required this.level});
  final int level;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 1; i <= 5; i++)
          Container(
            width: 6,
            height: 6,
            margin: const EdgeInsets.only(right: 2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: i <= level
                  ? Color.lerp(const Color(0xFF3DDC97), const Color(0xFFFF4D6D), (level - 1) / 4)
                  : Colors.white24,
            ),
          ),
      ],
    );
  }
}
