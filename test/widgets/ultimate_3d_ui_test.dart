import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/pages/social/teams_page.dart';
import 'package:projetmobile/theme/sport_energy_animations.dart';
import 'package:projetmobile/theme/sport_energy_theme.dart';
import 'package:projetmobile/widgets/add_edit_workout_dialog.dart';
import 'package:projetmobile/widgets/charts/sport_bi_charts.dart';
import 'package:projetmobile/widgets/common/sport_3d_poster_carousel.dart';

void main() {
  test('BiTrendDelta handles valid comparison and zero/null baselines safely', () {
    final up = BiTrendDelta.fromComparison(currentValue: 82.0, previousValue: 80.0);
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
  });

  testWidgets('AddEditWorkoutDialog renders on narrow 360px screen with zero overflow', (
    WidgetTester tester,
  ) async {
    tester.view.physicalSize = const Size(360, 780);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: SportEnergyTheme.darkTheme(),
        home: const Scaffold(
          body: AddEditWorkoutDialog(),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('Ajouter un programme'), findsOneWidget);
  });

  testWidgets('TeamsPage renders Communauté grid on 360px screen with zero overflow', (
    WidgetTester tester,
  ) async {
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
  });

  testWidgets('Sport3DPosterCarousel, StaggeredEntrance and BiCalendarHeatmap render cleanly', (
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
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('SPORT ENERGY\nTHE NEXT LEVEL'), findsOneWidget);
  });
}
