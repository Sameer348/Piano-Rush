import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_services.dart';
import '../../core/constants.dart';
import '../../core/game_theme.dart';
import '../../data/progress.dart';
import '../../game/game_result.dart';
import '../widgets/artwork.dart';
import '../widgets/common.dart';
import 'home_screen.dart';
import 'mode_select_screen.dart';

/// Game over / song complete screen.
class ResultScreen extends StatefulWidget {
  const ResultScreen({super.key, required this.result, required this.outcome});
  final GameResult result;
  final RecordOutcome outcome;

  @override
  State<ResultScreen> createState() => _ResultScreenState();
}

class _ResultScreenState extends State<ResultScreen> with SingleTickerProviderStateMixin {
  late final AppServices _s = context.read<AppServices>();
  late final AnimationController _a =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..forward();
  bool _toGame = false;
  int _starsPlayed = 0;

  @override
  void initState() {
    super.initState();
    _s;
    _a.addListener(_starSounds);
  }

  void _starSounds() {
    final stars = widget.result.stars;
    final shown = ((_a.value - 0.35) / 0.15).floor().clamp(0, stars);
    if (shown > _starsPlayed) {
      _starsPlayed = shown;
      _s.audio.playNote(72 + _starsPlayed * 4, velocity: 0.7);
    }
  }

  @override
  void dispose() {
    _a.dispose();
    if (!_toGame) _s.startMenuMusic();
    super.dispose();
  }

  void _retry() {
    _toGame = true;
    launchGame(context, widget.result.config, replace: true);
  }

  void _next() {
    final next = _s.library.next(widget.result.config.song!);
    if (next == null) return;
    _toGame = true;
    launchGame(
        context,
        GameConfig(mode: GameMode.bollywood, difficulty: widget.result.config.difficulty, song: next),
        replace: true);
  }

