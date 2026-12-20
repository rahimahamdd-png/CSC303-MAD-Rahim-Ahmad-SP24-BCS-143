// Quiz 3 — Color Water Sort Puzzle Game
// Rahim Ahmad (SP24-BCS-143), BSCS Semester 6th Section A
// COMSATS University Vehari — CSC303 Mobile Application Development
import 'dart:async';
import 'dart:math';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() => runApp(const WaterSortApp());

const List<Color> kLiquidColors = <Color>[
  Color(0xFFE53935), // red
  Color(0xFF1E88E5), // blue
  Color(0xFF43A047), // green
  Color(0xFFFDD835), // yellow
  Color(0xFF8E24AA), // purple
  Color(0xFFFB8C00), // orange
  Color(0xFFEC407A), // pink
];
const List<String> kColorNames = <String>[
  'Red',
  'Blue',
  'Green',
  'Yellow',
  'Purple',
  'Orange',
  'Pink'
];
const int kCapacity = 4;
const int kTotalLevels = 12;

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

/// Persistent app state (progress + settings) backed by SharedPreferences.
class AppState {
  int unlockedLevel = 1;
  int currentLevel = 1;
  final Set<int> completed = <int>{};
  final Map<int, int> bestMoves = <int, int>{};
  final Map<int, int> stars = <int, int>{};
  bool music = true;
  bool sound = true;
  bool vibration = true;

  Future<void> load() async {
    final SharedPreferences p = await SharedPreferences.getInstance();
    unlockedLevel = p.getInt('ws_unlocked') ?? 1;
    currentLevel = p.getInt('ws_current') ?? 1;
    music = p.getBool('ws_music') ?? true;
    sound = p.getBool('ws_sound') ?? true;
    vibration = p.getBool('ws_vibration') ?? true;
    for (int i = 1; i <= kTotalLevels; i++) {
      if (p.getBool('ws_done_$i') ?? false) completed.add(i);
      final int? b = p.getInt('ws_best_$i');
      if (b != null) bestMoves[i] = b;
      final int? s = p.getInt('ws_stars_$i');
      if (s != null) stars[i] = s;
    }
  }

  Future<void> saveSettings() async {
    final SharedPreferences p = await SharedPreferences.getInstance();
    await p.setBool('ws_music', music);
    await p.setBool('ws_sound', sound);
    await p.setBool('ws_vibration', vibration);
  }

  Future<void> saveProgress() async {
    final SharedPreferences p = await SharedPreferences.getInstance();
    await p.setInt('ws_unlocked', unlockedLevel);
    await p.setInt('ws_current', currentLevel);
    for (int i = 1; i <= kTotalLevels; i++) {
      await p.setBool('ws_done_$i', completed.contains(i));
      if (bestMoves.containsKey(i)) await p.setInt('ws_best_$i', bestMoves[i]!);
      if (stars.containsKey(i)) await p.setInt('ws_stars_$i', stars[i]!);
    }
  }

  int get totalStars => stars.values.fold(0, (int a, int b) => a + b);

  void feedback({bool error = false, String soundFile = 'click.wav'}) {
    if (sound) unawaited(GameAudio.play(soundFile));
    if (vibration) {
      if (error) {
        HapticFeedback.heavyImpact();
      } else {
        HapticFeedback.selectionClick();
      }
    }
  }
}

