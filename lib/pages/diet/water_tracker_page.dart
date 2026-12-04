import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';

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
    double progress = _waterGlasses / _dailyGoal;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Suivi d\'Eau'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Indicateur de progression
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 200,
                  height: 200,
                  child: CircularProgressIndicator(
                    value: progress,
                    strokeWidth: 12,
                    backgroundColor: SportEnergyColors.surfaceElevated,
                    valueColor: const AlwaysStoppedAnimation<Color>(SportEnergyColors.lime),
                  ),
                ),
                Column(
                  children: [
                    Text(
                      '$_waterGlasses/$_dailyGoal',
                      style: const TextStyle(
                        fontSize: 32,
                        fontWeight: FontWeight.bold,
                        color: SportEnergyColors.lime,
                      ),
                    ),
                    const Text(
                      'verres',
                      style: TextStyle(
                        fontSize: 16,
                        color: SportEnergyColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 40),

            // Boutons d'action
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: _removeGlass,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SportEnergyColors.surfaceElevated,
                    foregroundColor: Colors.white,
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(20),
                  ),
                  child: const Icon(Icons.remove, size: 30),
                ),
                ElevatedButton(
                  onPressed: _addGlass,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SportEnergyColors.lime,
                    foregroundColor: SportEnergyColors.onLime,
                    shape: const CircleBorder(),
                    padding: const EdgeInsets.all(20),
                  ),
                  child: const Icon(Icons.add, size: 30),
                ),
              ],
            ),

            const SizedBox(height: 40),

            // Statistiques
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'Aujourd\'hui',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildStatItem('${_waterGlasses * 250} ml', 'Consommé'),
                        _buildStatItem('${(_dailyGoal - _waterGlasses) * 250} ml', 'Reste'),
                        _buildStatItem('${(progress * 100).toInt()}%', 'Objectif'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: SportEnergyColors.lime,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: SportEnergyColors.textSecondary,
          ),
        ),
      ],
    );
  }
}