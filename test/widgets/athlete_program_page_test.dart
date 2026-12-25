import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/pages/athlete/athlete_dashboard_360_page.dart';
import 'package:projetmobile/pages/athlete/athlete_program_page.dart';
import 'package:projetmobile/routes/app_routes.dart';
import 'package:projetmobile/theme/sport_energy_theme.dart';

void main() {
  testWidgets('AthleteProgramPage dégrade proprement sans session',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SportEnergyTheme.darkTheme(),
        home: const AthleteProgramPage(),
      ),
    );
    await tester.pumpAndSettle();

    // Aucune session : l'écran explique le besoin de connexion.
    expect(find.text('Programme d\'entraînement'), findsOneWidget);
    expect(find.text('Serveur non connecté'), findsOneWidget);
    // Les 4 onglets restent visibles pour cadrer le parcours.
    expect(find.text('Aperçu'), findsOneWidget);
    expect(find.text('Programme actif'), findsOneWidget);
    expect(find.text('Historique'), findsOneWidget);
    expect(find.text('Adaptation'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Le dashboard ouvre la page Programme d\'entraînement',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SportEnergyTheme.darkTheme(),
        routes: {
          AppRoutes.athleteProgram: (_) => const AthleteProgramPage(),
        },
        home: const AthleteDashboard360Page(),
      ),
    );
    await tester.pumpAndSettle();

    final entryPoint = find.byTooltip('Programme d\'entraînement');
    expect(entryPoint, findsOneWidget);

    await tester.tap(entryPoint);
    await tester.pumpAndSettle();

    // La page cible est bien atteinte (onglets spécifiques affichés).
    expect(find.text('Programme actif'), findsOneWidget);
    expect(find.text('Adaptation'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
