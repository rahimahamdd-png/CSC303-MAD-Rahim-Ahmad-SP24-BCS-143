import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// SQLite database helper (sqflite).
///
/// Tables:
///  documents(id, title, file_path, tags, description, is_favorite,
///            is_scanned, total_pages, last_page, progress,
///            created_at, last_opened_at)
///  bookmarks(id, document_id, page, note, created_at)
///  history(id, document_id, opened_at, last_page)
///  preferences(key, value)
class DatabaseHelper {
  DatabaseHelper._internal();
  static final DatabaseHelper instance = DatabaseHelper._internal();

  Database? _db;

  Future<Database> get database async {
    _db ??= await _initDb();
    return _db!;
  }

  Future<Database> _initDb() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'pdf_reader.db');
    return openDatabase(
      path,
      version: 1,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE documents(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            title TEXT NOT NULL,
            file_path TEXT NOT NULL,
            tags TEXT DEFAULT '',
            description TEXT DEFAULT '',
            is_favorite INTEGER DEFAULT 0,
            is_scanned INTEGER DEFAULT 0,
            total_pages INTEGER DEFAULT 0,
            last_page INTEGER DEFAULT 1,
            progress REAL DEFAULT 0,
            created_at TEXT NOT NULL,
            last_opened_at TEXT
          )
        ''');
        await db.execute('''
          CREATE TABLE bookmarks(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            document_id INTEGER NOT NULL,
            page INTEGER NOT NULL,
            note TEXT DEFAULT '',
            created_at TEXT NOT NULL,
            FOREIGN KEY(document_id) REFERENCES documents(id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE history(
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            document_id INTEGER NOT NULL,
            opened_at TEXT NOT NULL,
            last_page INTEGER DEFAULT 1,
            FOREIGN KEY(document_id) REFERENCES documents(id) ON DELETE CASCADE
          )
        ''');
        await db.execute('''
          CREATE TABLE preferences(
            key TEXT PRIMARY KEY,
            value TEXT
          )
        ''');
      },
    );
  }

  // ---------------- Documents (CRUD) ----------------

  Future<int> insertDocument(PdfDocumentModel doc) async {
    final db = await database;
    return db.insert('documents', doc.toMap());
  }

  Future<List<PdfDocumentModel>> getAllDocuments() async {
    final db = await database;
    final rows = await db.query('documents', orderBy: 'created_at DESC');
    return rows.map(PdfDocumentModel.fromMap).toList();
  }

  Future<List<PdfDocumentModel>> getFavorites() async {
    final db = await database;
    final rows = await db.query(
      'documents',
      where: 'is_favorite = 1',
      orderBy: 'title ASC',
    );
    return rows.map(PdfDocumentModel.fromMap).toList();
  }

  /// Recent documents: only those opened at least once, newest first.
  Future<List<PdfDocumentModel>> getRecentDocuments() async {
    final db = await database;
    final rows = await db.query(
      'documents',
      where: 'last_opened_at IS NOT NULL',
      orderBy: 'last_opened_at DESC',
    );
    return rows.map(PdfDocumentModel.fromMap).toList();
  }

  Future<List<PdfDocumentModel>> searchDocuments(String query) async {
    final db = await database;
    final like = '%${query.trim()}%';
    final rows = await db.query(
      'documents',
      where: 'title LIKE ? OR tags LIKE ? OR description LIKE ?',
      whereArgs: [like, like, like],
      orderBy: 'title ASC',
    );
    return rows.map(PdfDocumentModel.fromMap).toList();
  }

  Future<PdfDocumentModel?> getDocumentById(int id) async {
    final db = await database;
    final rows =
        await db.query('documents', where: 'id = ?', whereArgs: [id], limit: 1);
    if (rows.isEmpty) return null;
    return PdfDocumentModel.fromMap(rows.first);
  }

  Future<int> updateDocument(PdfDocumentModel doc) async {
    final db = await database;
    return db.update(
      'documents',
      doc.toMap(),
      where: 'id = ?',
      whereArgs: [doc.id],
    );
  }

  Future<int> deleteDocument(int id) async {
    final db = await database;
    // Bookmarks/history rows are removed by ON DELETE CASCADE,
    // but delete explicitly too so it works even if FK pragma is off.
    await db.delete('bookmarks', where: 'document_id = ?', whereArgs: [id]);
    await db.delete('history', where: 'document_id = ?', whereArgs: [id]);
    return db.delete('documents', where: 'id = ?', whereArgs: [id]);
  }

  Future<void> setFavorite(int id, bool value) async {
    final db = await database;
    await db.update(
      'documents',
      {'is_favorite': value ? 1 : 0},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Save reading position: last page, total pages, progress and
  /// last-opened timestamp. Called when a document is opened and
  /// whenever the page changes in the reader.
  Future<void> updateReadingProgress({
    required int id,
    required int lastPage,
    required int totalPages,
  }) async {
    final db = await database;
    final double progress = totalPages > 0
        ? (lastPage / totalPages).clamp(0.0, 1.0).toDouble()
        : 0.0;
    await db.update(
      'documents',
      {
        'last_page': lastPage,
        'total_pages': totalPages,
        'progress': progress,
        'last_opened_at': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // ---------------- Bookmarks ----------------

  Future<int> addBookmark(BookmarkModel bookmark) async {
    final db = await database;
    return db.insert('bookmarks', bookmark.toMap());
  }

  Future<List<BookmarkModel>> getBookmarks(int documentId) async {
    final db = await database;
    final rows = await db.query(
      'bookmarks',
      where: 'document_id = ?',
      whereArgs: [documentId],
      orderBy: 'page ASC',
    );
    return rows.map(BookmarkModel.fromMap).toList();
  }

  Future<List<BookmarkModel>> getAllBookmarks() async {
    final db = await database;
    final rows = await db.query('bookmarks', orderBy: 'created_at DESC');
    return rows.map(BookmarkModel.fromMap).toList();
  }

  Future<bool> isBookmarked(int documentId, int page) async {
    final db = await database;
    final rows = await db.query(
      'bookmarks',
      where: 'document_id = ? AND page = ?',
      whereArgs: [documentId, page],
      limit: 1,
    );
    return rows.isNotEmpty;
  }

  Future<int> removeBookmark(int documentId, int page) async {
    final db = await database;
    return db.delete(
      'bookmarks',
      where: 'document_id = ? AND page = ?',
      whereArgs: [documentId, page],
    );
  }

  Future<int> deleteBookmarkById(int id) async {
    final db = await database;
    return db.delete('bookmarks', where: 'id = ?', whereArgs: [id]);
  }

  // ---------------- History ----------------

  Future<int> addHistory(int documentId, int lastPage) async {
    final db = await database;
    return db.insert('history', {
      'document_id': documentId,
      'opened_at': DateTime.now().toIso8601String(),
      'last_page': lastPage,
    });
  }

  Future<List<HistoryEntry>> getHistory() async {
    final db = await database;
    final rows = await db.rawQuery('''
      SELECT h.id, h.document_id, h.opened_at, h.last_page,
             d.title AS document_title
      FROM history h
      LEFT JOIN documents d ON d.id = h.document_id
      ORDER BY h.opened_at DESC
    ''');
    return rows.map(HistoryEntry.fromMap).toList();
  }

  Future<void> clearHistory() async {
    final db = await database;
    await db.delete('history');
  }

  // ---------------- Preferences ----------------

  Future<void> setPreference(String key, String value) async {
    final db = await database;
    await db.insert(
      'preferences',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<String?> getPreference(String key) async {
    final db = await database;
    final rows = await db.query(
      'preferences',
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }
}
