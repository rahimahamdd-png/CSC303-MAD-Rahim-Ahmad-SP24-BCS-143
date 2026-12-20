// Real screenshot captures + model test — Assignment 4
// Rahim Ahmad — SP24-BCS-143
//
// The golden tests render the REAL app widgets at phone size, backed by
// a real SQLite database (sqflite_common_ffi on this machine) seeded
// with sample student records, in local/offline mode (Supabase keys are
// still placeholders). PNGs are written to ../screenshots/.
// Regenerate with:
//   flutter test --update-goldens test/capture_test.dart
//
// NOTE: a "Synced" / Supabase `students` table screenshot cannot be
// captured here; it must come from Rahim's own Supabase project after
// he pastes his keys. It is deliberately NOT faked.
import 'dart:io';

import 'package:assignment_4/database_helper.dart';
import 'package:assignment_4/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

/// Loads real Roboto + MaterialIcons fonts so golden captures show real
/// text/icons instead of test placeholder boxes. Fonts come from the
/// local Flutter SDK (FLUTTER_ROOT) with a system-font fallback.
Future<void> loadRealFonts() async {
  Future<bool> load(String family, List<String> paths) async {
    final loader = FontLoader(family);
    var added = false;
    for (final path in paths) {
      final file = File(path);
      if (await file.exists()) {
        final bytes = await file.readAsBytes();
        loader.addFont(Future<ByteData>.value(ByteData.sublistView(bytes)));
        added = true;
      }
    }
    if (added) await loader.load();
    return added;
  }

  final root = Platform.environment['FLUTTER_ROOT'];
  var robotoLoaded = false;
  if (root != null) {
    final fonts = '$root/bin/cache/artifacts/material_fonts';
    robotoLoaded = await load('Roboto', <String>[
      '$fonts/Roboto-Regular.ttf',
      '$fonts/Roboto-Medium.ttf',
      '$fonts/Roboto-Bold.ttf',
    ]);
    await load('MaterialIcons', <String>['$fonts/MaterialIcons-Regular.otf']);
  }
  if (!robotoLoaded) {
    await load('Roboto', <String>[
      '/usr/share/fonts/truetype/noto/NotoSans-Regular.ttf',
      '/usr/share/fonts/truetype/noto/NotoSans-Bold.ttf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans.ttf',
      '/usr/share/fonts/truetype/dejavu/DejaVuSans-Bold.ttf',
    ]);
  }
}

/// Phone-sized surface: 390x844 logical points at devicePixelRatio 2.
void usePhoneSurface(WidgetTester tester) {
  tester.view.physicalSize = const Size(780, 1688);
  tester.view.devicePixelRatio = 2.0;
  addTearDown(tester.view.reset);
}

Future<void> capture(WidgetTester tester, String fileName) async {
  await expectLater(
    find.byType(MaterialApp),
    matchesGoldenFile('../screenshots/$fileName'),
  );
}

Student sampleStudent(
  String id,
  String name,
  String roll,
  String semester,
) {
  return Student(
    id: id,
    name: name,
    rollNumber: roll,
    registrationNumber: roll,
    contact: '03001234567',
    department: 'Computer Science',
    semester: semester,
    syncStatus: 'pending',
    updatedAt: '2026-12-20T00:00:00.000Z',
  );
}

/// Pumps the app and lets the real (ffi) SQLite queries complete.
Future<void> pumpApp(WidgetTester tester) async {
  await tester.pumpWidget(const Assignment4App());
  await tester.runAsync(
    () => Future<void>.delayed(const Duration(milliseconds: 300)),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  setUpAll(() async {
    await loadRealFonts();
    sqfliteFfiInit();
    // No-isolate factory: queries complete as microtasks, which widget
    // tests (fake-async zone) can flush with pump().
    databaseFactory = databaseFactoryFfiNoIsolate;
    final dir = await Directory.systemTemp.createTemp('a4_capture_');
    await databaseFactory.setDatabasesPath(dir.path);
    final db = DatabaseHelper.instance;
    await db.insertStudent(
      sampleStudent('sample-1', 'Rahim Ahmad', 'SP24-BCS-143', '6th'),
    );
    await db.insertStudent(
      sampleStudent('sample-2', 'Ali Hassan', 'SP24-BCS-101', '6th'),
    );
  });

  test('Student maps to SQLite and Supabase rows', () {
    final student =
        sampleStudent('id-1', 'Rahim Ahmad', 'SP24-BCS-143', '6th');
    expect(student.toMap()['roll_number'], 'SP24-BCS-143');
    expect(student.toMap()['sync_status'], 'pending');
    expect(student.toSupabaseRow()['is_deleted'], isFalse);
  });

  testWidgets('capture 01 student list (local mode)', (tester) async {
    usePhoneSurface(tester);
    await pumpApp(tester);
    expect(find.textContaining('Local / offline mode'), findsOneWidget);
    expect(find.text('Rahim Ahmad'), findsOneWidget);
    await capture(tester, '01-student-list-local-mode.png');
  });

  testWidgets('capture 02 add student form', (tester) async {
    usePhoneSurface(tester);
    await pumpApp(tester);
    await tester.tap(find.text('Add Student'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).at(0), 'Usman Tariq');
    await tester.enterText(find.byType(TextFormField).at(1), 'SP24-BCS-103');
    await tester.enterText(find.byType(TextFormField).at(2), 'SP24-BCS-103');
    await tester.enterText(find.byType(TextFormField).at(3), '03007654321');
    await tester.enterText(
        find.byType(TextFormField).at(4), 'Computer Science');
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await capture(tester, '02-add-student-form.png');
  });

  testWidgets('capture 03 search student', (tester) async {
    usePhoneSurface(tester);
    await pumpApp(tester);
    await tester.enterText(find.byType(TextField).first, 'Rahim');
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    expect(find.text('Rahim Ahmad'), findsOneWidget);
    expect(find.text('Ali Hassan'), findsNothing);
    await capture(tester, '03-search-student.png');
  });

  testWidgets('capture 04 offline pending sync', (tester) async {
    usePhoneSurface(tester);
    await pumpApp(tester);
    await tester.tap(find.byIcon(Icons.sync).first);
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 300)),
    );
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('stay Pending'), findsWidgets);
    await capture(tester, '04-offline-pending-sync.png');
    await tester.pump(const Duration(seconds: 5));
  });

  testWidgets('capture 05 edit student', (tester) async {
    usePhoneSurface(tester);
    await pumpApp(tester);
    await tester.tap(find.text('Rahim Ahmad'));
    await tester.pumpAndSettle();
    expect(find.text('Edit Student'), findsOneWidget);
    await capture(tester, '05-edit-student.png');
  });

  testWidgets('capture 06 delete confirmation', (tester) async {
    usePhoneSurface(tester);
    await pumpApp(tester);
    await tester.longPress(find.text('Ali Hassan'));
    await tester.pumpAndSettle();
    expect(find.text('Delete Student'), findsOneWidget);
    await capture(tester, '06-delete-confirmation.png');
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
  });
}
