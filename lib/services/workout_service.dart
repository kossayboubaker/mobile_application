import 'dart:async';
import 'package:uuid/uuid.dart';
import '../models/workout.dart';
import '../models/exercise.dart';
import 'workout_database_helper.dart';
import 'database_helper.dart';

class WorkoutService {
  final WorkoutDatabaseHelper _dbHelper = WorkoutDatabaseHelper();
  final Uuid _uuid = Uuid();

  Future<List<Workout>> getAllWorkouts() async {
    return await _dbHelper.getAllWorkouts();
  }

  Future<Workout?> getWorkoutById(String id) async {
    return await _dbHelper.getWorkoutById(id);
  }

  Future<List<Workout>> getWorkoutsByLevel(String difficulty) async {
    final allWorkouts = await _dbHelper.getAllWorkouts();
    return allWorkouts.where((w) => w.difficulty == difficulty).toList();
  }

  Future<String> addWorkout({
    required String name,
    required String description,
    required String imageUrl,
    required int totalDuration,
    required String difficulty,
    required int caloriesBurned,
    required List<Exercise> exercises,
  }) async {
    final workoutId = _uuid.v4();
    final workout = Workout(
      id: workoutId,
      name: name,
      description: description,
      imageUrl: imageUrl,
      exercises: exercises,
      totalDuration: totalDuration,
      difficulty: difficulty,
      caloriesBurned: caloriesBurned,
    );

    await _dbHelper.insertWorkout(workout);

    // Add exercises
    for (var exercise in exercises) {
      await _dbHelper.insertExercise(exercise, workoutId);
    }

    return workoutId;
  }

  Future<bool> updateWorkout({
    required String id,
    required String name,
    required String description,
    required String imageUrl,
    required int totalDuration,
    required String difficulty,
    required int caloriesBurned,
    required List<Exercise> exercises,
  }) async {
    final workout = Workout(
      id: id,
      name: name,
      description: description,
      imageUrl: imageUrl,
      exercises: exercises,
      totalDuration: totalDuration,
      difficulty: difficulty,
      caloriesBurned: caloriesBurned,
    );

    final result = await _dbHelper.updateWorkout(workout);
    if (result > 0) {
      // Delete existing exercises and add new ones
      final existingExercises = await _dbHelper.getExercisesForWorkout(id);
      for (var exercise in existingExercises) {
        await _dbHelper.deleteExercise(exercise.id);
      }

      // Add new exercises
      for (var exercise in exercises) {
        await _dbHelper.insertExercise(exercise, id);
      }
      return true;
    }
    return false;
  }

  Future<bool> deleteWorkout(String id) async {
    final result = await _dbHelper.deleteWorkout(id);
    return result > 0;
  }

  Future<String> addExercise({
    required String workoutId,
    required String name,
    required String category,
    required String description,
    required String imageUrl,
    required String videoUrl,
    required String difficulty,
    required int duration,
    required int repetitions,
    required int sets,
    required List<String> instructions,
  }) async {
    final exerciseId = _uuid.v4();
    final exercise = Exercise(
      id: exerciseId,
      name: name,
      category: category,
      description: description,
      imageUrl: imageUrl,
      videoUrl: videoUrl,
      difficulty: difficulty,
      duration: duration,
      repetitions: repetitions,
      sets: sets,
      instructions: instructions,
    );

    await _dbHelper.insertExercise(exercise, workoutId);
    return exerciseId;
  }

  Future<bool> updateExercise(Exercise exercise) async {
    final result = await _dbHelper.updateExercise(exercise);
    return result > 0;
  }

  Future<bool> deleteExercise(String id) async {
    final result = await _dbHelper.deleteExercise(id);
    return result > 0;
  }

  /// Fetches all programs assigned to a specific athlete
  Future<List<Workout>> getProgramsForAthlete(String athleteId) async {
    final dbHelper = DatabaseHelper();
    final workoutDb = WorkoutDatabaseHelper();

    final programIds = await dbHelper.getProgramIdsForAthlete(athleteId);
    if (programIds.isEmpty) return [];

    final List<Workout> result = [];
    for (var id in programIds) {
      final w = await workoutDb.getWorkoutById(id);
      if (w != null) result.add(w);
    }
    return result;
  }

  /// Gets today's workout for an athlete
  Future<Workout?> getTodayWorkout(String athleteId) async {
    final programs = await getProgramsForAthlete(athleteId);
    return programs.isNotEmpty ? programs.first : null;
  }

  /// Gets weekly statistics for an athlete
  Future<Map<String, dynamic>> getWeeklyStats(String athleteId) async {
    final programs = await getProgramsForAthlete(athleteId);
    final int workouts = programs.length;
    final int calories = programs.fold(0, (sum, w) => sum + w.caloriesBurned);
    // TODO: Calculate goal progress properly
    final double goalProgress = 0.0;
    return {
      'workouts': workouts,
      'calories': calories,
      'goalProgress': goalProgress,
    };
  }
}