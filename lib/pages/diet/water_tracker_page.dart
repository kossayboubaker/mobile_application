import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';
import '../../widgets/charts/sport_bi_charts.dart';
import '../../widgets/common/sport_energy_ui.dart';

class WaterTrackerPage extends StatefulWidget {
  const WaterTrackerPage({super.key});

  @override
  State<WaterTrackerPage> createState() => _WaterTrackerPageState();
}

class _WaterTrackerPageState extends State<WaterTrackerPage> {
  int _waterGlasses = 0;
  final int _dailyGoal = 8;

  void _addGlass() {
    setState(() {
      if (_waterGlasses < _dailyGoal) {
        _waterGlasses++;
      }
    });
  }

  void _removeGlass() {
    setState(() {
      if (_waterGlasses > 0) {
        _waterGlasses--;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final double progress = _waterGlasses / _dailyGoal;

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(title: const Text('Suivi d’Hydratation')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(SportEnergySpacing.lg),
        child: Column(
          children: [
            SportEnergyCard(
              elevated: true,
              padding: const EdgeInsets.all(SportEnergySpacing.xl),
              child: Column(
                children: [
                  const StatusBadge(
                    label: 'OBJECTIF QUOTIDIEN',
                    icon: Icons.water_drop_outlined,
                    color: SportEnergyColors.info,
                  ),
                  const SizedBox(height: SportEnergySpacing.lg),
                  BiRadialGauge(
                    progress: progress,
                    valueLabel: '$_waterGlasses/$_dailyGoal',
                    subLabel: 'verres (250 ml)',
                    startColor: SportEnergyColors.info,
                    endColor: SportEnergyColors.lime,
                  ),
                  const SizedBox(height: SportEnergySpacing.lg),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      OutlinedButton(
                        onPressed: _removeGlass,
                        style: OutlinedButton.styleFrom(
                          shape: const CircleBorder(),
                          padding: const EdgeInsets.all(18),
                        ),
                        child: const Icon(Icons.remove_rounded, size: 26),
                      ),
                      const SizedBox(width: 24),
                      ElevatedButton(
                        onPressed: _addGlass,
                        style: ElevatedButton.styleFrom(
                          shape: const CircleBorder(),
                          padding: const EdgeInsets.all(18),
                        ),
                        child: const Icon(Icons.add_rounded, size: 26),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: SportEnergySpacing.lg),
            Row(
              children: [
                Expanded(
                  child: BiKpiSparkCard(
                    label: 'Consommé',
                    value: '${_waterGlasses * 250} ml',
                    icon: Icons.water_drop_rounded,
                    accentColor: SportEnergyColors.info,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: BiKpiSparkCard(
                    label: 'Restant',
                    value: '${(_dailyGoal - _waterGlasses) * 250} ml',
                    icon: Icons.hourglass_bottom_rounded,
                    accentColor: SportEnergyColors.emerald,
                    badgeText: '${(progress * 100).round()}%',
                  ),
                ),
              ],
            ),
            const SizedBox(height: SportEnergySpacing.md),
            const Text(
              'Suivi de session uniquement — aucun historique multi-jours persisté en base locale.',
              style: SportEnergyTextStyles.caption,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
