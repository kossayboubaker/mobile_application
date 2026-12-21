import 'package:sqflite/sqflite.dart';

Future<void> addMissingUserProfileColumns(Database db) async {
  final columns = await db.rawQuery('PRAGMA table_info(users)');
  final existingColumns = columns
      .map((column) => column['name'] as String)
      .toSet();
  const profileColumns = {
    'height': 'REAL',
    'weight': 'REAL',
    'age': 'INTEGER',
    'gender': 'TEXT',
  };

  for (final column in profileColumns.entries) {
    if (existingColumns.add(column.key)) {
      await db.execute(
        'ALTER TABLE users ADD COLUMN ${column.key} ${column.value}',
      );
    }
  }
}

Future<void> addBodyMeasurementMetadata(Database db) async {
  final columns = await db.rawQuery('PRAGMA table_info(body_measurements)');
  final existingColumns = columns
      .map((column) => column['name'] as String)
      .toSet();

  if (existingColumns.add('source')) {
    await db.execute(
      "ALTER TABLE body_measurements ADD COLUMN source TEXT NOT NULL DEFAULT 'manual'",
    );
  }
  if (existingColumns.add('isValidated')) {
    await db.execute(
      'ALTER TABLE body_measurements ADD COLUMN isValidated INTEGER NOT NULL DEFAULT 0',
    );
  }
}

Future<void> createPoseSessionsTable(Database db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS pose_sessions(
      id TEXT PRIMARY KEY,
      userId TEXT NOT NULL,
      exerciseId TEXT NOT NULL,
      exerciseName TEXT NOT NULL,
      startedAt TEXT NOT NULL,
      endedAt TEXT NOT NULL,
      repetitions INTEGER NOT NULL,
      metrics TEXT NOT NULL,
      modelVersion TEXT NOT NULL,
      confidence REAL,
      consentRef TEXT NOT NULL
    )
  ''');
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_pose_sessions_user ON pose_sessions(userId, endedAt DESC)',
  );
}

Future<void> createMealAnalysesTable(Database db) async {
  await db.execute('''
    CREATE TABLE IF NOT EXISTS meal_analyses(
      id TEXT PRIMARY KEY,
      userId TEXT NOT NULL,
      analyzedAt TEXT NOT NULL,
      source TEXT NOT NULL,
      confirmedFoods TEXT NOT NULL,
      nutritionRange TEXT NOT NULL,
      modelVersion TEXT NOT NULL,
      consentRef TEXT NOT NULL
    )
  ''');
  await db.execute(
    'CREATE INDEX IF NOT EXISTS idx_meal_analyses_user ON meal_analyses(userId, analyzedAt DESC)',
  );
}
