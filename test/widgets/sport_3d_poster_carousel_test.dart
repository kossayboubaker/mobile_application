import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/widgets/common/sport_3d_poster_carousel.dart';

void main() {
  testWidgets('shows the explicit unavailable state when the backend is unreachable', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: Sport3DPosterCarousel())),
    );
    await tester.pump();
    await tester.pump();

    expect(
      find.text('Les campagnes ne peuvent pas être chargées.'),
      findsOneWidget,
    );
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });
}
