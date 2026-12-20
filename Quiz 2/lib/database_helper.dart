import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// Handles all SQLite operations for the patients table.
/// Works fully offline; data persists after the app is closed.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const String _dbName = 'doctor_app.db';
  static const String table = 'patients';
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
            age INTEGER NOT NULL,
            gender TEXT NOT NULL,
            phone TEXT NOT NULL,
            disease TEXT NOT NULL,
            notes TEXT,
            appointmentDate TEXT NOT NULL,
            attachmentPath TEXT,
            attachmentName TEXT
          )
        ''');
      },
    );
  }

  /// CREATE — add a new patient.
  Future<int> insertPatient(Patient patient) async {
    final Database db = await database;
    return db.insert(table, patient.toMap()..remove('id'));
  }

  /// READ — all patients ordered by appointment date.
  /// Optional search by name, phone or disease.
  Future<List<Patient>> getPatients({String query = ''}) async {
    final Database db = await database;
    final List<Map<String, Object?>> rows = query.trim().isEmpty
        ? await db.query(table, orderBy: 'appointmentDate ASC, id DESC')
        : await db.query(
            table,
            where: 'name LIKE ? OR phone LIKE ? OR disease LIKE ?',
            whereArgs: <Object?>['%$query%', '%$query%', '%$query%'],
            orderBy: 'appointmentDate ASC, id DESC',
          );
    return rows.map(Patient.fromMap).toList();
  }

  /// UPDATE — save changes of an existing patient.
  Future<int> updatePatient(Patient patient) async {
    final Database db = await database;
    return db.update(
      table,
      patient.toMap(),
      where: 'id = ?',
      whereArgs: <Object?>[patient.id],
    );
  }

  /// DELETE — remove a patient permanently.
  Future<int> deletePatient(int id) async {
    final Database db = await database;
    return db.delete(table, where: 'id = ?', whereArgs: <Object?>[id]);
  }

  /// Dashboard counts: total patients and today's appointments.
  Future<Map<String, int>> getCounts() async {
    final Database db = await database;
    final DateTime now = DateTime.now();
    final String today =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final List<Map<String, Object?>> totalRows =
        await db.rawQuery('SELECT COUNT(*) AS c FROM $table');
    final List<Map<String, Object?>> todayRows = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $table WHERE appointmentDate = ?',
      <Object?>[today],
    );
    return <String, int>{
      'total': (totalRows.first['c'] as int?) ?? 0,
      'today': (todayRows.first['c'] as int?) ?? 0,
    };
  }
}
