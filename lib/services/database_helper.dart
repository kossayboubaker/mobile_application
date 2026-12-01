import 'dart:io';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';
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
    if (!kIsWeb && (Platform.isWindows || Platform.isLinux || Platform.isMacOS)) {
      sqfliteFfiInit();
      databaseFactory = databaseFactoryFfi;
    }

    String path = join(await getDatabasesPath(), 'sport_energy.db');
    final db = await openDatabase(
      path,
      version: 5,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );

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

    return db;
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
