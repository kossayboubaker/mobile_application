import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:path/path.dart' as p;

import 'package:projetmobile/services/database_helper.dart';

void main() {
  setUpAll(() async {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;

    // Ensure a fresh database file so schema creation runs from scratch.
    // Done once before DatabaseHelper initializes its cached connection.
    final dbPath = p.join(await getDatabasesPath(), 'sport_energy.db');
    if (File(dbPath).existsSync()) {
      File(dbPath).deleteSync();
    }
  });

  test('insertPainReport round-trips via getPainReportsForUser', () async {
    final userId = 'test-user-pain-${DateTime.now().millisecondsSinceEpoch}';
    final db = DatabaseHelper();

    final id = await db.insertPainReport(
      userId: userId,
      zone: 'Genou droit',
      intensity: 7,
      type: 'Elancement',
      duration: '1-3 jours',
    );
    expect(id, greaterThan(0));

    final rows = await db.getPainReportsForUser(userId);
    expect(rows, hasLength(1));
    expect(rows.first['zone'], 'Genou droit');
    expect(rows.first['intensity'], 7);
    expect(rows.first['type'], 'Elancement');
    expect(rows.first['duration'], '1-3 jours');
    expect(rows.first['reportedAt'], isNotNull);
  });

  test('insertRpeSession round-trips via getRpeSessionsForUser', () async {
    final userId = 'test-user-rpe-${DateTime.now().millisecondsSinceEpoch}';
    final db = DatabaseHelper();

    final id = await db.insertRpeSession(
      userId: userId,
      rpe: 8,
      sleep: 'correct',
      feeling: 'fatigue',
    );
    expect(id, greaterThan(0));

    final rows = await db.getRpeSessionsForUser(userId);
    expect(rows, hasLength(1));
    expect(rows.first['rpe'], 8);
    expect(rows.first['sleep'], 'correct');
    expect(rows.first['feeling'], 'fatigue');
    expect(rows.first['recordedAt'], isNotNull);
  });
}
