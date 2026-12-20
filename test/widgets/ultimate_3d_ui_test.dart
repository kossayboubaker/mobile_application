import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/pages/social/teams_page.dart';
import 'package:projetmobile/theme/sport_energy_animations.dart';
import 'package:projetmobile/theme/sport_energy_theme.dart';
import 'package:projetmobile/widgets/add_edit_workout_dialog.dart';
import 'package:projetmobile/widgets/charts/sport_bi_charts.dart';
import 'package:projetmobile/widgets/common/sport_3d_poster_carousel.dart';
import 'package:projetmobile/widgets/common/sport_3d_showcase_stage.dart';
import 'package:projetmobile/widgets/common/sport_splash_screen.dart';
import 'package:projetmobile/theme/sport_energy_colors.dart';

void main() {
  test(
    'BiTrendDelta handles valid comparison and zero/null baselines safely',
    () {
      final up = BiTrendDelta.fromComparison(
        currentValue: 82.0,
        previousValue: 80.0,
      );
      expect(up, isNotNull);
      expect(up!.absoluteDelta, closeTo(2.0, 0.001));
      expect(up.percentDelta, closeTo(2.5, 0.001));

      expect(
        BiTrendDelta.fromComparison(currentValue: 10, previousValue: 0),
        isNull,
      );
      expect(
        BiTrendDelta.fromComparison(currentValue: null, previousValue: 50),
        isNull,
      );
    },
  );

  testWidgets(
    'AddEditWorkoutDialog renders on narrow 360px screen with zero overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: SportEnergyTheme.darkTheme(),
          home: const Scaffold(body: AddEditWorkoutDialog()),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Ajouter un programme'), findsOneWidget);
    },
  );

  testWidgets(
    'TeamsPage renders Communauté grid on 360px screen with zero overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        MaterialApp(
          theme: SportEnergyTheme.darkTheme(),
          home: const TeamsPage(),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Communauté'), findsOneWidget);
      expect(find.text('Équipes'), findsOneWidget);
      expect(find.text('Nutritionnistes'), findsOneWidget);
    },
  );

  testWidgets(
    'Sport3DPosterCarousel, StaggeredEntrance and BiCalendarHeatmap render cleanly',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: SportEnergyTheme.darkTheme(),
          home: Scaffold(
            body: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  const StaggeredEntrance(
                    index: 1,
                    child: Sport3DPosterCarousel(),
                  ),
                  const SizedBox(height: 16),
                  BiCalendarHeatmap(
                    eventDates: [
                      DateTime.now(),
                      DateTime.now().subtract(const Duration(days: 2)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const BiRadialGauge(
                    progress: 0.75,
                    valueLabel: '6/8',
                    subLabel: 'verres',
                  ),
                  const SizedBox(height: 16),
                  const SizedBox(
                    height: 160,
                    child: BiStackedBarChart(
                      labels: ['Lun', 'Mar'],
                      segments: [
                        [20, 15],
                        [30, 10],
                      ],
                      legendNames: ['Cardio', 'Force'],
                      colors: [
                        SportEnergyColors.lime,
                        SportEnergyColors.emerald,
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text('Les campagnes ne peuvent pas être chargées.'),
        findsOneWidget,
      );
      expect(find.text('6/8'), findsOneWidget);
    },
  );

  testWidgets('SportSplashOverlay renders and settles cleanly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SportEnergyTheme.darkTheme(),
        home: const SportSplashOverlay(
          duration: Duration(milliseconds: 200),
          child: Scaffold(body: Text('Ready')),
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Ready'), findsOneWidget);
  });

  testWidgets('Sport3DShowcaseStage, BiScatterPlotChart and BiDataTableCard render cleanly', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SportEnergyTheme.darkTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                const Sport3DShowcaseStage(animateParticles: false),
                const SizedBox(height: 16),
                const BiChartCard(
                  title: 'Corrélation',
                  height: 150,
                  child: BiScatterPlotChart(
                    xUnit: 's',
                    yUnit: 'rép',
                    points: [
                      BiScatterPoint(x: 30, y: 12, label: 'Squat'),
                      BiScatterPoint(
                        x: 45,
                        y: 15,
                        label: 'Pompes',
                        color: SportEnergyColors.emerald,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                const BiDataTableCard(
                  title: 'Synthèse',
                  columns: ['Exercice', 'Séries'],
                  rows: [
                    ['Squat', '4'],
                    ['Pompes', '3'],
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
    expect(find.text('STUDIO 3D IMMERSIF'), findsOneWidget);
    expect(find.text('Squat'), findsOneWidget);
  });

  testWidgets('SportAnimated3DBackground renders animated 3D grid without crashing', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SportEnergyTheme.darkTheme(),
        home: const Scaffold(
          body: SportAnimated3DBackground(
            child: Center(child: Text('3D BG Active')),
          ),
        ),
      ),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(tester.takeException(), isNull);
    expect(find.text('3D BG Active'), findsOneWidget);
  });
}
