# Bollywood Piano Rush

An offline, ad-free piano tiles rhythm game with an Indian heart, built with Flutter for Android, iPhone and iPad.

<p align="center">
  <img src="store/screenshots/iphone/01_gameplay.png" width="19%">
  <img src="store/screenshots/iphone/02_home.png" width="19%">
  <img src="store/screenshots/iphone/03_songs.png" width="19%">
  <img src="store/screenshots/iphone/05_song.png" width="19%">
  <img src="store/screenshots/iphone/06_result.png" width="19%">
</p>

- Android package: `com.bollywood.pianorush` · iOS bundle ID: `com.libaasmahal.pianorush` (Libaas Mahal team)
- Flutter 3.47 / Dart 3.13, Android 5.0+ (minSdk 21), iOS 15+ (iPhone and iPad, portrait)
- Privacy policy: <https://sameer348.github.io/Piano-Rush/privacy.html>
- No ads, no analytics, no accounts, **no Android permissions at all**

## Features

- **Gameplay:** four lanes, tiles scroll in time with the music. Tap each tile as it reaches the
  glowing line. Missing a tile or tapping an empty spot ends the run (except in Zen).
- **Judgment:** Perfect (±85 ms), Great (±170 ms), Good. Combo builds a ×1 to ×4 multiplier.
  Long notes are hold tiles that give a bonus. On Hard, chords become double tiles.
- **Modes:** Classic, Arcade (keeps speeding up), Zen (endless, no game over), Challenge
  (12 objectives that unlock one after another), and Bollywood (songs from the library).
- **Difficulties:** Easy (0.75× speed), Normal and Hard (1.3× plus double tiles).
- **Indian Songs library:** 36 original songs in 9 categories (Romantic, Old Classics, New,
  Sad, Party, Dance, Trending Hindi, Instrumental Piano, Classical Indian). You can filter,
  search by title, artist or raga, open a details page and play a preview. Every song shows
  its artwork, artist, difficulty, length, stars and high score.
- **Accompaniment:** tabla (keherwa, dadra, teentaal), dhol (bhangra), pop beats with bass,
  and a tanpura drone. All of it runs on the game's own clock, so it cannot drift from the tiles.
- **Progress, all stored on the device:** best scores per song, difficulty and mode, 0–3 stars,
  XP and levels, 16 achievements, 12 challenges, a history of the last 40 games, and themes you
  unlock by playing.
- **Themes:** Classic Black & White, Neon Purple, Electric Blue, Golden Piano, Red Fire,
  Ocean Blue and Pink Dream.
- **Settings:** mute, piano/effects volume, music/rhythm volume, menu music, haptics,
  judgment text, default difficulty, replay the tutorial, reset progress.
- **Screens:** Splash, Onboarding, Home, Game Modes, Challenges, Indian Songs, Song Details,
  Gameplay, Pause, Results / Game Over, High Scores, Themes, Settings, Achievements and About.

## Store listing

Everything needed for submission lives in `store/`:

| What | Where |
|---|---|
| App Store text: name, subtitle, description, keywords, categories, age rating, privacy answers, review notes | [`store/APP_STORE_LISTING.md`](store/APP_STORE_LISTING.md) |
| Google Play text, data safety and content rating | [`store/PLAY_STORE_LISTING.md`](store/PLAY_STORE_LISTING.md) |
| iPhone 6.9" screenshots (1320 × 2868) | `store/screenshots/iphone/` |
| iPad 13" screenshots (2064 × 2752) | `store/screenshots/ipad/` |
| App icon 1024 (no alpha) / Play icon 512 | `store/app_icon_1024.png`, `store/play_icon_512.png` |
| Play feature graphic 1024 × 500 | `store/feature_graphic_1024x500.png` |
| Privacy policy (GitHub Pages from `/docs`) | <https://sameer348.github.io/Piano-Rush/privacy.html> |
| Support page | <https://sameer348.github.io/Piano-Rush/> |

Categories: **Games → Music** (primary) and **Games → Arcade** (secondary). Age rating **4+**. App Privacy: **Data Not Collected**.

### iOS build

```bash
flutter build ipa --release
```

The iOS project already has the 1024 icon without alpha, a dark launch screen, portrait-only orientation, `ITSAppUsesNonExemptEncryption = NO` and `PrivacyInfo.xcprivacy` (no tracking, no collected data, UserDefaults reason `CA92.1`). Set your own signing team in Xcode under Runner → Signing & Capabilities before archiving.

### Regenerating store images

```bash
flutter test tool/screenshots_test.dart   # all iPhone + iPad screenshots
python3 tool/make_ios_assets.py           # iOS icons + launch image
python3 tool/make_feature_graphic.py      # Play feature graphic
```

