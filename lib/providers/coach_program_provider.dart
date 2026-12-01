import 'package:flutter/foundation.dart';
import '../services/coach_service.dart';
import '../models/training_program.dart';

class CoachProgramProvider extends ChangeNotifier {
  final CoachService _service = CoachService();

  bool isLoading = false;
  List<TrainingProgram> programs = [];

  Future<void> loadPrograms() async {
    isLoading = true;
    notifyListeners();
    programs = await _service.getMyPrograms();
    isLoading = false;
    notifyListeners();
  }

  Future<void> createProgram(TrainingProgram program) async {
    isLoading = true;
    notifyListeners();
    await _service.createProgram(program);
    await loadPrograms();
  }

  Future<void> updateProgram(TrainingProgram program) async {
    isLoading = true;
    notifyListeners();
    await _service.updateProgram(program);
    await loadPrograms();
  }

  Future<void> duplicateProgram(TrainingProgram program) async {
    isLoading = true;
    notifyListeners();
    await _service.duplicateProgram(program);
    await loadPrograms();
  }

  Future<void> deleteProgram(String programId) async {
    isLoading = true;
    notifyListeners();
    await _service.deleteProgram(programId);
    await loadPrograms();
  }

  Future<bool> assignProgram(String programId, String athleteId) async {
    isLoading = true;
    notifyListeners();
    final res = await _service.assignProgramToAthlete(programId, athleteId);
    isLoading = false;
    notifyListeners();
    return res;
  }
}