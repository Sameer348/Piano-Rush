// Renders App Store screenshots of the real app screens, with a caption frame.
// Run:  flutter test tool/screenshots_test.dart
// Output: store/screenshots/iphone (1320x2868, 6.9")  store/screenshots/ipad (2064x2752, 13")
import 'dart:io';
import 'dart:ui' as ui;

import 'package:bollywood_piano_rush/app_services.dart';
import 'package:bollywood_piano_rush/audio/audio_engine.dart';
import 'package:bollywood_piano_rush/audio/menu_music.dart';
import 'package:bollywood_piano_rush/core/constants.dart';
import 'package:bollywood_piano_rush/core/game_theme.dart';
import 'package:bollywood_piano_rush/data/progress.dart';
import 'package:bollywood_piano_rush/data/settings.dart';
import 'package:bollywood_piano_rush/game/game_controller.dart';
import 'package:bollywood_piano_rush/game/game_painter.dart';
import 'package:bollywood_piano_rush/game/game_result.dart';
import 'package:bollywood_piano_rush/game/tile_source.dart';
import 'package:bollywood_piano_rush/ui/screens/achievements_screen.dart';
import 'package:bollywood_piano_rush/ui/screens/gameplay_screen.dart';
import 'package:bollywood_piano_rush/ui/screens/home_screen.dart';
import 'package:bollywood_piano_rush/ui/screens/mode_select_screen.dart';
import 'package:bollywood_piano_rush/ui/screens/result_screen.dart';
import 'package:bollywood_piano_rush/ui/screens/song_details_screen.dart';
import 'package:bollywood_piano_rush/ui/screens/song_library_screen.dart';
import 'package:bollywood_piano_rush/ui/screens/themes_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Device {
  const Device(this.dir, this.physical, this.dpr, this.screen, this.safeTop, this.safeBottom, this.radius,
      this.captionSize, this.statusBar);
  final String dir;
  final Size physical;
  final double dpr;
  final Size screen; // logical size of the app screen shown in the frame
  final double safeTop, safeBottom, radius, captionSize;
  final bool statusBar;
  Size get logical => physical / dpr;
}

const iphone = Device('iphone', Size(1320, 2868), 3, Size(390, 844), 54, 34, 46, 34, true);
const ipad = Device('ipad', Size(2064, 2752), 2, Size(820, 1180), 24, 20, 30, 52, false);

class Shot {
  const Shot(this.file, this.title, this.subtitle);
  final String file, title, subtitle;
}

/// Taps every tile exactly when it reaches the judgment line.
void autoPlay(GameController c, {bool Function(GameController)? stop}) {
  const dt = 1 / 120;
  var t = 0.0;
  var p = 1;
  while (t < 400 && c.state != GameState.finished) {
    if (stop != null && stop(c)) break;
    hitDue(c, p++);
    c.update(dt);
    t += dt;
  }
  if (c.state != GameState.finished) c.quitAndRecord();
  for (var i = 0; i < 240; i++) {
    c.update(dt);
  }
}

void hitDue(GameController c, int pointer) {
  final pending = c.tiles.where((x) => x.state == TileState.pending).toList()
    ..sort((a, b) => a.start.compareTo(b.start));
  if (pending.isEmpty) return;
  final first = pending.first;
  if (c.state == GameState.ready || first.start <= c.currentRow + 0.0001) {
    for (final tile in pending.where((x) => x.start == first.start)) {
      final r = c.tileRect(tile);
      c.pointerDown(pointer, Offset(r.center.dx, r.bottom - 5));
      c.pointerUp(pointer);
    }
  }
}

Future<AppServices> seededServices(WidgetTester t) async {
  // ignore: invalid_use_of_visible_for_testing_member
  SharedPreferences.setMockInitialValues({'menuMusic': false, 'onboardingDone': true});
  final prefs = await SharedPreferences.getInstance();
  final audio = AudioEngine(enabled: false);
  final s = AppServices(
    settings: SettingsController(prefs),
    progress: ProgressController(prefs),
    audio: audio,
    menuMusic: MenuMusic(audio),
  );
  await t.runAsync(s.warmUp);
  // Play real games so the screens show genuine progress.
  GameResult play(GameConfig cfg, {bool Function(GameController)? stop}) {
    final out = <GameResult>[];
    final c = GameController(
      config: cfg,
      audio: audio,
      theme: GameTheme.byId('neon_purple'),
      library: s.library.songs,
      haptics: false,
      showJudgment: false,
      onFinished: out.add,
      seed: 7,
    )..setSize(const Size(400, 800));
    autoPlay(c, stop: stop);
    s.progress.recordGame(out.single);
    return out.single;
  }

  final ids = ['gulabi_khat', 'nachle_saari_raat', 'bhor_ka_raag', 'raat_ka_malkauns', 'neon_dil'];
  for (final id in ids) {
    play(GameConfig(mode: GameMode.bollywood, difficulty: Difficulty.normal, song: s.library.byId(id)));
  }
  for (final song in s.library.songs.take(14)) {
    play(GameConfig(mode: GameMode.bollywood, difficulty: Difficulty.easy, song: song));
  }
  play(const GameConfig(mode: GameMode.arcade, difficulty: Difficulty.normal), stop: (c) => c.tilesHit >= 160);
  play(const GameConfig(mode: GameMode.classic, difficulty: Difficulty.normal), stop: (c) => c.tilesHit >= 120);
  play(const GameConfig(mode: GameMode.zen, difficulty: Difficulty.easy), stop: (c) => c.tilesHit >= 90);
  return s;
}

