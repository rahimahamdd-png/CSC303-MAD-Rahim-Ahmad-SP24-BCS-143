// Screenshot capture test (golden test).
// Regenerate the screenshots in ../screenshots with:
//   flutter test --update-goldens test/capture_test.dart
// The images are real renders of the app UI at phone size (390x844).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:assignment_2_student_card/main.dart';

// Loads the real Roboto + MaterialIcons fonts shipped with the Flutter
// SDK so golden screenshots show real text/icons instead of boxes.
// If the font files are not found, the test still runs (default test font).
Future<void> loadRealFonts() async {
  String? flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot == null || flutterRoot.isEmpty) {
    // .../flutter/bin/cache/dart-sdk/bin/dart -> .../flutter
    flutterRoot = File(Platform.resolvedExecutable)
        .parent // bin
        .parent // dart-sdk
        .parent // cache
        .parent // bin
        .parent // flutter root
        .path;
  }
  final String fontsDir =
      '$flutterRoot/bin/cache/artifacts/material_fonts';
  Future<void> load(String family, List<String> files) async {
    final FontLoader loader = FontLoader(family);
    bool any = false;
    for (final String name in files) {
      final File file = File('$fontsDir/$name');
      if (file.existsSync()) {
        loader.addFont(
          Future<ByteData>.value(
            ByteData.sublistView(file.readAsBytesSync()),
          ),
        );
        any = true;
      }
    }
    if (any) await loader.load();
  }

  await load('Roboto', <String>[
    'Roboto-Regular.ttf',
    'Roboto-Medium.ttf',
    'Roboto-Bold.ttf',
  ]);
  await load('MaterialIcons', <String>['MaterialIcons-Regular.otf']);
}

void setPhoneSize(WidgetTester tester, {double height = 844}) {
  tester.view.physicalSize = Size(390 * 2, height * 2);
  tester.view.devicePixelRatio = 2;
  addTearDown(tester.view.reset);
}

Future<void> settlePhoto(WidgetTester tester) async {
  // Let the real asset photo finish loading before capturing.
  await tester.runAsync(() async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
  });
  await tester.pump();
}

void main() {
  setUpAll(loadRealFonts);

  testWidgets('01 student card home', (WidgetTester tester) async {
    setPhoneSize(tester);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await settlePhoto(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/01-student-card-home.png'),
    );
  });

  testWidgets('02 card header avatar', (WidgetTester tester) async {
    // Shorter surface so the card header + photo avatar fill the frame.
    setPhoneSize(tester, height: 560);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await settlePhoto(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/02-card-header-avatar.png'),
    );
  });

  testWidgets('03 student information', (WidgetTester tester) async {
    setPhoneSize(tester);
    await tester.pumpWidget(const MyApp());
    await tester.pumpAndSettle();
    await settlePhoto(tester);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -480),
    );
    await tester.pumpAndSettle();
    await settlePhoto(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/03-student-information.png'),
    );
  });
}
