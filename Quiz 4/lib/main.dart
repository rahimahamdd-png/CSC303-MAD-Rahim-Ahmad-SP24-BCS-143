// Quiz 4 — Brick Breaker Ball Shooting Game (20 marks)
// Rahim Ahmad (SP24-BCS-143), BSCS Semester 6th Section A
// COMSATS University Vehari — CSC303 Mobile Application Development
import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const BrickBreakerApp());

// Logical play-field size; the painter scales it to the actual screen.
const double kW = 400;
const double kH = 600;
const double kLaunchY = 548;
const double kBallR = 8;
const double kBallSpeed = 560;
const int kCols = 6;
const double kCell = 62;
const double kGap = 4;
const double kGridX = (kW - (kCols * kCell + (kCols - 1) * kGap)) / 2;
const double kTopY = 26;
const int kTotalLevels = 10;

const List<Color> kBrickColors = <Color>[
  Color(0xFFE53935),
  Color(0xFFFB8C00),
  Color(0xFFFDD835),
  Color(0xFF43A047),
  Color(0xFF1E88E5),
  Color(0xFF8E24AA),
  Color(0xFFEC407A),
  Color(0xFF00ACC1),
];

enum PickupType { extraBall, wideGuide }

class Brick {
  Brick(
      {required this.col,
      required this.row,
      required this.hits,
      required this.maxHits,
      this.isBomb = false});
  int col;
  int row;
  int hits;
  final int maxHits;
  final bool isBomb;
  double get x => kGridX + col * (kCell + kGap);
  double get y => kTopY + row * (kCell + kGap);
  Rect get rect => Rect.fromLTWH(x, y, kCell, kCell);
}

class Pickup {
  Pickup({required this.col, required this.row, required this.type});
  int col;
  int row;
  final PickupType type;
  bool collected = false;
  Offset get center => Offset(kGridX + col * (kCell + kGap) + kCell / 2,
      kTopY + row * (kCell + kGap) + kCell / 2);
}

class Ball {
  Ball(this.pos, this.vel);
  Offset pos;
  Offset vel;
  bool returned = false;
}

/// Real bundled audio (assets/audio/*.wav, generated sine-tone sounds).
/// Every call is guarded so an audio failure can never crash the game.
class GameAudio {
  /// Set by the screenshot capture tests so no platform audio is touched.
  static bool disableForTests = false;

  static final AudioPlayer _musicPlayer = AudioPlayer();
  static final List<AudioPlayer> _sfxPlayers =
      List<AudioPlayer>.generate(4, (_) => AudioPlayer());
  static int _nextPlayer = 0;
  static bool _musicPlaying = false;

  /// Plays a short sound effect file from assets/audio/ (polyphonic pool).
  static Future<void> play(String file, {double volume = 0.85}) async {
    if (disableForTests) return;
    try {
      final AudioPlayer player =
          _sfxPlayers[_nextPlayer++ % _sfxPlayers.length];
      await player.stop();
      await player.setVolume(volume);
      await player.play(AssetSource('audio/$file'));
    } catch (e) {
      debugPrint('Sound effect failed ($file): $e');
    }
  }

  /// Starts the looping background music, or stops it when disabled.
  static Future<void> setMusic(bool enabled) async {
    if (disableForTests) return;
    try {
      if (enabled) {
        if (_musicPlaying) return;
        await _musicPlayer.setReleaseMode(ReleaseMode.loop);
        await _musicPlayer.setVolume(0.35);
        await _musicPlayer.play(AssetSource('audio/music.wav'));
        _musicPlaying = true;
      } else {
        await _musicPlayer.stop();
        _musicPlaying = false;
      }
    } catch (e) {
      _musicPlaying = false;
      debugPrint('Background music failed: $e');
    }
  }
}

class AppState {
  int unlockedLevel = 1;
  int highScore = 0;
  int totalBricksBroken = 0;
  bool music = true;
  bool sound = true;
  bool vibration = true;
  final Set<int> completed = <int>{};
  final Map<int, int> bestScore = <int, int>{};

  Future<void> load() async {
    final SharedPreferences p = await SharedPreferences.getInstance();
    unlockedLevel = p.getInt('bb_unlocked') ?? 1;
    highScore = p.getInt('bb_high') ?? 0;
    totalBricksBroken = p.getInt('bb_broken') ?? 0;
    music = p.getBool('bb_music') ?? true;
    sound = p.getBool('bb_sound') ?? true;
    vibration = p.getBool('bb_vibration') ?? true;
    for (int i = 1; i <= kTotalLevels; i++) {
      if (p.getBool('bb_done_$i') ?? false) completed.add(i);
      final int? b = p.getInt('bb_best_$i');
      if (b != null) bestScore[i] = b;
    }
  }