Widget frame(Device d, Shot shot, AppServices s, Widget screen, GlobalKey key) {
  final l = d.logical;
  final top = d.captionSize * 4.6;
  final avail = l.height - top - d.captionSize * 0.9;
  final scale = (avail / d.screen.height).clamp(0.0, (l.width - 60) / d.screen.width);
  final w = d.screen.width * scale, h = d.screen.height * scale;
  return RepaintBoundary(
    key: key,
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Container(
        width: l.width,
        height: l.height,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF7B2FF7), Color(0xFF3A0E7A), Color(0xFF12061F)],
            stops: [0, 0.45, 1],
          ),
        ),
        child: Stack(children: [
          Positioned(
            left: -l.width * 0.3,
            top: l.height * 0.45,
            child: Container(
              width: l.width * 0.9,
              height: l.width * 0.9,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(colors: [const Color(0xFFFF2E93).withValues(alpha: 0.35), Colors.transparent]),
              ),
            ),
          ),
          Positioned(
            left: 24,
            right: 24,
            top: d.captionSize * 1.3,
            child: Column(children: [
              Text(shot.title,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: 'Nunito',
                      fontWeight: FontWeight.w900,
                      fontSize: d.captionSize,
                      height: 1.1,
                      color: Colors.white)),
              SizedBox(height: d.captionSize * 0.3),
              Text(shot.subtitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      fontFamily: 'Nunito',
                      fontWeight: FontWeight.w700,
                      fontSize: d.captionSize * 0.5,
                      color: const Color(0xFFFFD166))),
            ]),
          ),
          Positioned(
            left: (l.width - w) / 2,
            top: top,
            width: w,
            height: h,
            child: Container(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(d.radius * scale + 6),
                border: Border.all(color: Colors.white.withValues(alpha: 0.85), width: 5),
                boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.55), blurRadius: 40, offset: const Offset(0, 18))],
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(d.radius * scale),
                child: FittedBox(
                  child: SizedBox(
                    width: d.screen.width,
                    height: d.screen.height,
                    child: MediaQuery(
                      data: MediaQueryData(
                        size: d.screen,
                        devicePixelRatio: d.dpr,
                        padding: EdgeInsets.only(top: d.safeTop, bottom: d.safeBottom),
                        viewPadding: EdgeInsets.only(top: d.safeTop, bottom: d.safeBottom),
                      ),
                      child: Stack(children: [
                        Positioned.fill(
                          child: MultiProvider(
                            providers: [
                              Provider<AppServices>.value(value: s),
                              ChangeNotifierProvider<SettingsController>.value(value: s.settings),
                              ChangeNotifierProvider<ProgressController>.value(value: s.progress),
                            ],
                            child: MaterialApp(
                              debugShowCheckedModeBanner: false,
                              theme: buildAppTheme(),
                              home: screen,
                            ),
                          ),
                        ),
                        if (d.statusBar) const _StatusBar(),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ]),
      ),
    ),
  );
}

class _StatusBar extends StatelessWidget {
  const _StatusBar();
  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 0,
      right: 0,
      top: 14,
      height: 30,
      child: IgnorePointer(
        child: Row(children: [
          const SizedBox(width: 44),
          const Text('9:41',
              style: TextStyle(fontFamily: 'Nunito', fontWeight: FontWeight.w800, fontSize: 16, color: Colors.white)),
          const Spacer(),
          Container(
            width: 120,
            height: 34,
            decoration: BoxDecoration(color: Colors.black, borderRadius: BorderRadius.circular(20)),
          ),
          const Spacer(),
          const Icon(Icons.signal_cellular_alt_rounded, size: 17, color: Colors.white),
          const SizedBox(width: 5),
          const Icon(Icons.wifi_rounded, size: 17, color: Colors.white),
          const SizedBox(width: 5),
          const Icon(Icons.battery_full_rounded, size: 19, color: Colors.white),
          const SizedBox(width: 30),
        ]),
      ),
    );
  }
}

