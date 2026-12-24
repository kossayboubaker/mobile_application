import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/pages/workout/exercice_library_page.dart';

void main() {
  testWidgets('shows the catalogue error state when the backend is unreachable', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: ExerciceLibraryPage()),
    );
    await tester.pump();
    await tester.pump();

    expect(
      find.text('Le catalogue d’exercices ne peut pas être chargé.'),
      findsOneWidget,
    );
    expect(find.text('Réessayer'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