  void _home() {
    Navigator.of(context).pushAndRemoveUntil(fadeRoute(const HomeScreen()), (_) => false);
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.result;
    final o = widget.outcome;
    final cfg = r.config;
    final good = r.completed || (!cfg.isSongMode && cfg.challenge == null && r.stars > 0);
    final title = cfg.challenge != null
        ? (r.completed ? 'Challenge Cleared!' : 'Challenge Failed')
        : cfg.isSongMode
            ? (r.completed ? 'Song Complete!' : 'Game Over')
            : (cfg.mode == GameMode.zen ? 'Session Complete' : 'Game Over');
    final subtitle = cfg.challenge?.title ?? cfg.song?.title ?? '${cfg.mode.label} · ${cfg.difficulty.label}';
    final colors = good ? const [Color(0xFFFFD166), Color(0xFFF72585)] : const [Color(0xFFFF4D6D), Color(0xFF7B2FF7)];

    return PopScope(
      canPop: true,
      child: Scaffold(
        body: AnimatedBackdrop(
          colors: [colors.first, colors.last, AppColors.violet],
          child: SafeArea(
            child: MaxWidth(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
                children: [
                  if (cfg.song != null)
                    Center(child: SongArtwork(song: cfg.song!, size: 84, radius: 22))
                  else
                    Center(
                      child: Container(
                        width: 84,
                        height: 84,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(22),
                          gradient: LinearGradient(colors: cfg.menuMode.colors),
                        ),
                        child: Icon(cfg.menuMode.icon, size: 44),
                      ),
                    ),
                  const SizedBox(height: 14),
                  FadeTransition(
                    opacity: CurvedAnimation(parent: _a, curve: const Interval(0, 0.3)),
                    child: ShaderMask(
                      shaderCallback: (b) => LinearGradient(colors: colors).createShader(b),
                      child: Text(title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 34, fontWeight: FontWeight.w900, color: Colors.white)),
                    ),
                  ),
                  Text(subtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: AppColors.textDim, fontWeight: FontWeight.w700)),
                  const SizedBox(height: 16),
                  AnimatedBuilder(
                    animation: _a,
                    builder: (_, _) {
                      final shown = ((_a.value - 0.35) / 0.15).floor().clamp(0, 3);
                      return Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < 3; i++)
                            AnimatedScale(
                              scale: i < shown && i < r.stars ? 1.0 : 0.75,
                              duration: const Duration(milliseconds: 300),
                              curve: Curves.elasticOut,
                              child: Padding(
                                padding: EdgeInsets.only(bottom: i == 1 ? 14 : 0, left: 4, right: 4),
                                child: Icon(
                                  i < shown && i < r.stars ? Icons.star_rounded : Icons.star_outline_rounded,
                                  size: i == 1 ? 64 : 50,
                                  color: i < shown && i < r.stars ? AppColors.gold : Colors.white24,
                                ),
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                  AnimatedBuilder(
                    animation: _a,
                    builder: (_, _) {
                      final v = Curves.easeOutCubic.transform((_a.value / 0.6).clamp(0, 1));
                      return Text('${(r.score * v).round()}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 60,
                            fontWeight: FontWeight.w900,
                            shadows: [Shadow(color: colors.last.withValues(alpha: 0.7), blurRadius: 24)],
                          ));
                    },
                  ),
                  Center(
                    child: o.newBest
                        ? Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              gradient: const LinearGradient(colors: [AppColors.gold, Color(0xFFF77F00)]),
                            ),
                            child: const Text('NEW BEST!',
                                style: TextStyle(color: Colors.black, fontWeight: FontWeight.w900, letterSpacing: 2)),
                          )
                        : Text(o.previousBest > 0 ? 'Best ${o.previousBest}' : '',
                            style: const TextStyle(color: AppColors.textDim, fontWeight: FontWeight.w800)),
                  ),
                  const SizedBox(height: 18),
                  GridView.count(
                    crossAxisCount: 3,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    mainAxisSpacing: 10,
                    crossAxisSpacing: 10,
                    childAspectRatio: 1.35,
                    children: [
                      StatTile(label: 'Accuracy', value: '${r.accuracy.toStringAsFixed(1)}%', color: AppColors.blue),
                      StatTile(label: 'Max Combo', value: '${r.maxCombo}', color: const Color(0xFFFF6B35)),
                      StatTile(label: 'Tiles', value: '${r.tilesHit}'),
                      StatTile(label: 'Perfect', value: '${r.perfect}', color: Judgment.perfect.color),
                      StatTile(label: 'Great', value: '${r.great}', color: Judgment.great.color),
                      StatTile(label: 'Good', value: '${r.good}', color: Judgment.good.color),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      _Badge(icon: Icons.trending_up_rounded, text: '+${o.xpGained} XP', color: AppColors.blue),
                      _Badge(icon: Icons.timer_rounded, text: '${r.durationSec.toStringAsFixed(0)}s', color: Colors.white70),
                      if (o.levelUp)
                        _Badge(icon: Icons.upgrade_rounded, text: 'Level ${_s.progress.level}!', color: AppColors.gold),
                      if (o.challengeCleared)
                        const _Badge(icon: Icons.emoji_events_rounded, text: 'Challenge cleared', color: AppColors.gold),
                      for (final a in o.achievements)
                        _Badge(icon: a.icon, text: a.title, color: AppColors.pink),
                      for (final t in o.themes)
                        _Badge(icon: Icons.palette_rounded, text: 'Theme: ${t.name}', color: t.accent),
                    ],
                  ),
                  const SizedBox(height: 22),
                  PremiumButton(
                    label: r.completed && cfg.challenge == null && cfg.song != null ? 'Play Again' : 'Retry',
                    icon: Icons.replay_rounded,
                    colors: const [AppColors.pink, AppColors.violet],
                    onTap: _retry,
                  ),
                  if (cfg.song != null && cfg.challenge == null) ...[
                    const SizedBox(height: 12),
                    PremiumButton(
                      label: 'Next Song',
                      icon: Icons.skip_next_rounded,
                      colors: const [Color(0xFFFFBE0B), Color(0xFFF77F00)],
                      onTap: _next,
                    ),
                  ],
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: PremiumButton(
                          label: 'Back',
                          icon: Icons.arrow_back_rounded,
                          outlined: true,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: PremiumButton(label: 'Home', icon: Icons.home_rounded, outlined: true, onTap: _home),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.icon, required this.text, required this.color});
  final IconData icon;
  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.5)),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 6),
        Text(text, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 13)),
      ]),
    );
  }
}
