import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/database_helper.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';
import '../../widgets/charts/sport_bi_charts.dart';
import '../../widgets/common/sport_energy_ui.dart';

class ProgressChartsPage extends StatefulWidget {
  const ProgressChartsPage({super.key});

  @override
  State<ProgressChartsPage> createState() => _ProgressChartsPageState();
}

class _ProgressChartsPageState extends State<ProgressChartsPage> {
  List<Map<String, Object?>> _measurements = [];
  List<Map<String, Object?>> _rpeSessions = [];
  List<Map<String, Object?>> _painReports = [];
  BiPeriodFilter _period = BiPeriodFilter.days30;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    final userId =
        Provider.of<AuthProvider>(context, listen: false).user?.idUtilisateur;
    if (userId == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    final db = DatabaseHelper();
    final results = await Future.wait([
      db.getBodyMeasurementsForUser(userId),
      db.getRpeSessionsForUser(userId),
      db.getPainReportsForUser(userId),
    ]);

    if (mounted) {
      setState(() {
        _measurements = results[0];
        _rpeSessions = results[1];
        _painReports = results[2];
        _loading = false;
      });
    }
  }

  List<Map<String, Object?>> get _filteredMeasurements => _measurements.where((m) {
        final d = DateTime.tryParse(m['recordedAt'] as String? ?? '');
        return _period.matches(d);
      }).toList();

  List<Map<String, Object?>> get _filteredRpe => _rpeSessions.where((r) {
        final d = DateTime.tryParse(r['recordedAt'] as String? ?? '');
        return _period.matches(d);
      }).toList();

  List<Map<String, Object?>> get _filteredPain => _painReports.where((p) {
        final d = DateTime.tryParse(p['reportedAt'] as String? ?? '');
        return _period.matches(d);
      }).toList();

