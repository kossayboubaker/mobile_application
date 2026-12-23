import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/database_helper.dart';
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
  String? _userId;
  String _today = '';

  @override
  void initState() {
    super.initState();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    _userId = auth.user?.idUtilisateur;
    final now = DateTime.now();
    _today =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    _loadFromDB();
  }

  Future<void> _loadFromDB() async {
    if (_userId == null) return;
    final glasses = await DatabaseHelper().getWaterIntake(_userId!, _today);
    if (mounted) {
      setState(() => _waterGlasses = glasses);
    }
  }

  Future<void> _saveDB(int glasses) async {
    if (_userId == null) return;
    await DatabaseHelper().saveWaterIntake(_userId!, glasses, _today);
  }

  void _addGlass() {
    if (_waterGlasses >= _dailyGoal) return;
    final newVal = _waterGlasses + 1;
    setState(() => _waterGlasses = newVal);
    _saveDB(newVal);
  }

  void _removeGlass() {
    if (_waterGlasses <= 0) return;
    final newVal = _waterGlasses - 1;
    setState(() => _waterGlasses = newVal);
    _saveDB(newVal);
  }

  @override
  Widget build(BuildContext context) {
    final double progress = _waterGlasses / _dailyGoal;

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(title: const Text("Suivi d'Hydratation")),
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
            Text(
              _userId == null
                  ? 'Connectez-vous pour sauvegarder votre suivi.'
                  : 'Suivi sauvegardé automatiquement pour le $_today',
              style: SportEnergyTextStyles.caption,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
