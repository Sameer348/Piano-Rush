import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_services.dart';
import '../../core/constants.dart';
import '../../core/game_theme.dart';
import '../../data/challenges.dart';
import '../../game/game_controller.dart';
import '../../game/game_painter.dart';
import '../../game/game_result.dart';
import '../widgets/common.dart';
import 'result_screen.dart';

class GameplayScreen extends StatefulWidget {
  const GameplayScreen({super.key, required this.config});
  final GameConfig config;

  @override
  State<GameplayScreen> createState() => _GameplayScreenState();
}

class _GameplayScreenState extends State<GameplayScreen> with TickerProviderStateMixin, WidgetsBindingObserver {
  late final AppServices _s = context.read<AppServices>();
  late final GameController _c;
  bool _leaving = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _s.inGame = true;
    _s.stopMenuMusic();
    final settings = _s.settings;
    _c = GameController(
      config: widget.config,
      audio: _s.audio,
      theme: settings.theme,
      library: _s.library.songs,
      haptics: settings.haptics,
      showJudgment: settings.showJudgment,
      onFinished: _onFinished,
    )..attach(this);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) _c.pause();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _s.audio.stopDrone();
    _s.inGame = false;
    _c.dispose();
    super.dispose();
  }

  void _onFinished(GameResult r) {
    if (_leaving) return;
    _leaving = true;
    final outcome = _s.progress.recordGame(r);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      Navigator.of(context).pushReplacement(fadeRoute(ResultScreen(result: r, outcome: outcome)));
    });
  }

  void _restart() {
    _leaving = true;
    Navigator.of(context).pushReplacement(fadeRoute(GameplayScreen(config: widget.config)));
  }

  void _quit() {
    _leaving = true;
    _s.audio.stopDrone();
    _s.inGame = false;
    _s.startMenuMusic();
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final theme = _c.theme;
    final fg = theme.isLight ? Colors.black : Colors.white;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_c.state == GameState.paused) {
          _c.resume();
        } else {
          _c.pause();
        }
      },
      child: Scaffold(
        backgroundColor: theme.bgBottom,
        body: Stack(
          fit: StackFit.expand,
          children: [
            Listener(
              behavior: HitTestBehavior.opaque,
              onPointerDown: (e) => _c.pointerDown(e.pointer, e.localPosition),
              onPointerUp: (e) => _c.pointerUp(e.pointer),
              onPointerCancel: (e) => _c.pointerUp(e.pointer),
              child: RepaintBoundary(child: CustomPaint(painter: GamePainter(_c), size: Size.infinite)),
            ),
            SafeArea(
              child: ValueListenableBuilder<int>(
                valueListenable: _c.hud,
                builder: (context, _, _) => _Hud(c: _c, fg: fg, onPause: _c.pause),
              ),
            ),
            ValueListenableBuilder<int>(
              valueListenable: _c.hud,
              builder: (context, _, _) {
                if (_c.state == GameState.paused) {
                  return _PauseMenu(
                    c: _c,
                    onResume: _c.resume,
                    onRestart: _restart,
                    onQuit: _quit,
                    onFinish: _c.hasStarted ? _c.quitAndRecord : null,
                  );
                }
                if (_c.state == GameState.countdown) return _Countdown(c: _c);
                if (_c.state == GameState.ready) return _ReadyHint(c: _c, fg: fg);
                return const SizedBox.shrink();
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _Hud extends StatelessWidget {
  const _Hud({required this.c, required this.fg, required this.onPause});
  final GameController c;
  final Color fg;
  final VoidCallback onPause;

  @override
  Widget build(BuildContext context) {
    final ch = c.challenge;
    final song = c.config.song;
    return IgnorePointer(
      ignoring: c.state == GameState.paused,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
        child: Column(
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  label: 'Pause',
                  button: true,
                  child: GestureDetector(
                    onTap: onPause,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: fg.withValues(alpha: 0.12),
                        border: Border.all(color: fg.withValues(alpha: 0.2)),
                      ),
                      child: Icon(Icons.pause_rounded, color: fg),
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: [
                      Text('${c.score}',
                          style: TextStyle(
                            fontSize: 40,
                            fontWeight: FontWeight.w900,
                            color: fg,
                            height: 1,
                            shadows: [Shadow(color: c.theme.accent.withValues(alpha: 0.7), blurRadius: 18)],
                          )),
                      const SizedBox(height: 2),
                      Text(
                        song != null ? song.title : (ch?.title ?? '${c.config.mode.label} · ${c.config.difficulty.label}'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800, color: fg.withValues(alpha: 0.7)),
                      ),
                    ],
                  ),
                ),
                SizedBox(
                  width: 56,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text('${c.accuracy.toStringAsFixed(0)}%',
                          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 16, color: fg)),
                      Text('x${c.multiplier}',
                          style: TextStyle(fontWeight: FontWeight.w900, fontSize: 14, color: c.theme.accent2)),
                    ],
                  ),
                ),
              ],
            ),
            if (song != null) ...[
              const SizedBox(height: 8),
              AnimatedBuilder(
                animation: c,
                builder: (_, _) => ClipRRect(
                  borderRadius: BorderRadius.circular(3),
                  child: LinearProgressIndicator(
                    value: c.songProgress,
                    minHeight: 4,
                    backgroundColor: fg.withValues(alpha: 0.12),
                    color: c.theme.accent2,
                  ),
                ),
              ),
            ],
            if (ch != null) ...[
              const SizedBox(height: 8),
              AnimatedBuilder(animation: c, builder: (_, _) => _Objective(c: c, ch: ch, fg: fg)),
            ],
          ],
        ),
      ),
    );
  }
}

