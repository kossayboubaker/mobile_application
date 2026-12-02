import 'package:sqflite/sqflite.dart';
import 'package:path/path.dart';
import '../models/workout.dart';
import '../models/exercise.dart';

class WorkoutDatabaseHelper {
  static final WorkoutDatabaseHelper _instance = WorkoutDatabaseHelper._internal();
  factory WorkoutDatabaseHelper() => _instance;
  WorkoutDatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    String path = join(await getDatabasesPath(), 'sport_energy.db');
    Database db = await openDatabase(
      path,
      version: 2,
      onCreate: _onCreate,
      onUpgrade: _onUpgrade,
    );

    // Ensure workout tables exist (in case of migration issues)
    await _ensureWorkoutTablesExist(db);

    return db;
  }

  Future<void> _onUpgrade(Database db, int oldVersion, int newVersion) async {
    if (oldVersion < 2) {
      await _createWorkoutTables(db);
      await _createDefaultWorkouts(db);
    }
  }

  Future<void> _ensureWorkoutTablesExist(Database db) async {
    // Check if workouts table exists
    var result = await db.rawQuery("SELECT name FROM sqlite_master WHERE type='table' AND name='workouts'");
    if (result.isEmpty) {
      await _createWorkoutTables(db);
      await _createDefaultWorkouts(db);
    }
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

  Future<void> _onCreate(Database db, int version) async {
    // Workouts table
    await db.execute('''
      CREATE TABLE workouts(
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
      CREATE TABLE exercises(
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

    // Create default workouts
    await _createDefaultWorkouts(db);
  }

  Future<void> _createDefaultWorkouts(Database db) async {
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

  // CRUD Operations for Workouts
  Future<int> insertWorkout(Workout workout) async {
    Database db = await database;
    return await db.insert('workouts', {
      'id': workout.id,
      'name': workout.name,
      'description': workout.description,
      'imageUrl': workout.imageUrl,
      'totalDuration': workout.totalDuration,
      'difficulty': workout.difficulty,
      'caloriesBurned': workout.caloriesBurned,
      'createdAt': DateTime.now().toIso8601String(),
      'updatedAt': DateTime.now().toIso8601String(),
    });
  }

  Future<List<Workout>> getAllWorkouts() async {
    Database db = await database;
    List<Map<String, dynamic>> workoutMaps = await db.query('workouts');

    List<Workout> workouts = [];
    for (var workoutMap in workoutMaps) {
      List<Exercise> exercises = await getExercisesForWorkout(workoutMap['id']);
      workouts.add(Workout(
        id: workoutMap['id'],
        name: workoutMap['name'],
        description: workoutMap['description'],
        imageUrl: workoutMap['imageUrl'],
        exercises: exercises,
        totalDuration: workoutMap['totalDuration'],
        difficulty: workoutMap['difficulty'],
        caloriesBurned: workoutMap['caloriesBurned'],
      ));
    }
    return workouts;
  }

  /// Fetches multiple workouts by their IDs in a single query, avoiding N+1.
  Future<List<Workout>> getWorkoutsByIds(List<String> ids) async {
    if (ids.isEmpty) return [];
    final db = await database;
    final placeholders = List.filled(ids.length, '?').join(',');
    final maps = await db.query(
      'workouts',
      where: 'id IN ($placeholders)',
      whereArgs: ids,
    );
    final List<Workout> workouts = [];
    for (final map in maps) {
      final exercises = await getExercisesForWorkout(map['id'] as String);
      workouts.add(Workout(
        id: map['id'] as String,
        name: map['name'] as String,
        description: map['description'] as String,
        imageUrl: map['imageUrl'] as String? ?? '',
        exercises: exercises,
        totalDuration: map['totalDuration'] as int,
        difficulty: map['difficulty'] as String,
        caloriesBurned: map['caloriesBurned'] as int,
      ));
    }
    return workouts;
  }

  Future<Workout?> getWorkoutById(String id) async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query(
      'workouts',
      where: 'id = ?',
      whereArgs: [id],
    );

    if (maps.isNotEmpty) {
      List<Exercise> exercises = await getExercisesForWorkout(id);
      var map = maps.first;
      return Workout(
        id: map['id'],
        name: map['name'],
        description: map['description'],
        imageUrl: map['imageUrl'],
        exercises: exercises,
        totalDuration: map['totalDuration'],
        difficulty: map['difficulty'],
        caloriesBurned: map['caloriesBurned'],
      );
    }
    return null;
  }

  Future<int> updateWorkout(Workout workout) async {
    Database db = await database;
    return await db.update(
      'workouts',
      {
        'name': workout.name,
        'description': workout.description,
        'imageUrl': workout.imageUrl,
        'totalDuration': workout.totalDuration,
        'difficulty': workout.difficulty,
        'caloriesBurned': workout.caloriesBurned,
        'updatedAt': DateTime.now().toIso8601String(),
      },
      where: 'id = ?',
      whereArgs: [workout.id],
    );
  }

  Future<int> deleteWorkout(String id) async {
    Database db = await database;
    // Exercises will be deleted automatically due to CASCADE constraint
    return await db.delete(
      'workouts',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  // CRUD Operations for Exercises
  Future<int> insertExercise(Exercise exercise, String workoutId) async {
    Database db = await database;
    return await db.insert('exercises', {
      'id': exercise.id,
      'workoutId': workoutId,
      'name': exercise.name,
      'category': exercise.category,
      'description': exercise.description,
      'imageUrl': exercise.imageUrl,
      'videoUrl': exercise.videoUrl,
      'difficulty': exercise.difficulty,
      'duration': exercise.duration,
      'repetitions': exercise.repetitions,
      'sets': exercise.sets,
      'instructions': exercise.instructions.join('|'), // Store as pipe-separated string
    });
  }

  Future<List<Exercise>> getExercisesForWorkout(String workoutId) async {
    Database db = await database;
    List<Map<String, dynamic>> maps = await db.query(
      'exercises',
      where: 'workoutId = ?',
      whereArgs: [workoutId],
    );

    return List.generate(maps.length, (i) {
      var map = maps[i];
      return Exercise(
        id: map['id'],
        name: map['name'],
        category: map['category'],
        description: map['description'],
        imageUrl: map['imageUrl'],
        videoUrl: map['videoUrl'],
        difficulty: map['difficulty'],
        duration: map['duration'],
        repetitions: map['repetitions'],
        sets: map['sets'],
        instructions: map['instructions'].split('|'), // Convert back to list
      );
    });
  }

  Future<int> updateExercise(Exercise exercise) async {
    Database db = await database;
    return await db.update(
      'exercises',
      {
        'name': exercise.name,
        'category': exercise.category,
        'description': exercise.description,
        'imageUrl': exercise.imageUrl,
        'videoUrl': exercise.videoUrl,
        'difficulty': exercise.difficulty,
        'duration': exercise.duration,
        'repetitions': exercise.repetitions,
        'sets': exercise.sets,
        'instructions': exercise.instructions.join('|'),
      },
      where: 'id = ?',
      whereArgs: [exercise.id],
    );
  }

  Future<int> deleteExercise(String id) async {
    Database db = await database;
    return await db.delete(
      'exercises',
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  Future<List<Workout>> getWorkoutsPaginated({int page = 0, int pageSize = 20}) async {
    final db = await database;
    final maps = await db.query('workouts', limit: pageSize, offset: page * pageSize, orderBy: 'name ASC');
    return Future.wait(maps.map((m) async {
      final exercises = await getExercisesForWorkout(m['id'] as String);
      return Workout(
        id: m['id'] as String,
        name: m['name'] as String,
        description: m['description'] as String,
        imageUrl: m['imageUrl'] as String? ?? '',
        exercises: exercises,
        totalDuration: m['totalDuration'] as int,
        difficulty: m['difficulty'] as String,
        caloriesBurned: m['caloriesBurned'] as int,
      );
    }));
  }

  Future<void> close() async {
    Database db = await database;
    db.close();
  }
}