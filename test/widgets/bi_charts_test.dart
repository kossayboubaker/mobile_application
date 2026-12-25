import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/theme/sport_energy_colors.dart';
import 'package:projetmobile/theme/sport_energy_theme.dart';
import 'package:projetmobile/widgets/charts/sport_bi_charts.dart';

void main() {
  testWidgets('Power BI chart components render real series and handle empty states cleanly', (
    WidgetTester tester,
  ) async {
    BiPeriodFilter selected = BiPeriodFilter.days30;

    await tester.pumpWidget(
      MaterialApp(
        theme: SportEnergyTheme.darkTheme(),
        home: StatefulBuilder(
          builder: (context, setState) {
            return Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    BiPeriodFilterBar(
                      title: 'Analyse BI',
                      selected: selected,
                      onChanged: (p) => setState(() => selected = p),
                    ),
                    const SizedBox(height: 12),
                    const BiKpiSparkCard(
                      label: 'Poids',
                      value: '72.5 kg',
                      icon: Icons.monitor_weight_outlined,
                      sparkPoints: [74.0, 73.2, 72.5],
                    ),
                    const SizedBox(height: 12),
                    const BiChartCard(
                      title: 'Tendance',
                      height: 160,
                      child: BiAreaTrendChart(
                        values: [74.0, 73.2, 72.5],
                        xLabels: ['01/12', '03/12', '05/12'],
                        unitSuffix: 'kg',
                      ),
                    ),
                    const SizedBox(height: 12),
                    const BiChartCard(
                      title: 'Comparatif',
                      height: 160,
                      child: BiBarComparisonChart(
                        items: [
                          BiCategoryValue(
                            label: 'Cardio',
                            value: 30,
                            color: SportEnergyColors.lime,
                          ),
                          BiCategoryValue(
                            label: 'Force',
                            value: 45,
                            color: SportEnergyColors.emerald,
                          ),
                        ],
                        unitSuffix: 'min',
                      ),
                    ),
                    const SizedBox(height: 12),
                    const BiChartCard(
                      title: 'Macros',
                      child: BiDonutBreakdownChart(
                        slices: [
                          BiCategoryValue(
                            label: 'Protéines',
                            value: 120,
                            color: SportEnergyColors.lime,
                          ),
                          BiCategoryValue(
                            label: 'Glucides',
                            value: 180,
                            color: SportEnergyColors.emerald,
                          ),
                        ],
                        centerLabel: 'g',
                      ),
                    ),
                    const SizedBox(height: 12),
                    const BiChartCard(
                      title: 'Vide',
                      height: 120,
                      child: BiAreaTrendChart(values: [], xLabels: []),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('72.5 kg'), findsOneWidget);
    expect(find.text('Aucune donnée disponible sur cette période.'), findsOneWidget);

    await tester.tap(find.text('7J'));
    await tester.pumpAndSettle();
    expect(selected, BiPeriodFilter.days7);
  });

  testWidgets('BiPeriodFilterBar wraps periodic chips on a 360dp phone without overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: SportEnergyTheme.darkTheme(),
        home: Scaffold(
          body: Padding(
            padding: const EdgeInsets.all(16),
            child: BiPeriodFilterBar(
              title: 'Analyse Power BI',
              selected: BiPeriodFilter.days30,
              onChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Analyse Power BI'), findsOneWidget);
    expect(find.text('Tout'), findsOneWidget);
  });

  testWidgets('Radar, jauge, calendrier et tableau de données rendent les données Phase 3', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(420, 1800);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);

    await tester.pumpWidget(
      MaterialApp(
        theme: SportEnergyTheme.darkTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const BiChartCard(
                  title: 'Radar capacités',
                  child: BiRadarProfileChart(
                    axes: [
                      'Expérience',
                      'Fréquence',
                      'Régularité',
                      'Volume',
                      'Objectifs',
                      'Capacités',
                    ],
                    values: [80, 60, 70, 55, 90, 75],
                  ),
                ),
                const SizedBox(height: 12),
                const BiChartCard(
                  title: 'Régularité',
                  child: BiRadialGauge(
                    progress: 0.82,
                    valueLabel: '82%',
                    subLabel: 'Semaines actives',
                    size: 130,
                  ),
                ),
                const SizedBox(height: 12),
                BiChartCard(
                  title: 'Calendrier activité',
                  child: BiCalendarHeatmap(
                    eventDates: [
                      DateTime.now().subtract(const Duration(days: 1)),
                      DateTime.now().subtract(const Duration(days: 3)),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                const BiDataTableCard(
                  title: 'Statistiques mensuelles',
                  columns: ['Mois', 'Séances', 'Minutes'],
                  rows: [
                    ['2026-12', '6', '270'],
                    ['2026-11', '4', '180'],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Radar capacités'), findsOneWidget);
    expect(find.text('82%'), findsOneWidget);
    expect(find.text('Calendrier activité'), findsOneWidget);
    expect(find.text('Statistiques mensuelles'), findsOneWidget);
    expect(find.text('2026-12'), findsOneWidget);
    expect(find.text('270'), findsOneWidget);
  });

  testWidgets('BiRadarProfileChart affiche un état vide explicite quand les données sont insuffisantes', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SportEnergyTheme.darkTheme(),
        home: const Scaffold(
          body: Column(
            children: [
              BiChartCard(
                title: 'Radar axes insuffisants',
                child: BiRadarProfileChart(
                  axes: ['Expérience', 'Fréquence'],
                  values: [80, 60],
                ),
              ),
              BiChartCard(
                title: 'Radar longueurs incohérentes',
                child: BiRadarProfileChart(
                  axes: ['A', 'B', 'C'],
                  values: [1, 2],
                  emptyMessage: 'Radar indisponible.',
                ),
              ),
            ],
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(
      find.text('Pas assez de données pour afficher le profil.'),
      findsOneWidget,
    );
    expect(find.text('Radar indisponible.'), findsOneWidget);
  });
}
