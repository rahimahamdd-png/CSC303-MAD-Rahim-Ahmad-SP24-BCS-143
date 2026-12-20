// Golden screenshot captures for Quiz 4 — Brick Breaker.
// Rahim Ahmad (SP24-BCS-143). These are REAL captures of the running app
// widgets at phone size (390x844 @2x), written into ../screenshots/.
// Regenerate with: flutter test --update-goldens
import 'dart:io';

import 'package:brick_breaker/main.dart';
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
    ..unlockedLevel = 5
    ..highScore = 1840
    ..totalBricksBroken = 132
    ..completed.addAll(<int>[1, 2, 3])
    ..bestScore.addAll(<int, int>{1: 820, 2: 910, 3: 1040});
  return s;
}

Future<void> _pump(WidgetTester tester, Widget screen) async {
  tester.view.physicalSize = const Size(780, 1688); // 390x844 @2x
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
  final ThemeData base = ThemeData(
    colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepOrange),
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

/// Center of the largest CustomPaint on screen (the game field).
Offset _gameCenter(WidgetTester tester) {
  final Finder paints = find.byType(CustomPaint);
  Offset best = Offset.zero;
  double bestArea = -1;
  for (int i = 0; i < paints.evaluate().length; i++) {
    final Size size = tester.getSize(paints.at(i));
    if (size.width * size.height > bestArea) {
      bestArea = size.width * size.height;
      best = tester.getCenter(paints.at(i));
    }
  }
  return best;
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

  testWidgets('capture gameplay aiming', (WidgetTester tester) async {
    await _pump(tester, GameScreen(state: _seeded(), level: 4, endless: false));
    // Drag to aim so the dotted guide is visible in the capture.
    final Offset center = _gameCenter(tester);
    final TestGesture gesture =
        await tester.startGesture(center + const Offset(-30, 130));
    await gesture.moveBy(const Offset(-45, -70));
    await tester.pump(const Duration(milliseconds: 200));
    await _capture(tester, '03_gameplay.png');
    await gesture.cancel();
    await tester.pump(const Duration(milliseconds: 100));
  });

  testWidgets('capture settings', (WidgetTester tester) async {
    await _pump(tester, SettingsScreen(state: _seeded()));
    await _capture(tester, '04_settings.png');
  });

  testWidgets('capture game over by really playing endless mode',
      (WidgetTester tester) async {
    await _pump(tester, GameScreen(state: _seeded(), level: 1, endless: true));
    bool over = false;
    // Shoot straight up every turn; bricks descend each turn until one
    // crosses the danger line and the real Game Over dialog appears.
    for (int frame = 0; frame < 4000 && !over; frame++) {
      await tester.pump(const Duration(milliseconds: 33));
      if (frame % 12 == 0) {
        final Offset center = _gameCenter(tester);
        final TestGesture gesture =
            await tester.startGesture(center + const Offset(0, 120));
        await gesture.moveBy(const Offset(0, -60));
        await gesture.up();
        await tester.pump(const Duration(milliseconds: 33));
      }
      over = find.textContaining('Game Over').evaluate().isNotEmpty;
    }
    expect(over, isTrue, reason: 'Game Over dialog should appear');
    await tester.pump(const Duration(milliseconds: 600));
    await _capture(tester, '05_game_over.png');
  }, timeout: const Timeout(Duration(minutes: 5)));

  testWidgets('capture how to play', (WidgetTester tester) async {
    await _pump(tester, const HowToPlayScreen());
    await _capture(tester, '06_how_to_play.png');
  });

  testWidgets('capture pause', (WidgetTester tester) async {
    await _pump(tester, GameScreen(state: _seeded(), level: 4, endless: false));
    await tester.tap(find.text('Pause'));
    await tester.pump(const Duration(milliseconds: 400));
    await _capture(tester, '07_pause.png');
  });
}
