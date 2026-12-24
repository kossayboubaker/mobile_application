import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:projetmobile/pages/athlete/add_measurement_page.dart';
import 'package:projetmobile/pages/athlete/athlete_dashboard_360_page.dart';
import 'package:projetmobile/pages/athlete/fitness_goals_page.dart';
import 'package:projetmobile/pages/athlete/smart_athlete_profile_page.dart';
import 'package:projetmobile/providers/auth_provider.dart';
import 'package:projetmobile/theme/sport_energy_theme.dart';

void main() {
  testWidgets('SmartAthleteProfilePage affiche le formulaire privé complet hors ligne',
      (tester) async {
    await tester.pumpWidget(
      ChangeNotifierProvider<AuthProvider>(
        create: (_) => AuthProvider(),
        child: MaterialApp(
          theme: SportEnergyTheme.darkTheme(),
          home: const SmartAthleteProfilePage(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Profil Sportif Intelligent'), findsOneWidget);
    expect(
      find.text('Données physiques privées — visibles uniquement par vous.'),
      findsOneWidget,
    );
    expect(find.text('Identité et profil physique'), findsOneWidget);
    expect(find.text('Niveau et expérience sportive'), findsOneWidget);
    expect(find.text('Objectifs personnels'), findsOneWidget);
    expect(find.text('Disponibilité hebdomadaire'), findsOneWidget);
    expect(find.text('Enregistrer mon profil'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Ajout d'une blessure déclarée via le dialogue.
    await tester.scrollUntilVisible(
      find.text('Ajouter une blessure'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.text('Ajouter une blessure'));
    await tester.pumpAndSettle();
    expect(find.text('Déclarer une blessure'), findsOneWidget);
    await tester.enterText(
      find.widgetWithText(TextField, 'Zone (ex. genou, épaule)'),
      'épaule',
    );
    await tester.tap(find.text('Ajouter'));
    await tester.pumpAndSettle();
    expect(find.text('épaule'), findsOneWidget);
  });

  testWidgets('AddMeasurementPage distingue saisie manuelle et estimation caméra',
      (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SportEnergyTheme.darkTheme(),
        home: const AddMeasurementPage(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Nouvelle mesure'), findsOneWidget);
    expect(find.text('Saisie manuelle'), findsOneWidget);
    expect(find.text('Estimation caméra'), findsOneWidget);
    expect(tester.takeException(), isNull);

    await tester.tap(find.text('Estimation caméra'));
    await tester.pumpAndSettle();
    expect(
      find.textContaining('en attente'),
      findsOneWidget,
    );

    // Sans valeur, la validation locale bloque l'envoi.
    await tester.ensureVisible(find.text('Enregistrer les mesures'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Enregistrer les mesures'));
    await tester.pumpAndSettle();
    expect(
      find.text('Renseignez au moins une mesure (poids, taille…).'),
      findsOneWidget,
    );

    await tester.scrollUntilVisible(
      find.text('Historique des mesures'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Historique des mesures'), findsOneWidget);
  });

  testWidgets('FitnessGoalsPage dégrade sans session', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SportEnergyTheme.darkTheme(),
        home: const FitnessGoalsPage(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Mes Objectifs'), findsOneWidget);
    expect(find.text('Serveur non connecté'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('AthleteDashboard360Page dégrade sans session', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SportEnergyTheme.darkTheme(),
        home: const AthleteDashboard360Page(),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('Dashboard Athlète 360°'), findsOneWidget);
    expect(find.text('Serveur non connecté'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}