## Music and copyright

The game ships **no film songs, lyrics or recordings**. Every melody was composed for this game by
`tool/gen_songs.py`. It builds tunes from traditional raga scales (Yaman, Bhairav, Malkauns and
others, which belong to the public musical heritage) in a filmi mukhda/antara structure. Song
titles are original. Every sound, from piano and tabla to dhol, tanpura and effects, is synthesized
by `tool/gen_audio.py`.

### Adding licensed songs

The library is data-driven (`assets/songs/library.json`). To add a track you have a licence for:

1. Add an entry with `id`, `title`, `artist`, `category`, `bpm`, `meter` (8 or 6),
   `backing` (`keherwa`, `dadra`, `teentaal`, `dhol`, `pop` or `none`), `drone`, `difficulty`,
   `durationSec`, `license` (the licence text), `art` colours/motif and `roots` (bass root per bar).
2. Add `notes`: a list of `[unit, durationUnits, [midiNotes…]]` (1 unit is an eighth note). The
   rows must be contiguous, so each note starts where the previous one ends.
3. Optional: `audio` can point to a licensed backing recording asset for a future player hook.

`flutter test` checks that every beat map is contiguous and in range.

## Project structure

```
lib/
  main.dart                 app entry, providers, lifecycle
  app_services.dart         settings, progress, audio, song library, menu music
  core/                     constants (modes, difficulties, judgments), themes
  data/                     song model + library, challenges, settings, progress (local storage)
  audio/                    SoLoud audio engine, backing-track sequencer, menu music
  game/                     controller (rules, timing, scoring), tile sources, painter, effects
  ui/widgets/               glass cards, premium buttons, animated backdrop, artwork
  ui/screens/               every screen listed above
assets/
  songs/library.json        36 original beat maps
  audio/                    generated piano (C3–C6), tabla/dhol, bass, tanpura, effects
  fonts/                    Nunito (SIL OFL 1.1)
tool/
  gen_audio.py              synthesizes all audio
  gen_songs.py              composes the song library
  render_icon_test.dart     renders the launcher icon from the in-app logo painter
  make_icons.py             writes Android mipmaps + splash bitmaps
test/                       game logic, progress, and screen navigation tests
store/play_icon_512.png     Play Store icon
```

## Build commands

```bash
flutter pub get
flutter analyze
flutter test
```

Debug APK (for a quick install on a phone):

```bash
flutter build apk --debug
```

Release APK:

```bash
flutter build apk --release
```

Smaller per-device APKs:

```bash
flutter build apk --release --split-per-abi
```

App bundle for Google Play:

```bash
flutter build appbundle --release
```

Outputs are written to `build/app/outputs/flutter-apk/` and `build/app/outputs/bundle/release/`.

### Release signing (required for Play Store)

Without `android/key.properties`, release builds are signed with the **debug key**. That is fine
for testing but Play will reject it. To sign properly:

```bash
keytool -genkey -v -keystore ~/upload-keystore.jks -keyalg RSA -keysize 2048 -validity 10000 -alias upload
```

Then create `android/key.properties` (it is git-ignored):

```
storePassword=<your password>
keyPassword=<your password>
keyAlias=upload
storeFile=/Users/<you>/upload-keystore.jks
```

### Regenerating assets

```bash
python3 tool/gen_audio.py
python3 tool/gen_songs.py
flutter test tool/render_icon_test.dart && python3 tool/make_icons.py
```

## Privacy verification checklist

| Check | How it was verified | Result |
|---|---|---|
| No ad SDKs (AdMob, Unity Ads, AppLovin, Meta AN) | `flutter pub deps`, and the release APK's classes were searched for ad/analytics package names | None |
| No analytics, Firebase, Crashlytics | same | None |
| No Android permissions | `aapt2 dump permissions` on the release APK | none declared |
| No INTERNET permission | main manifest removes it with `tools:node="remove"`; checked in the merged release manifest | absent (debug builds keep it only for Flutter hot reload) |
| No network calls | the app never calls `loadUrl`/`http`. Without INTERNET permission Android blocks any socket | offline-only |
| No accounts, login or personal data | no such UI or code; the only stored data is scores and settings in SharedPreferences | local only |
| No cloud backup of data | `allowBackup="false"` and data-extraction rules exclude everything | stays on device |
| Works offline | every song, sound, font and image is bundled; nothing is downloaded | yes |

Note: `flutter_soloud` lists the `http` package as a dependency for its optional `loadUrl` feature.
The game never uses it, and the app has no INTERNET permission, so it cannot connect anyway.
