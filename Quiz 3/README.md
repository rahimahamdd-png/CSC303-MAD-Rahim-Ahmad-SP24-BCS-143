# Quiz 3 — Color Water Sort Puzzle Game

**Student:** Rahim Ahmad
**Roll Number:** SP24-BCS-143
**Class:** BSCS Semester 6th, Section A
**University:** COMSATS University Vehari Campus
**Subject:** CSC303 — Mobile Application Development
**GitHub folder name:** `Quiz 3`

A complete, offline Flutter puzzle game. Sort the coloured water so that
every glass tube contains only one colour.

## Features (mapped to requirements)

| Requirement | Implementation |
|---|---|
| Home screen | Play (continues current level), Level Selection, Achievements, How to Play, Settings, Exit with confirmation dialog |
| Level selection | 12 levels in a grid; locked levels show a lock, completed levels are green with 1–3 stars |
| Settings | Music (real looping background music), Sound Effects (real tap/pour/win sounds) and Vibration toggles, saved with SharedPreferences; music stops/starts immediately when toggled |
| Audio | Bundled generated WAV files in `assets/audio/` (`click`, `pour`, `invalid`, `powerup`, `win`, 12-second looping `music`) played with the `audioplayers` package; all audio calls are error-guarded so they can never crash the game |
| How to Play | Illustrated instruction cards |
| Achievements | Total stars, completed levels, unlocked level and 6 achievement badges |
| Glass tubes | Transparent tubes with glass shine, rounded bottoms and coloured liquid layers (red, blue, green, yellow, purple, orange, pink) |
| Pouring rules | Tap source tube (it lifts/highlights with animation), tap destination; only the top continuous same-colour group pours, and only as much as fits |
| Valid moves only | Pour allowed into an empty tube or onto the same top colour with capacity check; invalid moves are rejected with a message, snackbar and vibration |
| Deselect | Tap the selected tube again to deselect |
| Win detection | Completed tube shows a check mark; puzzle win shows a dialog with stars, moves, best score, Replay / Next Level / Home |
| Animation | Selected tube lifts with `AnimatedContainer`; pouring tube tilts before the liquid moves |
| Levels | 12 generated **solvable** levels (3 → 7 colours, always 2 empty tubes); finishing a level unlocks the next; replay supported |
| Controls | Undo, Restart, Hint, Add Tube (once per level), Pause/Resume, Home — all functional |
| Move counter & stars | Moves counted; 3/2/1 stars awarded by moves vs par |
| Persistence | SharedPreferences: current level, unlocked level, completed levels, best moves, stars and settings |
| Offline | No internet needed; audio is bundled in `assets/audio/` |

### How levels are guaranteed solvable
Each level starts from the solved state and applies random single-layer
"scramble" moves whose exact reverse is always a legal pour (the source keeps
the same colour on top and the destination top is different or empty).
Reversing the scramble sequence therefore always solves the puzzle.

## How to Play
1. Tap a tube to select it — it lifts up.
2. Tap another tube to pour the top colour group into it.
3. You may pour into an empty tube or onto the same colour if there is space.
4. Sort every colour into its own tube in as few moves as possible.

## How to Run
The `android/` platform folder is included (app label: **Color Water Sort**),
so no project generation step is needed:
```bash
cd "Quiz 3"
flutter pub get
flutter run          # with an Android phone/emulator connected
```
To verify: `flutter analyze` (no errors) and `flutter test` (golden
screenshot captures, see below).

## Project Structure
```
Quiz 3/
├── android/             # Android platform project (label: Color Water Sort)
├── assets/audio/        # click/pour/invalid/powerup/win/music WAV files
├── lib/
│   └── main.dart        # complete game (screens, logic, audio, persistence)
├── screenshots/         # real captures (see note below)
├── test/
│   └── capture_test.dart  # golden tests that produce the screenshots
├── pubspec.yaml
└── README.md
```

## Screenshots
The images in `screenshots/` are **real captures** of the running app
(390×844 @2x), produced by the golden tests in `test/capture_test.dart`
with seeded progress (11 stars, levels 1–4 completed): home, levels,
gameplay (with a real Hint shown), settings, achievements, level complete
(level 1 actually solved move-by-move in the test), how to play and pause.
Regenerate them any time with `flutter test --update-goldens`.

## Viva Points
- State management: `StatefulWidget` + `setState`; navigation with `Navigator.push`.
- Persistence: `shared_preferences` key-value storage for progress/settings.
- Game logic: tubes are `List<List<int>>` (colour indices, bottom → top);
  pour amount = min(top same-colour group, free space in destination).
- Undo uses a history stack of tube snapshots.
- Animation: `AnimatedContainer` with `Matrix4` translate/rotate transforms.
- Sound/haptics: `audioplayers` — a small pool of `AudioPlayer`s for effects plus one looping player for music (`GameAudio` class, try/catch guarded) — plus `HapticFeedback`.

## Honest Limitations
- The music/effects are simple generated sine-tone WAV files (not studio
  recordings); the 12-second music loop restarts from the beginning when
  the app is resumed from the background.
- Screenshots are real app captures from golden tests (seeded progress),
  not photos of a physical phone.
- The tilt animation is a simple rotation of the source tube; there is no
  liquid-stream particle effect.
