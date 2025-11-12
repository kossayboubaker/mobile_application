import 'exercise.dart';

/// Represents a workout program made of multiple exercises.
class Workout {
  final String id;
  final String name;
  final String description;
  final String imageUrl;
  final List<Exercise> exercises;
  final int totalDuration;
  final String difficulty;
  final int caloriesBurned;

  Workout({
    required this.id,
    required this.name,
    required this.description,
    required this.imageUrl,
    required this.exercises,
    required this.totalDuration,
    required this.difficulty,
    required this.caloriesBurned,
  });
  /// Duration in minutes for display
  int get durationMinutes => totalDuration;
}