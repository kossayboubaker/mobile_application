import 'package:material_ui/material_ui.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/database_helper.dart';
import '../../theme/sport_energy_colors.dart';

class ProgressChartsPage extends StatefulWidget {
  const ProgressChartsPage({super.key});

  @override
  State<ProgressChartsPage> createState() => _ProgressChartsPageState();
}

class _ProgressChartsPageState extends State<ProgressChartsPage> {
  List<Map<String, Object?>> _measurements = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadMeasurements();
  }

  Future<void> _loadMeasurements() async {
    final userId =
        Provider.of<AuthProvider>(context, listen: false).user?.idUtilisateur;
    List<Map<String, Object?>> rows = [];
    if (userId != null) {
      rows = await DatabaseHelper().getBodyMeasurementsForUser(userId);
    }
    if (mounted) {
      setState(() {
        _measurements = rows;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isEmpty = !_loading && _measurements.isEmpty;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Graphiques de Progrès'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (isEmpty)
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
                      'DÉMO — aucune mesure enregistrée. Ajoutez taille/poids depuis votre profil.',
                      style: TextStyle(fontSize: 12, color: Colors.orange),
                    ),
                  ),
                ],
              ),
            ),
          if (isEmpty) const SizedBox(height: 8),
          _buildWeightCard(),
          _buildEmptySourceCard(
            'Calories Brûlées',
            Icons.local_fire_department,
          ),
          _buildEmptySourceCard(
            'Distance (km)',
            Icons.directions_run,
          ),
        ],
      ),
    );
  }

  Widget _buildWeightCard() {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.monitor_weight, color: SportEnergyColors.lime),
                const SizedBox(width: 8),
                const Text(
                  'Poids (kg)',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_measurements.isEmpty)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 24),
                child: Text(
                  'Aucune mesure de poids enregistrée. Ajoutez taille/poids depuis votre profil.',
                  style: TextStyle(
                    fontSize: 13,
                    color: SportEnergyColors.textSecondary,
                  ),
                  textAlign: TextAlign.center,
                ),
              )
            else
              SizedBox(
                height: 180,
                child: LineChart(
                  LineChartData(
                    minX: 0,
                    maxX: (_measurements.length - 1).toDouble(),
                    gridData: FlGridData(
                      show: true,
                      getDrawingHorizontalLine: (value) => FlLine(
                        color: SportEnergyColors.outline.withValues(alpha: 0.4),
                        strokeWidth: 1,
                      ),
                      getDrawingVerticalLine: (value) => FlLine(
                        color: SportEnergyColors.outline.withValues(alpha: 0.4),
                        strokeWidth: 1,
                      ),
                    ),
                    borderData: FlBorderData(
                      show: true,
                      border: Border.all(color: SportEnergyColors.outline),
                    ),
                    titlesData: FlTitlesData(
                      leftTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 36,
                          getTitlesWidget: (value, meta) => Text(
                            value.toStringAsFixed(0),
                            style: const TextStyle(
                              fontSize: 10,
                              color: SportEnergyColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      rightTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      topTitles: const AxisTitles(
                        sideTitles: SideTitles(showTitles: false),
                      ),
                      bottomTitles: AxisTitles(
                        sideTitles: SideTitles(
                          showTitles: true,
                          reservedSize: 28,
                          interval: 1,
                          getTitlesWidget: (value, meta) {
                            final x = value.toInt();
                            if (x < 0 || x >= _measurements.length) {
                              return const SizedBox.shrink();
                            }
                            final recordedAt =
                                _measurements[x]['recordedAt'] as String? ?? '';
                            final date =
                                DateTime.tryParse(recordedAt) ?? DateTime.now();
                            final label = DateFormat('dd/MM').format(date);
                            final show =
                                x == 0 || x == _measurements.length - 1;
                            return SideTitleWidget(
                              axisSide: meta.axisSide,
                              child: Text(
                                show ? label : '',
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: SportEnergyColors.textSecondary,
                                ),
                              ),
                            );
                          },
                        ),
                      ),
                    ),
                    lineBarsData: [
                      LineChartBarData(
                        spots: _measurements
                            .asMap()
                            .entries
                            .map(
                              (entry) => FlSpot(
                                entry.key.toDouble(),
                                (entry.value['weight'] as num).toDouble(),
                              ),
                            )
                            .toList(),
                        isCurved: true,
                        color: SportEnergyColors.lime,
                        barWidth: 2.5,
                        dotData: const FlDotData(show: true),
                        belowBarData: BarAreaData(
                          show: true,
                          color: SportEnergyColors.lime.withValues(alpha: 0.15),
                        ),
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

  Widget _buildEmptySourceCard(String title, IconData icon) {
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
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 24),
              child: Text(
                'Données à venir — aucune source connectée pour le moment.',
                style: TextStyle(
                  fontSize: 13,
                  color: SportEnergyColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
