import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/pages/profile/camera_height_estimate_page.dart';

void main() {
  testWidgets('camera prototype explains consent before accessing the camera', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await tester.pumpWidget(
      const MaterialApp(home: CameraHeightEstimatePage()),
    );

    expect(find.text('Prototype non médical'), findsOneWidget);
    expect(find.textContaining('règle verticale de 100 cm'), findsOneWidget);
    expect(
      find.text('J’accepte l’analyse locale et continuer'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('camera prototype is unavailable outside Android', (
    tester,
  ) async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    addTearDown(() => debugDefaultTargetPlatformOverride = null);

    await tester.pumpWidget(
      const MaterialApp(home: CameraHeightEstimatePage()),
    );

    expect(
      find.text('Ce prototype caméra est disponible uniquement sur Android.'),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });
}
