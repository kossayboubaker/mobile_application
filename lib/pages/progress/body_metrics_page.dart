import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/database_helper.dart';
import '../../theme/sport_energy_colors.dart';
import '../../widgets/common/sport_energy_ui.dart';

class BodyMetricsPage extends StatefulWidget {
  const BodyMetricsPage({super.key});

  @override
  State<BodyMetricsPage> createState() => _BodyMetricsPageState();
}

class _BodyMetricsPageState extends State<BodyMetricsPage> {
  bool _loading = true;
  double? _height;
  double? _weight;
  double? _imc;
  int _measurementCount = 0;

  @override
  void initState() {
    super.initState();
    _loadMetrics();
  }

  Future<void> _loadMetrics() async {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    final user = auth.user;
    final measurements = user != null
        ? await DatabaseHelper().getBodyMeasurementsForUser(user.idUtilisateur)
        : <Map<String, Object?>>[];

    double? height = user?.height;
    double? weight = user?.weight;

    // Latest measurement (list is stored ASC; take the max recordedAt row).
    Map<String, Object?>? latest;
    DateTime? latestDate;
    for (final row in measurements) {
      final date =
          DateTime.tryParse(row['recordedAt'] as String? ?? '') ??
          DateTime(1970);
      if (latestDate == null || date.isAfter(latestDate)) {
        latestDate = date;
        latest = row;
      }
    }

    if (latest != null) {
      height = (latest['height'] as num?)?.toDouble() ?? height;
      weight = (latest['weight'] as num?)?.toDouble() ?? weight;
    }

    double? imc;
    if (height != null && height > 0 && weight != null) {
      final heightInMeters = height / 100;
      imc = weight / (heightInMeters * heightInMeters);
    }

    if (mounted) {
      setState(() {
        _height = height;
        _weight = weight;
        _imc = imc;
        _measurementCount = measurements.length;
        _loading = false;
      });
    }
  }

  bool get _hasRealData => _height != null || _weight != null || _imc != null;

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    final metrics = <String, double?>{
      'Poids': _weight,
      'Taille': _height,
      'IMC': _imc,
      'Masse Grasse': null,
      'Masse Musculaire': null,
    };

    return Scaffold(
      appBar: AppBar(
        title: const Text('Métriques du Corps'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            if (!_hasRealData)
              Container(
                width: double.infinity,
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                color: Colors.orange.withValues(alpha: 0.15),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, size: 16, color: Colors.orange),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'DÉMO — aucune donnée réelle',
                        style: TextStyle(fontSize: 12, color: Colors.orange),
                      ),
                    ),
                  ],
                ),
              ),
            if (!_hasRealData) const SizedBox(height: 8),
            // Carte de synthèse
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Text(
                      _imc != null
                          ? 'Votre IMC: ${_imc!.toStringAsFixed(1)}'
                          : 'Votre IMC: —',
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                        color: SportEnergyColors.lime,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      _imc == null
                          ? 'Aucune donnée'
                          : _imcCategoryLabel(_imc!),
                      style: TextStyle(
                        fontSize: 16,
                        color: _imcCategoryColor(_imc!),
                      ),
                    ),
                    const SizedBox(height: 16),
                    LinearProgressIndicator(
                      value: _imc != null
                          ? ((_imc! - 10) / 30).clamp(0.0, 1.0)
                          : 0,
                      backgroundColor: SportEnergyColors.surfaceElevated,
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        SportEnergyColors.lime,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$_measurementCount mesure(s) enregistrée(s)',
                      style: const TextStyle(
                        fontSize: 12,
                        color: SportEnergyColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 24),

            // Liste des métriques
            Expanded(
              child: ListView(
                children: metrics.entries.map((entry) {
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
                        entry.value != null
                            ? entry.value!.toStringAsFixed(1)
                            : '—',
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
            const SizedBox(height: 12),
            GradientActionButton(
              label: 'Historique & Graphiques Power BI',
              icon: Icons.insights_rounded,
              onPressed: () => Navigator.pushNamed(
                context,
                '/performance/statistiques',
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () => Navigator.pushNamed(
                context,
                AppRoutes.addMeasurement,
              ),
              icon: const Icon(Icons.add_chart, size: 18),
              label: const Text('Suivi des mesures corporelles'),
            ),
            const SizedBox(height: 6),
            TextButton.icon(
              onPressed: () => Navigator.pushNamed(
                context,
                AppRoutes.athleteDashboard360,
              ),
              icon: const Icon(Icons.dashboard_customize_outlined, size: 18),
              label: const Text('Dashboard Athlète 360°'),
            ),
          ],
        ),
      ),
    );
  }

  String _imcCategoryLabel(double imc) {
    if (imc < 18.5) return 'Sous-poids';
    if (imc < 25) return 'Poids normal';
    if (imc < 30) return 'Surpoids';
    return 'Obésité';
  }

  Color _imcCategoryColor(double imc) {
    if (imc < 18.5) return SportEnergyColors.info;
    if (imc < 25) return SportEnergyColors.success;
    if (imc < 30) return SportEnergyColors.warning;
    return SportEnergyColors.error;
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
}
