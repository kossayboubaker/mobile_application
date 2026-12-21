import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:projetmobile/main.dart' show MyApp;
import 'package:projetmobile/providers/auth_provider.dart';
import 'package:projetmobile/services/campaign_poster_repository.dart';

void main() {
  testWidgets('campaign CTAs point to routes registered by the app', (
    tester,
  ) async {
    await tester.pumpWidget(
      ChangeNotifierProvider(
        create: (_) => AuthProvider(),
        child: const MyApp(),
      ),
    );

    final app = tester.widget<MaterialApp>(find.byType(MaterialApp).first);
    final registeredRoutes = app.routes!.keys.toSet();
    for (final route in CampaignPosterRepository.supportedCtaRoutes) {
      expect(registeredRoutes, contains(route));
    }
  });
}
