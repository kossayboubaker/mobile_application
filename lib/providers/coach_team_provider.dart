// lib/providers/coach_team_provider.dart

import 'package:material_ui/material_ui.dart';
import '../models/utilisateur.dart';
import '../services/coach_service.dart';

class CoachTeamProvider extends ChangeNotifier {
  final CoachService _coachService = CoachService();

  List<Utilisateur> _athletes = [];
  bool _isLoading = false;
  String? _error;

  List<Utilisateur> get athletes => _athletes;
  bool get isLoading => _isLoading;
  String? get error => _error;

  // For multi-select functionality
  final List<String> _selectedAthleteIds = [];

  /// Returns the selected athlete IDs (multi-select)
  List<String> get selectedAthletes => List.unmodifiable(_selectedAthleteIds);

  void toggleSelection(String athleteId) {
    if (_selectedAthleteIds.contains(athleteId)) {
      _selectedAthleteIds.remove(athleteId);
    } else {
      _selectedAthleteIds.add(athleteId);
    }
    notifyListeners();
  }

  // For single-select functionality (e.g., assigning a program to one athlete)
  Utilisateur? get selectedAthlete {
    if (selectedAthleteId == null) return null;
    try {
      return _athletes.firstWhere((athlete) => athlete.idUtilisateur == selectedAthleteId);
    } catch (e) {
      return null; // Or handle/log the error if an athlete with selectedAthleteId is not found
    }
  }

  Future<void> loadAthletes() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    try {
      _athletes = await _coachService.getAthletesForCoach();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> addAthlete(String athleteId) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _coachService.assignAthleteToCoach(athleteId);
      await loadAthletes();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> removeAthlete(String athleteId) async {
    _isLoading = true;
    notifyListeners();
    try {
      await _coachService.removeAthleteFromCoach(athleteId);
      await loadAthletes();
    } catch (e) {
      _error = e.toString();
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Selected athlete for assignment
  String? selectedAthleteId;

  /// Select an athlete for assignment
  void selectAthlete(String? athleteId) {
    selectedAthleteId = athleteId;
    notifyListeners();
  }
}