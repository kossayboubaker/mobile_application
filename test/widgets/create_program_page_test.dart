import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/models/exercise.dart';
import 'package:projetmobile/models/training_program.dart';
import 'package:projetmobile/pages/coach/create_program_page.dart';
import 'package:projetmobile/providers/coach_program_provider.dart';
import 'package:projetmobile/services/exercise_catalog_repository.dart';
import 'package:projetmobile/theme/sport_energy_theme.dart';

/// Offline catalogue stub — never touches the network.
class _FakeCatalog extends ExerciseCatalogRepository {
  @override
  Future<List<Exercise>> loadExercises() async => [
        Exercise(
          id: 'ex-1',
          name: 'Squat',
          category: 'Jambes',
          description: '',
          imageUrl: '',
          videoUrl: '',
          difficulty: 'Débutant',
          duration: 10,
          instructions: const [],
        ),
        Exercise(
          id: 'ex-2',
          name: 'Développé couché',
          category: 'Poitrine',
          description: '',
          imageUrl: '',
          videoUrl: '',
          difficulty: 'Intermédiaire',
          duration: 12,
          instructions: const [],
        ),
      ];
}

/// Provider stub that captures the persisted program instead of hitting SQLite.
class _FakeProvider extends CoachProgramProvider {
  TrainingProgram? created;
  TrainingProgram? updated;

  @override
  Future<void> createProgram(TrainingProgram program) async {
    created = program;
  }

  @override
  Future<void> updateProgram(TrainingProgram program) async {
    updated = program;
  }
}

Finder _continueButton() => find.text('Continue').hitTestable();

void main() {
  testWidgets(
    'CreateProgramPage sélectionne des exercices et enregistre le planning',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 2600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final provider = _FakeProvider();
      await tester.pumpWidget(
        MaterialApp(
          theme: SportEnergyTheme.darkTheme(),
          home: Builder(
            builder: (ctx) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => Navigator.of(ctx).push(
                    MaterialPageRoute<void>(
                      builder: (_) => CreateProgramPage(
                        catalogRepository: _FakeCatalog(),
                        programProvider: provider,
                      ),
                    ),
                  ),
                  child: const Text('open'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      // Étape 1 — détails
      await tester.enterText(
        find.widgetWithText(TextField, 'Nom du programme'),
        'Programme Force',
      );
      await tester.enterText(
        find.widgetWithText(TextField, 'Objectif'),
        'Prise de masse',
      );
      await tester.tap(_continueButton());
      await tester.pumpAndSettle();

      // Étape 2 — sélection d'exercices depuis la bibliothèque
      expect(find.text('Squat'), findsWidgets);
      await tester.tap(find.text('Squat').hitTestable().first);
      await tester.pumpAndSettle();
      expect(find.widgetWithText(Chip, 'Squat'), findsOneWidget);

      await tester.tap(_continueButton());
      await tester.pumpAndSettle();

      // Étape 3 — planning hebdomadaire
      expect(find.text('Lundi'), findsWidgets);
      await tester.tap(find.text('Lundi').hitTestable().first);
      await tester.pumpAndSettle();

      await tester.tap(_continueButton());
      await tester.pumpAndSettle();

      // Le programme est persisté avec les exercices et le planning attendus.
      expect(provider.created, isNotNull);
      expect(provider.created!.name, 'Programme Force');
      expect(provider.created!.goal, 'Prise de masse');
      expect(provider.created!.exerciseIds, contains('ex-1'));
      expect(provider.created!.schedule['Lundi'], contains('ex-1'));
      expect(tester.takeException(), isNull);
    },
  );

  testWidgets(
    'CreateProgramPage affiche une invite quand aucun exercice n\'est choisi',
    (tester) async {
      tester.view.physicalSize = const Size(1200, 2600);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          theme: SportEnergyTheme.darkTheme(),
          home: CreateProgramPage(
            catalogRepository: _FakeCatalog(),
            programProvider: _FakeProvider(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Accès direct à l'étape planning sans sélection : message explicite.
      expect(
        find.text('Sélectionnez d’abord des exercices à l’étape précédente.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    },
  );
}
