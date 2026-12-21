import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/pages/diet/meal_photo_analysis_page.dart';

void main() {
  testWidgets('keeps the manual meal entry available without a photo', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: MealPhotoAnalysisPage(userId: 'test-user')),
    );

    final continueWithoutPhoto = find.text('Continuer sans photo');
    await tester.drag(find.byType(ListView), const Offset(0, -250));
    await tester.pumpAndSettle();
    await tester.tap(continueWithoutPhoto);
    await tester.pumpAndSettle();

    expect(
      find.text('Ajouter un aliment ou une recette locale'),
      findsOneWidget,
    );
    expect(find.text('Ajouter à la confirmation'), findsOneWidget);
  });
}
