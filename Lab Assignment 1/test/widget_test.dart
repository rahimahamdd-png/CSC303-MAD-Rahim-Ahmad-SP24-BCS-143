// Real tests for Lab Assignment 1 (SQLite CRUD) - Rahim Ahmad SP24-BCS-143.
// sqflite_common_ffi (dev dependency only) runs real SQLite on the
// test machine, so the CRUD test below exercises the actual
// DatabaseHelper SQL, not a mock.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lab_assignment_1_sqlite_crud/database_helper.dart';
import 'package:lab_assignment_1_sqlite_crud/main.dart';
import 'package:lab_assignment_1_sqlite_crud/models.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  late Directory tempDir;

  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfiNoIsolate;
    tempDir = await Directory.systemTemp.createTemp('lab1_test_');
    await databaseFactory.setDatabasesPath(tempDir.path);
  });

  tearDownAll(() async {
    if (await tempDir.exists()) await tempDir.delete(recursive: true);
  });

  test('PersonRecord toMap/fromMap round-trip', () {
    const record = PersonRecord(
      id: 7,
      name: 'Rahim Ahmad',
      email: 'rahim@example.com',
      age: 22,
      imagePath: '/tmp/photo.png',
    );
    final restored = PersonRecord.fromMap(record.toMap());
    expect(restored.id, 7);
    expect(restored.name, 'Rahim Ahmad');
    expect(restored.email, 'rahim@example.com');
    expect(restored.age, 22);
    expect(restored.imagePath, '/tmp/photo.png');
  });

  test('SQLite CRUD: insert, read, search, update, delete', () async {
    final db = DatabaseHelper.instance;
    final id = await db.insertRecord(
      const PersonRecord(
        name: 'Rahim Ahmad',
        email: 'rahim@example.com',
        age: 22,
      ),
    );
    expect(id, greaterThan(0));

    var records = await db.getRecords();
    expect(records.map((r) => r.name), contains('Rahim Ahmad'));

    records = await db.getRecords(query: 'rahim@');
    expect(records, hasLength(1));

    await db.updateRecord(
      PersonRecord(
        id: id,
        name: 'Rahim Ahmad',
        email: 'rahim@example.com',
        age: 23,
      ),
    );
    records = await db.getRecords(query: 'Rahim');
    expect(records.single.age, 23);

    await db.deleteRecord(id);
    records = await db.getRecords(query: 'Rahim');
    expect(records, isEmpty);
  });

  testWidgets('Add Record form validates empty fields', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: RecordFormScreen()),
    );
    expect(find.text('Add Record'), findsWidgets);
    await tester.tap(find.widgetWithText(FilledButton, 'Add Record'));
    await tester.pump();
    expect(find.text('Name is required'), findsOneWidget);
    expect(find.text('Email is required'), findsOneWidget);
    expect(find.text('Age is required'), findsOneWidget);
  });
}
