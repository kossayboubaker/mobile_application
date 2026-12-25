import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/models/athlete_analytics.dart';
import 'package:projetmobile/theme/sport_energy_theme.dart';
import 'package:projetmobile/widgets/charts/sport_analytics_charts.dart';
import 'package:projetmobile/widgets/charts/sport_bi_charts.dart';

void main() {
  group('AthleteAnalytics parsing', () {
    test('parse les KPI, séries et disponibilités sans inventer de zéro', () {
      final analytics = AthleteAnalytics.fromJson({
        'range': {
          'key': '7d',
          'label': '7 jours',
          'from': '2026-12-17',
          'to': '2026-12-24',
          'days': 7,
          'previousFrom': '2026-12-10',
          'previousTo': '2026-12-16',
          'tzOffsetMinutes': 60,
        },
        'generatedAt': '2026-12-24T10:00:00Z',
        'availability': {
          'activity': true,
          'measurements': false,
          'recovery': false,
        },
        'overview': {
          'kpis': [
            {
              'key': 'weight',
              'label': 'Poids',
              'value': null,
              'previous': null,
              'delta': null,
              'deltaPercent': null,
              'unit': 'kg',
              'category': null,
              'available': false,
            },
            {
              'key': 'sessions',
              'label': 'Séances',
              'value': 3,
              'previous': 2,
              'delta': 1,
              'deltaPercent': 50,
              'unit': 'séances',
              'available': true,
            },
          ],
          'totals': {'sessions': 3, 'totalMinutes': 150},
        },
        'body': {
          'latest': {'weightKg': null, 'bmi': null},
          'weightSeries': [],
          'bmiHistory': [],
          'series': {
            'waist': [
              {'date': '2026-12-20', 'value': 82, 'unit': 'cm'},
            ],
          },
          'weightChange': {'current': null, 'previous': null},
        },
        'training': {
          'weekly': [
            {
              'weekStart': '2026-12-18',
              'label': 'S1',
              'sessions': 2,
              'minutes': 90,
              'calories': 600,
              'activeDays': 2,
            },
          ],
          'previousWeekly': [],
          'byTypePrevious': [],
          'byIntensity': [
            {'intensity': 'vigorous', 'count': 1, 'minutes': 40},
          ],
          'scatter': [
            {'x': 40, 'y': 280, 'label': '2026-12-20', 'type': 'run'},
          ],
        },
        'consistency': {
          'activeDays': 2,
          'daysInRange': 7,
          'regularityPercent': 28.6,
          'previousRegularityPercent': 14.3,
          'sessionsPerWeekAvg': 3,
          'currentStreakDays': 1,
          'longestStreakDays': 4,
          'absences': 5,
          'calendar': [
            {
              'date': '2026-12-20',
              'weekday': 6,
              'sessions': 1,
              'minutes': 40,
              'calories': 280,
              'level': 3,
            },
          ],
          'weeklyActiveDays': [],
        },
        'goals': {
          'counts': {'total': 2, 'active': 1, 'achieved': 1},
          'averageProgressActive': 40.0,
          'items': [
            {
              'id': 'g1',
              'title': 'Perdre 3 kg',
              'type': 'weight_loss',
              'typeLabel': 'Perte de poids',
              'effectiveStatus': 'active',
              'progressPercent': 40,
              'startDate': '2026-12-01',
              'targetDate': '2027-02-01',
              'daysRemaining': 39,
              'currentValue': 78.5,
              'startValue': 80,
              'targetValue': 77,
              'unit': 'kg',
              'realistic': true,
            },
          ],
        },
        'distribution': {
          'byType': [
            {
              'type': 'run',
              'count': 3,
              'minutes': 150,
              'calories': 1000,
            },
          ],
        },
        'recovery': {
          'restDays': 5,
          'hardDays': 1,
          'loadIndex': 24.5,
          'weeklyLoad': [
            {
              'weekStart': '2026-12-18',
              'label': 'S1',
              'load': 24.5,
              'hardDays': 1,
              'restDays': 5,
            },
          ],
          'signals': [
            {
              'key': 'hydration',
              'label': 'Hydratation',
              'value': null,
              'unit': 'L',
              'available': false,
              'source': 'local',
              'note': 'Non synchronisé',
            },
          ],
        },
      });

      expect(analytics.range.days, 7);
      expect(analytics.activityAvailable, isTrue);
      expect(analytics.measurementsAvailable, isFalse);
      expect(analytics.kpi('weight')!.available, isFalse);
      expect(analytics.kpi('weight')!.value, isNull);
      expect(analytics.kpi('weight')!.formattedValue(), '—');
      expect(analytics.kpi('sessions')!.deltaPercent, 50);
      expect(analytics.series('waist'), hasLength(1));
      expect(analytics.byType.single.label, 'Course');
      expect(analytics.byIntensity.single.label, 'Vigoureuse');
      expect(analytics.goalCounts['total'], 2);
      expect(analytics.goals.single.daysRemaining, 39);
      expect(analytics.recoverySignals.single.available, isFalse);
      expect(analytics.recoverySignals.single.value, isNull);
      expect(analytics.scatter.single['type'], 'run');
    });
  });

  group('Graphiques analytiques', () {
    Widget host(Widget child) => MaterialApp(
          theme: SportEnergyTheme.darkTheme(),
          home: Scaffold(body: SingleChildScrollView(child: child)),
        );

    testWidgets('BiGroupedBarChart affiche légende et message vide',
        (tester) async {
      await tester.pumpWidget(host(
        const BiGroupedBarChart(
          labels: [],
          seriesNames: ['A', 'B'],
          values: [],
          emptyMessage: 'Aucune donnée groupée disponible.',
        ),
      ));
      expect(find.text('Aucune donnée groupée disponible.'), findsOneWidget);

      await tester.pumpWidget(host(
        const SizedBox(
          width: 340,
          height: 300,
          child: BiGroupedBarChart(
            labels: ['S1', 'S2'],
            seriesNames: ['Actuelle', 'Précédente'],
            values: [
              [30, 45],
              [20, 15],
            ],
            unitSuffix: 'min',
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Actuelle'), findsOneWidget);
      expect(find.text('Précédente'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('BiFunnelChart sélectionne une étape et affiche le détail',
        (tester) async {
      await tester.pumpWidget(host(
        BiFunnelChart(
          stages: const [
            BiCategoryValue(
              label: 'Objectifs définis',
              value: 4,
              color: Colors.blue,
            ),
            BiCategoryValue(
              label: 'Objectifs atteints',
              value: 1,
              color: Colors.green,
            ),
          ],
          unitSuffix: 'objectifs',
        ),
      ));
      expect(find.text('Objectifs définis'), findsOneWidget);
      expect(find.textContaining('25 % de l’étape précédente'), findsOneWidget);
      await tester.tap(find.text('Objectifs atteints'));
      await tester.pump();
      expect(find.textContaining('Objectifs atteints sélectionné'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('BiWaterfallChart rend les contributions et gère le vide',
        (tester) async {
      await tester.pumpWidget(host(
        const BiWaterfallChart(
          deltas: [],
          emptyMessage: 'Aucune variation à décomposer.',
        ),
      ));
      expect(find.text('Aucune variation à décomposer.'), findsOneWidget);

      await tester.pumpWidget(host(
        const SizedBox(
          width: 340,
          child: BiWaterfallChart(
            deltas: [
              BiCategoryValue(label: 'Force', value: 3, color: Colors.green),
              BiCategoryValue(label: 'Cardio', value: 2, color: Colors.orange),
            ],
            totalLabel: 'Total',
            unitSuffix: 'séances',
          ),
        ),
      ));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    });
  });
}
