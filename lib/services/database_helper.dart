import 'dart:convert';
import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';
import '../models/utilisateur.dart';
import '../models/body_measurement.dart';
import '../models/meal_analysis.dart';
import 'database_migrations.dart';

class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;
  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    if (kIsWeb) {
      databaseFactory = databaseFactoryFfiWeb;
    } else if (Platform.isWindows || Platform.isLinux || Platform.isMacOS) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    final String path = kIsWeb
        ? 'sport_energy.db'
        : join(await getDatabasesPath(), 'sport_energy.db');
    final db = await openDatabase(
      path,
      version: 13,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );

    // Defensive: ensure workout tables exist
    // even if onUpgrade didn't run on an older DB schema.
    await _createWorkoutTables(db);

    // Defensive: ensure program_assignments and nutrition tables exist
    // even if onUpgrade didn't run on an older DB schema.
    await db.execute('''
      CREATE TABLE IF NOT EXISTS program_assignments(
        programId TEXT NOT NULL,
        athleteId TEXT NOT NULL,
        coachId TEXT,
        assignedAt TEXT NOT NULL,
        PRIMARY KEY (programId, athleteId),
        FOREIGN KEY (athleteId) REFERENCES users(idUtilisateur),
        FOREIGN KEY (programId) REFERENCES workouts(id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS meals(
        id TEXT PRIMARY KEY,
        name TEXT,
        description TEXT,
        calories INTEGER,
        protein REAL,
        carbs REAL,
        fats REAL,
        imageUrl TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS meal_assignments(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        mealId TEXT,
        athleteId TEXT,
        assignedAt INTEGER
      )
    ''');

    // Feedback tables (pain reports + RPE sessions) — v7
    await _createFeedbackTables(db);

    // Body measurements — v8
    await _createBodyMeasurementsTable(db);
    await addBodyMeasurementMetadata(db);

    await createPoseSessionsTable(db);
    await createMealAnalysesTable(db);

    // v13: completed_sessions_local for offline fallback
    await _createCompletedSessionsLocalTable(db);
    // v13: water_tracking for persistent hydration
    await _createWaterTrackingTable(db);
    // teams table (defensive — also created in _onCreate)
    await _createTeamsTable(db);

    return db;
  }

  Future<void> _createCompletedSessionsLocalTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS completed_sessions_local (
        id TEXT PRIMARY KEY,
        athlete_id TEXT NOT NULL,
        workout_id TEXT NOT NULL,
        workout_name TEXT,
        completed_at TEXT NOT NULL,
        duration_minutes INTEGER DEFAULT 0,
        rpe INTEGER,
        estimated_calories INTEGER DEFAULT 0,
        synced INTEGER DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_completed_sessions_athlete ON completed_sessions_local(athlete_id)',
    );
  }

  Future<void> _createWaterTrackingTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS water_tracking (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId TEXT NOT NULL,
        glasses INTEGER NOT NULL DEFAULT 0,
        date TEXT NOT NULL,
        UNIQUE(userId, date)
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_water_tracking_user ON water_tracking(userId)',
    );
  }

  Future<void> _createTeamsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS teams (
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT,
        type TEXT NOT NULL DEFAULT 'Public',
        createdBy TEXT,
        createdAt TEXT NOT NULL
      )
    ''');
  }

  Future<int> insertTeam({
    required String id,
    required String name,
    required String description,
    required String type,
    String? createdBy,
  }) async {
    final db = await database;
    return db.insert(
      'teams',
      {
        'id': id,
        'name': name,
        'description': description,
        'type': type,
        'createdBy': createdBy,
        'createdAt': DateTime.now().toIso8601String(),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> saveWaterIntake(String userId, int glasses, String date) async {
    final db = await database;
    return db.insert(
      'water_tracking',
      {'userId': userId, 'glasses': glasses, 'date': date},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> getWaterIntake(String userId, String date) async {
    final db = await database;
    final rows = await db.query(
      'water_tracking',
      where: 'userId = ? AND date = ?',
      whereArgs: [userId, date],
      limit: 1,
    );
    if (rows.isEmpty) return 0;
    return (rows.first['glasses'] as int?) ?? 0;
  }

  Future<int> saveCompletedSessionLocal({
    required String id,
    required String athleteId,
    required String workoutId,
    required String workoutName,
    required DateTime completedAt,
    required int durationMinutes,
    int? rpe,
    int estimatedCalories = 0,
  }) async {
    final db = await database;
    return db.insert(
      'completed_sessions_local',
      {
        'id': id,
        'athlete_id': athleteId,
        'workout_id': workoutId,
        'workout_name': workoutName,
        'completed_at': completedAt.toIso8601String(),
        'duration_minutes': durationMinutes,
        'rpe': rpe,
        'estimated_calories': estimatedCalories,
        'synced': 0,
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  Future<int> countCompletedSessionsForAthlete(String athleteId) async {
    final db = await database;
    final result = await db.rawQuery(
      'SELECT COUNT(*) as count FROM completed_sessions_local WHERE athlete_id = ?',
      [athleteId],
    );
    return result.first['count'] as int? ?? 0;
  }

  Future<void> _createFeedbackTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pain_reports(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId TEXT NOT NULL,
        zone TEXT NOT NULL,
        intensity INTEGER NOT NULL,
        type TEXT,
        duration TEXT,
        reportedAt TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS rpe_sessions(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId TEXT NOT NULL,
        rpe INTEGER NOT NULL,
        sleep TEXT,
        feeling TEXT,
        recordedAt TEXT NOT NULL
      )
    ''');
  }

  // Body measurements — v8
  Future<void> _createBodyMeasurementsTable(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS body_measurements(
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        userId TEXT NOT NULL,
        height REAL NOT NULL,
        weight REAL NOT NULL,
        imc REAL NOT NULL,
        recordedAt TEXT NOT NULL,
        source TEXT NOT NULL DEFAULT 'manual',
        isValidated INTEGER NOT NULL DEFAULT 0
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_body_measurements_user ON body_measurements(userId)',
    );
  }

  Future<void> _createWorkoutTables(Database db) async {
    // Workouts table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS workouts(
        id TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        description TEXT NOT NULL,
        imageUrl TEXT,
        totalDuration INTEGER NOT NULL,
        difficulty TEXT NOT NULL,
        caloriesBurned INTEGER NOT NULL,
        createdAt TEXT NOT NULL,
        updatedAt TEXT NOT NULL
      )
    ''');

    // Exercises table
    await db.execute('''
      CREATE TABLE IF NOT EXISTS exercises(
        id TEXT PRIMARY KEY,
        workoutId TEXT NOT NULL,
        name TEXT NOT NULL,
        category TEXT NOT NULL,
        description TEXT NOT NULL,
        imageUrl TEXT,
        videoUrl TEXT,
        difficulty TEXT NOT NULL,
        duration INTEGER NOT NULL,
        repetitions INTEGER NOT NULL,
        sets INTEGER NOT NULL,
        instructions TEXT NOT NULL,
        FOREIGN KEY (workoutId) REFERENCES workouts (id) ON DELETE CASCADE
      )
    ''');

    // Indexes for filtered/joined columns
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_workouts_difficulty ON workouts(difficulty)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_exercises_workout ON exercises(workoutId)',
    );
  }

  Future<void> _onCreate(Database db, int version) async {
    await db.execute('''
      CREATE TABLE users(
        idUtilisateur TEXT PRIMARY KEY,
        nom TEXT NOT NULL,
        prenom TEXT NOT NULL,
        email TEXT UNIQUE NOT NULL,
        motDePasse TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'Athlete',
        createdAt TEXT NOT NULL,
        isActive INTEGER NOT NULL DEFAULT 1,
        preferences TEXT,
        profileImage TEXT,
        bio TEXT,
        height REAL,
        weight REAL,
        age INTEGER,
        gender TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE coach_athletes(
        coachId TEXT NOT NULL,
        athleteId TEXT NOT NULL,
        PRIMARY KEY (coachId, athleteId),
        FOREIGN KEY (coachId) REFERENCES users(idUtilisateur),
        FOREIGN KEY (athleteId) REFERENCES users(idUtilisateur)
      )
    ''');

    await db.execute('''
      CREATE TABLE training_programs(
        id TEXT PRIMARY KEY,
        coachId TEXT NOT NULL,
        name TEXT NOT NULL,
        goal TEXT,
        duration INTEGER NOT NULL,
        exerciseIds TEXT NOT NULL,
        schedule TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE coach_notes(
        id TEXT PRIMARY KEY,
        coachId TEXT NOT NULL,
        athleteId TEXT NOT NULL,
        note TEXT NOT NULL,
        timestamp TEXT NOT NULL
      )
    ''');

    // Workout tables must exist BEFORE program_assignments (FK references workouts(id))
    await _createWorkoutTables(db);
    await db.execute('''
      CREATE TABLE program_assignments(
        programId TEXT NOT NULL,
        athleteId TEXT NOT NULL,
        coachId TEXT,
        assignedAt TEXT NOT NULL,
        PRIMARY KEY (programId, athleteId),
        FOREIGN KEY (athleteId) REFERENCES users(idUtilisateur),
        FOREIGN KEY (programId) REFERENCES workouts(id)
      )
    ''');

    await _createDefaultAdmin(db);

    // Indexes for filtered/joined columns
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_users_email ON users(email)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_users_role ON users(role)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_program_assignments_athlete ON program_assignments(athleteId)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_program_assignments_program ON program_assignments(programId)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_coach_athletes_coach ON coach_athletes(coachId)',
    );
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_coach_athletes_athlete ON coach_athletes(athleteId)',
    );

    await _createFeedbackTables(db);

    // Body measurements — v8
    await _createBodyMeasurementsTable(db);
    await createPoseSessionsTable(db);
    await createMealAnalysesTable(db);

    // v13: offline fallback tables
    await _createCompletedSessionsLocalTable(db);
    await _createWaterTrackingTable(db);
    await _createTeamsTable(db);
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS coach_athletes(
          coachId TEXT NOT NULL,
          athleteId TEXT NOT NULL,
          PRIMARY KEY (coachId, athleteId),
          FOREIGN KEY (coachId) REFERENCES users(idUtilisateur),
          FOREIGN KEY (athleteId) REFERENCES users(idUtilisateur)
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS training_programs(
          id TEXT PRIMARY KEY,
          coachId TEXT NOT NULL,
          name TEXT NOT NULL,
          goal TEXT,
          duration INTEGER NOT NULL,
          exerciseIds TEXT NOT NULL,
          schedule TEXT
        )
      ''');

      await db.execute('''
        CREATE TABLE IF NOT EXISTS coach_notes(
          id TEXT PRIMARY KEY,
          coachId TEXT NOT NULL,
          athleteId TEXT NOT NULL,
          note TEXT NOT NULL,
          timestamp TEXT NOT NULL
        )
      ''');
      await db.execute('''
        CREATE TABLE IF NOT EXISTS program_assignments(
          programId TEXT NOT NULL,
          athleteId TEXT NOT NULL,
          coachId TEXT,
          assignedAt TEXT NOT NULL,
          PRIMARY KEY (programId, athleteId),
          FOREIGN KEY (athleteId) REFERENCES users(idUtilisateur),
          FOREIGN KEY (programId) REFERENCES workouts(id)
        )
      ''');
    }

    // Ensure program_assignments exists for databases at version 2
    if (oldVersion < 3) {
      await db.execute('''
        CREATE TABLE IF NOT EXISTS program_assignments(
          programId TEXT NOT NULL,
          athleteId TEXT NOT NULL,
          coachId TEXT,
          assignedAt TEXT NOT NULL,
          PRIMARY KEY (programId, athleteId),
          FOREIGN KEY (athleteId) REFERENCES users(idUtilisateur),
          FOREIGN KEY (programId) REFERENCES workouts(id)
        )
      ''');
    }

    // Add IMC fields to users table for version 4
    if (oldVersion < 4) {
      await addMissingUserProfileColumns(db);
    }

    if (oldVersion < 5) {
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_users_email ON users(email)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_users_role ON users(role)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_program_assignments_athlete ON program_assignments(athleteId)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_program_assignments_program ON program_assignments(programId)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_coach_athletes_coach ON coach_athletes(coachId)',
      );
      await db.execute(
        'CREATE INDEX IF NOT EXISTS idx_coach_athletes_athlete ON coach_athletes(athleteId)',
      );
    }

    // v6: workout/exercises tables now managed by DatabaseHelper (unified connection)
    if (oldVersion < 6) {
      await _createWorkoutTables(db);
    }

    // v7: pain reports + RPE sessions
    if (oldVersion < 7) {
      await _createFeedbackTables(db);
    }

    // v8: body measurements
    if (oldVersion < 8) {
      await _createBodyMeasurementsTable(db);
    }

    // v9: provenance and validation state for body measurements.
    if (oldVersion < 9) {
      await _createBodyMeasurementsTable(db);
      await addBodyMeasurementMetadata(db);
    }

    if (oldVersion < 10) {
      await createPoseSessionsTable(db);
    }

    if (oldVersion < 11) {
      await createMealAnalysesTable(db);
    }

    // v12: migrate all bcrypt hashes to SHA-256 (bcrypt not supported on web)
    if (oldVersion < 12) {
      final sha256AdminHash = sha256.convert(utf8.encode('sport_energy_salt_v1123456')).toString();
      // Update admin password to SHA-256
      await db.update(
        'users',
        {'motDePasse': sha256AdminHash},
        where: 'idUtilisateur = ?',
        whereArgs: ['admin-uuid'],
      );
      // For other users whose password starts with $2 (bcrypt), 
      // reset to a placeholder — they will need to re-register
      // Note: we cannot reverse bcrypt, so affected users need to create a new account
      final bcryptUsers = await db.query(
        'users',
        where: "motDePasse LIKE '\$2%'",
      );
      for (final user in bcryptUsers) {
        final email = user['email'] as String;
        // Set a known default: SHA-256 of 'resetpassword123'  
        final newHash = sha256.convert(utf8.encode('sport_energy_salt_v1resetpassword123')).toString();
        await db.update(
          'users',
          {'motDePasse': newHash},
          where: 'idUtilisateur = ?',
          whereArgs: [user['idUtilisateur']],
        );
        debugPrint('[DB Migration v12] Reset bcrypt password for: $email → use resetpassword123');
      }
      debugPrint('[DB Migration v12] SHA-256 migration complete');
    }

    // v13: completed_sessions_local + water_tracking + teams
    if (oldVersion < 13) {
      await _createCompletedSessionsLocalTable(db);
      await _createWaterTrackingTable(db);
      await _createTeamsTable(db);
    }
  }

  static const _defaultAdminEmail = String.fromEnvironment(
    'ADMIN_EMAIL',
    defaultValue: 'admin@admin.com',
  );
  static const _defaultAdminPassword = String.fromEnvironment(
    'ADMIN_PASSWORD',
    defaultValue: '123456',
  );

  Future<void> _createDefaultAdmin(Database db) async {
    final adminId = 'admin-uuid';
    final hashedPassword = sha256
        .convert(utf8.encode('sport_energy_salt_v1$_defaultAdminPassword'))
        .toString();
    await db.insert('users', {
      'idUtilisateur': adminId,
      'nom': 'Admin',
      'prenom': 'System',
      'email': _defaultAdminEmail,
      'motDePasse': hashedPassword,
      'role': 'Superuser',
      'createdAt': DateTime.now().toIso8601String(),
      'isActive': 1,
      'preferences': '{}',
      'profileImage': null,
      'bio': 'System Administrator',
    });
  }

  Future<Utilisateur?> getUserByEmail(String email) async {
    final db = await database;
    final maps = await db.query(
      'users',
      where: 'email = ?',
      whereArgs: [email],
      limit: 1,
    );
    if (maps.isNotEmpty) {
      return Utilisateur.fromJson(maps.first);
    }
    return null;
  }

  Future<int> insertUser(Utilisateur user) async {
    final db = await database;
    return await db.insert('users', user.toJson());
  }

  // Pain report persistence (D3)
  Future<int> insertPainReport({
    required String userId,
    required String zone,
    required int intensity,
    String? type,
    String? duration,
  }) async {
    final db = await database;
    return await db.insert('pain_reports', {
      'userId': userId,
      'zone': zone,
      'intensity': intensity,
      'type': type,
      'duration': duration,
      'reportedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, Object?>>> getPainReportsForUser(
    String userId,
  ) async {
    final db = await database;
    return await db.query(
      'pain_reports',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'reportedAt DESC',
    );
  }

  // RPE session persistence (D4)
  Future<int> insertRpeSession({
    required String userId,
    required int rpe,
    String? sleep,
    String? feeling,
  }) async {
    final db = await database;
    return await db.insert('rpe_sessions', {
      'userId': userId,
      'rpe': rpe,
      'sleep': sleep,
      'feeling': feeling,
      'recordedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Map<String, Object?>>> getRpeSessionsForUser(
    String userId,
  ) async {
    final db = await database;
    return await db.query(
      'rpe_sessions',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'recordedAt DESC',
    );
  }

  // Body measurement persistence (G2)
  Future<int> insertBodyMeasurement({
    required String userId,
    required double height,
    required double weight,
    required double imc,
    DateTime? recordedAt,
    String source = BodyMeasurement.manualSource,
  }) async {
    if (BodyMeasurement.validate(heightCm: height, weightKg: weight) != null) {
      throw ArgumentError('Les mesures de taille ou de poids sont invalides.');
    }
    final calculatedImc = BodyMeasurement.calculateBmi(
      heightCm: height,
      weightKg: weight,
    )!;
    if (!imc.isFinite || (imc - calculatedImc).abs() > 0.1) {
      throw ArgumentError('L’IMC fourni ne correspond pas aux mesures.');
    }
    final db = await database;
    return await db.insert('body_measurements', {
      'userId': userId,
      'height': height,
      'weight': weight,
      'imc': calculatedImc,
      'recordedAt': (recordedAt ?? DateTime.now()).toIso8601String(),
      'source': source,
      'isValidated': 1,
    });
  }

  Future<int> saveUserIMCDataAndRecordMeasurement({
    required String userId,
    required double height,
    required double weight,
    required int? age,
    required String? gender,
    int? measurementId,
    DateTime? recordedAt,
    String source = BodyMeasurement.manualSource,
  }) async {
    if (source != BodyMeasurement.manualSource &&
        source != BodyMeasurement.cameraEstimateSource) {
      throw ArgumentError('Source de mesure non prise en charge.');
    }
    final validationError = BodyMeasurement.validate(
      heightCm: height,
      weightKg: weight,
      ageYears: age,
    );
    if (validationError != null) {
      throw ArgumentError(validationError);
    }

    final db = await database;
    final imc = BodyMeasurement.calculateBmi(
      heightCm: height,
      weightKg: weight,
    )!;
    return db.transaction((transaction) async {
      if (measurementId == null) {
        final updated = await transaction.update(
          'users',
          {'height': height, 'weight': weight, 'age': age, 'gender': gender},
          where: 'idUtilisateur = ?',
          whereArgs: [userId],
        );
        if (updated != 1) {
          throw StateError('Aucun profil utilisateur mis à jour.');
        }
        return transaction.insert('body_measurements', {
          'userId': userId,
          'height': height,
          'weight': weight,
          'imc': imc,
          'recordedAt': (recordedAt ?? DateTime.now()).toIso8601String(),
          'source': source,
          'isValidated': 1,
        });
      }

      final updated = await transaction.update(
        'body_measurements',
        {
          'height': height,
          'weight': weight,
          'imc': imc,
          'source': BodyMeasurement.manualCorrectionSource,
          'isValidated': 1,
        },
        where: 'id = ? AND userId = ?',
        whereArgs: [measurementId, userId],
      );
      if (updated != 1) {
        throw StateError('La mesure à corriger est introuvable.');
      }
      return measurementId;
    });
  }

  Future<List<Map<String, Object?>>> getBodyMeasurementsForUser(
    String userId,
  ) async {
    final db = await database;
    return await db.query(
      'body_measurements',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'recordedAt ASC',
    );
  }

  Future<int> deleteBodyMeasurement({
    required String userId,
    required int measurementId,
  }) async {
    final db = await database;
    return db.delete(
      'body_measurements',
      where: 'id = ? AND userId = ?',
      whereArgs: [measurementId, userId],
    );
  }

  Future<String> insertPoseSession({
    required String userId,
    required String exerciseId,
    required String exerciseName,
    required DateTime startedAt,
    required DateTime endedAt,
    required int repetitions,
    required Map<String, Object?> metrics,
    required String modelVersion,
    required String consentRef,
    double? confidence,
  }) async {
    if (userId.trim().isEmpty ||
        exerciseId.trim().isEmpty ||
        exerciseName.trim().isEmpty ||
        modelVersion.trim().isEmpty ||
        consentRef.trim().isEmpty ||
        repetitions < 0 ||
        !endedAt.isAfter(startedAt) ||
        (confidence != null &&
            (!confidence.isFinite || confidence < 0 || confidence > 1))) {
      throw ArgumentError('Les données de la séance d’analyse sont invalides.');
    }

    final id = const Uuid().v4();
    final db = await database;
    await db.insert('pose_sessions', {
      'id': id,
      'userId': userId,
      'exerciseId': exerciseId,
      'exerciseName': exerciseName,
      'startedAt': startedAt.toIso8601String(),
      'endedAt': endedAt.toIso8601String(),
      'repetitions': repetitions,
      'metrics': jsonEncode(metrics),
      'modelVersion': modelVersion,
      'confidence': confidence,
      'consentRef': consentRef,
    });
    return id;
  }

  Future<List<Map<String, Object?>>> getPoseSessionsForUser(
    String userId,
  ) async {
    final db = await database;
    return db.query(
      'pose_sessions',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'endedAt DESC',
    );
  }

  Future<String> saveMealAnalysis({
    required String userId,
    required DateTime analyzedAt,
    required String source,
    required List<ConfirmedMealFood> confirmedFoods,
    required MealNutritionRange nutritionRange,
    required String modelVersion,
    required String consentRef,
  }) async {
    if (userId.trim().isEmpty ||
        confirmedFoods.isEmpty ||
        (source != 'photo_ai' && source != 'manual') ||
        modelVersion.trim().isEmpty ||
        consentRef.trim().isEmpty) {
      throw ArgumentError('Les données du repas analysé sont invalides.');
    }

    final id = const Uuid().v4();
    final db = await database;
    await db.insert('meal_analyses', {
      'id': id,
      'userId': userId,
      'analyzedAt': analyzedAt.toIso8601String(),
      'source': source,
      'confirmedFoods': jsonEncode(
        confirmedFoods.map((food) => food.toJson()).toList(),
      ),
      'nutritionRange': jsonEncode(nutritionRange.toJson()),
      'modelVersion': modelVersion,
      'consentRef': consentRef,
    });
    return id;
  }

  Future<List<Map<String, Object?>>> getMealAnalysesForUser(
    String userId,
  ) async {
    final db = await database;
    return db.query(
      'meal_analyses',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'analyzedAt DESC',
    );
  }

  Future<int> deleteMealAnalysis({
    required String userId,
    required String analysisId,
  }) async {
    final db = await database;
    return db.delete(
      'meal_analyses',
      where: 'id = ? AND userId = ?',
      whereArgs: [analysisId, userId],
    );
  }

  Future<List<Utilisateur>> getAllUsers() async {
    final db = await database;
    final maps = await db.query('users');
    return maps.map((e) => Utilisateur.fromJson(e)).toList();
  }

  Future<int> updateUserRole(String userId, String newRole) async {
    final db = await database;
    return await db.update(
      'users',
      {'role': newRole},
      where: 'idUtilisateur = ?',
      whereArgs: [userId],
    );
  }

  Future<int> deactivateUser(String userId) async {
    final db = await database;
    return await db.update(
      'users',
      {'isActive': 0},
      where: 'idUtilisateur = ?',
      whereArgs: [userId],
    );
  }

  Future<int> activateUser(String userId) async {
    final db = await database;
    return await db.update(
      'users',
      {'isActive': 1},
      where: 'idUtilisateur = ?',
      whereArgs: [userId],
    );
  }

  Future<int> deleteUser(String userId) async {
    final db = await database;
    return await db.delete(
      'users',
      where: 'idUtilisateur = ?',
      whereArgs: [userId],
    );
  }

  // Program assignment helpers
  Future<int> assignProgramToAthlete(
    String programId,
    String athleteId, {
    String? coachId,
  }) async {
    try {
      final db = await database;
      return await db.insert('program_assignments', {
        'programId': programId,
        'athleteId': athleteId,
        'coachId': coachId,
        'assignedAt': DateTime.now().toIso8601String(),
      }, conflictAlgorithm: ConflictAlgorithm.ignore);
    } catch (e) {
      // Return 0 on error to indicate nothing inserted
      debugPrint('Error assigning program: $e');
      return 0;
    }
  }

  Future<int> removeProgramAssignment(
    String programId,
    String athleteId,
  ) async {
    try {
      final db = await database;
      return await db.delete(
        'program_assignments',
        where: 'programId = ? AND athleteId = ?',
        whereArgs: [programId, athleteId],
      );
    } catch (e) {
      debugPrint('Error removing program assignment: $e');
      return 0;
    }
  }

  Future<List<String>> getProgramIdsForAthlete(String athleteId) async {
    try {
      final db = await database;
      final maps = await db.query(
        'program_assignments',
        columns: ['programId'],
        where: 'athleteId = ?',
        whereArgs: [athleteId],
      );
      return maps.map((e) => e['programId'] as String).toList();
    } catch (e) {
      debugPrint('Error fetching program ids for athlete: $e');
      return [];
    }
  }

  Future<List<Utilisateur>> getAssignedAthletesForProgram(
    String programId,
  ) async {
    try {
      final db = await database;
      final maps = await db.query(
        'program_assignments',
        columns: ['athleteId'],
        where: 'programId = ?',
        whereArgs: [programId],
      );
      if (maps.isEmpty) return [];
      final athleteIds = maps.map((e) => e['athleteId'] as String).toList();
      final users = await db.query(
        'users',
        where:
            'idUtilisateur IN (${List.filled(athleteIds.length, '?').join(',')})',
        whereArgs: athleteIds,
      );
      return users.map((e) => Utilisateur.fromJson(e)).toList();
    } catch (e) {
      debugPrint('Error fetching assigned athletes for program: $e');
      return [];
    }
  }

  // Pagination helpers

  Future<List<Utilisateur>> getUsersPaginated({
    int page = 0,
    int pageSize = 20,
  }) async {
    final db = await database;
    final maps = await db.query(
      'users',
      limit: pageSize,
      offset: page * pageSize,
      orderBy: 'nom ASC',
    );
    return maps.map((e) => Utilisateur.fromJson(e)).toList();
  }

  Future<int> getUsersCount() async {
    final db = await database;
    final result = await db.rawQuery('SELECT COUNT(*) as count FROM users');
    return result.first['count'] as int? ?? 0;
  }

  // IMC/BMI Methods
  Future<int> updateUserIMCData({
    required String userId,
    required double? height, // in cm
    required double? weight, // in kg
    required int? age,
    required String? gender,
  }) async {
    final db = await database;
    return await db.update(
      'users',
      {'height': height, 'weight': weight, 'age': age, 'gender': gender},
      where: 'idUtilisateur = ?',
      whereArgs: [userId],
    );
  }
}
