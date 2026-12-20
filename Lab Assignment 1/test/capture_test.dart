// Screenshot capture tests for Lab Assignment 1 - Rahim Ahmad SP24-BCS-143.
//
// These are REAL captures of the actual app screens (golden tests at
// 390x844, devicePixelRatio 2), seeded with sample records in a real
// SQLite database (sqflite_common_ffi, dev dependency only). They are
// skipped in a normal `flutter test` run because golden images depend
// on the host fonts/platform. Regenerate the screenshots/ PNGs with:
//
//   flutter test --update-goldens --dart-define=CAPTURE_SCREENSHOTS=true test/capture_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lab_assignment_1_sqlite_crud/database_helper.dart';
import 'package:lab_assignment_1_sqlite_crud/main.dart';
import 'package:lab_assignment_1_sqlite_crud/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const bool _capture = bool.fromEnvironment('CAPTURE_SCREENSHOTS');

void main() {
  late Directory tempDir;
  late String avatarPath;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    tempDir = await Directory.systemTemp.createTemp('lab1_capture_');
    await databaseFactory.setDatabasesPath(tempDir.path);
    await loadCaptureFonts();

    // A real sample avatar image file, so the list shows the same
    // Image.file rendering a picked photo would get.
    avatarPath = '${tempDir.path}/rahim_avatar.png';
    await File(avatarPath).writeAsBytes(await _sampleAvatarPng());

    final db = DatabaseHelper.instance;
    await db.insertRecord(const PersonRecord(
      name: 'Fatima Noor',
      email: 'fatima.noor@example.com',
      age: 21,
    ));
    await db.insertRecord(const PersonRecord(
      name: 'Ali Hassan',
      email: 'ali.hassan@example.com',
      age: 23,
    ));
    await db.insertRecord(PersonRecord(
      name: 'Rahim Ahmad',
      email: 'rahim.ahmad@example.com',
      age: 22,
      imagePath: avatarPath,
    ));
  });

  tearDownAll(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  testWidgets('capture 01 records list', (tester) async {
    setCaptureSurface(tester);
    await tester.pumpWidget(const RecordsApp());
    await settleReal(tester);
    expect(find.text('Rahim Ahmad'), findsOneWidget);
    await expectLater(
      find.byType(RecordsApp),
      matchesGoldenFile('../screenshots/01-records-list.png'),
    );
  }, skip: !_capture);

  testWidgets('capture 02 add record', (tester) async {
    setCaptureSurface(tester);
    await tester.pumpWidget(const RecordsApp());
    await settleReal(tester);
    await tester.tap(find.text('Add Record'));
    await settleReal(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'Rahim Ahmad');
    await tester.enterText(
        find.byType(TextFormField).at(1), 'rahim.ahmad@example.com');
    await tester.enterText(find.byType(TextFormField).at(2), '22');
    // Unfocus and let the floating-label animation finish so labels
    // do not overlap the entered text in the capture.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump(const Duration(milliseconds: 600));
    await tester.pump(const Duration(milliseconds: 600));
    await expectLater(
      find.byType(RecordsApp),
      matchesGoldenFile('../screenshots/02-add-record.png'),
    );
  }, skip: !_capture);

  testWidgets('capture 03 edit/update record', (tester) async {
    setCaptureSurface(tester);
    await tester.pumpWidget(const RecordsApp());
    await settleReal(tester);
    await tester.tap(find.byIcon(Icons.edit_outlined).first);
    await settleReal(tester);
    expect(find.text('Update Record'), findsOneWidget);
    await expectLater(
      find.byType(RecordsApp),
      matchesGoldenFile('../screenshots/03-edit-update-record.png'),
    );
  }, skip: !_capture);

  testWidgets('capture 04 delete confirmation', (tester) async {
    setCaptureSurface(tester);
    await tester.pumpWidget(const RecordsApp());
    await settleReal(tester);
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await settleReal(tester);
    expect(find.text('Delete Record?'), findsOneWidget);
    await expectLater(
      find.byType(RecordsApp),
      matchesGoldenFile('../screenshots/04-delete-confirmation.png'),
    );
  }, skip: !_capture);
}

/// Draws a simple teal avatar PNG (person silhouette) as sample data.
Future<Uint8List> _sampleAvatarPng() async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  const size = Size(240, 240);
  canvas.drawRect(
    Offset.zero & size,
    Paint()..color = const Color(0xFF0F766E),
  );
  final white = Paint()..color = Colors.white;
  canvas.drawCircle(const Offset(120, 92), 42, white);
  canvas.drawArc(
    const Rect.fromLTWH(38, 138, 164, 150),
    3.14159,
    3.14159,
    true,
    white,
  );
  final image = await recorder.endRecording().toImage(240, 240);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

/// Loads a real text font (Roboto from the Flutter cache if found,
/// otherwise a system sans font) plus MaterialIcons, so golden
/// captures show real text/icons instead of the test Ahem font.
Future<void> loadCaptureFonts() async {
  final candidates = <String>[];
  final flutterRoot = Platform.environment['FLUTTER_ROOT'];
  if (flutterRoot != null) {
    candidates.add(
        '$flutterRoot/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf');
  }
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 10; i++) {
    candidates
        .add('${dir.path}/cache/artifacts/material_fonts/Roboto-Regular.ttf');
    candidates.add(
        '${dir.path}/bin/cache/artifacts/material_fonts/Roboto-Regular.ttf');
    dir = dir.parent;
  }
  candidates.addAll(const [
    '/usr/share/fonts/truetype/noto/NotoSans-Regular.ttf',
    '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
    r'C:\Windows\Fonts\arial.ttf',
  ]);

  String? regular;
  for (final path in candidates) {
    if (File(path).existsSync()) {
      regular = path;
      break;
    }
  }
  if (regular != null) {
    final loader = FontLoader('Roboto');
    loader.addFont(_fontData(regular));
    for (final variant in const [
      'Roboto-Bold.ttf',
      'Roboto-Medium.ttf',
      'NotoSans-Bold.ttf',
      'DejaVuSans-Bold.ttf',
    ]) {
      final boldPath = regular.replaceAll(
          RegExp(r'(Roboto-Regular|NotoSans-Regular|DejaVuSans)\.ttf$'),
          variant);
      if (boldPath != regular && File(boldPath).existsSync()) {
        loader.addFont(_fontData(boldPath));
        break;
      }
    }
    await loader.load();
  }

  // MaterialIcons (usually auto-loaded via uses-material-design,
  // loaded explicitly here so icons never render as boxes).
  final iconCandidates = <String>[];
  if (flutterRoot != null) {
    iconCandidates.add(
        '$flutterRoot/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
  }
  dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 10; i++) {
    iconCandidates.add(
        '${dir.path}/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    iconCandidates.add(
        '${dir.path}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf');
    dir = dir.parent;
  }
  for (final path in iconCandidates) {
    if (File(path).existsSync()) {
      final loader = FontLoader('MaterialIcons');
      loader.addFont(_fontData(path));
      await loader.load();
      break;
    }
  }
}

Future<ByteData> _fontData(String path) async {
  final bytes = await File(path).readAsBytes();
  return ByteData.view(bytes.buffer);
}

/// Phone-sized surface: 390x844 logical pixels at devicePixelRatio 2.
void setCaptureSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.resetPhysicalSize);
  addTearDown(tester.view.resetDevicePixelRatio);
}

/// Lets real async work (SQLite ffi, file images) finish, then pumps.
Future<void> settleReal(WidgetTester tester) async {
  await tester
      .runAsync(() => Future<void>.delayed(const Duration(milliseconds: 400)));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 350));
}

