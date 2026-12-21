import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/services/database_migrations.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  test(
    'adds missing profile columns and preserves existing user data',
    () async {
      final db = await openDatabase(
        inMemoryDatabasePath,
        singleInstance: false,
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
          CREATE TABLE users(
            idUtilisateur TEXT PRIMARY KEY,
            email TEXT NOT NULL,
            height REAL
          )
        ''');
          await db.insert('users', {
            'idUtilisateur': 'existing-user',
            'email': 'user@example.test',
            'height': 175,
          });
        },
      );

      try {
        await addMissingUserProfileColumns(db);
        await addMissingUserProfileColumns(db);

        final columns = await db.rawQuery('PRAGMA table_info(users)');
        final names = columns.map((column) => column['name']).toSet();
        expect(names, containsAll(['height', 'weight', 'age', 'gender']));

        final users = await db.query('users');
        expect(users, hasLength(1));
        expect(users.single['email'], 'user@example.test');
        expect(users.single['height'], 175);
        expect(users.single['weight'], isNull);
      } finally {
        await db.close();
      }
    },
  );

  test(
    'adds measurement provenance without changing existing history',
    () async {
      final db = await openDatabase(
        inMemoryDatabasePath,
        singleInstance: false,
        version: 1,
        onCreate: (db, version) async {
          await db.execute('''
          CREATE TABLE body_measurements(
            id INTEGER PRIMARY KEY,
            userId TEXT NOT NULL,
            height REAL NOT NULL,
            weight REAL NOT NULL,
            imc REAL NOT NULL,
            recordedAt TEXT NOT NULL
          )
        ''');
          await db.insert('body_measurements', {
            'id': 1,
            'userId': 'existing-user',
            'height': 175,
            'weight': 70,
            'imc': 22.86,
            'recordedAt': '2026-01-01T00:00:00.000',
          });
        },
      );

      try {
        await addBodyMeasurementMetadata(db);
        await addBodyMeasurementMetadata(db);
        final row = (await db.query('body_measurements')).single;
        expect(row['source'], 'manual');
        expect(row['isValidated'], 0);
        expect(row['imc'], 22.86);
      } finally {
        await db.close();
      }
    },
  );

  test('creates the local pose-session history idempotently', () async {
    final db = await openDatabase(
      inMemoryDatabasePath,
      singleInstance: false,
      version: 1,
    );

    try {
      await createPoseSessionsTable(db);
      await createPoseSessionsTable(db);

      final columns = await db.rawQuery('PRAGMA table_info(pose_sessions)');
      final names = columns.map((column) => column['name']).toSet();
      expect(
        names,
        containsAll([
          'id',
          'userId',
          'exerciseId',
          'repetitions',
          'metrics',
          'modelVersion',
          'confidence',
          'consentRef',
        ]),
      );
    } finally {
      await db.close();
    }
  });

  test('creates owner-scoped meal analysis history idempotently', () async {
    final db = await openDatabase(
      inMemoryDatabasePath,
      singleInstance: false,
      version: 1,
    );

    try {
      await createMealAnalysesTable(db);
      await createMealAnalysesTable(db);

      final columns = await db.rawQuery('PRAGMA table_info(meal_analyses)');
      final names = columns.map((column) => column['name']).toSet();
      expect(
        names,
        containsAll([
          'id',
          'userId',
          'analyzedAt',
          'source',
          'confirmedFoods',
          'nutritionRange',
          'modelVersion',
          'consentRef',
        ]),
      );
      expect(names, isNot(contains('imagePath')));
      expect(names, isNot(contains('imageBytes')));
    } finally {
      await db.close();
    }
  });
}
