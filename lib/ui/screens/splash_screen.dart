import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_services.dart';
import '../../core/game_theme.dart';
import '../widgets/artwork.dart';
import '../widgets/common.dart';
import 'home_screen.dart';
import 'onboarding_screen.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> with SingleTickerProviderStateMixin {
  late final AnimationController _c =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 1400))..forward();
  String? _error;

  @override
  void initState() {
    super.initState();
    _boot();
  }

  Future<void> _boot() async {
    final s = context.read<AppServices>();
    final minTime = Future<void>.delayed(const Duration(milliseconds: 1700));
    try {
      await s.warmUp();
    } catch (e) {
      setState(() => _error = 'Could not load game data: $e');
      return;
    }
    await minTime;
    if (!mounted) return;
    final next = s.settings.onboardingDone ? const HomeScreen() : const OnboardingScreen();
    if (s.settings.onboardingDone) s.startMenuMusic();
    unawaited(Navigator.of(context).pushReplacement(fadeRoute(next)));
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final logo = CurvedAnimation(parent: _c, curve: Curves.elasticOut);
    final text = CurvedAnimation(parent: _c, curve: const Interval(0.35, 1, curve: Curves.easeOut));
    return Scaffold(
      body: AnimatedBackdrop(
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: logo,
                child: Container(
                  width: 150,
                  height: 150,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(38),
                    boxShadow: [BoxShadow(color: AppColors.violet.withValues(alpha: 0.6), blurRadius: 40)],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(38),
                    child: CustomPaint(painter: LogoPainter()),
                  ),
                ),
              ),
              const SizedBox(height: 28),
              FadeTransition(
                opacity: text,
                child: Column(
                  children: [
                    ShaderMask(
                      shaderCallback: (r) => const LinearGradient(
                        colors: [Color(0xFFFFD166), Color(0xFFF72585), Color(0xFF4CC9F0)],
                      ).createShader(r),
                      child: const Text('BOLLYWOOD',
                          style: TextStyle(fontSize: 34, fontWeight: FontWeight.w900, letterSpacing: 6, color: Colors.white)),
                    ),
                    const Text('PIANO RUSH',
                        style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, letterSpacing: 10, color: Colors.white)),
                    const SizedBox(height: 36),
                    if (_error == null)
                      const SizedBox(
                        width: 160,
                        child: LinearProgressIndicator(
                          minHeight: 4,
                          borderRadius: BorderRadius.all(Radius.circular(4)),
                          backgroundColor: Color(0x22FFFFFF),
                          color: AppColors.pink,
                        ),
                      )
                    else
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(_error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.redAccent)),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
