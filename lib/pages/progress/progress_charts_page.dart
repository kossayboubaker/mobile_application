import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';

class ProgressChartsPage extends StatelessWidget {
  const ProgressChartsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Graphiques de Progrès'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            color: Colors.orange.withValues(alpha: 0.15),
            child: const Row(
              children: [
                Icon(Icons.info_outline, size: 16, color: Colors.orange),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Données d'exemple — fonctionnalité complète à venir",
                    style: TextStyle(fontSize: 12, color: Colors.orange),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 8),
          _buildChartCard(
            'Poids (kg)',
            Icons.monitor_weight,
            [
              {'date': 'Lun', 'value': 75.0},
              {'date': 'Mar', 'value': 74.5},
              {'date': 'Mer', 'value': 74.2},
              {'date': 'Jeu', 'value': 73.8},
              {'date': 'Ven', 'value': 73.5},
              {'date': 'Sam', 'value': 73.2},
              {'date': 'Dim', 'value': 72.8},
            ],
          ),
          _buildChartCard(
            'Calories Brûlées',
            Icons.local_fire_department,
            [
              {'date': 'Lun', 'value': 450.0},
              {'date': 'Mar', 'value': 520.0},
              {'date': 'Mer', 'value': 380.0},
              {'date': 'Jeu', 'value': 600.0},
              {'date': 'Ven', 'value': 480.0},
              {'date': 'Sam', 'value': 550.0},
              {'date': 'Dim', 'value': 420.0},
            ],
          ),
          _buildChartCard(
            'Distance (km)',
            Icons.directions_run,
            [
              {'date': 'Lun', 'value': 5.2},
              {'date': 'Mar', 'value': 6.8},
              {'date': 'Mer', 'value': 4.5},
              {'date': 'Jeu', 'value': 7.2},
              {'date': 'Ven', 'value': 5.8},
              {'date': 'Sam', 'value': 8.1},
              {'date': 'Dim', 'value': 6.3},
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildChartCard(String title, IconData icon, List<Map<String, dynamic>> data) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: SportEnergyColors.lime),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            // Simulateur de graphique simple
            SizedBox(
              height: 150,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: data.map((point) {
                  double value = point['value'] as double;
                  double maxValue = data.map((e) => e['value'] as double).reduce((a, b) => a > b ? a : b);
                  double height = (value / maxValue) * 100;

                  return Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text(
                        value.toStringAsFixed(1),
                        style: const TextStyle(fontSize: 10),
                      ),
                      const SizedBox(height: 4),
                      Container(
                        width: 20,
                        height: height,
                        decoration: BoxDecoration(
                          color: SportEnergyColors.lime,
                          borderRadius: BorderRadius.circular(4),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        point['date'],
                        style: const TextStyle(fontSize: 10),
                      ),
                    ],
                  );
                }).toList(),
              ),
            ),
          ],
        ),
      ),
    );
  }
}