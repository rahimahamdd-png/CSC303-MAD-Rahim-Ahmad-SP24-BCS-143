import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// One student record.
/// [id] is a UUID generated on the device, so the same record can be
/// upserted to Supabase again and again without creating duplicates.
class Student {
  final String id;
  final String name;
  final String rollNumber;
  final String registrationNumber;
  final String contact;
  final String department;
  final String semester;

  /// pending | syncing | synced | failed
  final String syncStatus;

  /// Soft-delete flag: 1 = deleted locally, delete still has to sync.
  final int isDeleted;

  /// ISO-8601 timestamp of the last local change (last-write-wins).
  final String updatedAt;

  const Student({
    required this.id,
    required this.name,
    required this.rollNumber,
    required this.registrationNumber,
    required this.contact,
    required this.department,
    required this.semester,
    this.syncStatus = 'pending',
    this.isDeleted = 0,
    required this.updatedAt,
  });

  Student copyWith({
    String? name,
    String? rollNumber,
    String? registrationNumber,
    String? contact,
    String? department,
    String? semester,
    String? syncStatus,
    int? isDeleted,
    String? updatedAt,
  }) {
    return Student(
      id: id,
      name: name ?? this.name,
      rollNumber: rollNumber ?? this.rollNumber,
      registrationNumber: registrationNumber ?? this.registrationNumber,
      contact: contact ?? this.contact,
      department: department ?? this.department,
      semester: semester ?? this.semester,
      syncStatus: syncStatus ?? this.syncStatus,
      isDeleted: isDeleted ?? this.isDeleted,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      'id': id,
      'name': name,
      'roll_number': rollNumber,
      'registration_number': registrationNumber,
      'contact': contact,
      'department': department,
      'semester': semester,
      'sync_status': syncStatus,
      'is_deleted': isDeleted,
      'updated_at': updatedAt,
    };
  }

  factory Student.fromMap(Map<String, Object?> map) {
    return Student(
      id: map['id'] as String,
      name: map['name'] as String,
      rollNumber: map['roll_number'] as String,
      registrationNumber: map['registration_number'] as String,
      contact: map['contact'] as String,
      department: map['department'] as String,
      semester: map['semester'] as String,
      syncStatus: (map['sync_status'] as String?) ?? 'pending',
      isDeleted: (map['is_deleted'] as int?) ?? 0,
      updatedAt: map['updated_at'] as String,
    );
  }

  /// Row sent to the Supabase `students` table (same column names).
  Map<String, Object?> toSupabaseRow() {
    return {
      'id': id,
      'name': name,
      'roll_number': rollNumber,
      'registration_number': registrationNumber,
      'contact': contact,
      'department': department,
      'semester': semester,
      'is_deleted': isDeleted == 1,
      'updated_at': updatedAt,
    };
  }
}

/// Local SQLite database — the app is fully functional offline.
/// Every change is saved here first with sync_status = 'pending',
/// then the SyncService uploads pending rows when internet is available.
class DatabaseHelper {
  DatabaseHelper._();
  static final DatabaseHelper instance = DatabaseHelper._();

  static const String _table = 'students';
  Database? _database;

  Future<Database> get database async {
    _database ??= await _openDatabase();
    return _database!;
  }

  Future<Database> _openDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = p.join(dbPath, 'student_records.db');
    return openDatabase(
      path,
      version: 1,
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE $_table (
            id TEXT PRIMARY KEY,
            name TEXT NOT NULL,
            roll_number TEXT NOT NULL,
            registration_number TEXT NOT NULL,
            contact TEXT NOT NULL,
            department TEXT NOT NULL,
            semester TEXT NOT NULL,
            sync_status TEXT NOT NULL DEFAULT 'pending',
            is_deleted INTEGER NOT NULL DEFAULT 0,
            updated_at TEXT NOT NULL
          )
        ''');
      },
    );
  }

  Future<void> insertStudent(Student student) async {
    final db = await database;
    await db.insert(
      _table,
      student.toMap(),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<void> updateStudent(Student student) async {
    final db = await database;
    await db.update(
      _table,
      student.toMap(),
      where: 'id = ?',
      whereArgs: [student.id],
    );
  }

  /// Soft delete: hide the record now, keep the row until the delete
  /// has been synced to Supabase, then remove it permanently.
  Future<void> softDeleteStudent(String id) async {
    final db = await database;
    await db.update(
      _table,
      {
        'is_deleted': 1,
        'sync_status': 'pending',
        'updated_at': DateTime.now().toUtc().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<void> hardDeleteStudent(String id) async {
    final db = await database;
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> setSyncStatus(String id, String status) async {
    final db = await database;
    await db.update(
      _table,
      {'sync_status': status},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Visible (not deleted) students, optionally filtered by [query]
  /// matching name, roll number, registration number or department.
  Future<List<Student>> getStudents({String query = ''}) async {
    final db = await database;
    final q = query.trim();
    final List<Map<String, Object?>> rows;
    if (q.isEmpty) {
      rows = await db.query(
        _table,
        where: 'is_deleted = 0',
        orderBy: 'name COLLATE NOCASE ASC',
      );
    } else {
      final like = '%$q%';
      rows = await db.query(
        _table,
        where: 'is_deleted = 0 AND (name LIKE ? OR roll_number LIKE ? '
            'OR registration_number LIKE ? OR department LIKE ?)',
        whereArgs: [like, like, like, like],
        orderBy: 'name COLLATE NOCASE ASC',
      );
    }
    return rows.map(Student.fromMap).toList();
  }

  /// Rows that still need to reach Supabase (new, edited, or deleted
  /// while offline, rows whose last sync attempt failed, and rows left
  /// in 'syncing' if the app was killed mid-sync — those are retried).
  Future<List<Student>> getPendingStudents() async {
    final db = await database;
    final rows = await db.query(
      _table,
      where: "sync_status IN ('pending', 'failed', 'syncing')",
      orderBy: 'updated_at ASC',
    );
    return rows.map(Student.fromMap).toList();
  }

  Future<int> countByStatus(String status) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $_table WHERE sync_status = ?',
      [status],
    );
    return (result.first['c'] as int?) ?? 0;
  }

  Future<int> countVisible() async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) AS c FROM $_table WHERE is_deleted = 0',
    );
    return (result.first['c'] as int?) ?? 0;
  }
}
