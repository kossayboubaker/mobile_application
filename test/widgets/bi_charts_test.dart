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
}