  @override
  Widget build(BuildContext context) {
    final measurements = _filteredMeasurements;
    final rpeList = _filteredRpe;
    final painList = _filteredPain;

    final weightValues = measurements
        .map((m) => (m['weight'] as num?)?.toDouble() ?? 0.0)
        .toList();
    final imcValues = measurements
        .map((m) => (m['imc'] as num?)?.toDouble() ?? 0.0)
        .toList();
    final dateLabels = measurements.map((m) {
      final d = DateTime.tryParse(m['recordedAt'] as String? ?? '');
      return d != null ? DateFormat('dd/MM').format(d) : '';
    }).toList();

    final latestWeight =
        weightValues.isNotEmpty ? '${weightValues.last.toStringAsFixed(1)} kg' : 'N/A';
    final avgRpe = rpeList.isNotEmpty
        ? (rpeList
                    .map((r) => (r['rpe'] as num?)?.toDouble() ?? 0)
                    .reduce((a, b) => a + b) /
                rpeList.length)
            .toStringAsFixed(1)
        : 'N/A';

    // Pain by body zone breakdown
    final Map<String, double> painByZone = {};
    for (final p in painList) {
      final zone = (p['zone'] as String?)?.trim() ?? 'Autre';
      painByZone[zone] = (painByZone[zone] ?? 0) + 1;
    }
    final painSlices = painByZone.entries.toList().asMap().entries.map((entry) {
      final idx = entry.key;
      final item = entry.value;
      return BiCategoryValue(
        label: item.key,
        value: item.value,
        color: SportEnergyColors.chartSeries[idx % SportEnergyColors.chartSeries.length],
      );
    }).toList();

    // Recent RPE bars (chronological up to 7 sessions)
    final recentRpe = rpeList.take(7).toList().reversed.toList();
    final rpeBars = recentRpe.asMap().entries.map((entry) {
      final d = DateTime.tryParse(entry.value['recordedAt'] as String? ?? '');
      final label = d != null ? DateFormat('dd/MM').format(d) : 'S${entry.key + 1}';
      final val = (entry.value['rpe'] as num?)?.toDouble() ?? 0.0;
      return BiCategoryValue(
        label: label,
        value: val,
        color: val >= 8
            ? SportEnergyColors.error
            : val >= 5
                ? SportEnergyColors.warning
                : SportEnergyColors.lime,
      );
    }).toList();

    final BiTrendDelta? weightDelta = weightValues.length >= 2
        ? BiTrendDelta.fromComparison(
            currentValue: weightValues.last,
            previousValue: weightValues[weightValues.length - 2],
          )
        : null;

    final List<DateTime> activityDates = [
      for (final m in _measurements)
        if (DateTime.tryParse(m['recordedAt'] as String? ?? '') != null)
          DateTime.parse(m['recordedAt'] as String),
      for (final r in _rpeSessions)
        if (DateTime.tryParse(r['recordedAt'] as String? ?? '') != null)
          DateTime.parse(r['recordedAt'] as String),
    ];

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Analytique Power BI'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: SportEnergyColors.lime),
            tooltip: 'Actualiser',
            onPressed: _loadAnalytics,
          ),
        ],
      ),
      body: _loading
          ? const LoadingState(message: 'Chargement de vos métriques...')
          : ListView(
              padding: const EdgeInsets.all(SportEnergySpacing.lg),
              children: [
                BiPeriodFilterBar(
                  title: 'Période',
                  selected: _period,
                  onChanged: (p) => setState(() => _period = p),
                ),
                const SizedBox(height: SportEnergySpacing.lg),
                Row(
                  children: [
                    Expanded(
                      child: BiKpiSparkCard(
                        label: 'Dernier poids',
                        value: latestWeight,
                        icon: Icons.monitor_weight_outlined,
                        accentColor: SportEnergyColors.lime,
                        badgeText: weightDelta != null
                            ? '${weightDelta.percentDelta >= 0 ? '+' : ''}${weightDelta.percentDelta.toStringAsFixed(1)}%'
                            : null,
                        sparkPoints: weightValues,
                      ),
                    ),
                    const SizedBox(width: SportEnergySpacing.md),
                    Expanded(
                      child: BiKpiSparkCard(
                        label: 'RPE moyen',
                        value: avgRpe,
                        icon: Icons.speed_rounded,
                        accentColor: SportEnergyColors.emerald,
                        badgeText: '${rpeList.length} sess.',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SportEnergySpacing.lg),
                BiChartCard(
                  title: 'Évolution du poids (kg)',
                  subtitle: '${measurements.length} mesure(s) sur la période',
                  trailing: StatusBadge(
                    label: latestWeight,
                    color: SportEnergyColors.lime,
                  ),
                  height: 205,
                  child: BiAreaTrendChart(
                    values: weightValues,
                    xLabels: dateLabels,
                    lineColor: SportEnergyColors.lime,
                    unitSuffix: 'kg',
                    emptyMessage:
                        'Aucune mesure enregistrée sur cette période.\nAjoutez taille et poids depuis votre profil.',
                  ),
                ),
                const SizedBox(height: SportEnergySpacing.lg),
                BiChartCard(
                  title: 'Tendance IMC',
                  subtitle: 'Calcul automatique depuis vos mesures',
                  height: 190,
                  child: BiAreaTrendChart(
                    values: imcValues,
                    xLabels: dateLabels,
                    lineColor: SportEnergyColors.emerald,
                    emptyMessage:
                        'Aucune courbe IMC disponible sans mesure enregistrée.',
                  ),
                ),
                const SizedBox(height: SportEnergySpacing.lg),
                BiChartCard(
                  title: 'Charge perçue (RPE 1–10)',
                  subtitle: 'Dernières séances enregistrées',
                  height: 195,
                  child: BiBarComparisonChart(
                    items: rpeBars,
                    unitSuffix: '/10',
                    emptyMessage:
                        'Aucun retour RPE enregistré pour cette période.',
                  ),
                ),
                const SizedBox(height: SportEnergySpacing.lg),
                BiChartCard(
                  title: 'Zones de douleur signalées',
                  subtitle: '${painList.length} signalement(s)',
                  child: BiDonutBreakdownChart(
                    slices: painSlices,
                    centerLabel: 'Alertes',
                    emptyMessage: 'Aucune douleur signalée sur cette période.',
                  ),
                ),
                const SizedBox(height: SportEnergySpacing.lg),
                BiChartCard(
                  title: 'Régularité des 28 derniers jours',
                  subtitle: 'Mesures & retours RPE enregistrés',
                  child: BiCalendarHeatmap(eventDates: activityDates),
                ),
                if (measurements.isNotEmpty) ...[
                  const SizedBox(height: SportEnergySpacing.lg),
                  const SectionHeader(title: 'Historique des mesures'),
                  const SizedBox(height: SportEnergySpacing.sm),
                  ...measurements.reversed.take(10).map((m) {
                    final d = DateTime.tryParse(m['recordedAt'] as String? ?? '');
                    final dateStr = d != null
                        ? DateFormat('dd/MM/yyyy HH:mm').format(d)
                        : 'Date inconnue';
                    final w = (m['weight'] as num?)?.toStringAsFixed(1) ?? '-';
                    final imc = (m['imc'] as num?)?.toStringAsFixed(1) ?? '-';
                    return SportEnergyCard(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      child: Row(
                        children: [
                          const Icon(
                            Icons.history_rounded,
                            size: 18,
                            color: SportEnergyColors.lime,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              dateStr,
                              style: SportEnergyTextStyles.body,
                            ),
                          ),
                          StatusBadge(
                            label: '$w kg · IMC $imc',
                            color: SportEnergyColors.emerald,
                          ),
                        ],
                      ),
                    );
                  }),
                ],
                if (measurements.isEmpty && rpeList.isEmpty && painList.isEmpty) ...[
                  const SizedBox(height: SportEnergySpacing.lg),
                  SportEnergyCard(
                    elevated: true,
                    child: Column(
                      children: [
                        const Text(
                          'Commencez à enregistrer vos données réelles pour alimenter ces graphiques.',
                          style: SportEnergyTextStyles.bodyMuted,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: SportEnergySpacing.md),
                        SecondaryActionButton(
                          label: 'Voir mes métriques corporelles',
                          icon: Icons.monitor_weight_outlined,
                          onPressed: () =>
                              Navigator.pushNamed(context, '/body-metrics'),
                        ),
                      ],
                    ),
                  ),
                ],
                const SizedBox(height: SportEnergySpacing.xl),
              ],
            ),
    );
  }
}
