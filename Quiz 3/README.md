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
| Settings | Music (preference only — no music file bundled), Sound Effects (system click) and Vibration toggles, saved with SharedPreferences |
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
| Offline | No internet, no external assets |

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
```bash
cd "Quiz 3"
flutter create .        # only if android/ios platform folders are missing
flutter pub get
flutter run
```
> Note: this submission contains `lib/main.dart` and `pubspec.yaml`. If the
> platform folders (android/, ios/, etc.) are not present, run
> `flutter create .` once inside the `Quiz 3` folder — back up `lib/`
> and `pubspec.yaml` first, because it overwrites `lib/main.dart`,
> then restore the backed-up files.

## Project Structure
```
Quiz 3/
├── lib/
│   └── main.dart        # complete game (screens, logic, persistence)
├── screenshots/         # preview images (see note below)
├── pubspec.yaml
└── README.md
```

## Screenshots
The images in `screenshots/` are **preview mockups** showing the intended
screens (home, levels, gameplay, settings, achievements, win). Replace them
with real device screenshots after running the app:
`flutter run`, then capture each screen on the phone/emulator.

## Viva Points
- State management: `StatefulWidget` + `setState`; navigation with `Navigator.push`.
- Persistence: `shared_preferences` key-value storage for progress/settings.
- Game logic: tubes are `List<List<int>>` (colour indices, bottom → top);
  pour amount = min(top same-colour group, free space in destination).
- Undo uses a history stack of tube snapshots.
- Animation: `AnimatedContainer` with `Matrix4` translate/rotate transforms.
- Sound/haptics: `SystemSound.play` + `HapticFeedback` (no audio assets).

## Honest Limitations
- Music toggle saves the preference; background music itself is not played
  because no audio asset is bundled (sound effects use the built-in system
  click and haptics instead).
- Screenshots are previews, to be replaced with real screenshots.
- The tilt animation is a simple rotation of the source tube; there is no
  liquid-stream particle effect.
