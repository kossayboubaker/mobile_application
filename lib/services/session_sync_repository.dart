import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'supabase_service.dart';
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

/// Repository de synchronisation des séances vers Supabase.
/// Fonctionne en mode dégradé si Supabase n'est pas configuré.
class SessionSyncRepository {
  static final SessionSyncRepository _instance =
      SessionSyncRepository._internal();
  factory SessionSyncRepository() => _instance;
  SessionSyncRepository._internal();

  static const String _table = 'completed_sessions';

  /// Enregistre une séance terminée.
  Future<bool> recordSession(CompletedSession session) async {
    // Always save locally first (offline fallback)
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

    if (!SupabaseService.isConfigured) {
      debugPrint('[SessionSync] Mode local — Supabase non configuré.');
      return true;
    }

    if (!ConnectivityService().isOnline) {
      debugPrint('[SessionSync] Hors ligne — séance enregistrée localement.');
      return true;
    }

    try {
      final client = SupabaseService.client!;
      await client.from(_table).upsert(session.toJson());
      debugPrint('[SessionSync] Séance synchronisée : ${session.id}');
      return true;
    } on PostgrestException catch (e) {
      debugPrint('[SessionSync] Erreur Supabase : ${e.message}');
      return false;
    } catch (e) {
      debugPrint('[SessionSync] Erreur inattendue : $e');
      return false;
    }
  }

  /// Récupère l'historique des séances depuis Supabase.
  Future<List<CompletedSession>> getHistory({
    required String athleteId,
    int limit = 20,
  }) async {
    if (!SupabaseService.isConfigured || !ConnectivityService().isOnline) {
      return [];
    }

    try {
      final client = SupabaseService.client!;
      final response = await client
          .from(_table)
          .select()
          .eq('athlete_id', athleteId)
          .order('completed_at', ascending: false)
          .limit(limit);

      return (response as List).map((json) => CompletedSession(
        id: json['id'] as String,
        athleteId: json['athlete_id'] as String,
        workoutId: json['workout_id'] as String,
        workoutName: json['workout_name'] as String? ?? '',
        completedAt: DateTime.parse(json['completed_at'] as String),
        durationMinutes: json['duration_minutes'] as int? ?? 0,
        rpe: json['rpe'] as int?,
        estimatedCalories: json['estimated_calories'] as int? ?? 0,
      )).toList();
    } catch (e) {
      debugPrint('[SessionSync] Erreur lecture historique : $e');
      return [];
    }
  }
}
