// Screenshot capture test (golden test).
// Regenerate the screenshots in ../screenshots with:
//   flutter test --update-goldens test/capture_test.dart
// The images are real renders of the app UI at phone size (390x844).
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_2_doctor_app/database_helper.dart';
import 'package:quiz_2_doctor_app/main.dart';
import 'package:quiz_2_doctor_app/models.dart';
import 'package:sqflite_common_ffi/sqflite_common_ffi.dart';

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

String isoDaysFromNow(int days) =>
    toIsoDate(DateTime.now().add(Duration(days: days)));

// Sample attachment image (a real PNG file already in the project).
const String kSampleAttachmentPath = 'test/sample_report.png';

Patient samplePatient() {
  return Patient(
    id: 1,
    name: 'Ali Hassan',
    age: 35,
    gender: 'Male',
    phone: '0300-1234567',
    disease: 'Diabetes',
    notes: 'Take medicine twice a day. Follow-up after one week.',
    appointmentDate: isoDaysFromNow(0),
    attachmentPath: kSampleAttachmentPath,
    attachmentName: 'blood-test-report.png',
  );
}

Widget wrap(Widget home) {
  return MaterialApp(
    title: 'Doctor App — Rahim Ahmad',
    debugShowCheckedModeBanner: false,
    theme: buildDoctorTheme(),
    home: home,
  );
}

Future<void> settleImages(WidgetTester tester) async {
  // Image.file loads/decodes with real async work; give it several
  // real-async windows interleaved with pumps so it is decoded
  // before the golden capture.
  for (int i = 0; i < 6; i++) {
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 250));
    });
    await tester.pump();
  }
}

void main() {
  setUpAll(() async {
    await loadRealFonts();
    // Real SQLite on the test machine (dev-only sqflite_common_ffi),
    // so the dashboard shows genuine data from DatabaseHelper.
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    final DatabaseHelper db = DatabaseHelper.instance;
    for (final Patient p in await db.getPatients()) {
      if (p.id != null) await db.deletePatient(p.id!);
    }
    await db.insertPatient(samplePatient());
    await db.insertPatient(Patient(
      name: 'Fatima Noor',
      age: 28,
      gender: 'Female',
      phone: '0321-7654321',
      disease: 'Fever',
      notes: 'Rest and fluids.',
      appointmentDate: isoDaysFromNow(0),
    ));
    await db.insertPatient(Patient(
      name: 'Ahmed Raza',
      age: 52,
      gender: 'Male',
      phone: '0333-9876543',
      disease: 'High Blood Pressure',
      notes: 'Check BP weekly.',
      appointmentDate: isoDaysFromNow(3),
    ));
  });

  testWidgets('01 dashboard patient list', (WidgetTester tester) async {
    setPhoneSize(tester);
    await tester.pumpWidget(const DoctorApp());
    await tester.pump();
    // Let the real SQLite queries finish, then settle the UI.
    await tester.runAsync(() async {
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    await tester.pumpAndSettle();
    expect(find.text('Ali Hassan'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/01-dashboard-patient-list.png'),
    );
  });

  testWidgets('02 add patient', (WidgetTester tester) async {
    setPhoneSize(tester);
    await tester.pumpWidget(wrap(const PatientFormScreen()));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Patient Name *'),
      'Usman Tariq',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Age *'),
      '41',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Phone Number *'),
      '0345-5551234',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Disease / Condition *'),
      'Asthma',
    );
    tester.binding.focusManager.primaryFocus?.unfocus();
    await tester.pumpAndSettle();
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/02-add-patient.png'),
    );
  });

  testWidgets('03 patient detail attachment', (WidgetTester tester) async {
    setPhoneSize(tester);
    await tester.pumpWidget(wrap(PatientDetailScreen(patient: samplePatient())));
    await tester.pumpAndSettle();
    await settleImages(tester);
    await tester.drag(
      find.byType(SingleChildScrollView),
      const Offset(0, -420),
    );
    await tester.pumpAndSettle();
    await settleImages(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/03-patient-detail-attachment.png'),
    );
  });

  testWidgets('04 edit patient', (WidgetTester tester) async {
    setPhoneSize(tester);
    await tester.pumpWidget(wrap(PatientFormScreen(patient: samplePatient())));
    await tester.pumpAndSettle();
    await settleImages(tester);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/04-edit-patient.png'),
    );
  });

  testWidgets('05 delete confirmation', (WidgetTester tester) async {
    setPhoneSize(tester);
    await tester.pumpWidget(wrap(PatientDetailScreen(patient: samplePatient())));
    await tester.pumpAndSettle();
    await settleImages(tester);
    await tester.tap(find.byIcon(Icons.delete_outline).first);
    await tester.pumpAndSettle();
    expect(find.text('Delete Patient?'), findsOneWidget);
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../screenshots/05-delete-confirmation.png'),
    );
  });
}