class _Objective extends StatelessWidget {
  const _Objective({required this.c, required this.ch, required this.fg});
  final GameController c;
  final Challenge ch;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    final left = c.timeLeft;
    final value = ch.type == ObjectiveType.completeSong ? '${c.objectiveValue}%' : '${c.objectiveValue}/${ch.target}';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.flag_rounded, size: 16, color: AppColors.gold),
          const SizedBox(width: 6),
          Text('${ch.objectiveLabel} $value',
              style: const TextStyle(fontWeight: FontWeight.w900, color: Colors.white, fontSize: 13)),
          if (left != null) ...[
            const SizedBox(width: 12),
            const Icon(Icons.timer_rounded, size: 16, color: Colors.white70),
            const SizedBox(width: 4),
            Text('${left.ceil()}s',
                style: TextStyle(fontWeight: FontWeight.w900, color: left < 6 ? const Color(0xFFFF4D6D) : Colors.white)),
          ],
        ],
      ),
    );
  }
}

class _ReadyHint extends StatelessWidget {
  const _ReadyHint({required this.c, required this.fg});
  final GameController c;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Align(
        alignment: const Alignment(0, -0.25),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Tap START to begin',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900, color: fg.withValues(alpha: 0.85))),
            const SizedBox(height: 6),
            Text(
              c.config.mode == GameMode.zen ? 'Relax — misses never end the game' : "Don't miss a tile · don't tap empty space",
              style: TextStyle(fontSize: 13, color: fg.withValues(alpha: 0.6), fontWeight: FontWeight.w700),
            ),
          ],
        ),
      ),
    );
  }
}

class _Countdown extends StatelessWidget {
  const _Countdown({required this.c});
  final GameController c;

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: c,
        builder: (_, _) {
          final n = c.countdown.ceil().clamp(1, 3);
          final frac = c.countdown - c.countdown.floor();
          return Container(
            color: Colors.black.withValues(alpha: 0.3),
            alignment: Alignment.center,
            child: Transform.scale(
              scale: 0.8 + frac * 0.6,
              child: Text('$n',
                  style: TextStyle(
                    fontSize: 110,
                    fontWeight: FontWeight.w900,
                    color: Colors.white.withValues(alpha: 0.4 + frac * 0.6),
                    shadows: [Shadow(color: c.theme.accent, blurRadius: 30)],
                  )),
            ),
          );
        },
      ),
    );
  }
}

class _PauseMenu extends StatelessWidget {
  const _PauseMenu({required this.c, required this.onResume, required this.onRestart, required this.onQuit, this.onFinish});
  final GameController c;
  final VoidCallback onResume;
  final VoidCallback onRestart;
  final VoidCallback onQuit;
  final VoidCallback? onFinish;

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppServices>();
    return Container(
      color: const Color(0xCC07020F),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(28),
            child: MaxWidth(
              width: 420,
              child: GlassCard(
                padding: const EdgeInsets.all(24),
                radius: 30,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.pause_circle_filled_rounded, size: 56, color: AppColors.purple),
                    const SizedBox(height: 8),
                    const Text('Paused', style: TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
                    const SizedBox(height: 4),
                    Text('Score ${c.score} · Combo ${c.combo}',
                        style: const TextStyle(color: AppColors.textDim, fontWeight: FontWeight.w700)),
                    const SizedBox(height: 22),
                    PremiumButton(
                        label: 'Resume', icon: Icons.play_arrow_rounded, colors: const [AppColors.pink, AppColors.violet], onTap: onResume),
                    const SizedBox(height: 12),
                    PremiumButton(label: 'Restart', icon: Icons.replay_rounded, outlined: true, onTap: onRestart),
                    if (onFinish != null) ...[
                      const SizedBox(height: 12),
                      PremiumButton(label: 'End & See Results', icon: Icons.flag_rounded, outlined: true, onTap: onFinish!),
                    ],
                    const SizedBox(height: 12),
                    PremiumButton(label: 'Quit to Menu', icon: Icons.home_rounded, outlined: true, onTap: onQuit),
                    const SizedBox(height: 18),
                    StatefulBuilder(
                      builder: (context, setLocal) => Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          _Toggle(
                            icon: s.settings.muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                            label: s.settings.muted ? 'Muted' : 'Sound',
                            onTap: () {
                              s.settings.muted = !s.settings.muted;
                              s.applyAudioSettings();
                              setLocal(() {});
                            },
                          ),
                          const SizedBox(width: 14),
                          _Toggle(
                            icon: s.settings.haptics ? Icons.vibration_rounded : Icons.mobile_off_rounded,
                            label: s.settings.haptics ? 'Haptics' : 'No Haptics',
                            onTap: () {
                              s.settings.haptics = !s.settings.haptics;
                              setLocal(() {});
                            },
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Toggle extends StatelessWidget {
  const _Toggle({required this.icon, required this.label, required this.onTap});
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return PressScale(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0x14FFFFFF),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.stroke),
        ),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 18),
          const SizedBox(width: 6),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w800)),
        ]),
      ),
    );
  }
}
