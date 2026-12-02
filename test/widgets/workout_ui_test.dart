import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'package:projetmobile/models/exercise.dart';
import 'package:projetmobile/models/workout.dart';
import 'package:projetmobile/pages/athlete/active_session_page.dart';
import 'package:projetmobile/providers/auth_provider.dart';
import 'package:projetmobile/theme/sport_energy_colors.dart';
import 'package:projetmobile/theme/sport_energy_theme.dart';
import 'package:projetmobile/widgets/common/sport_energy_ui.dart';
import 'package:projetmobile/widgets/common/sport_image.dart';
import 'package:projetmobile/widgets/imc_card.dart';
import 'package:projetmobile/widgets/workout_card.dart';

class _FakeAuthProvider extends AuthProvider {
  final bool allowManage;
  _FakeAuthProvider({this.allowManage = false});

  @override
  bool get canManageWorkouts => allowManage;
}

void main() {
  testWidgets(
    'SportImage renders placeholder without throwing for local asset paths',
    (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SportImage(
              imageUrl: 'assets/images/cardio.jpg',
              height: 160,
              width: 300,
            ),
          ),
        ),
      );

      expect(tester.takeException(), isNull);
      expect(find.byIcon(Icons.fitness_center), findsOneWidget);
    },
  );

  testWidgets(
    'WorkoutCard lays out cleanly inside a 2-column grid without RenderFlex overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(411, 823);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final workout = Workout(
        id: 'cardio_beginner',
        name: 'Programme Cardio Débutant Ultra Complet',
        description:
            'Programme d\'entraînement cardiovasculaire progressif pour débutants avec échauffement.',
        imageUrl: 'assets/images/cardio.jpg',
        exercises: const [],
        totalDuration: 30,
        difficulty: 'Débutant',
        caloriesBurned: 250,
      );

      for (final canManage in [false, true]) {
        await tester.pumpWidget(
          ChangeNotifierProvider<AuthProvider>.value(
            value: _FakeAuthProvider(allowManage: canManage),
            child: MaterialApp(
              home: Scaffold(
                body: GridView.builder(
                  padding: const EdgeInsets.all(16),
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 14,
                    mainAxisSpacing: 14,
                    mainAxisExtent: canManage ? 276 : 236,
                  ),
                  itemCount: 2,
                  itemBuilder: (_, __) => WorkoutCard(workout: workout),
                ),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(find.text('Programme Cardio Débutant Ultra Complet'), findsNWidgets(2));
        if (canManage) {
          expect(find.text('Athlètes'), findsNWidgets(2));
        }
      }
    },
  );

  testWidgets('IMCCard includes under-18 and athlete disclaimer', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SportEnergyTheme.darkTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            child: IMCCard(
              initialHeight: 175,
              initialWeight: 70,
              initialAge: 25,
              initialGender: 'Homme',
              onSave: (_) {},
            ),
          ),
        ),
      ),
    );

    expect(find.textContaining('18 ans'), findsOneWidget);
    expect(find.textContaining('sportifs'), findsOneWidget);
  });

  testWidgets(
    'ActiveSessionPage renders exercises on narrow phone without RenderFlex overflow',
    (WidgetTester tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final workout = Workout(
        id: 'cardio_beginner',
        name: 'Programme Cardio Débutant',
        description: 'Programme cardiovasculaire complet pour débutants.',
        imageUrl: 'assets/images/cardio.jpg',
        totalDuration: 30,
        difficulty: 'Débutant',
        caloriesBurned: 250,
        exercises: [
          Exercise(
            id: 'ex1',
            name: 'Marche rapide',
            category: 'Cardio',
            description: 'Marche rapide pendant 10 minutes',
            imageUrl: 'assets/images/walk.jpg',
            videoUrl: '',
            difficulty: 'Débutant',
            duration: 10,
            repetitions: 1,
            sets: 1,
            instructions: const ['Gardez un rythme soutenu.'],
          ),
          Exercise(
            id: 'ex2',
            name: 'Jumping Jacks',
            category: 'Cardio',
            description: 'Sauts avec écart des jambes',
            imageUrl: 'assets/images/jacks.jpg',
            videoUrl: '',
            difficulty: 'Débutant',
            duration: 5,
            repetitions: 20,
            sets: 3,
            instructions: const ['Sautez en écartant les jambes.'],
          ),
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: SportEnergyTheme.darkTheme(),
          home: ActiveSessionPage(workout: workout),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Marche rapide'), findsOneWidget);
      expect(find.text('Jumping Jacks'), findsOneWidget);
    },
  );

  testWidgets('SportEnergyTheme and ProgressRing use expected dark/lime tokens', (
    WidgetTester tester,
  ) async {
    final theme = SportEnergyTheme.darkTheme();
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, SportEnergyColors.background);
    expect(theme.colorScheme.primary, SportEnergyColors.lime);

    await tester.pumpWidget(
      MaterialApp(
        theme: theme,
        home: const Scaffold(
          body: Center(
            child: ProgressRing(progress: 0.75, subLabel: 'Objectif'),
          ),
        ),
      ),
    );

    expect(find.text('75%'), findsOneWidget);
    expect(find.text('Objectif'), findsOneWidget);
  });
}
