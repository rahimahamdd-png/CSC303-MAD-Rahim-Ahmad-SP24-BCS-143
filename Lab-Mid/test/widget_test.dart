// Real tests for Lab-Mid PDF Reader & Utility - Rahim Ahmad SP24-BCS-143.
// sqflite_common_ffi (dev dependency only) runs real SQLite on the
// test machine, so these tests exercise the actual DatabaseHelper SQL.
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:pdf_reader_utility/database_helper.dart';
import 'package:pdf_reader_utility/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    tempDir = await Directory.systemTemp.createTemp('labmid_test_');
    await databaseFactory.setDatabasesPath(tempDir.path);
  });

  tearDownAll(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('PdfDocumentModel toMap/fromMap round-trip', () {
    final doc = PdfDocumentModel(
      id: 3,
      title: 'MAD Notes',
      filePath: '/docs/mad.pdf',
      tags: 'csc303',
      isFavorite: true,
      totalPages: 24,
      lastPage: 9,
      progress: 0.375,
      createdAt: '2026-12-20T09:00:00.000',
    );
    final restored = PdfDocumentModel.fromMap(doc.toMap());
    expect(restored.title, 'MAD Notes');
    expect(restored.isFavorite, isTrue);
    expect(restored.totalPages, 24);
    expect(restored.progress, closeTo(0.375, 0.0001));
  });

  test(
      'SQLite CRUD: documents, favorites, search, bookmarks, '
      'history, preferences', () async {
    final db = DatabaseHelper.instance;
    final id = await db.insertDocument(
      PdfDocumentModel(
        title: 'Mobile Application Development Notes',
        filePath: '/docs/mad.pdf',
        tags: 'csc303, flutter',
        createdAt: DateTime.now().toIso8601String(),
      ),
    );
    expect(id, greaterThan(0));

    expect(await db.getAllDocuments(), hasLength(1));
    expect(await db.searchDocuments('flutter'), hasLength(1));
    expect(await db.searchDocuments('no-such-doc'), isEmpty);

    await db.setFavorite(id, true);
    expect(await db.getFavorites(), hasLength(1));

    await db.updateReadingProgress(id: id, lastPage: 9, totalPages: 24);
    final doc = await db.getDocumentById(id);
    expect(doc!.lastPage, 9);
    expect(doc.progress, closeTo(9 / 24, 0.0001));
    expect(await db.getRecentDocuments(), hasLength(1));

    await db.addBookmark(
      BookmarkModel(
        documentId: id,
        page: 9,
        createdAt: DateTime.now().toIso8601String(),
      ),
    );
    expect(await db.isBookmarked(id, 9), isTrue);
    expect(await db.getBookmarks(id), hasLength(1));

    await db.addHistory(id, 9);
    final history = await db.getHistory();
    expect(
        history.single.documentTitle, 'Mobile Application Development Notes');

    await db.setPreference('theme_mode', 'dark');
    expect(await db.getPreference('theme_mode'), 'dark');

    await db.deleteDocument(id);
    expect(await db.getAllDocuments(), isEmpty);
    expect(await db.getBookmarks(id), isEmpty);
  });
}
