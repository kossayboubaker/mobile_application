import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/services/pose_cv_analytics.dart';

Map<String, Object?> _row({
  required String id,
  required String endedAt,
  int repetitions = 10,
  Map<String, Object?> metrics = const {},
}) => {
  'id': id,
  'exerciseId': 'squat',
  'exerciseName': 'Squat',
  'startedAt': DateTime.parse(endedAt)
      .subtract(const Duration(minutes: 2))
      .toUtc()
      .toIso8601String(),
  'endedAt': DateTime.parse(endedAt).toUtc().toIso8601String(),
  'repetitions': repetitions,
  'metrics': jsonEncode(metrics),
  'confidence': 0.9,
};

void main() {
  group('PoseCvSession.fromRow', () {
    test('parses metrics, errors and ignores invalid rows', () {
      final session = PoseCvSession.fromRow(
        _row(
          id: 's1',
          endedAt: '2026-12-01T10:00:00Z',
          metrics: {
            'source': 'live',
            'amplitudeDegrees': 82.4,
            'meanRepAmplitudeDegrees': 79.5,
            'qualityScore': 88.2,
            'qualityLabel': 'Très bon',
            'incompleteAttempts': 2,
            'errors': [
              {'code': 'tempo_rapide', 'label': 'Tempo trop rapide', 'count': 3},
              {'label': 'Sans code'},
            ],
          },
        ),
      );
      expect(session, isNotNull);
      expect(session!.effectiveAmplitude, 79.5);
      expect(session.qualityScore, 88.2);
      expect(session.qualityLabel, 'Très bon');
      expect(session.incompleteAttempts, 2);
      expect(session.errors, hasLength(1));
      expect(session.errors.first.count, 3);
      expect(session.durationSeconds, closeTo(120, 0.001));
      expect(session.endedAt.isUtc, isFalse);

      expect(
        PoseCvSession.fromRow({'id': 'bad', 'startedAt': 'nope'}),
        isNull,
      );
    });

    test('manual sessions keep null amplitude and quality', () {
      final session = PoseCvSession.fromRow(
        _row(
          id: 'm1',
          endedAt: '2026-12-01T10:00:00Z',
          metrics: {'source': 'manual'},
        ),
      );
      expect(session, isNotNull);
      expect(session!.source, 'manual');
      expect(session.effectiveAmplitude, isNull);
      expect(session.qualityScore, isNull);
    });
  });

  group('PoseCvAnalytics.compute', () {
    final now = DateTime.utc(2026, 12, 24, 12);
    final sessions = [
      PoseCvSession.fromRow(
        _row(
          id: 'current',
          endedAt: '2026-12-20T10:00:00Z',
          repetitions: 12,
          metrics: {
            'meanRepAmplitudeDegrees': 80,
            'qualityScore': 90,
            'errors': [
              {'code': 'tempo_rapide', 'label': 'Tempo rapide', 'count': 2},
            ],
          },
        ),
      )!,
      PoseCvSession.fromRow(
        _row(
          id: 'previous',
          endedAt: '2026-11-15T10:00:00Z',
          repetitions: 8,
          metrics: {
            'meanRepAmplitudeDegrees': 70,
            'qualityScore': 60,
            'errors': [
              {'code': 'tempo_rapide', 'label': 'Tempo rapide', 'count': 1},
              {'code': 'tronc_incline', 'label': 'Tronc penché', 'count': 1},
            ],
          },
        ),
      )!,
      PoseCvSession.fromRow(
        _row(
          id: 'manual',
          endedAt: '2026-12-21T10:00:00Z',
          repetitions: 5,
          metrics: {'source': 'manual'},
        ),
      )!,
    ];

    test('separates current and previous periods and aggregates errors', () {
      final analytics = PoseCvAnalytics.compute(sessions, periodDays: 30, now: now);
      expect(analytics.currentSessions, hasLength(2));
      expect(analytics.previousSessions, hasLength(1));
      expect(analytics.current.sessions, 2);
      expect(analytics.current.repetitions, 17);
      expect(analytics.current.averageAmplitudeDegrees, 80);
      expect(analytics.current.averageQualityScore, 90);
      expect(analytics.current.sessionsWithAmplitude, 1);
      expect(analytics.current.sessionsWithQuality, 1);
      expect(analytics.previous.repetitions, 8);
      expect(analytics.deltaPercent['repetitions'], 112.5);
      expect(analytics.deltaPercent['averageQualityScore'], 50);
      expect(analytics.deltaPercent['averageAmplitudeDegrees'], 14.3);
      expect(analytics.errorDistribution, hasLength(1));
      expect(analytics.errorDistribution.first.key, 'Tempo rapide');
      expect(analytics.errorDistribution.first.value, 2);
    });

    test('all-time period has no previous comparison', () {
      final analytics = PoseCvAnalytics.compute(sessions, now: now);
      expect(analytics.currentSessions, hasLength(3));
      expect(analytics.previousSessions, isEmpty);
      expect(analytics.deltaPercent['sessions'], isNull);
    });

    test('never fabricates metrics when no data qualifies', () {
      final analytics = PoseCvAnalytics.compute(
        [sessions.last],
        periodDays: 7,
        now: now,
      );
      expect(analytics.current.averageAmplitudeDegrees, isNull);
      expect(analytics.current.averageQualityScore, isNull);
      expect(analytics.deltaPercent['averageQualityScore'], isNull);
      expect(analytics.errorDistribution, isEmpty);
    });
  });
}
