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

  test('insertBodyMeasurement round-trips via getBodyMeasurementsForUser',
      () async {
    final userId =
        'test-user-bm-${DateTime.now().millisecondsSinceEpoch}';
    final db = DatabaseHelper();

    final id = await db.insertBodyMeasurement(
      userId: userId,
      height: 175,
      weight: 72.5,
      imc: 23.7,
    );
    expect(id, greaterThan(0));

    final rows = await db.getBodyMeasurementsForUser(userId);
    expect(rows, hasLength(1));
    expect(rows.first['height'], 175.0);
    expect(rows.first['weight'], 72.5);
    // insertBodyMeasurement normalizes the stored IMC from height/weight
    // (the passed value is only validated against it, ±0.1).
    final expectedImc = 72.5 / (1.75 * 1.75);
    expect(rows.first['imc'] as num, closeTo(expectedImc, 0.0001));
    expect(rows.first['recordedAt'], isNotNull);
  });

  test('getBodyMeasurementsForUser returns rows ASC by recordedAt', () async {
    final userId =
        'test-user-bm-asc-${DateTime.now().millisecondsSinceEpoch}';
    final db = DatabaseHelper();

    await db.insertBodyMeasurement(
      userId: userId,
      height: 175,
      weight: 73,
      imc: 23.8,
      recordedAt: DateTime(2026, 1, 2),
    );
    await db.insertBodyMeasurement(
      userId: userId,
      height: 175,
      weight: 75,
      imc: 24.5,
      recordedAt: DateTime(2026, 1, 1),
    );
    await db.insertBodyMeasurement(
      userId: userId,
      height: 175,
      weight: 71,
      imc: 23.2,
      recordedAt: DateTime(2026, 1, 3),
    );

    final rows = await db.getBodyMeasurementsForUser(userId);
    expect(rows, hasLength(3));
    expect(rows[0]['recordedAt'], DateTime(2026, 1, 1).toIso8601String());
    expect(rows[1]['recordedAt'], DateTime(2026, 1, 2).toIso8601String());
    expect(rows[2]['recordedAt'], DateTime(2026, 1, 3).toIso8601String());
    expect(rows[0]['weight'], 75.0);
    expect(rows[1]['weight'], 73.0);
    expect(rows[2]['weight'], 71.0);
  });
}
