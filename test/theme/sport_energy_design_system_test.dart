import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/theme/sport_energy_colors.dart';
import 'package:projetmobile/theme/sport_energy_text_styles.dart';
import 'package:projetmobile/theme/sport_energy_theme.dart';
import 'package:projetmobile/theme/sport_energy_tokens.dart';
import 'package:projetmobile/widgets/common/sport_energy_ui.dart';

void main() {
  test('SportEnergyTheme builds dark M3 theme with SpaceGrotesk & PlusJakartaSans', () {
    final theme = SportEnergyTheme.darkTheme();
    expect(theme.brightness, Brightness.dark);
    expect(theme.scaffoldBackgroundColor, SportEnergyColors.background);
    expect(theme.colorScheme.primary, SportEnergyColors.lime);
    expect(theme.colorScheme.secondary, SportEnergyColors.emerald);
    expect(SportEnergyTextStyles.headline.fontFamily, SportEnergyTextStyles.displayFont);
    expect(SportEnergyTextStyles.body.fontFamily, SportEnergyTextStyles.bodyFont);
    expect(SportEnergyBreakpoints.gridColumnsForWidth(380), 2);
    expect(SportEnergyBreakpoints.gridColumnsForWidth(700), 3);
    expect(SportEnergyBreakpoints.gridColumnsForWidth(1000), 4);
  });

  testWidgets('Phase 2 Design System widgets render cleanly without overflow', (
    WidgetTester tester,
  ) async {
    bool tapped = false;
    await tester.pumpWidget(
      MaterialApp(
        theme: SportEnergyTheme.darkTheme(),
        home: Scaffold(
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(SportEnergySpacing.lg),
            child: Column(
              children: [
                const GlassPanel(
                  child: Text('Panneau verre sombre'),
                ),
                const SizedBox(height: SportEnergySpacing.md),
                GradientActionButton(
                  label: 'Démarrer la séance',
                  icon: Icons.play_arrow_rounded,
                  onPressed: () => tapped = true,
                ),
                const SizedBox(height: SportEnergySpacing.md),
                const SportAvatar(displayName: 'Marc Dubois', radius: 24),
                const SizedBox(height: SportEnergySpacing.md),
                const Interactive3DTiltCard(
                  child: Text('Carte 3D interactive'),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
    expect(find.text('MD'), findsOneWidget);

    await tester.tap(find.text('Démarrer la séance'));
    expect(tapped, isTrue);
  });
}
