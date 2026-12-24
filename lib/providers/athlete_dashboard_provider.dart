import 'package:material_ui/material_ui.dart';
import '../models/workout.dart';
import '../models/meal.dart';
import '../services/workout_service.dart';
import '../services/nutrition_service.dart';
import '../services/pdf_service.dart';
import 'auth_provider.dart';
import 'dart:io';

/// Provides data and state for the Athlete's home dashboard
class AthleteDashboardProvider extends ChangeNotifier {
  final WorkoutService _workoutService = WorkoutService();
  final NutritionService _nutritionService = NutritionService();
  final AuthProvider _authProvider;

  bool isLoading = true;
  bool _disposed = false;
  String? errorMessage;

  /// Today's scheduled workout session (if any)
  Workout? todayWorkout;

  /// This week's total workouts count
  int workoutsThisWeek = 0;

  /// This week's total calories burned
  int caloriesBurned = 0;

  /// Progress toward current goal (0.0 - 1.0)
  double goalProgress = 0.0;

  /// Assigned meals/plats from nutritionist
  List<Meal> assignedMeals = [];

  /// Assigned workouts for the athlete
  List<Workout> assignedWorkouts = [];

  AthleteDashboardProvider(this._authProvider) {
    loadDashboard();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  /// Fetches dashboard data for the current athlete
  Future<void> loadDashboard() async {
    isLoading = true;
    errorMessage = null;
    _safeNotify();

    try {
      final user = _authProvider.user;
      if (user == null) {
        throw Exception('No authenticated user');
      }
      // Fetch today's workout
      todayWorkout = await _workoutService.getTodayWorkout(user.idUtilisateur);
      // Fetch weekly stats
      final stats = await _workoutService.getWeeklyStats(user.idUtilisateur);
      // Expect stats as a Map<String, dynamic>
      workoutsThisWeek = stats['workouts'] as int? ?? 0;
      caloriesBurned = stats['calories'] as int? ?? 0;
      goalProgress = stats['goalProgress'] as double? ?? 0.0;
      // Fetch assigned meals
      await loadAssignedMeals(user.idUtilisateur);
      // Fetch assigned workouts
      await loadAssignedWorkouts(user.idUtilisateur);
    } catch (e) {
      errorMessage = e.toString();
    }

    isLoading = false;
    _safeNotify();
  }

  /// Loads assigned meals for the current athlete
  Future<void> loadAssignedMeals(String athleteId) async {
    try {
      final mealsData = await _nutritionService.getMealsForAthlete(athleteId);
      assignedMeals = mealsData.map((m) => Meal.fromJson(m)).toList();
      _safeNotify();
    } catch (e) {
      debugPrint('Error loading assigned meals: $e');
    }
  }

  /// Loads assigned workouts for the current athlete
  Future<void> loadAssignedWorkouts(String athleteId) async {
    try {
      assignedWorkouts =
          await _workoutService.getProgramsForAthlete(athleteId);
      _safeNotify();
    } catch (e) {
      debugPrint('Error loading assigned workouts: $e');
    }
  }

  /// Generates a professional PDF report with all athlete details
  Future<File?> generateAthleteReport() async {
    try {
      final user = _authProvider.user;
      if (user == null) {
        throw Exception('No authenticated user');
      }

      final file = await PDFService.generateAthletePDF(
        user: user,
        assignedWorkouts: assignedWorkouts,
        assignedMeals: assignedMeals,
        workoutsThisWeek: workoutsThisWeek,
        caloriesBurned: caloriesBurned,
      );

      return file;
    } catch (e) {
      debugPrint('Error generating PDF: $e');
      errorMessage = 'Erreur lors de la génération du PDF: $e';
      _safeNotify();
      return null;
    }
  }
}
