// Golden screenshot captures for Quiz 3 — Color Water Sort.
// Rahim Ahmad (SP24-BCS-143). These are REAL captures of the running app
// widgets at phone size (390x844 @2x), written into ../screenshots/.
// Regenerate with: flutter test --update-goldens
import 'dart:io';

import 'package:color_water_sort/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> _loadFont(String family, List<String> paths) async {
  final FontLoader loader = FontLoader(family);
  bool any = false;
  for (final String path in paths) {
    final File file = File(path);
    if (file.existsSync()) {
      final Uint8List bytes = await file.readAsBytes();
      loader.addFont(Future<ByteData>.value(ByteData.view(bytes.buffer)));
      any = true;
    }
  }
  if (any) await loader.load();
}

AppState _seeded() {
  final AppState s = AppState()
    ..unlockedLevel = 7
    ..currentLevel = 5
    ..completed.addAll(<int>[1, 2, 3, 4])
    ..stars.addAll(<int, int>{1: 3, 2: 3, 3: 2, 4: 3})
    ..bestMoves.addAll(<int, int>{1: 14, 2: 17, 3: 21, 4: 19});
  return s;
}

Future<void> _pump(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(780, 1688); // 390x844 @2x
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final ThemeData base = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
    useMaterial3: true,
    fontFamily: 'Roboto',
    fontFamilyFallback: const <String>[
      'Noto Color Emoji',
      'Noto Sans Symbols 2'
    ],
  );
  await tester.pumpWidget(MaterialApp(
    debugShowCheckedModeBanner: false,
    theme: base.copyWith(
      textTheme: base.textTheme.apply(
        fontFamily: 'Roboto',
        fontFamilyFallback: const <String>[
          'Noto Color Emoji',
          'Noto Sans Symbols 2'
        ],
      ),
    ),
    home: screen,
  ));
  await tester.pump(const Duration(milliseconds: 400));
}

Future<void> _capture(WidgetTester tester, String file) async {
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('../screenshots/$file'),
  );
}

/// Breadth-first search for a legal pour sequence solving [start].
List<(int, int)> _solve(List<List<int>> start) {
  String encode(List<List<int>> t) =>
      t.map((List<int> x) => x.join(',')).join('|');
  bool complete(List<int> t) =>
      t.length == kCapacity && t.every((int c) => c == t.first);
  bool solved(List<List<int>> t) =>
      t.every((List<int> x) => x.isEmpty || complete(x));
  int topGroup(List<int> t) {
    int n = 0;
    for (int i = t.length - 1; i >= 0 && t[i] == t.last; i--) {
      n++;
    }
    return n;
  }

  final Map<String, (String, (int, int))> parent =
      <String, (String, (int, int))>{};
  final Map<String, List<List<int>>> states = <String, List<List<int>>>{
    encode(start): start
  };
  final List<String> queue = <String>[encode(start)];
  String? goal;
  for (int head = 0; head < queue.length && goal == null; head++) {
    final List<List<int>> tubes = states[queue[head]]!;
    for (int s = 0; s < tubes.length; s++) {
      for (int d = 0; d < tubes.length; d++) {
        if (s == d || tubes[s].isEmpty || complete(tubes[s])) continue;
        if (tubes[d].length >= kCapacity) continue;
        if (tubes[d].isNotEmpty && tubes[d].last != tubes[s].last) continue;
        // Skip pointless move: whole single-colour tube into an empty tube.
        if (tubes[d].isEmpty && topGroup(tubes[s]) == tubes[s].length) continue;
        final int amount = topGroup(tubes[s]) < kCapacity - tubes[d].length
            ? topGroup(tubes[s])
            : kCapacity - tubes[d].length;
        final List<List<int>> next =
            tubes.map((List<int> t) => List<int>.of(t)).toList();
        final int color = next[s].last;
        for (int i = 0; i < amount; i++) {
          next[s].removeLast();
          next[d].add(color);
        }
        final String key = encode(next);
        if (states.containsKey(key)) continue;
        states[key] = next;
        parent[key] = (queue[head], (s, d));
        if (solved(next)) {
          goal = key;
          break;
        }
        queue.add(key);
      }
      if (goal != null) break;
    }
  }
  final List<(int, int)> moves = <(int, int)>[];
  String? cursor = goal;
  while (cursor != null && parent.containsKey(cursor)) {
    moves.add(parent[cursor]!.$2);
    cursor = parent[cursor]!.$1;
  }
  return moves.reversed.toList();
}

void main() {
  setUpAll(() async {
    GameAudio.disableForTests = true;
    SharedPreferences.setMockInitialValues(<String, Object>{});
    final String flutterRoot = Platform.environment['FLUTTER_ROOT'] ??
        '${Platform.environment['HOME']}/workspace/tools/flutter';
    await _loadFont('MaterialIcons', <String>[
      '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf',
    ]);
    await _loadFont('Roboto', <String>[
      '/usr/share/fonts/truetype/noto/NotoSans-Regular.ttf',
      '/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf',
    ]);
    await _loadFont('Noto Color Emoji', <String>[
      '/usr/share/fonts/truetype/noto/NotoColorEmoji.ttf',
    ]);
    await _loadFont('Noto Sans Symbols 2', <String>[
      '/usr/share/fonts/truetype/noto/NotoSansSymbols2-Regular.ttf',
    ]);
  });

  testWidgets('capture home', (WidgetTester tester) async {
    await _pump(tester, HomeScreen(state: _seeded()));
    await _capture(tester, '01_home.png');
  });

  testWidgets('capture levels', (WidgetTester tester) async {
    await _pump(tester, LevelsScreen(state: _seeded()));
    await _capture(tester, '02_levels.png');
  });

  testWidgets('capture gameplay with hint', (WidgetTester tester) async {
    await _pump(tester, GameScreen(state: _seeded(), level: 4));
    await tester.tap(find.byIcon(Icons.lightbulb_outline));
    await tester.pump(const Duration(milliseconds: 500));
    await _capture(tester, '03_gameplay.png');
  });

  testWidgets('capture settings', (WidgetTester tester) async {
    await _pump(tester, SettingsScreen(state: _seeded()));
    await _capture(tester, '04_settings.png');
  });

  testWidgets('capture achievements', (WidgetTester tester) async {
    await _pump(tester, AchievementsScreen(state: _seeded()));
    await _capture(tester, '05_achievements.png');
  });

  testWidgets('capture level complete by really solving level 1',
      (WidgetTester tester) async {
    final List<(int, int)> moves = _solve(generateLevel(1));
    expect(moves, isNotEmpty);
    await _pump(tester, GameScreen(state: _seeded(), level: 1));
    for (final (int from, int to) in moves) {
      await tester.tap(find.text('${from + 1}'));
      await tester.pump(const Duration(milliseconds: 350));
      await tester.tap(find.text('${to + 1}'));
      await tester.pump(const Duration(milliseconds: 600));
    }
    await tester.pump(const Duration(milliseconds: 600));
    expect(find.text('🎉 Level Complete!'), findsOneWidget);
    await _capture(tester, '06_level_complete.png');
  }, timeout: const Timeout(Duration(minutes: 3)));

  testWidgets('capture how to play', (WidgetTester tester) async {
    await _pump(tester, const HowToPlayScreen());
    await _capture(tester, '07_how_to_play.png');
  });

  testWidgets('capture pause', (WidgetTester tester) async {
    await _pump(tester, GameScreen(state: _seeded(), level: 4));
    await tester.tap(find.byIcon(Icons.pause).last);
    await tester.pump(const Duration(milliseconds: 400));
    await _capture(tester, '08_pause.png');
  });
}
