import 'package:flutter/foundation.dart';
import 'mongo_api_service.dart';
import 'connectivity_service.dart';
import 'database_helper.dart';

/// Données d'une séance terminée à synchroniser.
class CompletedSession {
  final String id;
  final String athleteId;
  final String workoutId;
  final String workoutName;
  final DateTime completedAt;
  final int durationMinutes;
  final int? rpe; // Rate of Perceived Exertion 1-10
  final int estimatedCalories;

  CompletedSession({
    required this.id,
    required this.athleteId,
    required this.workoutId,
    required this.workoutName,
    required this.completedAt,
    required this.durationMinutes,
    this.rpe,
    this.estimatedCalories = 0,
  });

  factory CompletedSession.fromJson(Map<String, dynamic> json) {
    return CompletedSession(
      id: json['id'] as String? ?? '',
      athleteId: json['athlete_id'] as String? ?? '',
      workoutId: json['workout_id'] as String? ?? '',
      workoutName: json['workout_name'] as String? ?? '',
      completedAt: DateTime.tryParse(json['completed_at'] as String? ?? '') ??
          DateTime.now(),
      durationMinutes: (json['duration_minutes'] as num?)?.toInt() ?? 0,
      rpe: (json['rpe'] as num?)?.toInt(),
      estimatedCalories: (json['estimated_calories'] as num?)?.toInt() ?? 0,
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'athlete_id': athleteId,
    'workout_id': workoutId,
    'workout_name': workoutName,
    'completed_at': completedAt.toIso8601String(),
    'duration_minutes': durationMinutes,
    'rpe': rpe,
    'estimated_calories': estimatedCalories,
  };
}

/// Repository de synchronisation des séances vers l'API MongoDB.
/// Fonctionne en mode dégradé (SQLite local) si le serveur n'est pas joignable.
class SessionSyncRepository {
  static final SessionSyncRepository _instance =
      SessionSyncRepository._internal();
  factory SessionSyncRepository() => _instance;
  SessionSyncRepository._internal();

  /// Enregistre une séance terminée.
  Future<bool> recordSession(CompletedSession session) async {
    try {
      await DatabaseHelper().saveCompletedSessionLocal(
        id: session.id,
        athleteId: session.athleteId,
        workoutId: session.workoutId,
        workoutName: session.workoutName,
        completedAt: session.completedAt,
        durationMinutes: session.durationMinutes,
        rpe: session.rpe,
        estimatedCalories: session.estimatedCalories,
      );
    } catch (e) {
      debugPrint('[SessionSync] Erreur sauvegarde locale : $e');
    }

    if (!MongoApiService.hasSession) {
      debugPrint('[SessionSync] Mode local — utilisateur non connecté au serveur.');
      return true;
    }

    if (!ConnectivityService().isOnline) {
      debugPrint('[SessionSync] Hors ligne — séance enregistrée localement.');
      return true;
    }

    try {
      await MongoApiService.postJson(
        '/sessions',
        session.toJson(),
        auth: true,
      );
      debugPrint('[SessionSync] Séance synchronisée : ${session.id}');
      return true;
    } on MongoApiException catch (e) {
      debugPrint('[SessionSync] Erreur API : ${e.message}');
      return false;
    } catch (e) {
      debugPrint('[SessionSync] Erreur inattendue : $e');
      return false;
    }
  }

  /// Récupère l'historique des séances depuis l'API MongoDB.
  Future<List<CompletedSession>> getHistory({
    required String athleteId,
    int limit = 20,
  }) async {
    if (!MongoApiService.hasSession || !ConnectivityService().isOnline) {
      return [];
    }

    try {
      final data = await MongoApiService.getJson(
        '/sessions',
        query: {'athleteId': athleteId, 'limit': '$limit'},
        auth: true,
      );
      final items = data['items'];
      if (items is! List) return [];
      return items
          .whereType<Map>()
          .map((json) =>
              CompletedSession.fromJson(Map<String, dynamic>.from(json)))
          .toList();
    } catch (e) {
      debugPrint('[SessionSync] Erreur lecture historique : $e');
      return [];
    }
  }
}
