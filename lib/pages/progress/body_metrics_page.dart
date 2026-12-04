import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';

class BodyMetricsPage extends StatefulWidget {
  const BodyMetricsPage({super.key});

  @override
  State<BodyMetricsPage> createState() => _BodyMetricsPageState();
}

class _BodyMetricsPageState extends State<BodyMetricsPage> {
  final Map<String, double> _metrics = {
    'Poids': 72.5,
    'Taille': 175.0,
    'IMC': 23.7,
    'Masse Grasse': 18.2,
    'Masse Musculaire': 45.3,
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Métriques du Corps'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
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
            // Carte de synthèse
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    const Text(
                      'Votre IMC: 23.7',
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: SportEnergyColors.lime,
                      ),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Poids normal',
                      style: TextStyle(
                        fontSize: 16,
                        color: Colors.green,
                      ),
                    ),
                    const SizedBox(height: 16),
                    LinearProgressIndicator(
                      value: 0.65,
                      backgroundColor: SportEnergyColors.surfaceElevated,
                      valueColor: const AlwaysStoppedAnimation<Color>(SportEnergyColors.lime),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Liste des métriques
            Expanded(
              child: ListView(
                children: _metrics.entries.map((entry) {
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      leading: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: SportEnergyColors.lime.withValues(alpha: 0.1),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Icon(
                          _getIconForMetric(entry.key),
                          color: SportEnergyColors.lime,
                        ),
                      ),
                      title: Text(entry.key),
                      subtitle: Text(_getUnitForMetric(entry.key)),
                      trailing: Text(
                        entry.value.toStringAsFixed(1),
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: SportEnergyColors.lime,
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),

            // Bouton d'ajout
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {
                  _showAddMetricDialog(context);
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: SportEnergyColors.lime,
                  foregroundColor: SportEnergyColors.onLime,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Ajouter une Mesure'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  IconData _getIconForMetric(String metric) {
    switch (metric) {
      case 'Poids': return Icons.monitor_weight;
      case 'Taille': return Icons.straighten;
      case 'IMC': return Icons.calculate;
      case 'Masse Grasse': return Icons.pie_chart;
      case 'Masse Musculaire': return Icons.fitness_center;
      default: return Icons.monitor_weight;
    }
  }

  String _getUnitForMetric(String metric) {
    switch (metric) {
      case 'Poids': return 'kg';
      case 'Taille': return 'cm';
      case 'IMC': return 'indice';
      case 'Masse Grasse': return '%';
      case 'Masse Musculaire': return 'kg';
      default: return '';
    }
  }

  void _showAddMetricDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Nouvelle Mesure'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField(
              items: _metrics.keys.map((String value) {
                return DropdownMenuItem(
                  value: value,
                  child: Text(value),
                );
              }).toList(),
              onChanged: (value) {},
              decoration: const InputDecoration(labelText: 'Métrique'),
            ),
            const SizedBox(height: 16),
            TextFormField(
              decoration: const InputDecoration(labelText: 'Valeur'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context),
            style: ElevatedButton.styleFrom(
              backgroundColor: SportEnergyColors.lime,
              foregroundColor: SportEnergyColors.onLime,
            ),
            child: const Text('Enregistrer'),
          ),
        ],
      ),
    );
  }
}