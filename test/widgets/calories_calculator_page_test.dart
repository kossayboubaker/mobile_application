import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:projetmobile/pages/ai/calories_calculator_page.dart';
import 'package:projetmobile/routes/app_routes.dart';
import 'package:projetmobile/services/connectivity_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Stub the connectivity_plus method channel so no real platform call is made.
  const channel = MethodChannel('dev.fluttercommunity.plus/connectivity');
  setUp(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      if (call.method == 'check') {
        return ['wifi'];
      }
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('opens the sourced meal analysis flow', (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<ConnectivityService>(
        create: (_) => ConnectivityService(),
        child: MaterialApp(
          home: const CaloriesCalculatorPage(),
          routes: {
            AppRoutes.mealPhotoAnalysis: (_) =>
                const Scaffold(body: Text('Analyse nutritionnelle sourcée')),
          },
        ),
      ),
    );

    await tester.tap(find.text('Ouvrir le calcul sourcé'));
    await tester.pumpAndSettle();

    expect(find.text('Analyse nutritionnelle sourcée'), findsOneWidget);
  });
}
