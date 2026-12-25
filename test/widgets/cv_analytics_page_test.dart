import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/pages/workout/cv_analytics_page.dart';
import 'package:projetmobile/services/pose_cv_analytics.dart';

PoseCvSession _session({
  required String id,
  required DateTime endedAt,
  int repetitions = 10,
  double? amplitude,
  double? quality,
  String source = 'live',
}) => PoseCvSession(
  id: id,
  exerciseId: 'squat',
  exerciseName: 'Squat',
  startedAt: endedAt.subtract(const Duration(minutes: 2)),
  endedAt: endedAt,
  repetitions: repetitions,
  source: source,
  amplitudeDegrees: amplitude,
  qualityScore: quality,
  qualityLabel: quality == null
      ? null
      : quality >= 85
          ? 'Très bon'
          : 'Correct',
);

void main() {
  testWidgets('shows an honest empty state when no CV session exists', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CvAnalyticsPage(userId: 'athlete-1', loader: () async => []),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Statistiques CV'), findsOneWidget);
    expect(
      find.textContaining('Aucune séance d’analyse corporelle'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders KPI, charts and detail table from loaded sessions', (
    tester,
  ) async {
    final now = DateTime.now();
    final sessions = [
      _session(
        id: 's2',
        endedAt: now.subtract(const Duration(days: 1)),
        repetitions: 12,
        amplitude: 82,
        quality: 90,
      ),
      PoseCvSession(
        id: 's1',
        exerciseId: 'squat',
        exerciseName: 'Squat',
        startedAt: now.subtract(const Duration(days: 4, minutes: 3)),
        endedAt: now.subtract(const Duration(days: 4)),
        repetitions: 8,
        source: 'live',
        amplitudeDegrees: 70,
        qualityScore: 65,
        qualityLabel: 'Correct',
        errors: const [
          PoseCvError(code: 'tempo_rapide', label: 'Tempo rapide', count: 2),
        ],
      ),
      _session(
        id: 'manual',
        endedAt: now.subtract(const Duration(days: 5)),
        repetitions: 5,
        source: 'manual',
      ),
    ];

    await tester.pumpWidget(
      MaterialApp(
        home: CvAnalyticsPage(
          userId: 'athlete-2',
          loader: () async => sessions,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scrollable = find.byType(Scrollable).first;
    for (final label in const [
      'Répétitions par séance',
      'Amplitude dans le temps',
      'Score de qualité estimé',
      'Détail des séances',
      'Tempo rapide',
    ]) {
      await tester.scrollUntilVisible(
        find.text(label),
        260,
        scrollable: scrollable,
      );
      expect(find.text(label), findsWidgets, reason: label);
    }
    expect(find.textContaining('(manuel)'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('shows an error state when the loader fails', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: CvAnalyticsPage(
          userId: 'athlete-3',
          loader: () async => throw Exception('offline'),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('Impossible de charger l’historique'),
      findsOneWidget,
    );
    expect(find.text('Réessayer'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
