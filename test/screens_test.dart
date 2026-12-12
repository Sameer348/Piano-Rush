import 'package:bollywood_piano_rush/app_services.dart';
import 'package:bollywood_piano_rush/audio/audio_engine.dart';
import 'package:bollywood_piano_rush/audio/menu_music.dart';
import 'package:bollywood_piano_rush/data/progress.dart';
import 'package:bollywood_piano_rush/data/settings.dart';
import 'package:bollywood_piano_rush/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppServices> services(Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues({'menuMusic': false, ...prefs});
  final p = await SharedPreferences.getInstance();
  final audio = AudioEngine(enabled: false);
  return AppServices(
    settings: SettingsController(p),
    progress: ProgressController(p),
    audio: audio,
    menuMusic: MenuMusic(audio),
  );
}

Future<void> settle(WidgetTester t, [int ms = 600]) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> back(WidgetTester t) async {
  await t.tap(find.byTooltip('Back').first);
  await settle(t);
}

void main() {
  setUpAll(() async {
    // use the real font so layout widths match the device
    final loader = FontLoader('Nunito');
    for (final w in ['SemiBold', 'Bold', 'ExtraBold', 'Black']) {
      loader.addFont(rootBundle.load('assets/fonts/Nunito-$w.ttf'));
    }
    await loader.load();
  });

  testWidgets('first launch shows splash then onboarding, then home', (t) async {
    await t.binding.setSurfaceSize(const Size(400, 860));
    final s = await services({});
    await t.pumpWidget(PianoRushApp(services: s));
    expect(find.text('PIANO RUSH'), findsOneWidget);
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await settle(t, 2500);
    expect(find.text('Tap the Tiles'), findsOneWidget);
    await t.tap(find.text('Next'));
    await settle(t);
    expect(find.text('Play Indian Melodies'), findsOneWidget);
    await t.tap(find.text('Next'));
    await settle(t);
    await t.tap(find.text("Let's Play"));
    await settle(t);
    expect(find.text('PLAY'), findsOneWidget);
    expect(s.settings.onboardingDone, isTrue);
  });

  for (final size in const [Size(400, 860), Size(320, 568), Size(800, 1280)]) {
    testWidgets('every menu screen opens and returns at $size', (t) async {
      await t.binding.setSurfaceSize(size);
      final s = await services({'onboardingDone': true});
      await t.runAsync(s.warmUp);
      await t.pumpWidget(PianoRushApp(services: s));
      await settle(t, 2500);
      expect(find.text('PLAY'), findsOneWidget);

      // Game modes
      await t.tap(find.text('PLAY'));
      await settle(t);
      expect(find.text('Game Modes'), findsOneWidget);
      expect(find.text('Classic'), findsWidgets);
    await t.tap(find.text('Hard'));
      await settle(t, 300);
      expect(s.settings.difficulty.name, 'hard');
      await t.scrollUntilVisible(find.text('Challenge'), 150,
        scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first);
    await settle(t, 300);
    await t.tap(find.text('Challenge'));
      await settle(t);
      expect(find.text('Challenges'), findsOneWidget);
      expect(find.text('1. Warm Up'), findsOneWidget);
      await back(t);
      await back(t);

      // Songs library, filter, search and details
      await t.tap(find.text('Indian Songs'));
      await settle(t);
      expect(find.text('Gulabi Khat'), findsOneWidget);
      await t.ensureVisible(find.text('Old Classics').first);
      await settle(t, 300);
      await t.tap(find.text('Old Classics').first);
      await settle(t, 300);
      expect(find.text('Purani Haveli'), findsOneWidget);
      expect(find.text('Gulabi Khat'), findsNothing);
      await t.drag(find.text('Old Classics').first, const Offset(600, 0));
      await settle(t, 400);
      await t.tap(find.text('All'));
      await settle(t, 300);
      await t.enterText(find.byType(TextField), 'malkauns');
      await settle(t, 300);
      expect(find.text('Raat Ka Malkauns'), findsOneWidget);
      await t.tap(find.text('Raat Ka Malkauns'));
      await settle(t);
      expect(find.text('Song Details'), findsOneWidget);
      expect(find.text('Raga Malkauns'), findsOneWidget);
      await t.dragUntilVisible(find.text('Listen to Preview'), find.text('Raga Malkauns'), const Offset(0, -200));
      await settle(t, 300);
      await t.tap(find.text('Listen to Preview'));
      await settle(t, 300);
      expect(find.text('Stop Preview'), findsOneWidget);
      await t.tap(find.text('Stop Preview'));
      await settle(t, 300);
      await back(t);
      await back(t);

      // Grid buttons
      for (final (label, title) in [('Scores', 'High Scores'), ('Awards', 'Achievements'), ('Themes', 'Themes')]) {
        await t.ensureVisible(find.text(label));
        await settle(t, 300);
        await t.tap(find.text(label));
        await settle(t);
        expect(find.text(title), findsWidgets, reason: label);
        await back(t);
      }

      await t.ensureVisible(find.byTooltip('Settings'));
      await settle(t, 300);
      await t.tap(find.byTooltip('Settings'));
      await settle(t);
      expect(find.text('Mute all sound'), findsOneWidget);
      await t.tap(find.byType(Switch).at(0)); // mute
      await settle(t, 200);
      expect(s.settings.muted, isTrue);
      await back(t);

      await t.tap(find.byTooltip('About'));
      await settle(t);
      expect(find.text('Privacy'), findsOneWidget);
      await back(t);
      expect(find.text('PLAY'), findsOneWidget);
    });
  }

  testWidgets('gameplay opens, pauses and quits', (t) async {
    await t.binding.setSurfaceSize(const Size(400, 860));
    final s = await services({'onboardingDone': true});
    await t.runAsync(s.warmUp);
    await t.pumpWidget(PianoRushApp(services: s));
    await settle(t, 2500);
    await t.tap(find.text('PLAY'));
    await settle(t);
    await t.tap(find.text('Classic'));
    await settle(t);
    expect(find.text('Tap START to begin'), findsOneWidget);
    expect(s.inGame, isTrue);
    await t.tap(find.bySemanticsLabel('Pause'));
    await settle(t, 300);
    expect(find.text('Paused'), findsOneWidget);
    await t.tap(find.text('Resume'));
    await settle(t, 300);
    expect(find.text('Paused'), findsNothing);
    await t.tap(find.bySemanticsLabel('Pause'));
    await settle(t, 300);
    await t.tap(find.text('Quit to Menu'));
    await settle(t);
    expect(find.text('Game Modes'), findsOneWidget);
    expect(s.inGame, isFalse);
  });
}