  Future<void> save() async {
    final SharedPreferences p = await SharedPreferences.getInstance();
    await p.setInt('bb_unlocked', unlockedLevel);
    await p.setInt('bb_high', highScore);
    await p.setInt('bb_broken', totalBricksBroken);
    await p.setBool('bb_music', music);
    await p.setBool('bb_sound', sound);
    await p.setBool('bb_vibration', vibration);
    for (int i = 1; i <= kTotalLevels; i++) {
      await p.setBool('bb_done_$i', completed.contains(i));
      if (bestScore.containsKey(i)) await p.setInt('bb_best_$i', bestScore[i]!);
    }
  }

  void feedback(
      {bool heavy = false,
      bool haptic = true,
      String soundFile = 'click.wav'}) {
    if (sound) unawaited(GameAudio.play(soundFile));
    if (vibration && haptic) {
      if (heavy) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.selectionClick();
      }
    }
  }
}

class BrickBreakerApp extends StatefulWidget {
  const BrickBreakerApp({super.key});
  @override
  State<BrickBreakerApp> createState() => _BrickBreakerAppState();
}

class _BrickBreakerAppState extends State<BrickBreakerApp>
    with WidgetsBindingObserver {
  final AppState state = AppState();
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    state.load().then((_) {
      if (mounted) setState(() => _ready = true);
      unawaited(GameAudio.setMusic(state.music));
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState lifecycle) {
    if (!_ready) return;
    if (lifecycle == AppLifecycleState.resumed) {
      unawaited(GameAudio.setMusic(state.music));
    } else if (lifecycle == AppLifecycleState.paused) {
      unawaited(GameAudio.setMusic(false));
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Brick Breaker',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
        useMaterial3: true,
      ),
      home: _ready
          ? HomeScreen(state: state)
          : const Scaffold(body: Center(child: CircularProgressIndicator())),
    );
  }
}

Widget gameScaffold(
    {required String title, required Widget body, List<Widget>? actions}) {
  return Scaffold(
    appBar: AppBar(
      title: Text(title),
      actions: actions,
      backgroundColor: const Color(0xFF1A237E),
      foregroundColor: Colors.white,
    ),
    body: Container(
      width: double.infinity,
      height: double.infinity,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: <Color>[
            Color(0xFF0D1440),
            Color(0xFF311B92),
            Color(0xFF4A148C)
          ],
        ),
      ),
      child: SafeArea(child: body),
    ),
  );
}

class MenuButton extends StatelessWidget {
  const MenuButton(
      {super.key,
      required this.label,
      required this.icon,
      required this.onTap,
      this.color});
  final String label;
  final IconData icon;
  final VoidCallback onTap;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 32),
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon),
        label: Text(label,
            style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        style: ElevatedButton.styleFrom(
          backgroundColor: color ?? Colors.deepOrange.shade600,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(56),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(28)),
          elevation: 6,
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.state});
  final AppState state;
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  AppState get s => widget.state;

  Future<void> _open(Widget screen) async {
    await Navigator.push(
        context, MaterialPageRoute<void>(builder: (_) => screen));
    if (mounted) setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return gameScaffold(
      title: 'Brick Breaker',
      body: SingleChildScrollView(
        child: Column(
          children: <Widget>[
            const SizedBox(height: 22),
            // Decorative numbered bricks
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 6,
              runSpacing: 6,
              children: <Widget>[
                for (int i = 0; i < 8; i++)
                  Container(
                    width: 52,
                    height: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: <Color>[
                          kBrickColors[i].withValues(alpha: 0.65),
                          kBrickColors[i],
                          kBrickColors[i].withValues(alpha: 0.85),
                        ],
                      ),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.white54, width: 2),
                      boxShadow: const <BoxShadow>[
                        BoxShadow(
                            color: Colors.black45,
                            offset: Offset(3, 4),
                            blurRadius: 5),
                      ],
                    ),
                    child: Text('${(i + 1) * 3}',
                        style: const TextStyle(
                            color: Colors.white,
                            fontSize: 20,
                            fontWeight: FontWeight.w900)),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('BRICK\nBREAKER',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.05)),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                  '🏆 High score: ${s.highScore}   •   🧱 Bricks broken: ${s.totalBricksBroken}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white70, fontSize: 16)),
            ),
            const SizedBox(height: 22),
            MenuButton(
              label: 'Play  (Level ${min(s.unlockedLevel, kTotalLevels)})',
              icon: Icons.play_arrow,
              color: Colors.green.shade600,
              onTap: () => _open(GameScreen(
                  state: s,
                  level: min(s.unlockedLevel, kTotalLevels),
                  endless: false)),
            ),
            MenuButton(
              label: 'Levels',
              icon: Icons.grid_view,
              onTap: () => _open(LevelsScreen(state: s)),
            ),
            MenuButton(
              label: 'Endless Mode ♾️',
              icon: Icons.all_inclusive,
              color: Colors.purple.shade600,
              onTap: () => _open(GameScreen(state: s, level: 1, endless: true)),
            ),
            MenuButton(
              label: 'How to Play',
              icon: Icons.help_outline,
              color: Colors.teal.shade600,
              onTap: () => _open(const HowToPlayScreen()),
            ),
            MenuButton(
              label: 'Settings',
              icon: Icons.settings,
              color: Colors.blueGrey.shade600,
              onTap: () => _open(SettingsScreen(state: s)),
            ),
            const SizedBox(height: 18),
            const Text(
                'Rahim Ahmad • SP24-BCS-143\nCSC303 Mobile Application Development',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60)),
            const SizedBox(height: 22),
          ],
        ),
      ),
    );
  }
}

