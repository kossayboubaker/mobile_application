import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import '../models/training_program.dart';
import 'database_helper.dart';
import '../models/utilisateur.dart';
import 'auth_service.dart';
import 'user_directory_repository.dart';

class CoachService {
  /// Fetches all training programs created by the coach
  Future<List<TrainingProgram>> getMyPrograms() async {
    final dbHelper = DatabaseHelper();
    final db = await dbHelper.database;
    final coachId = AuthService().currentUser?.idUtilisateur;
    final rows = await db.query(
      'training_programs',
      where: coachId != null ? 'coachId = ?' : null,
      whereArgs: coachId != null ? [coachId] : null,
    );
    return rows.map((row) => TrainingProgram.fromJson(row)).toList();
  }

  /// Creates a new training program
  Future<void> createProgram(TrainingProgram program) async {
    final dbHelper = DatabaseHelper();
    final db = await dbHelper.database;
    final coachId = AuthService().currentUser?.idUtilisateur ?? 'coach-default';
    final data = program.toJson()..['coachId'] = coachId;
    await db.insert(
      'training_programs',
      data,
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  /// Updates an existing training program
  Future<void> updateProgram(TrainingProgram program) async {
    final dbHelper = DatabaseHelper();
    final db = await dbHelper.database;
    await db.update(
      'training_programs',
      program.toJson(),
      where: 'id = ?',
      whereArgs: [program.id],
    );
  }

  /// Duplicates an existing training program with a new ID
  Future<void> duplicateProgram(TrainingProgram program) async {
    final copy = TrainingProgram(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      name: '${program.name} (copie)',
      goal: program.goal,
      duration: program.duration,
      exerciseIds: List<String>.from(program.exerciseIds),
      schedule: program.schedule.map(
        (k, v) => MapEntry(k, List<String>.from(v)),
      ),
    );
    await createProgram(copy);
  }

  /// Deletes a training program by ID
  Future<void> deleteProgram(String programId) async {
    final dbHelper = DatabaseHelper();
    final db = await dbHelper.database;
    await db.delete(
      'training_programs',
      where: 'id = ?',
      whereArgs: [programId],
    );
  }

  /// Assigns a program to a specific athlete
  Future<bool> assignProgramToAthlete(String programId, String athleteId) async {
    try {
      final dbHelper = DatabaseHelper();
      final coach = AuthService().currentUser;
      final coachId = coach?.idUtilisateur;
      final res = await dbHelper.assignProgramToAthlete(programId, athleteId, coachId: coachId);
      debugPrint('Assigned program $programId to athlete $athleteId by coach $coachId (res: $res)');
      return res > 0;
    } catch (e) {
      debugPrint('Error in assignProgramToAthlete: $e');
      return false;
    }
  }

  /// Returns list of Utilisateur assigned to a program
  Future<List<Utilisateur>> getAssignedAthletesForProgram(String programId) async {
    final dbHelper = DatabaseHelper();
    return await dbHelper.getAssignedAthletesForProgram(programId);
  }

  /// Remove a program assignment for an athlete
  Future<bool> removeProgramAssignment(String programId, String athleteId) async {
    try {
      final dbHelper = DatabaseHelper();
      final res = await dbHelper.removeProgramAssignment(programId, athleteId);
      debugPrint('Removed assignment $programId - $athleteId (res: $res)');
      return res > 0;
    } catch (e) {
      debugPrint('Error removing program assignment: $e');
      return false;
    }
  }

  // Athlete management stubs
  Future<List<Utilisateur>> getAthletesForCoach() async {
    final dbHelper = DatabaseHelper();
    final db = await dbHelper.database;

    final coach = AuthService().currentUser;
    // If no authenticated coach (e.g. during testing), fall back to returning all athletes
    final coachId = coach?.idUtilisateur;

    // Get athlete ids assigned to this coach (if coachId is null, maps will be empty)
    final maps = await db.query(
      'coach_athletes',
      where: coachId != null ? 'coachId = ?' : '1 = 0',
      whereArgs: coachId != null ? [coachId] : null,
    );

    if (maps.isNotEmpty) {
      final athleteIds = maps.map((e) => e['athleteId'] as String).toList();

      // Fetch users matching these ids
      final users = await db.query(
        'users',
        where: 'idUtilisateur IN (${List.filled(athleteIds.length, '?').join(',')})',
        whereArgs: athleteIds,
      );

      return users.map((e) => Utilisateur.fromJson(e)).toList();
    }

    // Fallback: return all users who look like athletes (handles English and French labels)
    final fallback = await db.query(
      'users',
      where: "role = ? OR role = ? OR role LIKE ?",
      whereArgs: ['Athlete', 'Athlète', '%Athlete%'],
    );
    final localAthletes = fallback.map((e) => Utilisateur.fromJson(e)).toList();
    if (localAthletes.isNotEmpty) return localAthletes;
    try {
      final remote = await const UserDirectoryRepository()
          .fetchByRole('Athlete');
      if (remote.isNotEmpty) return remote;
    } catch (e) {
      debugPrint('Directory athletes fallback failed: $e');
    }
    return localAthletes;
  }

  Future<void> assignAthleteToCoach(String athleteId) async {
    try {
      final dbHelper = DatabaseHelper();
      final db = await dbHelper.database;
      final coach = AuthService().currentUser;
      if (coach == null) throw Exception('No authenticated coach');

      final coachId = coach.idUtilisateur;

      await db.insert(
        'coach_athletes',
        {
          'coachId': coachId,
          'athleteId': athleteId,
        },
        conflictAlgorithm: ConflictAlgorithm.ignore,
      );
    } catch (e) {
      debugPrint('Error assigning athlete to coach: $e');
    }
  }

  Future<void> removeAthleteFromCoach(String athleteId) async {
    final dbHelper = DatabaseHelper();
    final db = await dbHelper.database;
    final coach = AuthService().currentUser;
    if (coach == null) throw Exception('No authenticated coach');

    final coachId = coach.idUtilisateur;

    await db.delete(
      'coach_athletes',
      where: 'coachId = ? AND athleteId = ?',
      whereArgs: [coachId, athleteId],
    );
  }
}