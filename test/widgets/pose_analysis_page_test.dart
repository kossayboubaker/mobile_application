import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/models/exercise.dart';
import 'package:projetmobile/pages/workout/pose_analysis_page.dart';
import 'package:projetmobile/services/pose_analysis.dart';

void main() {
  final squat = Exercise(
    id: '3',
    name: 'Squat',
    category: 'Jambes',
    description: '',
    imageUrl: '',
    videoUrl: '',
    difficulty: 'Débutant',
    duration: 0,
    instructions: const [],
  );

  testWidgets('explains local camera privacy and offers a no-camera fallback', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await tester.pumpWidget(
      MaterialApp(
        home: PoseAnalysisPage(
          exercise: squat,
          exerciseType: SupportedPoseExercise.squat,
          userId: 'athlete-1',
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('aucune photo ni vidéo'), findsOneWidget);
    expect(find.text('Continuer sans caméra'), findsOneWidget);
    expect(find.textContaining('réservée à Android'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('manual fallback counts repetitions and can be cancelled', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await tester.pumpWidget(
      MaterialApp(
        home: PoseAnalysisPage(
          exercise: squat,
          exerciseType: SupportedPoseExercise.squat,
          userId: 'athlete-2',
        ),
      ),
    );
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Continuer sans caméra'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Continuer sans caméra'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.byTooltip('Ajouter une répétition'));
    await tester.pump();
    await tester.tap(find.byTooltip('Ajouter une répétition'));
    await tester.pump();
    expect(find.text('1'), findsOneWidget);

    await tester.ensureVisible(find.text('Annuler sans sauvegarder'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Annuler sans sauvegarder'));
    await tester.pumpAndSettle();
    expect(find.text('Continuer sans caméra'), findsOneWidget);
  });
}