class LevelsScreen extends StatelessWidget {
  const LevelsScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    return gameScaffold(
      title: 'Select Level',
      body: GridView.builder(
        padding: const EdgeInsets.all(20),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
        ),
        itemCount: kTotalLevels,
        itemBuilder: (BuildContext context, int i) {
          final int level = i + 1;
          final bool locked = level > state.unlockedLevel;
          final bool done = state.completed.contains(level);
          return InkWell(
            onTap: locked
                ? null
                : () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(
                        builder: (_) => GameScreen(
                            state: state, level: level, endless: false))),
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                    colors: locked
                        ? <Color>[Colors.grey.shade700, Colors.grey.shade900]
                        : done
                            ? <Color>[
                                Colors.green.shade500,
                                Colors.teal.shade700
                              ]
                            : <Color>[
                                Colors.deepOrange.shade400,
                                Colors.red.shade700
                              ]),
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: Colors.white54, width: 2),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  if (locked)
                    const Icon(Icons.lock, color: Colors.white, size: 34)
                  else
                    Text('$level',
                        style: const TextStyle(
                            fontSize: 34,
                            fontWeight: FontWeight.w900,
                            color: Colors.white)),
                  if (!locked)
                    Text('Target ${levelTarget(level)} pts',
                        style: const TextStyle(
                            color: Colors.white70, fontSize: 12)),
                  if (state.bestScore[level] != null)
                    Text('Best ${state.bestScore[level]}',
                        style: const TextStyle(
                            color: Colors.amberAccent, fontSize: 12)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

int levelTarget(int level) => 300 + level * 250;

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.state});
  final AppState state;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  @override
  Widget build(BuildContext context) {
    final AppState s = widget.state;
    return gameScaffold(
      title: 'Settings',
      body: ListView(
        padding: const EdgeInsets.only(top: 20),
        children: <Widget>[
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: SwitchListTile(
              title: const Text('Music',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Looping background music'),
              secondary: const Icon(Icons.music_note, color: Colors.deepOrange),
              value: s.music,
              onChanged: (bool v) async {
                setState(() => s.music = v);
                await s.save();
                await GameAudio.setMusic(s.music);
                s.feedback();
              },
            ),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: SwitchListTile(
              title: const Text('Sound Effects',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Shoot, bounce, brick and power-up sounds'),
              secondary: const Icon(Icons.volume_up, color: Colors.deepOrange),
              value: s.sound,
              onChanged: (bool v) async {
                setState(() => s.sound = v);
                await s.save();
                s.feedback();
              },
            ),
          ),
          Card(
            margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
            child: SwitchListTile(
              title: const Text('Vibration',
                  style: TextStyle(fontWeight: FontWeight.bold)),
              subtitle: const Text('Haptic feedback on brick hits'),
              secondary: const Icon(Icons.vibration, color: Colors.deepOrange),
              value: s.vibration,
              onChanged: (bool v) async {
                setState(() => s.vibration = v);
                await s.save();
                s.feedback();
              },
            ),
          ),
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Progress, high score and settings are saved on this device with '
              'SharedPreferences. The game works fully offline; music and '
              'sound effects are bundled WAV files in assets/audio/.',
              style: TextStyle(color: Colors.white70),
            ),
          ),
        ],
      ),
    );
  }
}

