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
| Sound toggle | Sound + Vibration toggles in Settings (`SystemSound` click + `HapticFeedback`) |
| Local storage | SharedPreferences: unlocked level, completed levels, best score per level, high score, total bricks broken, settings; home screen shows high-score/bricks-broken stats (no separate achievements screen) |
| Graphics | Colourful bricks with gradient 3D-style shading, top shine, drop shadows; glossy radial-gradient balls; responsive `AspectRatio` + `CustomPainter` scaling |
| Offline | No internet, no external assets |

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
```bash
cd "Quiz 4"
flutter create .        # only if android/ios platform folders are missing
flutter pub get
flutter run
```
> Note: this submission contains `lib/main.dart` and `pubspec.yaml`. If the
> platform folders (android/, ios/, etc.) are not present, run
> `flutter create .` once inside the `Quiz 4` folder — back up `lib/`
> and `pubspec.yaml` first, because it overwrites `lib/main.dart`,
> then restore the backed-up files.

## Project Structure
```
Quiz 4/
├── lib/
│   └── main.dart        # complete game (screens, physics, painter, storage)
├── screenshots/         # preview images (see note below)
├── pubspec.yaml
└── README.md
```

## Screenshots
The images in `screenshots/` are **preview mockups** showing the intended
screens (home, levels, gameplay, settings, game over). Replace them with
real device screenshots after running the app.

## Viva Points
- Game loop: `Ticker` from `SingleTickerProviderStateMixin`, delta-time updates.
- Rendering: `CustomPainter` draws bricks, pickups, balls, aim guide and pause overlay.
- Physics: position += velocity × dt; wall reflection; circle-rectangle collision.
- Gestures: `GestureDetector` pan start/update/end for aim-and-release shooting.
- Persistence: `shared_preferences` for progress, scores and settings.
- Responsive design: fixed logical field scaled to screen with `AspectRatio`.

## Honest Limitations
- Sound effects use the built-in system click and haptics; no bundled audio
  music/effects files.
- Screenshots are previews, to be replaced with real screenshots.
- Brick rows are generated randomly with a fixed seed per level/turn, so a
  level plays the same pattern each attempt (by design, for fairness).
