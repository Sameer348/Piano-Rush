import 'package:flutter/material.dart';

import '../../core/game_theme.dart';
import '../widgets/artwork.dart';
import '../widgets/common.dart';

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  static const version = '1.0.0';

  @override
  Widget build(BuildContext context) {
    return ScreenScaffold(
      title: 'About',
      child: MaxWidth(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            Center(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(28),
                child: SizedBox(width: 100, height: 100, child: CustomPaint(painter: LogoPainter())),
              ),
            ),
            const SizedBox(height: 14),
            const Text('Bollywood Piano Rush',
                textAlign: TextAlign.center, style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900)),
            const Text('Version $version',
                textAlign: TextAlign.center, style: TextStyle(color: AppColors.textDim, fontWeight: FontWeight.w700)),
            const SizedBox(height: 18),
            const _Section(
              icon: Icons.piano_rounded,
              title: 'The game',
              body: 'A piano tiles rhythm game with an Indian heart. Tap the tiles in time to play raga-inspired '
                  'melodies accompanied by tabla, dhol and tanpura. Five modes, three difficulties, seven themes, '
                  'challenges and achievements.',
            ),
            const _Section(
              icon: Icons.shield_rounded,
              title: 'Privacy',
              color: Color(0xFF3DDC97),
              body: '• No advertisements of any kind.\n'
                  '• No analytics, tracking or crash-reporting SDKs.\n'
                  '• No account, login or sign-up.\n'
                  '• No internet permission — the app cannot send data anywhere.\n'
                  '• No location, contacts, microphone or camera access.\n'
                  '• Scores, settings and progress are stored only on this device and are removed when you '
                  'uninstall the app or use "Reset all progress".',
            ),
            const _Section(
              icon: Icons.music_note_rounded,
              title: 'Music',
              color: AppColors.pink,
              body: 'All 36 songs are original compositions created for this game, based on traditional Indian '
                  'raga scales (which are part of the public musical heritage). No film songs, lyrics or recordings '
                  'are used. Every sound — piano, tabla, dhol, tanpura — is synthesized by the game\'s own tools.\n\n'
                  'The library format supports adding properly licensed tracks with their beat maps in future updates.',
            ),
            const _Section(
              icon: Icons.text_fields_rounded,
              title: 'Credits',
              color: AppColors.blue,
              body: 'Font: Nunito by The Nunito Project Authors, licensed under the SIL Open Font License 1.1.\n'
                  'Audio engine: SoLoud (zlib/libpng licence) via flutter_soloud.\n'
                  'Built with Flutter.',
            ),
            const SizedBox(height: 6),
            Center(
              child: TextButton.icon(
                onPressed: () => showLicensePage(
                  context: context,
                  applicationName: 'Bollywood Piano Rush',
                  applicationVersion: version,
                ),
                icon: const Icon(Icons.description_rounded),
                label: const Text('Open-source licences', style: TextStyle(fontWeight: FontWeight.w800)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.icon, required this.title, required this.body, this.color = AppColors.gold});
  final IconData icon;
  final String title;
  final String body;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: GlassCard(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900)),
            ]),
            const SizedBox(height: 8),
            Text(body, style: const TextStyle(color: AppColors.textDim, height: 1.5)),
          ],
        ),
      ),
    );
  }
}
