// Screenshot capture tests for Lab-Mid - Rahim Ahmad SP24-BCS-143.
//
// These are REAL captures of the actual app screens (golden tests at
// 390x844, devicePixelRatio 2), seeded with sample documents in a real
// SQLite database (sqflite_common_ffi, dev dependency only). They are
// skipped in a normal `flutter test` run because golden images depend
// on the host fonts/platform. Regenerate the screenshots/ PNGs with:
//
//   flutter test --update-goldens --dart-define=CAPTURE_SCREENSHOTS=true test/capture_test.dart
//
// Note: there is deliberately no 02-reader capture here. The
// Syncfusion PDF viewer renders through a platform view and the PDF
// page does not rasterize inside a widget test (blank page), so
// screenshots/02-reader.png remains a labelled preview mockup in the
// README instead of a misleading blank capture. The bookmarks sheet
// (03) is a real capture; the page behind it is blank for the same
// reason.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:pdf_reader_utility/database_helper.dart';
import 'package:pdf_reader_utility/main.dart';
import 'package:pdf_reader_utility/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const bool _capture = bool.fromEnvironment('CAPTURE_SCREENSHOTS');

void main() {
  late Directory tempDir;
  late int madDocId;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    tempDir = await Directory.systemTemp.createTemp('labmid_capture_');
    await databaseFactory.setDatabasesPath(tempDir.path);
    await loadCaptureFonts();

    // A real sample PDF file for the reader document.
    final pdfPath = '${tempDir.path}/mad_notes.pdf';
    final pdf = pw.Document();
    for (var page = 1; page <= 24; page++) {
      pdf.addPage(pw.Page(
        build: (context) => pw.Center(
          child: pw.Text(
            'Mobile Application Development\nPage $page',
            style: const pw.TextStyle(fontSize: 24),
          ),
        ),
      ));
    }
    await File(pdfPath).writeAsBytes(await pdf.save());

    final db = DatabaseHelper.instance;
    madDocId = await db.insertDocument(PdfDocumentModel(
      title: 'MAD Notes - CSC303',
      filePath: pdfPath,
      tags: 'csc303, flutter',
      description: 'Lab Mid course notes',
      isFavorite: true,
      totalPages: 24,
      lastPage: 9,
      progress: 9 / 24,
      createdAt: '2026-12-20T09:00:00.000',
      lastOpenedAt: '2026-12-20T10:15:00.000',
    ));
    await db.insertDocument(PdfDocumentModel(
      title: 'Database Lecture 5',
      filePath: '${tempDir.path}/database.pdf',
      tags: 'database, sqlite',
      isFavorite: true,
      totalPages: 18,
      lastPage: 18,
      progress: 1.0,
      createdAt: '2026-12-19T09:00:00.000',
      lastOpenedAt: '2026-12-19T11:00:00.000',
    ));
    await db.insertDocument(PdfDocumentModel(
      title: 'OS Chapter 3',
      filePath: '${tempDir.path}/os.pdf',
      tags: 'os, processes',
      totalPages: 32,
      lastPage: 4,
      progress: 4 / 32,
      createdAt: '2026-12-18T09:00:00.000',
    ));
    await db.insertDocument(PdfDocumentModel(
      title: 'Scan 20 Dec 09:30',
      filePath: '${tempDir.path}/scan.pdf',
      tags: 'scanned',
      description: 'Captured with camera',
      isScanned: true,
      totalPages: 1,
      lastPage: 1,
      progress: 1.0,
      createdAt: '2026-12-20T09:30:00.000',
    ));
    await db.addBookmark(BookmarkModel(
      documentId: madDocId,
      page: 3,
      createdAt: '2026-12-20T10:00:00.000',
    ));
    await db.addBookmark(BookmarkModel(
      documentId: madDocId,
      page: 9,
      createdAt: '2026-12-20T10:10:00.000',
    ));
  });

  tearDownAll(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  testWidgets('capture 01 library', (tester) async {
    setCaptureSurface(tester);
    await tester.pumpWidget(const PdfReaderApp());
    await settleReal(tester);
    expect(find.text('PDF Library'), findsOneWidget);
    await expectLater(
      find.byType(PdfReaderApp),
      matchesGoldenFile('../screenshots/01-library.png'),
    );
  }, skip: !_capture);

  testWidgets('capture 03 bookmarks', (tester) async {
    setCaptureSurface(tester);
    await tester.pumpWidget(const PdfReaderApp());
    await settleReal(tester);
    await tester.tap(find.text('MAD Notes - CSC303').first);
    await settleReal(tester);
    await tester.tap(find.byIcon(Icons.bookmarks_outlined));
    await settleReal(tester);
    await expectLater(
      find.byType(PdfReaderApp),
      matchesGoldenFile('../screenshots/03-bookmarks.png'),
    );
  }, skip: !_capture);

  testWidgets('capture 04 scanner', (tester) async {
    setCaptureSurface(tester);
    await tester.pumpWidget(const PdfReaderApp());
    await settleReal(tester);
    await tester.tap(find.text('Scanner'));
    await settleReal(tester);
    expect(find.text('Document Scanner'), findsOneWidget);
    await expectLater(
      find.byType(PdfReaderApp),
      matchesGoldenFile('../screenshots/04-scanner.png'),
    );
  }, skip: !_capture);

  testWidgets('capture 05 settings dark theme', (tester) async {
    setCaptureSurface(tester);
    await tester.pumpWidget(const PdfReaderApp());
    await settleReal(tester);
    await tester.tap(find.text('Settings'));
    await settleReal(tester);
    await tester.tap(find.byType(Switch).first);
    await settleReal(tester);
    // Let the light->dark theme transition finish so text colours
    // are fully in dark mode in the capture.
    await tester.pump(const Duration(seconds: 1));
    await tester.pump(const Duration(seconds: 1));
    await expectLater(
      find.byType(PdfReaderApp),
      matchesGoldenFile('../screenshots/05-settings-theme.png'),
    );
    // Restore light theme preference for any later capture.
    await tester.runAsync(
        () => DatabaseHelper.instance.setPreference('theme_mode', 'light'));
  }, skip: !_capture);

  testWidgets('capture 06 search favorites', (tester) async {
    setCaptureSurface(tester);
    await tester.pumpWidget(const PdfReaderApp());
    await settleReal(tester);
    await tester.enterText(find.byType(TextField).first, 'Database');
    await settleReal(tester);
    expect(find.text('Database Lecture 5'), findsOneWidget);
    await expectLater(
      find.byType(PdfReaderApp),
      matchesGoldenFile('../screenshots/06-search-favorites.png'),
    );
  }, skip: !_capture);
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