class HowToPlayScreen extends StatelessWidget {
  const HowToPlayScreen({super.key});
  @override
  Widget build(BuildContext context) {
    const List<String> lines = <String>[
      '🎯 Drag your finger to aim, release to shoot the balls.',
      '🧱 The number on a brick is how many hits it needs to break.',
      '⚪ Balls bounce off walls and bricks. Use angles to hit many bricks!',
      '➕ Collect the green +1 circle to get an extra ball next turn.',
      '⭐ Collect the star for a wider, longer aim guide for 3 turns.',
      '💣 Bomb bricks explode and damage all neighbouring bricks.',
      '⬇️ After every turn the bricks move one row down. If a brick reaches the bottom line, game over!',
      '🏆 Reach the level target score to unlock the next level, or play Endless Mode for a high score.',
    ];
    return gameScaffold(
      title: 'How to Play',
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          for (final String line in lines)
            Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Text(line,
                    style: const TextStyle(fontSize: 16, height: 1.4)),
              ),
            ),
        ],
      ),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen(
      {super.key,
      required this.state,
      required this.level,
      required this.endless});
  final AppState state;
  final int level;
  final bool endless;
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;
  Duration _lastTick = Duration.zero;

  final List<Brick> bricks = <Brick>[];
  final List<Pickup> pickups = <Pickup>[];
  final List<Ball> balls = <Ball>[];

  double launchX = kW / 2;
  double aimAngle = -pi / 2; // straight up
  bool aiming = false;
  bool shooting = false;
  bool paused = false;
  bool gameOver = false;
  bool levelWon = false;

  int score = 0;
  int turn = 1;
  int ballCount = 1;
  int pendingExtraBalls = 0;
  int wideGuideTurns = 0;
  int ballsToLaunch = 0;
  double launchTimer = 0;
  double? nextLaunchX;
  int _hitFeedbackCooldown = 0;
  int _bounceCooldown = 0;

  Random _rngForRow(int row) => Random(
      widget.level * 10000 + turn * 131 + row * 17 + (widget.endless ? 7 : 0));

  @override
  void initState() {
    super.initState();
    _reset();
    _ticker = createTicker(_onTick)..start();
  }

  @override
  void dispose() {
    _ticker.dispose();
    super.dispose();
  }

  void _reset() {
    bricks.clear();
    pickups.clear();
    balls.clear();
    launchX = kW / 2;
    aimAngle = -pi / 2;
    aiming = false;
    shooting = false;
    paused = false;
    gameOver = false;
    levelWon = false;
    score = 0;
    turn = 1;
    ballCount =
        1 + (widget.level - 1) ~/ 3; // higher levels start with more balls
    pendingExtraBalls = 0;
    wideGuideTurns = 0;
    ballsToLaunch = 0;
    nextLaunchX = null;
    for (int r = 0; r < 3; r++) {
      _spawnRow(r);
    }
  }

  void _spawnRow(int row) {
    final Random rng = _rngForRow(row);
    final int difficulty = widget.endless ? turn : widget.level + turn ~/ 2;
    for (int c = 0; c < kCols; c++) {
      final double roll = rng.nextDouble();
      if (roll < 0.55) {
        final int hits = max(1, difficulty + rng.nextInt(max(2, difficulty)));
        bricks.add(Brick(
            col: c,
            row: row,
            hits: hits,
            maxHits: hits,
            isBomb: rng.nextDouble() < 0.08));
      } else if (roll < 0.63) {
        pickups.add(Pickup(col: c, row: row, type: PickupType.extraBall));
      } else if (roll < 0.67) {
        pickups.add(Pickup(col: c, row: row, type: PickupType.wideGuide));
      }
    }
    // Guarantee at least one extra-ball pickup appears regularly.
    if (turn % 3 == 0 && !pickups.any((Pickup p) => p.row == row)) {
      final int c = rng.nextInt(kCols);
      if (!bricks.any((Brick b) => b.col == c && b.row == row)) {
        pickups.add(Pickup(col: c, row: row, type: PickupType.extraBall));
      }
    }
  }

  void _onTick(Duration elapsed) {
    final double dt = _lastTick == Duration.zero
        ? 0.016
        : min(0.033, (elapsed - _lastTick).inMicroseconds / 1000000.0);
    _lastTick = elapsed;
    if (paused || gameOver || levelWon) return;
    if (!shooting) return;

    // Launch balls one by one.
    if (ballsToLaunch > 0) {
      launchTimer -= dt;
      if (launchTimer <= 0) {
        balls.add(Ball(
          Offset(launchX, kLaunchY),
          Offset(cos(aimAngle) * kBallSpeed, sin(aimAngle) * kBallSpeed),
        ));
        ballsToLaunch--;
        launchTimer = 0.12;
      }
    }

    // Physics in sub-steps so fast balls cannot tunnel through bricks.
    const int steps = 4;
    for (int i = 0; i < steps; i++) {
      for (final Ball ball in balls) {
        if (!ball.returned) _stepBall(ball, dt / steps);
      }
    }
    if (_hitFeedbackCooldown > 0) _hitFeedbackCooldown--;
    if (_bounceCooldown > 0) _bounceCooldown--;

    final bool allBack =
        ballsToLaunch == 0 && balls.every((Ball b) => b.returned);
    if (allBack && balls.isNotEmpty) {
      _endTurn();
    }
    if (mounted) setState(() {});
  }

  void _stepBall(Ball ball, double dt) {
    ball.pos += ball.vel * dt;

    // Walls: left, right, top.
    if (ball.pos.dx < kBallR) {
      ball.pos = Offset(kBallR, ball.pos.dy);
      ball.vel = Offset(ball.vel.dx.abs(), ball.vel.dy);
      _wallBounce();
    } else if (ball.pos.dx > kW - kBallR) {
      ball.pos = Offset(kW - kBallR, ball.pos.dy);
      ball.vel = Offset(-ball.vel.dx.abs(), ball.vel.dy);
      _wallBounce();
    }
    if (ball.pos.dy < kBallR) {
      ball.pos = Offset(ball.pos.dx, kBallR);
      ball.vel = Offset(ball.vel.dx, ball.vel.dy.abs());
      _wallBounce();
    }

    // Pickups.
    for (final Pickup p in pickups) {
      if (!p.collected && (ball.pos - p.center).distance < 26) {
        p.collected = true;
        if (p.type == PickupType.extraBall) {
          pendingExtraBalls++;
        } else {
          wideGuideTurns =
              4; // decremented at end of this turn, leaving 3 aiming turns
        }
        widget.state.feedback(soundFile: 'powerup.wav');
      }
    }

    // Bricks: circle vs rectangle collision.
    for (final Brick brick in List<Brick>.of(bricks)) {
      final Rect r = brick.rect;
      final double cx = ball.pos.dx.clamp(r.left, r.right);
      final double cy = ball.pos.dy.clamp(r.top, r.bottom);
      final double dx = ball.pos.dx - cx;
      final double dy = ball.pos.dy - cy;
      if (dx * dx + dy * dy < kBallR * kBallR) {
        // Reflect along the dominant axis of penetration.
        final Offset center = r.center;
        final double ox =
            (kCell / 2 + kBallR) - (ball.pos.dx - center.dx).abs();
        final double oy =
            (kCell / 2 + kBallR) - (ball.pos.dy - center.dy).abs();
        if (ox < oy) {
          ball.vel = Offset(
              ball.pos.dx < center.dx ? -ball.vel.dx.abs() : ball.vel.dx.abs(),
              ball.vel.dy);
          ball.pos = Offset(
              ball.pos.dx < center.dx ? r.left - kBallR : r.right + kBallR,
              ball.pos.dy);
        } else {
          ball.vel = Offset(ball.vel.dx,
              ball.pos.dy < center.dy ? -ball.vel.dy.abs() : ball.vel.dy.abs());
          ball.pos = Offset(ball.pos.dx,
              ball.pos.dy < center.dy ? r.top - kBallR : r.bottom + kBallR);
        }
        _damageBrick(brick, 1);
        break; // one brick per sub-step
      }
    }

    // Avoid near-horizontal endless bouncing.
    if (ball.vel.dy.abs() < 90) {
      final double vy = ball.vel.dy < 0 ? -90.0 : 90.0;
      final double vx = sqrt(max(0.0, kBallSpeed * kBallSpeed - vy * vy)) *
          (ball.vel.dx < 0 ? -1 : 1);
      ball.vel = Offset(vx, vy);
    }

    // Ball returns to the bottom.
    if (ball.pos.dy >= kLaunchY && ball.vel.dy > 0) {
      ball.returned = true;
      ball.pos = Offset(ball.pos.dx.clamp(kBallR, kW - kBallR), kLaunchY);
      nextLaunchX ??= ball.pos.dx;
    }
  }

  void _damageBrick(Brick brick, int amount) {
    brick.hits -= amount;
    score += 10 * amount;
    if (_hitFeedbackCooldown == 0) {
      widget.state.feedback(soundFile: 'brick.wav');
      _hitFeedbackCooldown = 6;
    }
    if (brick.hits <= 0) {
      bricks.remove(brick);
      widget.state.totalBricksBroken++;
      score += 20;
      if (brick.isBomb) {
        widget.state.feedback(heavy: true, soundFile: 'bomb.wav');
        final List<Brick> neighbours = bricks
            .where((Brick b) =>
                (b.col - brick.col).abs() <= 1 &&
                (b.row - brick.row).abs() <= 1)
            .toList();
        for (final Brick n in neighbours) {
          _damageBrick(n, 3); // bomb clears/damages neighbours
        }
      }
    }
  }

  void _shoot() {
    if (shooting || paused || gameOver || levelWon) return;
    setState(() {
      shooting = true;
      aiming = false;
      balls.clear();
      ballsToLaunch = ballCount;
      launchTimer = 0;
      nextLaunchX = null;
    });
    widget.state.feedback(soundFile: 'shoot.wav');
  }

  void _wallBounce() {
    if (_bounceCooldown == 0) {
      widget.state.feedback(haptic: false, soundFile: 'bounce.wav');
      _bounceCooldown = 8;
    }
  }

  Future<void> _endTurn() async {
    shooting = false;
    balls.clear();
    if (nextLaunchX != null) launchX = nextLaunchX!.clamp(24.0, kW - 24.0);
    ballCount += pendingExtraBalls;
    pendingExtraBalls = 0;
    if (wideGuideTurns > 0) wideGuideTurns--;
    turn++;

    // Everything moves one row down, then a fresh row spawns at the top.
    for (final Brick b in bricks) {
      b.row++;
    }
    for (final Pickup p in pickups) {
      p.row++;
    }
    pickups.removeWhere((Pickup p) => p.collected || p.center.dy > kLaunchY);
    _spawnRow(0);

    // Win / lose checks.
    if (!widget.endless && score >= levelTarget(widget.level)) {
      levelWon = true;
      final AppState s = widget.state;
      s.completed.add(widget.level);
      if (score > (s.bestScore[widget.level] ?? 0)) {
        s.bestScore[widget.level] = score;
      }
      if (widget.level >= s.unlockedLevel && widget.level < kTotalLevels) {
        s.unlockedLevel = widget.level + 1;
      }
      if (score > s.highScore) s.highScore = score;
      await s.save();
      if (mounted) _showEndDialog(won: true);
      return;
    }
    final bool reachedBottom =
        bricks.any((Brick b) => b.y + kCell >= kLaunchY - 6);
    if (reachedBottom) {
      gameOver = true;
      final AppState s = widget.state;
      if (score > s.highScore) s.highScore = score;
      if (!widget.endless && score > (s.bestScore[widget.level] ?? 0)) {
        s.bestScore[widget.level] = score;
      }
      await s.save();
      if (mounted) _showEndDialog(won: false);
    }
    if (mounted) setState(() {});
  }

  void _showEndDialog({required bool won}) {
    widget.state.feedback(soundFile: won ? 'win.wav' : 'lose.wav');
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) => AlertDialog(
        title: Text(won ? '🎉 Level Complete!' : '💥 Game Over'),
        content: Text(
          '${widget.endless ? 'Endless Mode' : 'Level ${widget.level}'}\n'
          'Score: $score\nTurns survived: ${turn - 1}\n'
          'High score: ${widget.state.highScore}'
          '${won ? '\nNext level unlocked!' : ''}',
          style: const TextStyle(fontSize: 16, height: 1.5),
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.popUntil(context, (Route<dynamic> r) => r.isFirst);
            },
            child: const Text('Home'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(_reset);
            },
            child: const Text('Restart'),
          ),
          if (won && widget.level < kTotalLevels)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushReplacement(
                    context,
                    MaterialPageRoute<void>(
                        builder: (_) => GameScreen(
                            state: widget.state,
                            level: widget.level + 1,
                            endless: false)));
              },
              child: const Text('Next Level ▶'),
            ),
        ],
      ),
    );
  }

  void _updateAim(Offset local, Size size) {
    if (shooting || paused || gameOver || levelWon) return;
    final double scale = size.width / kW;
    final Offset p = Offset(local.dx / scale, local.dy / scale);
    final Offset from = Offset(launchX, kLaunchY);
    double angle = atan2(p.dy - from.dy, p.dx - from.dx);
    // Clamp to upward directions only (between -170° and -10°).
    angle = angle.clamp(-pi + 0.18, -0.18);
    setState(() {
      aimAngle = angle;
      aiming = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final String title =
        widget.endless ? 'Endless Mode' : 'Level ${widget.level}';
    return gameScaffold(
      title: title,
      actions: <Widget>[
        IconButton(
          icon: Icon(paused ? Icons.play_arrow : Icons.pause),
          tooltip: paused ? 'Resume' : 'Pause',
          onPressed: () => setState(() => paused = !paused),
        ),
        IconButton(
          icon: const Icon(Icons.restart_alt),
          tooltip: 'Restart',
          onPressed: () => setState(_reset),
        ),
        IconButton(
          icon: const Icon(Icons.home),
          tooltip: 'Home',
          onPressed: () =>
              Navigator.popUntil(context, (Route<dynamic> r) => r.isFirst),
        ),
      ],
      body: Column(
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              children: <Widget>[
                Chip(
                    avatar:
                        const Icon(Icons.star, size: 18, color: Colors.amber),
                    label: Text('Score: $score',
                        style: const TextStyle(fontWeight: FontWeight.bold))),
                Chip(
                    avatar: const Icon(Icons.sports_baseball, size: 18),
                    label: Text(
                        'Balls: $ballCount${pendingExtraBalls > 0 ? ' +$pendingExtraBalls' : ''}')),
                Chip(
                    avatar: const Icon(Icons.refresh, size: 18),
                    label: Text('Turn: $turn')),
                if (!widget.endless)
                  Chip(
                      avatar: const Icon(Icons.flag, size: 18),
                      label: Text('Target: ${levelTarget(widget.level)}')),
                if (wideGuideTurns > 0)
                  Chip(
                      avatar:
                          const Icon(Icons.star, size: 18, color: Colors.amber),
                      label: Text('Wide guide: $wideGuideTurns')),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: AspectRatio(
                aspectRatio: kW / kH,
                child: LayoutBuilder(
                  builder: (BuildContext context, BoxConstraints constraints) {
                    final Size size =
                        Size(constraints.maxWidth, constraints.maxHeight);
                    return GestureDetector(
                      onPanStart: (DragStartDetails d) =>
                          _updateAim(d.localPosition, size),
                      onPanUpdate: (DragUpdateDetails d) =>
                          _updateAim(d.localPosition, size),
                      onPanEnd: (_) {
                        if (aiming) _shoot();
                      },
                      child: CustomPaint(
                        size: size,
                        painter: _GamePainter(
                          bricks: bricks,
                          pickups: pickups,
                          balls: balls,
                          launchX: launchX,
                          aimAngle: aimAngle,
                          aiming: aiming && !shooting,
                          shooting: shooting,
                          ballCount: ballCount,
                          wideGuide: wideGuideTurns > 0,
                          paused: paused,
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: <Widget>[
                ElevatedButton.icon(
                  onPressed: () => setState(() => paused = !paused),
                  icon: Icon(paused ? Icons.play_arrow : Icons.pause),
                  label: Text(paused ? 'Resume' : 'Pause'),
                ),
                ElevatedButton.icon(
                  onPressed: () => setState(_reset),
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('Restart'),
                ),
                ElevatedButton.icon(
                  onPressed: () => Navigator.popUntil(
                      context, (Route<dynamic> r) => r.isFirst),
                  icon: const Icon(Icons.home),
                  label: const Text('Home'),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.only(bottom: 12),
            child: Text('Drag to aim • Release to shoot',
                style: TextStyle(color: Colors.white70)),
          ),
        ],
      ),
    );
  }
}

class _GamePainter extends CustomPainter {
  _GamePainter({
    required this.bricks,
    required this.pickups,
    required this.balls,
    required this.launchX,
    required this.aimAngle,
    required this.aiming,
    required this.shooting,
    required this.ballCount,
    required this.wideGuide,
    required this.paused,
  });

  final List<Brick> bricks;
  final List<Pickup> pickups;
  final List<Ball> balls;
  final double launchX;
  final double aimAngle;
  final bool aiming;
  final bool shooting;
  final int ballCount;
  final bool wideGuide;
  final bool paused;

  @override
  void paint(Canvas canvas, Size size) {
    final double scale = size.width / kW;
    canvas.scale(scale);

    // Play field background + danger line.
    final Paint bg = Paint()..color = Colors.white.withValues(alpha: 0.06);
    canvas.drawRRect(
        RRect.fromRectAndRadius(
            const Rect.fromLTWH(0, 0, kW, kH), const Radius.circular(16)),
        bg);
    final Paint danger = Paint()
      ..color = Colors.redAccent.withValues(alpha: 0.8)
      ..strokeWidth = 3;
    for (double x = 6; x < kW - 10; x += 18) {
      canvas.drawLine(
          Offset(x, kLaunchY + 22), Offset(x + 10, kLaunchY + 22), danger);
    }

    // Aim guide (dotted). Wide-guide power-up: longer + two side lines.
    if (aiming) {
      final List<double> angles = wideGuide
          ? <double>[aimAngle - 0.07, aimAngle, aimAngle + 0.07]
          : <double>[aimAngle];
      final double length = wideGuide ? 340 : 210;
      for (final double a in angles) {
        for (double d = 26; d < length; d += 22) {
          final Offset p = Offset(launchX + cos(a) * d, kLaunchY + sin(a) * d);
          if (p.dx < 6 || p.dx > kW - 6 || p.dy < 6) break;
          canvas.drawCircle(p, wideGuide ? 4.5 : 3.5,
              Paint()..color = Colors.white.withValues(alpha: 0.85));
        }
      }
    }

    // Bricks with 3D-style gradient shading.
    for (final Brick b in bricks) {
      final Color base = b.isBomb
          ? const Color(0xFF37474F)
          : kBrickColors[(b.hits - 1).clamp(0, kBrickColors.length - 1)];
      final Rect r = b.rect;
      final RRect rr = RRect.fromRectAndRadius(r, const Radius.circular(10));
      canvas.drawRRect(rr.shift(const Offset(3, 4)),
          Paint()..color = Colors.black.withValues(alpha: 0.4));
      final Paint fill = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[
            base.withValues(alpha: 0.55),
            base,
            base.withValues(alpha: 0.8)
          ],
        ).createShader(r);
      canvas.drawRRect(rr, fill);
      canvas.drawRRect(
          rr,
          Paint()
            ..color = Colors.white54
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2);
      // Top shine for a glossy 3D look.
      canvas.drawRRect(
        RRect.fromRectAndRadius(
            Rect.fromLTWH(r.left + 5, r.top + 4, r.width - 10, 14),
            const Radius.circular(7)),
        Paint()..color = Colors.white.withValues(alpha: 0.35),
      );
      final String label = b.isBomb ? '💣${b.hits}' : '${b.hits}';
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: label,
          style: const TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w900,
              fontFamily: 'Roboto',
              fontFamilyFallback: <String>[
                'Noto Color Emoji',
                'Noto Sans Symbols 2'
              ],
              shadows: <Shadow>[
                Shadow(
                    color: Colors.black54, offset: Offset(1, 2), blurRadius: 2)
              ]),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, r.center - Offset(tp.width / 2, tp.height / 2));
    }

    // Pickups.
    for (final Pickup p in pickups) {
      if (p.collected) continue;
      final bool extra = p.type == PickupType.extraBall;
      canvas.drawCircle(
          p.center,
          17,
          Paint()
            ..color =
                (extra ? Colors.green : Colors.amber).withValues(alpha: 0.25));
      canvas.drawCircle(
          p.center,
          14,
          Paint()
            ..color = extra ? Colors.green.shade500 : Colors.amber.shade600
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3);
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: extra ? '+1' : '★',
          style: TextStyle(
              color: extra ? Colors.greenAccent : Colors.amberAccent,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              fontFamily: 'Roboto',
              fontFamilyFallback: const <String>[
                'Noto Color Emoji',
                'Noto Sans Symbols 2'
              ]),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, p.center - Offset(tp.width / 2, tp.height / 2));
    }

    // Balls in flight / returned.
    for (final Ball ball in balls) {
      _drawBall(canvas, ball.pos);
    }
    // Launcher ball + count when waiting to shoot.
    if (!shooting) {
      _drawBall(canvas, Offset(launchX, kLaunchY));
      final TextPainter tp = TextPainter(
        text: TextSpan(
          text: '×$ballCount',
          style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.bold,
              fontFamily: 'Roboto'),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(launchX + 14, kLaunchY - 10));
    }

    if (paused) {
      canvas.drawRect(const Rect.fromLTWH(0, 0, kW, kH),
          Paint()..color = Colors.black.withValues(alpha: 0.55));
      final TextPainter tp = TextPainter(
        text: const TextSpan(
          text: '⏸ PAUSED',
          style: TextStyle(
              color: Colors.white,
              fontSize: 38,
              fontWeight: FontWeight.w900,
              fontFamily: 'Roboto',
              fontFamilyFallback: <String>[
                'Noto Color Emoji',
                'Noto Sans Symbols 2'
              ]),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset((kW - tp.width) / 2, (kH - tp.height) / 2));
    }
  }

  void _drawBall(Canvas canvas, Offset pos) {
    canvas.drawCircle(pos + const Offset(2, 3), kBallR,
        Paint()..color = Colors.black.withValues(alpha: 0.35));
    final Paint fill = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.4, -0.4),
        colors: <Color>[Colors.white, Color(0xFFB3E5FC), Color(0xFF0288D1)],
      ).createShader(Rect.fromCircle(center: pos, radius: kBallR));
    canvas.drawCircle(pos, kBallR, fill);
  }

  @override
  bool shouldRepaint(covariant _GamePainter oldDelegate) => true;
}
