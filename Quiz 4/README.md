# Quiz 4 — Brick Breaker Ball Shooting Game (20 Marks)

**Student:** Rahim Ahmad
**Roll Number:** SP24-BCS-143
**Class:** BSCS Semester 6th, Section A
**University:** COMSATS University Vehari Campus
**Subject:** CSC303 — Mobile Application Development
**GitHub folder name:** `Quiz 4`

A complete, offline Flutter arcade game. Drag to aim, release to shoot balls
at numbered bricks, collect power-ups, and stop the bricks reaching the
bottom line.

## Features (mapped to requirements)

| Requirement | Implementation |
|---|---|
| Home screen | Play, Levels, Endless Mode, How to Play, Settings; high score and bricks-broken stats |
| Aim & shoot | Drag anywhere to aim (dotted guide), release to shoot; balls launch one after another |
| Numbered bricks | Number = hits remaining; brick breaks at zero; colour changes as remaining hits decrease |
| Ball physics | Velocity-based movement with sub-stepping, bouncing off left/right/top walls and bricks (circle-vs-rectangle collision, dominant-axis reflection) |
| Multi-ball | Collect green **+1** pickups to gain extra balls; first returned ball sets the next launch position |
| Power-ups (3) | **+1 Extra Ball**, **★ Wide Aim Guide** (longer + 3 guide lines for 3 turns), **💣 Bomb Brick** (explodes, dealing 3 damage to all neighbours) |
| Levels & difficulty | 10 levels with target scores; brick hit-points grow with level/turn; higher levels start with more balls; completing a level unlocks the next |
| Endless mode | Survival mode with ever-stronger bricks and high-score chasing |
| Score | +10 per hit, +20 per brick broken; score, balls, turn and target shown as chips; high score saved |
| Pause/Resume/Restart | Pause overlay on the field, resume, restart and home buttons (also in AppBar) |
| Sound toggles | Music (real looping background music), Sound Effects (real shoot/bounce/brick/bomb/power-up/win/lose sounds) and Vibration toggles in Settings, saved with SharedPreferences; music stops/starts immediately when toggled |
| Audio | Bundled generated WAV files in `assets/audio/` (`click`, `shoot`, `bounce`, `brick`, `bomb`, `powerup`, `win`, `lose`, 12-second looping `music`) played with the `audioplayers` package; all audio calls are error-guarded so they can never crash the game |
| Local storage | SharedPreferences: unlocked level, completed levels, best score per level, high score, total bricks broken, settings; home screen shows high-score/bricks-broken stats (no separate achievements screen) |
| Graphics | Colourful bricks with gradient 3D-style shading, top shine, drop shadows; glossy radial-gradient balls; responsive `AspectRatio` + `CustomPainter` scaling |
| Offline | No internet needed; audio is bundled in `assets/audio/` |

### Game loop & physics
The game runs on a `Ticker` (frame callback). Each frame, balls move in
4 sub-steps so fast balls cannot tunnel through bricks. Collision uses the
closest point on the brick rectangle to the ball centre; reflection is along
the axis of least penetration. A minimum vertical speed prevents endless
near-horizontal bouncing. When all balls return, bricks and pickups move one
row down, a new row spawns, and the game ends if a brick crosses the danger
line. The field uses logical coordinates (400×600) scaled by `CustomPainter`,
so it looks correct on any screen size.

## How to Play
1. Drag your finger to aim — follow the dotted guide.
2. Release to shoot. Balls bounce off walls and bricks; use angles!
3. The number on a brick is the hits it still needs.
4. Collect **+1** for extra balls and **★** for a wider aim guide.
5. Bomb bricks damage all neighbours when destroyed.
6. After each turn bricks move down — if one reaches the bottom, game over.
7. Reach the target score to complete the level.

## How to Run
The `android/` platform folder is included (app label: **Brick Breaker**),
so no project generation step is needed:
```bash
cd "Quiz 4"
flutter pub get
flutter run          # with an Android phone/emulator connected
```
To verify: `flutter analyze` (no errors) and `flutter test` (golden
screenshot captures, see below).

## Project Structure
```
Quiz 4/
├── android/             # Android platform project (label: Brick Breaker)
├── assets/audio/        # click/shoot/bounce/brick/bomb/powerup/win/lose/music WAVs
├── lib/
│   └── main.dart        # complete game (screens, physics, painter, audio, storage)
├── screenshots/         # real captures (see note below)
├── test/
│   └── capture_test.dart  # golden tests that produce the screenshots
├── pubspec.yaml
└── README.md
```

## Screenshots
The images in `screenshots/` are **real captures** of the running app
(390×844 @2x), produced by the golden tests in `test/capture_test.dart`
with seeded progress (high score 1840, levels 1–3 completed): home,
levels, gameplay (aiming, dotted guide visible), settings, game over
(endless mode actually played in the test until a brick crossed the
danger line), how to play and pause.
Regenerate them any time with `flutter test --update-goldens`.

## Viva Points
- Game loop: `Ticker` from `SingleTickerProviderStateMixin`, delta-time updates.
- Rendering: `CustomPainter` draws bricks, pickups, balls, aim guide and pause overlay.
- Physics: position += velocity × dt; wall reflection; circle-rectangle collision.
- Gestures: `GestureDetector` pan start/update/end for aim-and-release shooting.
- Persistence: `shared_preferences` for progress, scores and settings.
- Sound/haptics: `audioplayers` — a small pool of `AudioPlayer`s for effects (shoot/bounce/brick/bomb/power-up/win/lose, with cooldowns so hits don't spam) plus one looping player for music (`GameAudio` class, try/catch guarded) — plus `HapticFeedback`.
- Responsive design: fixed logical field scaled to screen with `AspectRatio`.

## Honest Limitations
- The music/effects are simple generated sine-tone WAV files (not studio
  recordings); the 12-second music loop restarts from the beginning when
  the app is resumed from the background.
- Screenshots are real app captures from golden tests (seeded progress),
  not photos of a physical phone.
- Brick rows are generated randomly with a fixed seed per level/turn, so a
  level plays the same pattern each attempt (by design, for fairness).
