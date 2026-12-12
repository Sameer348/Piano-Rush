import 'dart:async';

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

class SongDetailsScreen extends StatefulWidget {
  const SongDetailsScreen({super.key, required this.song});
  final Song song;

  @override
  State<SongDetailsScreen> createState() => _SongDetailsScreenState();
}

class _SongDetailsScreenState extends State<SongDetailsScreen> {
  late final AppServices _services = context.read<AppServices>();
  Timer? _preview;
  int _previewIdx = 0;
  double _previewRow = 0;

  bool get _previewing => _preview != null;

  void _togglePreview() {
    final s = _services;
    if (_previewing) {
      _stopPreview();
      s.startMenuMusic();
      return;
    }
    s.stopMenuMusic();
    _previewIdx = 0;
    _previewRow = 0;
    final song = widget.song;
    final ups = song.unitsPerSecond(1.0);
    const tick = 1 / 60;
    // play the opening 8 bars of the melody (no tiles, just a listen)
    final endUnit = song.meter * 8;
    _preview = Timer.periodic(const Duration(milliseconds: 16), (t) {
      _previewRow += ups * tick;
      while (_previewIdx < song.notes.length && song.notes[_previewIdx].unit <= _previewRow) {
        s.audio.playChord(song.notes[_previewIdx].notes, velocity: 0.8);
        _previewIdx++;
      }
      if (_previewRow > endUnit || _previewIdx >= song.notes.length) {
        _stopPreview();
        s.startMenuMusic();
      }
    });
    setState(() {});
  }

  void _stopPreview() {
    _preview?.cancel();
    _preview = null;
    if (mounted) setState(() {});
  }

  @override
  void initState() {
    super.initState();
    _services; // resolve while the element is active
  }

  @override
  void dispose() {
    final wasPreviewing = _previewing;
    _preview?.cancel();
    if (wasPreviewing) _services.startMenuMusic();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final song = widget.song;
    final settings = context.watch<SettingsController>();
    final p = context.watch<ProgressController>();
    final cat = SongCategory.byId(song.category);
    final d = settings.difficulty;
    return ScreenScaffold(
      title: 'Song Details',
      child: MaxWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Center(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(32),
                  boxShadow: [BoxShadow(color: song.art.c1.withValues(alpha: 0.5), blurRadius: 40)],
                ),
                child: Hero(tag: 'art_${song.id}', child: SongArtwork(song: song, size: 200, radius: 32)),
              ),
            ),
            const SizedBox(height: 20),
            Text(song.title, textAlign: TextAlign.center, style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900)),
            Text(song.artist, textAlign: TextAlign.center, style: const TextStyle(fontSize: 15, color: AppColors.textDim)),
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                _Pill(icon: cat.icon, text: cat.name, color: cat.colors.first),
                _Pill(icon: Icons.graphic_eq_rounded, text: 'Raga ${song.raga}', color: AppColors.gold),
                _Pill(icon: Icons.speed_rounded, text: '${song.bpm} BPM', color: AppColors.blue),
                _Pill(icon: Icons.schedule_rounded, text: song.durationLabel, color: Colors.white70),
                _Pill(icon: Icons.bar_chart_rounded, text: 'Level ${song.difficulty}/5', color: const Color(0xFFFF6B35)),
              ],
            ),
            const SizedBox(height: 20),
            DifficultySelector(value: d, onChanged: (v) => settings.difficulty = v),
            const SizedBox(height: 14),
            GlassCard(
              child: Column(
                children: [
                  const Row(children: [
                    Icon(Icons.emoji_events_rounded, color: AppColors.gold, size: 20),
                    SizedBox(width: 8),
                    Text('High Scores', style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16)),
                  ]),
                  const SizedBox(height: 10),
                  for (final diff in Difficulty.values)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 5),
                      child: Row(
                        children: [
                          SizedBox(
                            width: 70,
                            child: Text(diff.label, style: TextStyle(color: diff.color, fontWeight: FontWeight.w800)),
                          ),
                          StarsRow(stars: p.record(song.id, diff).stars, size: 16),
                          const Spacer(),
                          Text(
                            p.record(song.id, diff).bestScore > 0
                                ? '${p.record(song.id, diff).bestScore}  ·  ${p.record(song.id, diff).bestAccuracy.toStringAsFixed(0)}%'
                                : '—',
                            style: const TextStyle(fontWeight: FontWeight.w800),
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 18),
            PremiumButton(
              label: 'Play ${d.label}',
              icon: Icons.play_arrow_rounded,
              height: 62,
              colors: const [AppColors.pink, AppColors.violet],
              onTap: () {
                _stopPreview();
                launchGame(context, GameConfig(mode: GameMode.bollywood, difficulty: d, song: song));
              },
            ),
            const SizedBox(height: 12),
            PremiumButton(
              label: _previewing ? 'Stop Preview' : 'Listen to Preview',
              icon: _previewing ? Icons.stop_rounded : Icons.headphones_rounded,
              outlined: true,
              onTap: _togglePreview,
            ),
            const SizedBox(height: 18),
            Text(song.license,
                textAlign: TextAlign.center, style: const TextStyle(fontSize: 12, color: AppColors.textFaint, height: 1.4)),
          ],
        ),
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.text, required this.color});
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: const Color(0x14FFFFFF),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.stroke),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 15, color: color),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
      ]),
    );
  }
}
