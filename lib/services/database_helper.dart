import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:bcrypt/bcrypt.dart';
import '../models/utilisateur.dart';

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

    String path = join(await getDatabasesPath(), 'sport_energy.db');
    final db = await openDatabase(
      path,
      version: 8,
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

    await _seedDefaultWorkouts(db);

    return db;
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
        recordedAt TEXT NOT NULL
      )
    ''');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_body_measurements_user ON body_measurements(userId)');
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
    await db.execute('CREATE INDEX IF NOT EXISTS idx_workouts_difficulty ON workouts(difficulty)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_exercises_workout ON exercises(workoutId)');
  }

  Future<void> _seedDefaultWorkouts(Database db) async {
    final count = await db.rawQuery('SELECT COUNT(*) as count FROM workouts');
    if ((count.first['count'] as int? ?? 0) > 0) return;

    // Default workout 1
    final workout1Id = 'workout-1';
    await db.insert('workouts', {
      'id': workout1Id,
      'name': 'Programme Cardio Débutant',
      'description': 'Programme d\'entraînement cardiovasculaire pour débutants',
      'imageUrl': 'https://images.unsplash.com/photo-1538805060514-97d9cc17730c?w=400&q=80',
      'totalDuration': 30,
      'difficulty': 'Débutant',
      'caloriesBurned': 250,
      'createdAt': DateTime.now().toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    });

    // Add exercises for workout 1
    await db.insert('exercises', {
      'id': 'exercise-1-1',
      'workoutId': workout1Id,
      'name': 'Marche rapide',
      'category': 'Cardio',
      'description': 'Marche rapide pendant 10 minutes',
      'imageUrl': 'https://images.unsplash.com/photo-1476480862126-209bfaa8edc8?w=400&q=80',
      'videoUrl': '',
      'difficulty': 'Débutant',
      'duration': 10,
      'repetitions': 1,
      'sets': 1,
      'instructions': 'Marchez à un rythme soutenu pendant 10 minutes. Gardez un bon rythme cardiaque.',
    });

    await db.insert('exercises', {
      'id': 'exercise-1-2',
      'workoutId': workout1Id,
      'name': 'Jumping Jacks',
      'category': 'Cardio',
      'description': 'Sauts avec écart des jambes',
      'imageUrl': 'https://images.unsplash.com/photo-1601422407692-ec4eeec1d9b3?w=400&q=80',
      'videoUrl': '',
      'difficulty': 'Débutant',
      'duration': 5,
      'repetitions': 20,
      'sets': 3,
      'instructions': 'Sautez en écartant les jambes et en levant les bras au-dessus de la tête. Revenez à la position initiale.',
    });

    // Default workout 2
    final workout2Id = 'workout-2';
    await db.insert('workouts', {
      'id': workout2Id,
      'name': 'Entraînement Musculation',
      'description': 'Programme de musculation complet',
      'imageUrl': 'https://images.unsplash.com/photo-1534438327276-14e5300c3a48?w=400&q=80',
      'totalDuration': 45,
      'difficulty': 'Intermédiaire',
      'caloriesBurned': 300,
      'createdAt': DateTime.now().toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    });

    await db.insert('exercises', {
      'id': 'exercise-2-1',
      'workoutId': workout2Id,
      'name': 'Pompes',
      'category': 'Pectoraux',
      'description': 'Exercice de base pour les pectoraux',
      'imageUrl': 'https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b?w=400&q=80',
      'videoUrl': '',
      'difficulty': 'Intermédiaire',
      'duration': 0,
      'repetitions': 15,
      'sets': 3,
      'instructions': 'Positionnez-vous face au sol, mains écartées à largeur d\'épaules. Descendez le corps en pliant les coudes, puis remontez.',
    });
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
    await _seedDefaultWorkouts(db);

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
    await db.execute('CREATE INDEX IF NOT EXISTS idx_users_email ON users(email)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_users_role ON users(role)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_program_assignments_athlete ON program_assignments(athleteId)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_program_assignments_program ON program_assignments(programId)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_coach_athletes_coach ON coach_athletes(coachId)');
    await db.execute('CREATE INDEX IF NOT EXISTS idx_coach_athletes_athlete ON coach_athletes(athleteId)');

    await _createFeedbackTables(db);

    // Body measurements — v8
    await _createBodyMeasurementsTable(db);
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
      try {
        await db.execute('ALTER TABLE users ADD COLUMN height REAL');
      } catch (e) {
        debugPrint('[DB Migration] Column may already exist or error: $e');
      }
      try {
        await db.execute('ALTER TABLE users ADD COLUMN weight REAL');
      } catch (e) {
        debugPrint('[DB Migration] Column may already exist or error: $e');
      }
      try {
        await db.execute('ALTER TABLE users ADD COLUMN age INTEGER');
      } catch (e) {
        debugPrint('[DB Migration] Column may already exist or error: $e');
      }
      try {
        await db.execute('ALTER TABLE users ADD COLUMN gender TEXT');
      } catch (e) {
        debugPrint('[DB Migration] Column may already exist or error: $e');
      }
    }

    if (oldVersion < 5) {
      await db.execute('CREATE INDEX IF NOT EXISTS idx_users_email ON users(email)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_users_role ON users(role)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_program_assignments_athlete ON program_assignments(athleteId)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_program_assignments_program ON program_assignments(programId)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_coach_athletes_coach ON coach_athletes(coachId)');
      await db.execute('CREATE INDEX IF NOT EXISTS idx_coach_athletes_athlete ON coach_athletes(athleteId)');
    }

    // v6: workout/exercises tables now managed by DatabaseHelper (unified connection)
    if (oldVersion < 6) {
      await _createWorkoutTables(db);
      await _seedDefaultWorkouts(db);
    }

    // v7: pain reports + RPE sessions
    if (oldVersion < 7) {
      await _createFeedbackTables(db);
    }

    // v8: body measurements
    if (oldVersion < 8) {
      await _createBodyMeasurementsTable(db);
    }
  }

  Future<void> _createDefaultAdmin(Database db) async {
    final adminId = 'admin-uuid';
    final hashedPassword = BCrypt.hashpw('123456', BCrypt.gensalt());
    await db.insert('users', {
      'idUtilisateur': adminId,
      'nom': 'Admin',
      'prenom': 'System',
      'email': 'admin@admin.com',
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

  Future<List<Map<String, Object?>>> getPainReportsForUser(String userId) async {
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

  Future<List<Map<String, Object?>>> getRpeSessionsForUser(String userId) async {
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
  }) async {
    final db = await database;
    return await db.insert('body_measurements', {
      'userId': userId,
      'height': height,
      'weight': weight,
      'imc': imc,
      'recordedAt': (recordedAt ?? DateTime.now()).toIso8601String(),
    });
  }

  Future<List<Map<String, Object?>>> getBodyMeasurementsForUser(String userId) async {
    final db = await database;
    return await db.query(
      'body_measurements',
      where: 'userId = ?',
      whereArgs: [userId],
      orderBy: 'recordedAt ASC',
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
  Future<int> assignProgramToAthlete(String programId, String athleteId, {String? coachId}) async {
    try {
      final db = await database;
      return await db.insert(
        'program_assignments',
        {
          'programId': programId,
          'athleteId': athleteId,
          'coachId': coachId,
          'assignedAt': DateTime.now().toIso8601String(),
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    } catch (e) {
      // Return 0 on error to indicate nothing inserted
      debugPrint('Error assigning program: $e');
      return 0;
    }
  }

  Future<int> removeProgramAssignment(String programId, String athleteId) async {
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

  Future<List<Utilisateur>> getAssignedAthletesForProgram(String programId) async {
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
        where: 'idUtilisateur IN (${List.filled(athleteIds.length, '?').join(',')})',
        whereArgs: athleteIds,
      );
      return users.map((e) => Utilisateur.fromJson(e)).toList();
    } catch (e) {
      debugPrint('Error fetching assigned athletes for program: $e');
      return [];
    }
  }

  // Pagination helpers

  Future<List<Utilisateur>> getUsersPaginated({int page = 0, int pageSize = 20}) async {
    final db = await database;
    final maps = await db.query('users', limit: pageSize, offset: page * pageSize, orderBy: 'nom ASC');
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
    try {
      final db = await database;
      return await db.update(
        'users',
        {
          'height': height,
          'weight': weight,
          'age': age,
          'gender': gender,
        },
        where: 'idUtilisateur = ?',
        whereArgs: [userId],
      );
    } catch (e) {
      debugPrint('Error updating user IMC data: $e');
      return 0;
    }
  }
}
