import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/models/athlete_classification.dart';
import 'package:projetmobile/models/athlete_measurement.dart';
import 'package:projetmobile/models/athlete_profile.dart';
import 'package:projetmobile/models/fitness_goal.dart';

void main() {
  group('AthleteProfile', () {
    final json = {
      'userId': 'u-1',
      'nom': 'Ben Ali',
      'prenom': 'Sami',
      'birthDate': '1995-04-12',
      'age': 31,
      'gender': 'male',
      'heightCm': 180,
      'currentWeightKg': 78.5,
      'bmi': 24.2,
      'bmiCategory': 'Normal',
      'sportLevel': 'intermediate',
      'experienceYears': 4,
      'sportsPracticed': ['musculation', 'course'],
      'personalGoals': ['strength', 'endurance'],
      'weeklyAvailability': {
        'daysPerWeek': 4,
        'minutesPerSession': 60,
        'preferredDays': ['mon', 'wed'],
      },
      'trainingPreferences': ['gym'],
      'availableEquipment': ['barbell'],
      'dietaryPreferences': ['vegetarian'],
      'restrictions': ['lactose'],
      'declaredInjuries': [
        {'zone': 'genou', 'description': 'douleur légère', 'since': '2024'},
      ],
      'shareWithCoach': true,
      'profileCompleteness': 95,
      'completed': true,
    };

    test('fromJson parse tous les champs et les calculs serveur', () {
      final profile = AthleteProfile.fromJson(json);
      expect(profile.userId, 'u-1');
      expect(profile.age, 31);
      expect(profile.bmi, 24.2);
      expect(profile.sportLevel, 'intermediate');
      expect(profile.weeklyAvailability!.daysPerWeek, 4);
      expect(profile.weeklyAvailability!.preferredDays, ['mon', 'wed']);
      expect(profile.declaredInjuries.single.zone, 'genou');
      expect(profile.shareWithCoach, isTrue);
      expect(profile.profileCompleteness, 95);
      expect(profile.completed, isTrue);
    });

    test('toApiPayload inclut les champs modifiables', () {
      final payload = AthleteProfile.fromJson(json).toApiPayload();
      expect(payload['nom'], 'Ben Ali');
      expect(payload['birthDate'], '1995-04-12');
      expect(payload['personalGoals'], ['strength', 'endurance']);
      expect(payload['weeklyAvailability']['minutesPerSession'], 60);
      expect(payload['declaredInjuries'], hasLength(1));
      expect(payload['shareWithCoach'], isTrue);
      expect(payload.containsKey('age'), isFalse);
      expect(payload.containsKey('bmi'), isFalse);
    });

    test('copyWith et libellés français', () {
      final base = AthleteProfile.fromJson(json);
      final updated = base.copyWith(sportLevel: 'advanced', shareWithCoach: false);
      expect(updated.sportLevel, 'advanced');
      expect(updated.shareWithCoach, isFalse);
      expect(updated.nom, 'Ben Ali');
      expect(AthleteProfile.sportLevelLabel('professional'), 'Professionnel');
      expect(AthleteProfile.genderLabel('prefer_not_to_say'),
          'Préfère ne pas répondre');
      expect(AthleteProfile.goalTypeLabel('weight_loss'), 'Perte de poids');
      expect(AthleteProfile.dayLabel('sun'), 'Dim');
    });
  });

  group('AthleteMeasurement', () {
    test('fromJson et libellés source/validation', () {
      final m = AthleteMeasurement.fromJson({
        'id': 'm-1',
        'userId': 'u-1',
        'type': 'weight',
        'value': 72.5,
        'unit': 'kg',
        'measuredDate': '2026-12-01',
        'measuredAt': '2026-12-01T12:00:00.000Z',
        'source': 'camera_estimate',
        'isEstimated': true,
        'validationStatus': 'pending',
      });
      expect(m.value, 72.5);
      expect(m.isEstimated, isTrue);
      expect(m.isPending, isTrue);
      expect(m.isValidated, isFalse);
      expect(m.measuredAt, isNotNull);
      expect(AthleteMeasurement.typeLabel('body_fat_percent'), 'Masse grasse');
      expect(AthleteMeasurement.unitFor('bmi'), 'kg/m2');
      expect(AthleteMeasurement.sourceLabel('manual'), 'Saisie manuelle');
      expect(AthleteMeasurement.validationLabel('validated'), 'Validée');
    });
  });

  group('FitnessGoal', () {
    final goal = FitnessGoal.fromJson({
      'id': 'g-1',
      'type': 'weight_loss',
      'typeLabel': 'Perte de poids',
      'title': 'Objectif été',
      'targetDate': '2027-03-01',
      'startValue': 80,
      'currentValue': 78,
      'targetValue': 75,
      'unit': 'kg',
      'status': 'active',
      'effectiveStatus': 'active',
      'progressPercent': 40,
      'progressHistory': [
        {'date': '2026-12-10', 'value': 78, 'note': 'Première pesée'},
      ],
      'evaluation': {
        'feasible': true,
        'realistic': true,
        'weeklyRate': 0.5,
        'weeksRemaining': 10,
        'message': 'Objectif réaliste.',
        'warnings': [],
      },
    });

    test('fromJson parse progression et évaluation', () {
      expect(goal.typeLabel, 'Perte de poids');
      expect(goal.isActive, isTrue);
      expect(goal.progressPercent, 40);
      expect(goal.hasNumericTarget, isTrue);
      expect(goal.progressHistory.single.value, 78);
      expect(goal.evaluation.realistic, isTrue);
      expect(goal.evaluation.weeklyRate, 0.5);
      expect(goal.statusLabel, 'Actif');
    });

    test('statuts effectifs', () {
      final achieved = FitnessGoal.fromJson({
        'id': 'g-2',
        'type': 'strength',
        'title': 'Force',
        'targetDate': '2027-01-01',
        'status': 'achieved',
        'effectiveStatus': 'achieved',
        'progressPercent': 100,
      });
      expect(achieved.isAchieved, isTrue);
      expect(achieved.statusLabel, 'Atteint');
      expect(achieved.hasNumericTarget, isFalse);

      final expired = FitnessGoal.fromJson({
        'id': 'g-3',
        'type': 'endurance',
        'title': 'Endurance',
        'targetDate': '2025-01-01',
        'status': 'active',
        'effectiveStatus': 'expired',
        'expired': true,
      });
      expect(expired.isExpired, isTrue);
      expect(expired.statusLabel, 'Expiré');
    });
  });

  group('AthleteAssessment et ActivitySummary', () {
    test('classification déterministe et dimensions radar', () {
      final assessment = AthleteAssessment.fromJson({
        'id': 'a-1',
        'level': 'professional',
        'levelLabel': 'Professionnel',
        'score': 91.5,
        'dimensions': {
          'experience': 95,
          'frequency': 100,
          'consistency': 80,
          'volume': 90,
          'goalAlignment': 70,
          'capabilities': 95,
        },
        'programTier': 'elite',
        'volumeGuidance': {
          'weeklySessions': 6,
          'sessionMinutes': 75,
          'intensity': 'vigorous',
        },
        'explanation': ['Niveau déclaré : Professionnel.'],
        'inputs': {'declaredLevel': 'professional', 'experienceYears': 10},
        'engine': 'rule-based-v1',
        'isDeterministic': true,
        'persisted': true,
      });
      expect(assessment.levelLabel, 'Professionnel');
      expect(assessment.programTierLabel, 'Élite');
      expect(assessment.weeklySessions, 6);
      expect(assessment.intensityLabel, 'Intense');
      expect(assessment.isDeterministic, isTrue);
      expect(assessment.hasDeclaredCapabilities, isTrue);
      expect(assessment.dimensionAxisLabels, [
        'Expérience',
        'Fréquence',
        'Régularité',
        'Volume',
        'Objectifs',
        'Capacités',
      ]);
      expect(assessment.dimensionValues, [95, 100, 80, 90, 70, 95]);

      final preview = AthleteAssessment.fromJson({
        'level': 'beginner',
        'levelLabel': 'Débutant',
        'persisted': false,
      });
      expect(preview.persisted, isFalse);
      expect(preview.hasDeclaredCapabilities, isFalse);
    });

    test('résumé activité : séries, répartition, calendrier et régularité', () {
      final summary = ActivitySummary.fromJson({
        'range': '30d',
        'from': '2026-11-25',
        'to': '2026-12-24',
        'totals': {
          'sessionsCount': 6,
          'totalMinutes': 270,
          'totalCalories': 1800,
          'activeDays': 5,
        },
        'weekly': [
          {'weekStart': '2026-12-01', 'sessions': 3, 'minutes': 130, 'calories': 900},
          {'weekStart': '2026-12-08', 'sessions': 3, 'minutes': 140, 'calories': 900},
        ],
        'monthly': [
          {'month': '2026-12', 'sessions': 6, 'minutes': 270, 'calories': 1800},
        ],
        'byType': [
          {'type': 'strength', 'count': 4, 'minutes': 180, 'calories': 1200},
          {'type': 'run', 'count': 2, 'minutes': 90, 'calories': 600},
        ],
        'calendar': [
          {'date': '2026-12-01', 'sessions': 1, 'minutes': 45, 'level': 3},
        ],
        'regularity': {
          'weeksTracked': 4,
          'activeWeeks': 2,
          'regularityPercent': 50,
          'currentStreakWeeks': 2,
          'sessionsPerWeekAvg': 1.5,
        },
      });
      expect(summary.totals.sessionsCount, 6);
      expect(summary.weekly, hasLength(2));
      expect(summary.monthly.single.month, '2026-12');
      expect(summary.byType.first.type, 'strength');
      expect(ActivityTypeBucket.typeLabel('run'), 'Course');
      expect(summary.calendar.single.parsedDate, DateTime(2026, 12, 1));
      expect(summary.regularity.regularityPercent, 50);
      expect(summary.regularity.currentStreakWeeks, 2);
      expect(ActivitySummary.empty().totals.sessionsCount, 0);
    });
  });
}
