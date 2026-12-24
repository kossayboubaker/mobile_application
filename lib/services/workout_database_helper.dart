import 'package:sqflite/sqflite.dart';
import 'database_helper.dart';
import '../models/workout.dart';
import '../models/exercise.dart';

class WorkoutDatabaseHelper {
  static final WorkoutDatabaseHelper _instance = WorkoutDatabaseHelper._internal();
  factory WorkoutDatabaseHelper() => _instance;
  WorkoutDatabaseHelper._internal();

  // Unified connection: shares the single sport_energy.db handle
  // (version 13) owned by DatabaseHelper.
  Future<Database> get database async => DatabaseHelper().database;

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