/// Generates a solvable level: start from solved tubes and apply random
/// single-layer "scramble" moves whose exact reverse is always a legal pour
/// (source keeps the same colour on top, destination top is different/empty).
/// Therefore reversing the scramble sequence always solves the puzzle.
List<List<int>> generateLevel(int level) {
  final int colors = min(3 + (level - 1) ~/ 2, 7); // 3 .. 7 colours
  final Random rng = Random(1000 + level * 77);
  final List<List<int>> tubes = <List<int>>[
    for (int c = 0; c < colors; c++)
      List<int>.filled(kCapacity, c, growable: true),
    <int>[],
    <int>[], // two empty tubes
  ];
  final int targetMoves = 10 + level * 6;
  int done = 0;
  int attempts = 0;
  while (done < targetMoves && attempts < 4000) {
    attempts++;
    final int s = rng.nextInt(tubes.length);
    final int d = rng.nextInt(tubes.length);
    if (s == d) continue;
    final List<int> src = tubes[s];
    final List<int> dst = tubes[d];
    if (src.length < 2 || src.last != src[src.length - 2]) continue;
    if (dst.length >= kCapacity) continue;
    if (dst.isNotEmpty && dst.last == src.last) continue;
    dst.add(src.removeLast());
    done++;
  }
  return tubes;
}

int parMoves(int level) => 12 + level * 3;
int starsForMoves(int level, int moves) {
  if (moves <= parMoves(level)) return 3;
  if (moves <= (parMoves(level) * 1.6).round()) return 2;
  return 1;
}

class WaterSortApp extends StatefulWidget {
  const WaterSortApp({super.key});
  @override
  State<WaterSortApp> createState() => _WaterSortAppState();
}

class _WaterSortAppState extends State<WaterSortApp>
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
      title: 'Color Water Sort',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: _ready
          ? HomeScreen(state: state)
          : const Scaffold(body: Center(child: CircularProgressIndicator())),
    );
  }
}

