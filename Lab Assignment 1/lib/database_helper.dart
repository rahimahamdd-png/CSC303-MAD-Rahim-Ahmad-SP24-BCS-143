import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Handles all SQLite operations for the records table.
/// Data stays saved on the device even after the app is closed.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const String _dbName = 'records.db';
  static const String table = 'records';
  Database? _database;

  Future<Database> get database async {
    _database ??= await _openDatabase();
    return _database!;
  }

  Future<Database> _openDatabase() async {
    final String dbPath = await getDatabasesPath();
    return openDatabase(
      p.join(dbPath, _dbName),
      version: 1,
      onCreate: (Database db, int version) async {
        await db.execute('''
          CREATE TABLE $table (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            email TEXT NOT NULL,
            age INTEGER NOT NULL,
            imagePath TEXT
          )
        ''');
      },
    );
  }

  /// CREATE — insert a new record, returns its id.
  Future<int> insertRecord(PersonRecord record) async {
    final Database db = await database;
    return db.insert(table, record.toMap()..remove('id'));
  }

  /// READ — all records, newest first. Optional search by name/email.
  Future<List<PersonRecord>> getRecords({String query = ''}) async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = query.trim().isEmpty
        ? await db.query(table, orderBy: 'id DESC')
        : await db.query(
            table,
            where: 'name LIKE ? OR email LIKE ?',
            whereArgs: <Object?>['%$query%', '%$query%'],
            orderBy: 'id DESC',
          );
    return rows.map(PersonRecord.fromMap).toList();
  }

  /// UPDATE — save changes of an existing record.
  Future<int> updateRecord(PersonRecord record) async {
    final Database db = await database;
    return db.update(
      table,
      record.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[record.id],
    );
  }

  /// DELETE — remove a record permanently.
  Future<int> deleteRecord(int id) async {
    final Database db = await database;
    return db.delete(table, where: 'id = ?', whereArgs: <Object?>[id]);
  }
}
