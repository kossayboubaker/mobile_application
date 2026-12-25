import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/models/athlete_program.dart';

void main() {
  group('AthleteProgram (aperçu generate)', () {
    // Réponse réelle de POST /api/athlete/program/generate (aperçu non persisté).
    final previewJson = <String, dynamic>{
      'id': null,
      'version': null,
      'status': 'preview',
      'label': null,
      'generatedAt': '2026-12-26T08:30:00.000Z',
      'engine': 'rule-based-program-v1',
      'isDeterministic': true,
      'level': 'intermediate',
      'levelLabel': 'Intermédiaire',
      'goal': 'strength',
      'goalLabel': 'Force',
      'weeklySessions': 4,
      'sessionMinutes': 60,
      'estimatedWeeklyMinutes': 240,
      'equipment': ['barbell', 'dumbbell'],
      'avoidedMuscles': ['shoulders'],
      'restDays': ['wed', 'sun'],
      'missingData': ['currentWeightKg'],
      'safetyNotes': ['Échauffement progressif obligatoire.'],
      'rationale': [
        'Objectif « Force » : 4 séances orientées force.',
        'Matériel disponible : Barre, Haltères.',
      ],
      'basedOn': {
        'profileCompleteness': 82,
        'activeGoalsCount': 2,
        'assessmentScore': 71,
        'assessmentLevel': 'intermediaire',
      },
      'days': [
        {
          'day': 'mon',
          'dayLabel': 'Lundi',
          'focus': 'push',
          'focusLabel': 'Poussée',
          'title': 'Lundi — Poussée',
          'estimatedMinutes': 58,
          'targetMuscles': ['chest', 'triceps'],
          'warmup': [
            {
              'exerciseId': null,
              'name': 'Band Pull-Apart',
              'nameFr': 'Écartement élastique',
              'category': 'mobility',
              'holdSeconds': 30,
              'sets': 2,
              'guide': 'Maintiens sans douleur.',
            },
          ],
          'exercises': [
            {
              'exerciseId': 'ex-1',
              'name': 'Bench Press',
              'nameFr': 'Développé couché',
              'category': 'strength',
              'difficulty': 'intermediaire',
              'equipment': 'barbell',
              'isCompound': true,
              'targetMuscles': ['chest', 'triceps'],
              'secondaryMuscles': ['shoulders'],
              'sets': 4,
              'reps': '8-10',
              'restSeconds': 120,
              'tempo': '2-0-1',
              'guide': 'Descente contrôlée.',
            },
          ],
          'cooldown': [
            {
              'exerciseId': null,
              'name': 'Chest Stretch',
              'nameFr': 'Étirement pectoraux',
              'category': 'mobility',
              'holdSeconds': 30,
              'sets': 2,
              'guide': 'Respire lentement.',
            },
          ],
        },
      ],
    };

    test('parse les champs d\'aperçu et ne persiste pas', () {
      final program = AthleteProgram.fromJson(previewJson);
      expect(program.isPreview, isTrue);
      expect(program.isActive, isFalse);
      expect(program.engine, 'rule-based-program-v1');
      expect(program.isDeterministic, isTrue);
      expect(program.id, isNull);
      expect(program.version, isNull);
      expect(program.weeklySessions, 4);
      expect(program.sessionMinutes, 60);
      expect(program.estimatedWeeklyMinutes, 240);
      expect(program.avoidedMuscles, ['shoulders']);
      expect(program.rationale.length, 2);
      expect(program.basedOn.profileCompleteness, 82);
      expect(program.basedOn.activeGoalsCount, 2);
      expect(program.basedOn.assessmentScore, 71);
    });

    test('parse les jours, séries, répétitions, repos et mobilité', () {
      final program = AthleteProgram.fromJson(previewJson);
      expect(program.days, hasLength(1));
      final day = program.days.first;
      expect(day.dayLabel, 'Lundi');
      expect(day.focusLabel, 'Poussée');
      expect(day.targetMuscles, ['chest', 'triceps']);
      expect(day.exerciseCount, 1);

      final exercise = day.exercises.first;
      expect(exercise.displayName, 'Développé couché');
      expect(exercise.sets, 4);
      expect(exercise.reps, '8-10');
      expect(exercise.restSeconds, 120);
      expect(exercise.isMobility, isFalse);
      expect(exercise.prescriptionLabel, contains('4 × 8-10'));
      expect(exercise.prescriptionLabel, contains('repos 120s'));

      final warmup = day.warmup.first;
      expect(warmup.isMobility, isTrue);
      expect(warmup.prescriptionLabel, contains('Maintien 30s'));
    });

    test('usesBodyweightOnly reflète un programme au poids du corps', () {
      final program = AthleteProgram.fromJson({
        ...previewJson,
        'equipment': ['bodyweight'],
      });
      expect(program.usesBodyweightOnly, isTrue);
    });

    test('tolère une réponse invalide ou partielle sans lever d\'exception', () {
      final empty = AthleteProgram.fromJson(const {});
      expect(empty.status, 'preview');
      expect(empty.days, isEmpty);
      expect(empty.equipment, isEmpty);
      expect(empty.basedOn.profileCompleteness, 0);

      // Champs de types inattendus : aucune exception, valeurs de repli saines.
      final malformed = AthleteProgram.fromJson({
        'days': 'not-a-list',
        'equipment': {'unexpected': true},
        'weeklySessions': 'abc',
        'basedOn': 'nope',
      });
      expect(malformed.days, isEmpty);
      expect(malformed.equipment, isEmpty);
      expect(malformed.weeklySessions, 0);
      expect(malformed.basedOn.activeGoalsCount, 0);
    });

    test('parse une version persistée (active) avec métadonnées', () {
      final program = AthleteProgram.fromJson({
        ...previewJson,
        'id': 'prog-1',
        'version': 3,
        'status': 'active',
        'label': 'Bloc force',
        'note': 'Reprise progressive.',
        'activatedAt': '2026-12-20T10:00:00.000Z',
      });
      expect(program.id, 'prog-1');
      expect(program.version, 3);
      expect(program.isActive, isTrue);
      expect(program.label, 'Bloc force');
      expect(program.note, 'Reprise progressive.');
      expect(program.activatedAt, '2026-12-20T10:00:00.000Z');
    });
  });

  group('ProgramHistory', () {
    test('parse l\'historique versionné et les statuts', () {
      final history = ProgramHistory.fromJson({
        'items': [
          {
            'id': 'prog-2',
            'version': 2,
            'label': 'Bloc volume',
            'status': 'active',
            'isActive': true,
            'level': 'intermediate',
            'weeklySessions': 4,
            'createdAt': '2026-12-20T10:00:00.000Z',
            'supersededAt': null,
          },
          {
            'id': 'prog-1',
            'version': 1,
            'label': 'Initiation',
            'status': 'superseded',
            'isActive': false,
            'level': 'beginner',
            'weeklySessions': 3,
            'createdAt': '2026-12-01T09:00:00.000Z',
            'supersededAt': '2026-12-20T10:00:00.000Z',
          },
        ],
        'total': 2,
        'limit': 20,
        'offset': 0,
      });

      expect(history.total, 2);
      expect(history.items, hasLength(2));
      expect(history.items.first.isActive, isTrue);
      expect(history.items.first.statusLabel, 'Active');
      expect(history.items[1].statusLabel, 'Remplacée');
      expect(history.items[1].supersededAt, isNotNull);
    });

    test('historique vide ou mal formé retombe sur des valeurs sûres', () {
      final empty = ProgramHistory.fromJson(const {});
      expect(empty.items, isEmpty);
      expect(empty.total, 0);
      expect(empty.limit, 20);

      final broken = ProgramHistory.fromJson({
        'items': 'oops',
        'total': 'x',
      });
      expect(broken.items, isEmpty);
      expect(broken.total, 0);
    });
  });

  group('ProgramAdaptation', () {
    test('parse une adaptation indicative (autoApplied=false)', () {
      final adaptation = ProgramAdaptation.fromJson({
        'available': true,
        'reason': '',
        'reasons': [
          'Adhérence observée 85 % sur 4 semaines.',
          'Volume réalisable atteint.',
        ],
        'currentVersion': 2,
        'plannedWeeklySessions': 4,
        'observedSessionsPerWeek': 3.4,
        'adherencePercent': 85.0,
        'recommendation': 'progress',
        'suggestedWeeklySessions': 5,
        'message': 'Vous pouvez augmenter progressivement le volume.',
        'autoApplied': false,
        'disclaimer': 'Recommandation indicative, jamais appliquée automatiquement.',
      });

      expect(adaptation.available, isTrue);
      expect(adaptation.autoApplied, isFalse);
      expect(adaptation.recommendation, 'progress');
      expect(adaptation.recommendationLabel, 'Progression conseillée');
      expect(adaptation.plannedWeeklySessions, 4);
      expect(adaptation.observedSessionsPerWeek, 3.4);
      expect(adaptation.adherencePercent, 85.0);
      expect(adaptation.suggestedWeeklySessions, 5);
      expect(adaptation.reasons, hasLength(2));
    });

    test('indisponible expose une raison exploitable', () {
      final adaptation = ProgramAdaptation.fromJson({
        'available': false,
        'reason': 'Aucun programme actif.',
        'autoApplied': false,
      });
      expect(adaptation.available, isFalse);
      expect(adaptation.reason, 'Aucun programme actif.');
      expect(adaptation.autoApplied, isFalse);
      expect(adaptation.reasons, isEmpty);
    });

    test('recommandation inconnue conservée telle quelle', () {
      final adaptation = ProgramAdaptation.fromJson({
        'available': true,
        'recommendation': 'unknown-mode',
      });
      expect(adaptation.recommendationLabel, 'unknown-mode');
    });
  });
}
