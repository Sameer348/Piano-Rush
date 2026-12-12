import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app_services.dart';
import '../../core/game_theme.dart';
import '../../data/progress.dart';
import '../../data/settings.dart';
import '../widgets/common.dart';
import 'about_screen.dart';
import 'onboarding_screen.dart';
import 'themes_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final s = context.read<AppServices>();
    final st = context.watch<SettingsController>();
    void apply() => s.applyAudioSettings();

    return ScreenScaffold(
      title: 'Settings',
      child: MaxWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            const _Header('Sound'),
            GlassCard(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(
                children: [
                  _SwitchRow(
                    icon: st.muted ? Icons.volume_off_rounded : Icons.volume_up_rounded,
                    label: 'Mute all sound',
                    value: st.muted,
                    onChanged: (v) {
                      st.muted = v;
                      apply();
                      if (v) {
                        s.stopMenuMusic();
                      } else {
                        s.startMenuMusic();
                      }
                    },
                  ),
                  _SliderRow(
                    icon: Icons.piano_rounded,
                    label: 'Piano & effects',
                    value: st.pianoVolume,
                    onChanged: (v) {
                      st.pianoVolume = v;
                      apply();
                    },
                    onChangeEnd: (_) => s.audio.playChord(const [60, 64, 67]),
                  ),
                  _SliderRow(
                    icon: Icons.queue_music_rounded,
                    label: 'Music & rhythm',
                    value: st.musicVolume,
                    onChanged: (v) {
                      st.musicVolume = v;
                      apply();
                    },
                  ),
                  _SwitchRow(
                    icon: Icons.library_music_rounded,
                    label: 'Menu background music',
                    value: st.menuMusic,
                    onChanged: (v) {
                      st.menuMusic = v;
                      apply();
                      if (v) {
                        s.startMenuMusic();
                      } else {
                        s.stopMenuMusic();
                      }
                    },
                  ),
                ],
              ),
            ),
            const _Header('Gameplay'),
            GlassCard(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
              child: Column(
                children: [
                  _SwitchRow(
                    icon: Icons.vibration_rounded,
                    label: 'Haptic feedback',
                    value: st.haptics,
                    onChanged: (v) => st.haptics = v,
                  ),
                  _SwitchRow(
                    icon: Icons.auto_awesome_rounded,
                    label: 'Show Perfect / Great text',
                    value: st.showJudgment,
                    onChanged: (v) => st.showJudgment = v,
                  ),
                  const SizedBox(height: 8),
                  const Align(
                    alignment: Alignment.centerLeft,
                    child: Text('Default difficulty', style: TextStyle(fontWeight: FontWeight.w800, color: AppColors.textDim)),
                  ),
                  const SizedBox(height: 8),
                  DifficultySelector(value: st.difficulty, onChanged: (d) => st.difficulty = d),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            const _Header('More'),
            GlassCard(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Column(
                children: [
                  _LinkRow(
                      icon: Icons.palette_rounded,
                      label: 'Themes',
                      onTap: () => Navigator.of(context).push(fadeRoute(const ThemesScreen()))),
                  _LinkRow(
                      icon: Icons.school_rounded,
                      label: 'How to play',
                      onTap: () => Navigator.of(context).push(fadeRoute(const OnboardingScreen(replay: true)))),
                  _LinkRow(
                      icon: Icons.privacy_tip_rounded,
                      label: 'About & privacy',
                      onTap: () => Navigator.of(context).push(fadeRoute(const AboutScreen()))),
                  _LinkRow(
                    icon: Icons.delete_forever_rounded,
                    label: 'Reset all progress',
                    danger: true,
                    onTap: () => _confirmReset(context),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'All settings and scores are stored only on this device.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textFaint, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmReset(BuildContext context) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppColors.bg2,
        title: const Text('Reset progress?', style: TextStyle(fontWeight: FontWeight.w900)),
        content: const Text(
            'This deletes all scores, stars, achievements, challenge progress and unlocked themes on this device. It cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Reset', style: TextStyle(color: Color(0xFFFF4D6D), fontWeight: FontWeight.w900)),
          ),
        ],
      ),
    );
    if (ok != true || !context.mounted) return;
    final progress = context.read<ProgressController>();
    final st = context.read<SettingsController>();
    await progress.resetAll();
    if (GameTheme.byId(st.themeId).unlock != UnlockType.free) st.themeId = 'neon_purple';
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Progress reset.')));
    }
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
        child: Text(text.toUpperCase(),
            style: const TextStyle(letterSpacing: 2, fontWeight: FontWeight.w900, color: AppColors.textDim, fontSize: 12)),
      );
}

class _SwitchRow extends StatelessWidget {
  const _SwitchRow({required this.icon, required this.label, required this.value, required this.onChanged});
  final IconData icon;
  final String label;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: Colors.white70),
        const SizedBox(width: 12),
        Expanded(child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800))),
        Switch(
          value: value,
          onChanged: (v) {
            uiFeedback(context);
            onChanged(v);
          },
        ),
      ],
    );
  }
}

class _SliderRow extends StatelessWidget {
  const _SliderRow({required this.icon, required this.label, required this.value, required this.onChanged, this.onChangeEnd});
  final IconData icon;
  final String label;
  final double value;
  final ValueChanged<double> onChanged;
  final ValueChanged<double>? onChangeEnd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        children: [
          Icon(icon, color: Colors.white70),
          const SizedBox(width: 12),
          SizedBox(width: 110, child: Text(label, style: const TextStyle(fontWeight: FontWeight.w800))),
          Expanded(child: Slider(value: value, onChanged: onChanged, onChangeEnd: onChangeEnd)),
          SizedBox(
            width: 38,
            child: Text('${(value * 100).round()}',
                textAlign: TextAlign.right, style: const TextStyle(fontWeight: FontWeight.w800, color: AppColors.textDim)),
          ),
        ],
      ),
    );
  }
}

class _LinkRow extends StatelessWidget {
  const _LinkRow({required this.icon, required this.label, required this.onTap, this.danger = false});
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger ? const Color(0xFFFF4D6D) : Colors.white;
    return PressScale(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Icon(icon, color: color.withValues(alpha: 0.8)),
            const SizedBox(width: 12),
            Expanded(child: Text(label, style: TextStyle(fontWeight: FontWeight.w800, color: color))),
            Icon(Icons.chevron_right_rounded, color: color.withValues(alpha: 0.5)),
          ],
        ),
      ),
    );
  }
}