Widget gradientScaffold(
    {required String title, required Widget body, List<Widget>? actions}) {
  return Scaffold(
    appBar: AppBar(
      title: Text(title),
      actions: actions,
      backgroundColor: Colors.deepPurple.shade700,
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
            Color(0xFF311B92),
            Color(0xFF6A1B9A),
            Color(0xFF00838F)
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
          backgroundColor: color ?? Colors.amber.shade600,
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

  Future<void> _confirmExit() async {
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Exit Game?'),
        content: const Text('Are you sure you want to exit Color Water Sort?'),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancel')),
          ElevatedButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Exit')),
        ],
      ),
    );
    if (yes == true) SystemNavigator.pop();
  }

  @override
  Widget build(BuildContext context) {
    return gradientScaffold(
      title: 'Color Water Sort',
      body: SingleChildScrollView(
        child: Column(
          children: <Widget>[
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                for (int i = 0; i < 5; i++)
                  Container(
                    width: 26,
                    height: 64 - (i % 3) * 10,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          kLiquidColors[i].withValues(alpha: 0.55),
                          kLiquidColors[i]
                        ],
                      ),
                      border: Border.all(color: Colors.white70, width: 2),
                      borderRadius: const BorderRadius.vertical(
                          bottom: Radius.circular(14)),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            const Text('COLOR\nWATER SORT',
                textAlign: TextAlign.center,
                style: TextStyle(
                    fontSize: 42,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                    height: 1.05)),
            const SizedBox(height: 8),
            Text(
                '⭐ ${s.totalStars} stars   •   ✅ ${s.completed.length}/$kTotalLevels levels',
                style: const TextStyle(color: Colors.white70, fontSize: 16)),
            const SizedBox(height: 24),
            MenuButton(
              label: 'Play  (Level ${s.currentLevel})',
              icon: Icons.play_arrow,
              color: Colors.green.shade600,
              onTap: () => _open(GameScreen(state: s, level: s.currentLevel)),
            ),
            MenuButton(
              label: 'Level Selection',
              icon: Icons.grid_view,
              onTap: () => _open(LevelsScreen(state: s)),
            ),
            MenuButton(
              label: 'Achievements',
              icon: Icons.emoji_events,
              color: Colors.orange.shade700,
              onTap: () => _open(AchievementsScreen(state: s)),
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
            MenuButton(
              label: 'Exit',
              icon: Icons.exit_to_app,
              color: Colors.red.shade700,
              onTap: _confirmExit,
            ),
            const SizedBox(height: 20),
            const Text(
                'Rahim Ahmad • SP24-BCS-143\nCSC303 Mobile Application Development',
                textAlign: TextAlign.center,
                style: TextStyle(color: Colors.white60)),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }
}

class LevelsScreen extends StatefulWidget {
  const LevelsScreen({super.key, required this.state});
  final AppState state;
  @override
  State<LevelsScreen> createState() => _LevelsScreenState();
}

class _LevelsScreenState extends State<LevelsScreen> {
  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    return gradientScaffold(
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
          final int st = state.stars[level] ?? 0;
          return InkWell(
            onTap: locked
                ? null
                : () async {
                    await Navigator.push(
                        context,
                        MaterialPageRoute<void>(
                            builder: (_) =>
                                GameScreen(state: state, level: level)));
                    if (mounted) setState(() {}); // refresh locks/stars
                  },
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
                                Colors.deepPurple.shade400,
                                Colors.indigo.shade700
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
                  const SizedBox(height: 4),
                  if (!locked)
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        for (int k = 0; k < 3; k++)
                          Icon(Icons.star,
                              size: 18,
                              color: k < st ? Colors.amber : Colors.white38),
                      ],
                    ),
                  if (done)
                    const Text('Completed',
                        style: TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.state});
  final AppState state;
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  Widget _tile(String title, String sub, IconData icon, bool value,
      ValueChanged<bool> onChanged,
      {VoidCallback? afterSave}) {
    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
      child: SwitchListTile(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(sub),
        secondary: Icon(icon, color: Colors.deepPurple),
        value: value,
        onChanged: (bool v) async {
          setState(() => onChanged(v));
          await widget.state.saveSettings();
          afterSave?.call();
          widget.state.feedback();
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final AppState s = widget.state;
    return gradientScaffold(
      title: 'Settings',
      body: ListView(
        padding: const EdgeInsets.only(top: 20),
        children: <Widget>[
          _tile('Music', 'Looping background music', Icons.music_note, s.music,
              (bool v) => s.music = v,
              afterSave: () => unawaited(GameAudio.setMusic(s.music))),
          _tile('Sound Effects', 'Tap, pour and win sounds', Icons.volume_up,
              s.sound, (bool v) => s.sound = v),
          _tile('Vibration', 'Haptic feedback on moves', Icons.vibration,
              s.vibration, (bool v) => s.vibration = v),
          const Padding(
            padding: EdgeInsets.all(24),
            child: Text(
              'Note: music and sound effects are bundled WAV files in '
              'assets/audio/, so the game works fully offline.',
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
      '🎯 Goal: sort the coloured water so every tube holds only one colour.',
      '👆 Tap a tube to select it — it lifts up. Tap it again to deselect.',
      '🧪 Then tap another tube to pour. Only the top group of the same colour pours.',
      '✅ You can pour into an empty tube, or onto the same top colour, if there is space.',
      '❌ Pouring onto a different colour, or into a full tube, is not allowed.',
      '↩️ Undo takes back a move. Restart resets the level.',
      '💡 Hint shows one useful move. Add Tube gives one extra empty tube (once per level).',
      '⭐ Finish in fewer moves to earn 3 stars and unlock the next level!',
    ];
    return gradientScaffold(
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

class AchievementsScreen extends StatelessWidget {
  const AchievementsScreen({super.key, required this.state});
  final AppState state;

  @override
  Widget build(BuildContext context) {
    final List<(String, String, bool)> items = <(String, String, bool)>[
      ('First Splash', 'Complete your first level', state.completed.isNotEmpty),
      ('Rising Star', 'Earn 10 stars in total', state.totalStars >= 10),
      ('Super Sorter', 'Earn 25 stars in total', state.totalStars >= 25),
      ('Halfway Hero', 'Complete 6 levels', state.completed.length >= 6),
      (
        'Water Master',
        'Complete all $kTotalLevels levels',
        state.completed.length >= kTotalLevels
      ),
      (
        'Perfect Pour',
        'Earn 3 stars on any level',
        state.stars.values.any((int v) => v == 3)
      ),
    ];
    return gradientScaffold(
      title: 'Achievements',
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: <Widget>[
          Card(
            color: Colors.amber.shade100,
            child: Padding(
              padding: const EdgeInsets.all(18),
              child: Text(
                '⭐ Total stars: ${state.totalStars} / ${kTotalLevels * 3}\n'
                '✅ Levels completed: ${state.completed.length} / $kTotalLevels\n'
                '🔓 Highest unlocked level: ${state.unlockedLevel}',
                style: const TextStyle(
                    fontSize: 17, height: 1.6, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(height: 12),
          for (final (String name, String desc, bool earned) in items)
            Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                leading: Icon(earned ? Icons.emoji_events : Icons.lock_outline,
                    color: earned ? Colors.amber.shade800 : Colors.grey,
                    size: 32),
                title: Text(name,
                    style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(desc),
                trailing: Text(earned ? 'Earned' : 'Locked',
                    style: TextStyle(
                        color: earned ? Colors.green : Colors.grey,
                        fontWeight: FontWeight.bold)),
              ),
            ),
        ],
      ),
    );
  }
}

class GameScreen extends StatefulWidget {
  const GameScreen({super.key, required this.state, required this.level});
  final AppState state;
  final int level;
  @override
  State<GameScreen> createState() => _GameScreenState();
}

class _GameScreenState extends State<GameScreen> {
  late List<List<int>> tubes;
  final List<List<List<int>>> _history = <List<List<int>>>[];
  int? selected;
  int? hintFrom;
  int? hintTo;
  int? tiltIndex;
  int moves = 0;
  bool paused = false;
  bool won = false;
  bool usedAddTube = false;
  bool _animating = false;
  String message = 'Tap a tube, then tap where to pour.';

  @override
  void initState() {
    super.initState();
    _loadLevel();
  }

  void _loadLevel() {
    tubes = generateLevel(widget.level);
    _history.clear();
    selected = null;
    hintFrom = null;
    hintTo = null;
    tiltIndex = null;
    moves = 0;
    paused = false;
    won = false;
    usedAddTube = false;
    message = 'Tap a tube, then tap where to pour.';
  }

  bool _isTubeComplete(List<int> t) =>
      t.length == kCapacity && t.every((int c) => c == t.first);
  bool get _isSolved =>
      tubes.every((List<int> t) => t.isEmpty || _isTubeComplete(t));

  int _topGroup(List<int> t) {
    if (t.isEmpty) return 0;
    int n = 0;
    for (int i = t.length - 1; i >= 0 && t[i] == t.last; i--) {
      n++;
    }
    return n;
  }

  /// Returns how many layers would pour from [s] to [d], or 0 if invalid.
  int _pourAmount(int s, int d) {
    final List<int> src = tubes[s];
    final List<int> dst = tubes[d];
    if (src.isEmpty || dst.length >= kCapacity) return 0;
    if (_isTubeComplete(src)) return 0;
    if (dst.isNotEmpty && dst.last != src.last) return 0;
    return min(_topGroup(src), kCapacity - dst.length);
  }

  Future<void> _tapTube(int index) async {
    if (paused || won || _animating) return;
    if (selected == null) {
      if (tubes[index].isEmpty) {
        _reject('That tube is empty. Select a tube with water.');
        return;
      }
      if (_isTubeComplete(tubes[index])) {
        _reject('That tube is already complete! 🎉');
        return;
      }
      setState(() {
        selected = index;
        message = 'Tube ${index + 1} selected. Tap a destination tube.';
      });
      widget.state.feedback();
      return;
    }
    if (selected == index) {
      setState(() {
        selected = null;
        message = 'Deselected. Tap a tube to start.';
      });
      widget.state.feedback();
      return;
    }
    final int from = selected!;
    final int amount = _pourAmount(from, index);
    if (amount == 0) {
      final String why = tubes[index].length >= kCapacity
          ? 'That tube is full!'
          : 'You can only pour onto the same colour or into an empty tube.';
      _reject('Invalid move: $why');
      // Keep selection so the player can try another destination.
      return;
    }
    // Tilt animation, then apply the pour.
    _animating = true;
    setState(() => tiltIndex = from);
    widget.state.feedback(soundFile: 'pour.wav');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted) return;
    setState(() {
      _history.add(tubes.map((List<int> t) => List<int>.of(t)).toList());
      final int color = tubes[from].last;
      for (int i = 0; i < amount; i++) {
        tubes[from].removeLast();
        tubes[index].add(color);
      }
      moves++;
      selected = null;
      tiltIndex = null;
      hintFrom = null;
      hintTo = null;
      message = _isTubeComplete(tubes[index])
          ? '${kColorNames[color]} tube complete! 🎉'
          : 'Poured $amount layer${amount > 1 ? 's' : ''} of ${kColorNames[color]}.';
    });
    _animating = false;
    if (_isSolved) _onWin();
  }

  void _reject(String msg) {
    setState(() => message = msg);
    widget.state.feedback(error: true, soundFile: 'invalid.wav');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
          content: Text(msg),
          duration: const Duration(milliseconds: 1400),
          backgroundColor: Colors.red.shade700),
    );
  }

  Future<void> _onWin() async {
    final AppState s = widget.state;
    final int earned = starsForMoves(widget.level, moves);
    s.completed.add(widget.level);
    if (moves < (s.bestMoves[widget.level] ?? 9999)) {
      s.bestMoves[widget.level] = moves;
    }
    if (earned > (s.stars[widget.level] ?? 0)) s.stars[widget.level] = earned;
    if (widget.level >= s.unlockedLevel && widget.level < kTotalLevels) {
      s.unlockedLevel = widget.level + 1;
    }
    s.currentLevel = max(
        s.currentLevel,
        min(widget.level + 1,
            kTotalLevels)); // never regress Play level on replay
    await s.saveProgress();
    if (!mounted) return;
    setState(() => won = true);
    widget.state.feedback(soundFile: 'win.wav');
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('🎉 Level Complete!'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                for (int k = 0; k < 3; k++)
                  Icon(Icons.star,
                      size: 44,
                      color: k < earned ? Colors.amber : Colors.grey.shade300),
              ],
            ),
            const SizedBox(height: 10),
            Text(
                'Level ${widget.level} solved in $moves moves.\n'
                'Best: ${s.bestMoves[widget.level]} moves • Par: ${parMoves(widget.level)}',
                textAlign: TextAlign.center),
          ],
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              Navigator.pop(context); // back home / levels
            },
            child: const Text('Home'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              setState(_loadLevel);
            },
            child: const Text('Replay'),
          ),
          if (widget.level < kTotalLevels)
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushReplacement(
                    context,
                    MaterialPageRoute<void>(
                        builder: (_) =>
                            GameScreen(state: s, level: widget.level + 1)));
              },
              child: const Text('Next Level ▶'),
            ),
        ],
      ),
    );
  }

  void _undo() {
    if (_history.isEmpty || _animating) {
      _reject('Nothing to undo.');
      return;
    }
    setState(() {
      tubes = _history.removeLast();
      if (moves > 0) moves--;
      selected = null;
      won = false;
      message = 'Move undone.';
    });
    widget.state.feedback();
  }

  void _hint() {
    // Prefer a pour onto the same colour (or completing a tube); else to empty.
    int? bestFrom;
    int? bestTo;
    int bestScore = -1;
    for (int s = 0; s < tubes.length; s++) {
      for (int d = 0; d < tubes.length; d++) {
        if (s == d) continue;
        final int amount = _pourAmount(s, d);
        if (amount == 0) continue;
        // Skip pointless move: whole single-colour tube into empty tube.
        if (tubes[d].isEmpty && _topGroup(tubes[s]) == tubes[s].length) {
          continue;
        }
        int score = amount;
        if (tubes[d].isNotEmpty) score += 10;
        if (tubes[d].length + amount == kCapacity) score += 20;
        if (score > bestScore) {
          bestScore = score;
          bestFrom = s;
          bestTo = d;
        }
      }
    }
    if (bestFrom == null) {
      _reject('No useful move found. Try Undo or Add Tube.');
      return;
    }
    setState(() {
      hintFrom = bestFrom;
      hintTo = bestTo;
      selected = bestFrom;
      message = '💡 Hint: pour tube ${bestFrom! + 1} into tube ${bestTo! + 1}.';
    });
    widget.state.feedback(soundFile: 'powerup.wav');
  }

  void _addTube() {
    if (usedAddTube) {
      _reject('Add Tube can be used only once per level.');
      return;
    }
    setState(() {
      tubes.add(<int>[]);
      usedAddTube = true;
      message = 'Extra empty tube added!';
    });
    widget.state.feedback(soundFile: 'powerup.wav');
  }

  Widget _controlButton(IconData icon, String label, VoidCallback onTap) {
    return Expanded(
        child: Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        ElevatedButton(
          onPressed: onTap,
          style: ElevatedButton.styleFrom(
            shape: const CircleBorder(),
            padding: const EdgeInsets.all(14),
            backgroundColor: Colors.white,
            foregroundColor: Colors.deepPurple.shade800,
          ),
          child: Icon(icon),
        ),
        const SizedBox(height: 4),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(label,
              style: const TextStyle(color: Colors.white, fontSize: 12)),
        ),
      ],
    ));
  }

  Widget _tubeWidget(int index) {
    final List<int> tube = tubes[index];
    final bool isSelected = selected == index;
    final bool isHint = hintFrom == index || hintTo == index;
    final bool complete = _isTubeComplete(tube);
    const double tubeW = 58;
    const double tubeH = 176;
    const double layerH = 40;
    return GestureDetector(
      onTap: () => _tapTube(index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOut,
        transform: Matrix4.identity()
          ..translateByDouble(0.0, isSelected ? -16.0 : 0.0, 0.0, 1.0)
          ..rotateZ(tiltIndex == index ? -0.55 : 0.0),
        transformAlignment: Alignment.bottomCenter,
        margin: const EdgeInsets.symmetric(horizontal: 7, vertical: 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              height: 26,
              child: complete
                  ? const Icon(Icons.check_circle,
                      color: Colors.greenAccent, size: 24)
                  : isHint
                      ? const Icon(Icons.lightbulb,
                          color: Colors.amber, size: 24)
                      : null,
            ),
            Container(
              width: tubeW,
              height: tubeH,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.14),
                border: Border.all(
                  color: isSelected
                      ? Colors.amber
                      : isHint
                          ? Colors.amberAccent
                          : Colors.white70,
                  width: isSelected || isHint ? 3.5 : 2,
                ),
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(28)),
                boxShadow: isSelected
                    ? <BoxShadow>[
                        BoxShadow(
                            color: Colors.amber.withValues(alpha: 0.6),
                            blurRadius: 16)
                      ]
                    : null,
              ),
              child: ClipRRect(
                borderRadius:
                    const BorderRadius.vertical(bottom: Radius.circular(26)),
                child: Stack(
                  children: <Widget>[
                    for (int i = 0; i < tube.length; i++)
                      Positioned(
                        left: 3,
                        right: 3,
                        bottom: 3 + i * layerH,
                        height: layerH - 2,
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.centerLeft,
                              end: Alignment.centerRight,
                              colors: <Color>[
                                kLiquidColors[tube[i]].withValues(alpha: 0.65),
                                kLiquidColors[tube[i]],
                                kLiquidColors[tube[i]].withValues(alpha: 0.8),
                              ],
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                        ),
                      ),
                    // Glass shine
                    Positioned(
                      left: 8,
                      top: 8,
                      bottom: 14,
                      width: 9,
                      child: Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.28),
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 4),
            Text('${index + 1}',
                style: const TextStyle(
                    color: Colors.white70, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return gradientScaffold(
      title: 'Level ${widget.level}',
      actions: <Widget>[
        IconButton(
          icon: Icon(paused ? Icons.play_arrow : Icons.pause),
          tooltip: paused ? 'Resume' : 'Pause',
          onPressed: () => setState(() {
            paused = !paused;
            message = paused ? 'Paused. Tap ▶ to resume.' : 'Resumed!';
          }),
        ),
        IconButton(
          icon: const Icon(Icons.home),
          tooltip: 'Home',
          onPressed: () =>
              Navigator.popUntil(context, (Route<dynamic> r) => r.isFirst),
        ),
      ],
      body: Stack(
        children: <Widget>[
          Column(
            children: <Widget>[
              const SizedBox(height: 14),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: <Widget>[
                  Chip(
                    avatar: const Icon(Icons.swap_horiz, size: 18),
                    label: Text('Moves: $moves',
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                  ),
                  const SizedBox(width: 10),
                  Chip(
                    avatar:
                        const Icon(Icons.star, size: 18, color: Colors.amber),
                    label: Text('Par: ${parMoves(widget.level)}'),
                  ),
                  const SizedBox(width: 10),
                  Chip(
                    avatar: const Icon(Icons.emoji_events, size: 18),
                    label: Text(
                        'Best: ${widget.state.bestMoves[widget.level] ?? '-'}'),
                  ),
                ],
              ),
              Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                child: Text(message,
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: Colors.white, fontSize: 16)),
              ),
              Expanded(
                child: SingleChildScrollView(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    children: <Widget>[
                      for (int i = 0; i < tubes.length; i++) _tubeWidget(i),
                    ],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 22),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: <Widget>[
                    _controlButton(Icons.undo, 'Undo', _undo),
                    _controlButton(Icons.restart_alt, 'Restart', () {
                      setState(_loadLevel);
                      widget.state.feedback();
                    }),
                    _controlButton(Icons.lightbulb_outline, 'Hint', _hint),
                    _controlButton(
                        Icons.add_circle_outline, 'Add Tube', _addTube),
                    _controlButton(
                        paused ? Icons.play_arrow : Icons.pause,
                        paused ? 'Resume' : 'Pause',
                        () => setState(() => paused = !paused)),
                    _controlButton(
                        Icons.home,
                        'Home',
                        () => Navigator.popUntil(
                            context, (Route<dynamic> r) => r.isFirst)),
                  ],
                ),
              ),
            ],
          ),
          if (paused)
            Container(
              color: Colors.black54,
              child: Center(
                child: Card(
                  margin: const EdgeInsets.all(32),
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Text('⏸ Paused',
                            style: TextStyle(
                                fontSize: 28, fontWeight: FontWeight.bold)),
                        const SizedBox(height: 18),
                        ElevatedButton.icon(
                          onPressed: () => setState(() => paused = false),
                          icon: const Icon(Icons.play_arrow),
                          label: const Text('Resume'),
                        ),
                        TextButton.icon(
                          onPressed: () => setState(_loadLevel),
                          icon: const Icon(Icons.restart_alt),
                          label: const Text('Restart Level'),
                        ),
                        TextButton.icon(
                          onPressed: () => Navigator.popUntil(
                              context, (Route<dynamic> r) => r.isFirst),
                          icon: const Icon(Icons.home),
                          label: const Text('Home'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
