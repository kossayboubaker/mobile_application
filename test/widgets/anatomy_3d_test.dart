import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:projetmobile/pages/athlete/muscle_map_page.dart';
import 'package:projetmobile/theme/sport_energy_theme.dart';
import 'package:projetmobile/widgets/common/sport_anatomy_3d_canvas.dart';

void main() {
  testWidgets('MuscleMapPage 3D interactive canvas supports Face/Dos and muscle selection', (
    WidgetTester tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: SportEnergyTheme.darkTheme(),
        home: const MuscleMapPage(),
      ),
    );

    await tester.pump(const Duration(milliseconds: 500));
    expect(tester.takeException(), isNull);
    expect(find.byType(SportAnatomy3DCanvas), findsOneWidget);
    expect(find.text('VUE ANTÉRIEURE (FACE)'), findsOneWidget);

    await tester.tap(find.text('Dos'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('VUE POSTÉRIEURE (DOS)'), findsOneWidget);

    await tester.ensureVisible(find.text('Dorsaux'));
    await tester.tap(find.text('Dorsaux'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.text('Dorsaux'), findsWidgets);
  });
}
