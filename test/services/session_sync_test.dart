import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/services/session_sync_repository.dart';

void main() {
  group('CompletedSession', () {
    test('toJson contient les champs requis', () {
      final session = CompletedSession(
        id: 'test-id',
        athleteId: 'athlete-1',
        workoutId: 'workout-1',
        workoutName: 'Séance test',
        completedAt: DateTime(2026, 12, 1),
        durationMinutes: 45,
        rpe: 7,
        estimatedCalories: 350,
      );
      final json = session.toJson();
      expect(json['id'], 'test-id');
      expect(json['athlete_id'], 'athlete-1');
      expect(json['duration_minutes'], 45);
      expect(json['rpe'], 7);
    });
  });

  group('SessionSyncRepository', () {
    test('instantiation sans crash', () {
      final repo = SessionSyncRepository();
      expect(repo, isNotNull);
    });

    test('recordSession retourne true si Supabase non configuré (mode local)', () async {
      final repo = SessionSyncRepository();
      final session = CompletedSession(
        id: 'test-id-2',
        athleteId: 'athlete-1',
        workoutId: 'workout-1',
        workoutName: 'Test',
        completedAt: DateTime.now(),
        durationMinutes: 30,
      );
      final result = await repo.recordSession(session);
      expect(result, true);
    });
  });
}