Future<void> settle(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> capture(WidgetTester t, GlobalKey key, Device d, String file) async {
  await t.runAsync(() async {
    final boundary = key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await boundary.toImage(pixelRatio: d.dpr);
    final bytes = await img.toByteData(format: ui.ImageByteFormat.png);
    final out = File('store/screenshots/${d.dir}/$file.png')..createSync(recursive: true);
    out.writeAsBytesSync(bytes!.buffer.asUint8List());
    expect(img.width, d.physical.width.round());
    expect(img.height, d.physical.height.round());
  });
}

void main() {
  setUpAll(() async {
    final nunito = FontLoader('Nunito');
    for (final w in ['SemiBold', 'Bold', 'ExtraBold', 'Black']) {
      nunito.addFont(rootBundle.load('assets/fonts/Nunito-$w.ttf'));
    }
    await nunito.load();
    final flutterRoot = File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.parent.path;
    final icons = FontLoader('MaterialIcons')
      ..addFont(File('$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf')
          .readAsBytes()
          .then((b) => ByteData.view(b.buffer)));
    await icons.load();
  });

  for (final d in [iphone, ipad]) {
    testWidgets('screenshots ${d.dir}', (t) async {
      t.view.physicalSize = d.physical;
      t.view.devicePixelRatio = d.dpr;
      addTearDown(t.view.reset);
      final s = await seededServices(t);
      final song = s.library.byId('raat_ka_malkauns')!;
      final key = GlobalKey();

      Future<void> shot(Shot sh, Widget screen, {int ms = 1800, Future<void> Function()? then}) async {
        await t.pumpWidget(frame(d, sh, s, screen, key));
        await settle(t, ms);
        if (then != null) await then();
        await capture(t, key, d, sh.file);
        await t.pumpWidget(const SizedBox());
        await settle(t, 300);
      }

      // 1. Gameplay, mid-song with a running combo
      await shot(
        const Shot('01_gameplay', 'Tap to the Rhythm', 'Piano tiles set to Indian melodies'),
        GameplayScreen(
            config: GameConfig(mode: GameMode.bollywood, difficulty: Difficulty.normal, song: s.library.byId('nachle_saari_raat'))),
        ms: 400,
        then: () async {
          final painter = t
              .widgetList<CustomPaint>(find.byType(CustomPaint))
              .map((w) => w.painter)
              .whereType<GamePainter>()
              .first;
          final c = painter.c;
          var p = 1;
          for (var i = 0; i < 60 * 20; i++) {
            final onScreen = c.tiles.where((x) {
              final r = c.tileRect(x);
              return r.bottom > 0 && r.top < 700;
            }).toList();
            final pendingShown = onScreen.where((x) => x.state == TileState.pending).length;
            final calm = onScreen.every((x) => x.length <= 1);
            if (c.combo >= 30 && pendingShown >= 3 && calm && c.state == GameState.playing) break;
            hitDue(c, p++);
            await t.pump(const Duration(milliseconds: 16));
          }
          await t.pump(const Duration(milliseconds: 16));
        },
      );
      await shot(const Shot('02_home', 'Bollywood Piano Rush', 'Free · Offline · No Ads'), const HomeScreen());
      await shot(const Shot('03_songs', '36 Original Songs', 'Romantic, Dance, Party, Classical & more'),
          const SongLibraryScreen());
      await shot(const Shot('04_modes', '5 Ways to Play', 'Classic · Arcade · Zen · Challenge · Bollywood'),
          const ModeSelectScreen());
      await shot(const Shot('05_song', 'Inspired by Ragas', 'Every song is an original composition'),
          SongDetailsScreen(song: song));

      // Result of a real perfect run
      final out = <GameResult>[];
      final c = GameController(
        config: GameConfig(mode: GameMode.bollywood, difficulty: Difficulty.hard, song: song),
        audio: s.audio,
        theme: GameTheme.byId('neon_purple'),
        library: s.library.songs,
        haptics: false,
        showJudgment: false,
        onFinished: out.add,
        seed: 3,
      )..setSize(const Size(400, 800));
      autoPlay(c);
      final outcome = s.progress.recordGame(out.single);
      await shot(const Shot('06_result', 'Chase 3 Stars', 'Perfect hits, combos & multipliers'),
          ResultScreen(result: out.single, outcome: outcome),
          ms: 2600);
      await shot(const Shot('07_themes', '7 Glowing Themes', 'Unlock them as you play'), const ThemesScreen());
      await shot(const Shot('08_awards', 'Earn Achievements', 'Your progress stays on your device'),
          const AchievementsScreen());
    });
  }
}
