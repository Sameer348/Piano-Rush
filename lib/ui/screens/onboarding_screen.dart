import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_services.dart';
import '../../core/game_theme.dart';
import '../widgets/common.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, this.replay = false});

  /// Opened again from Settings: just pop at the end.
  final bool replay;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _page = PageController();
  int _index = 0;

  static const _pages = [
    (
      Icons.touch_app_rounded,
      'Tap the Tiles',
      'Tap the glowing tiles as they reach the line. Never tap an empty spot and never let a tile slip away!',
      [Color(0xFF7B2FF7), Color(0xFF4CC9F0)]
    ),
    (
      Icons.music_note_rounded,
      'Play Indian Melodies',
      'Every tile is a note. Play 36 original raga-inspired songs across 9 Bollywood categories, with tabla, dhol and tanpura.',
      [Color(0xFFF72585), Color(0xFFFFBE0B)]
    ),
    (
      Icons.shield_moon_rounded,
      'Yours, Offline & Private',
      'No ads, no accounts, no tracking. The game works fully offline and keeps your progress only on this device.',
      [Color(0xFF00F5D4), Color(0xFF7B2FF7)]
    ),
  ];

  void _finish() {
    final s = context.read<AppServices>();
    s.settings.completeOnboarding();
    if (widget.replay) {
      Navigator.of(context).pop();
      return;
    }
    s.startMenuMusic();
    Navigator.of(context).pushReplacement(fadeRoute(const HomeScreen()));
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final last = _index == _pages.length - 1;
    return Scaffold(
      body: AnimatedBackdrop(
        child: SafeArea(
          child: MaxWidth(
            child: Column(
              children: [
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton(
                    onPressed: _finish,
                    child: const Text('Skip', style: TextStyle(color: AppColors.textDim, fontWeight: FontWeight.w800)),
                  ),
                ),
                Expanded(
                  child: PageView.builder(
                    controller: _page,
                    itemCount: _pages.length,
                    onPageChanged: (i) => setState(() => _index = i),
                    itemBuilder: (_, i) {
                      final (icon, title, body, colors) = _pages[i];
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 32),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (i == 0) const _TilesDemo() else _IconOrb(icon: icon, colors: colors),
                            const SizedBox(height: 40),
                            Text(title,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
                            const SizedBox(height: 14),
                            Text(body,
                                textAlign: TextAlign.center,
                                style: const TextStyle(fontSize: 16, height: 1.5, color: AppColors.textDim)),
                          ],
                        ),
                      );
                    },
                  ),
                ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    for (var i = 0; i < _pages.length; i++)
                      AnimatedContainer(
                        duration: const Duration(milliseconds: 250),
                        margin: const EdgeInsets.all(4),
                        width: i == _index ? 26 : 8,
                        height: 8,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(4),
                          color: i == _index ? AppColors.pink : Colors.white24,
                        ),
                      ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(28, 24, 28, 28),
                  child: PremiumButton(
                    label: last ? "Let's Play" : 'Next',
                    icon: last ? Icons.play_arrow_rounded : Icons.arrow_forward_rounded,
                    colors: const [AppColors.pink, AppColors.violet],
                    onTap: () {
                      if (last) {
                        _finish();
                      } else {
                        _page.nextPage(duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
                      }
                    },
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IconOrb extends StatelessWidget {
  const _IconOrb({required this.icon, required this.colors});
  final IconData icon;
  final List<Color> colors;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 170,
      height: 170,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
        boxShadow: [BoxShadow(color: colors.first.withValues(alpha: 0.5), blurRadius: 50)],
      ),
      child: Icon(icon, size: 80, color: Colors.white),
    );
  }
}

/// Tiny looping demo of tiles falling onto the judgment line.
class _TilesDemo extends StatefulWidget {
  const _TilesDemo();

  @override
  State<_TilesDemo> createState() => _TilesDemoState();
}

class _TilesDemoState extends State<_TilesDemo> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 200,
      height: 230,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.stroke),
        color: const Color(0x14FFFFFF),
      ),
      clipBehavior: Clip.antiAlias,
      child: CustomPaint(painter: _DemoPainter(_c)),
    );
  }
}

class _DemoPainter extends CustomPainter {
  _DemoPainter(this.a) : super(repaint: a);
  final Animation<double> a;

  @override
  void paint(Canvas canvas, Size size) {
    final laneW = size.width / 4;
    final rowH = size.height / 4;
    final judge = size.height * 0.8;
    final line = Paint()..color = Colors.white12;
    for (var i = 1; i < 4; i++) {
      canvas.drawRect(Rect.fromLTWH(i * laneW, 0, 1, size.height), line);
    }
    canvas.drawRect(Rect.fromLTWH(0, judge - 1.5, size.width, 3), Paint()..color = AppColors.pink.withValues(alpha: 0.7));
    const lanes = [1, 3, 0, 2, 1, 3, 2, 0];
    final row = a.value * 8;
    for (var i = 0; i < 12; i++) {
      final lane = lanes[i % lanes.length];
      final bottom = judge - (i - row) * rowH;
      final hit = i < row;
      final r = RRect.fromRectAndRadius(
          Rect.fromLTWH(lane * laneW + 3, bottom - rowH + 3, laneW - 6, rowH - 6), const Radius.circular(8));
      canvas.drawRRect(
          r,
          Paint()
            ..shader = LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: hit
                  ? [Colors.white10, Colors.white10]
                  : [const Color(0xFF9D4EDD), const Color(0xFF3C096C)],
            ).createShader(r.outerRect));
      if (hit && row - i < 0.4) {
        canvas.drawCircle(Offset(lane * laneW + laneW / 2, judge - rowH / 2), 10 + (row - i) * 60,
            Paint()
              ..style = PaintingStyle.stroke
              ..strokeWidth = 2
              ..color = AppColors.gold.withValues(alpha: math.max(0, 1 - (row - i) * 2.5)));
      }
    }
    // finger
    final cur = row.floor();
    final lane = lanes[cur % lanes.length];
    canvas.drawCircle(Offset(lane * laneW + laneW / 2, judge - rowH * 0.3), 9, Paint()..color = Colors.white70);
  }

  @override
  bool shouldRepaint(covariant _DemoPainter old) => false;
}
