import 'package:material_ui/material_ui.dart';

import '../../models/athlete_analytics.dart';
import '../../routes/app_routes.dart';
import '../../services/athlete_profile_service.dart';
import '../../services/mongo_api_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/charts/sport_analytics_charts.dart';
import '../../widgets/charts/sport_bi_charts.dart';
import '../../widgets/common/sport_energy_ui.dart';

String _fmtNum(double? value, {int decimals = 1}) {
  if (value == null) return '—';
  if (value == value.roundToDouble()) return value.toStringAsFixed(0);
  return value.toStringAsFixed(decimals);
}

String _fmtDate(String? raw) {
  if (raw == null || raw.isEmpty) return '—';
  final parsed = DateTime.tryParse(raw);
  if (parsed == null) return raw;
  return '${parsed.day.toString().padLeft(2, '0')}/'
      '${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
}

String _deltaLabel(AnalyticsKpi? kpi) {
  if (kpi == null || kpi.deltaPercent == null) return 'Pas de période de référence';
  final value = kpi.deltaPercent!;
  final sign = value > 0 ? '+' : '';
  return '$sign${value.toStringAsFixed(1)} % vs période précédente';
}

/// Étape 3 — Fiche détaillée IMC : taille, poids, IMC calculé, catégorie,
/// dernière mesure, historique, graphique d'évolution et limites de l'IMC.
class BmiDetailPage extends StatefulWidget {
  const BmiDetailPage({super.key});

  @override
  State<BmiDetailPage> createState() => _BmiDetailPageState();
}

class _BmiDetailPageState extends State<BmiDetailPage> {
  final _service = const AthleteProfileService();
  bool _loading = true;
  String? _error;
  AthleteAnalytics? _analytics;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final analytics = await _service.getAnalytics(period: '1y');
      if (!mounted) return;
      setState(() {
        _analytics = analytics;
        _loading = false;
      });
    } on MongoApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de charger les données IMC.';
        _loading = false;
      });
    }
  }

  Future<void> _openAddMeasurement() async {
    await Navigator.pushNamed(context, AppRoutes.addMeasurement);
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final latest = _analytics?.bodyLatest ?? const <String, dynamic>{};
    final bmiValue = latest['bmi'] as num?;
    final category = latest['bmiCategory']?.toString();
    final weight = latest['weightKg'] as num?;
    final height = latest['heightCm'] as num?;
    final weightDate = latest['weightDate']?.toString();
    final heightDate = latest['heightDate']?.toString();
    final interp = Map<String, dynamic>.from(latest['bmiInterpretation'] as Map? ?? const {});
    final limits = ((interp['limits'] as List?) ?? const []).map((e) => e.toString()).toList();
    final disclaimer = interp['disclaimer']?.toString() ?? '';
    final history = _analytics?.bmiHistory ?? const <AnalyticsSeriesPoint>[];

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Détail IMC'),
        backgroundColor: SportEnergyColors.background,
        actions: [
          IconButton(
            tooltip: 'Rafraîchir',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const LoadingState(message: 'Chargement de votre IMC…')
          : _error != null
              ? ErrorState(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (bmiValue == null)
                        EmptyState(
                          icon: Icons.monitor_weight_outlined,
                          title: 'IMC non disponible',
                          subtitle:
                              'L’IMC se calcule à partir de votre taille et de votre poids. Ajoutez une mesure pour l’afficher.',
                          actionLabel: 'Ajouter une mesure',
                          onAction: _openAddMeasurement,
                        )
                      else ...[
                        SportEnergyCard(
                          borderColor: SportEnergyColors.lime.withValues(alpha: 0.35),
                          child: Row(
                            children: [
                              BiRadialGauge(
                                progress: (bmiValue / 40).clamp(0.0, 1.0).toDouble(),
                                valueLabel: _fmtNum(bmiValue.toDouble()),
                                subLabel: 'IMC kg/m²',
                                size: 112,
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('IMC calculé', style: SportEnergyTextStyles.label),
                                    const SizedBox(height: 4),
                                    Text(
                                      category ?? 'Non interprété',
                                      style: SportEnergyTextStyles.headline.copyWith(
                                        color: SportEnergyColors.lime,
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      'Calculé à partir de ${_fmtNum(height?.toDouble())} cm et ${_fmtNum(weight?.toDouble())} kg.',
                                      style: SportEnergyTextStyles.bodyMuted,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Expanded(
                              child: _MetricTile(
                                icon: Icons.height,
                                label: 'Taille',
                                value: height == null ? '—' : '${_fmtNum(height.toDouble())} cm',
                                sub: height == null
                                    ? 'Non renseignée'
                                    : heightDate == null
                                        ? 'Dernière valeur connue'
                                        : 'Mise à jour ${_fmtDate(heightDate)}',
                                accent: SportEnergyColors.emerald,
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _MetricTile(
                                icon: Icons.monitor_weight_outlined,
                                label: 'Poids',
                                value: weight == null ? '—' : '${_fmtNum(weight.toDouble())} kg',
                                sub: weightDate == null ? 'Non renseigné' : 'Dernière mesure ${_fmtDate(weightDate)}',
                                accent: SportEnergyColors.info,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 12),
                        BiChartCard(
                          title: 'Évolution de l’IMC',
                          subtitle: 'Historique des mesures sur 12 mois (${history.length} point(s))',
                          height: 200,
                          child: history.isEmpty
                              ? const Center(
                                  child: Text(
                                    'Aucun historique d’IMC enregistré. Ajoutez un poids et une taille pour créer un point.',
                                    style: SportEnergyTextStyles.bodyMuted,
                                    textAlign: TextAlign.center,
                                  ),
                                )
                              : BiAreaTrendChart(
                                  values: history.map((e) => e.value).toList(),
                                  xLabels: history
                                      .map((e) => '${e.dateTime.day}/${e.dateTime.month}')
                                      .toList(),
                                  unitSuffix: 'kg/m²',
                                  lineColor: SportEnergyColors.lime,
                                ),
                        ),
                        const SizedBox(height: 12),
                        BiChartCard(
                          title: 'Historique des mesures IMC',
                          subtitle: history.isEmpty
                              ? 'Aucune mesure'
                              : '${history.length} mesure(s) — l’IMC est estimé à partir du poids et de la taille',
                          child: history.isEmpty
                              ? const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 14),
                                  child: Text(
                                    'L’historique apparaîtra ici après l’enregistrement d’un poids ou d’une taille.',
                                    style: SportEnergyTextStyles.bodyMuted,
                                  ),
                                )
                              : Column(
                                  children: history.reversed.map((point) {
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              _fmtDate(point.date),
                                              style: SportEnergyTextStyles.body,
                                            ),
                                          ),
                                          Text(
                                            '${_fmtNum(point.value)} kg/m²',
                                            style: SportEnergyTextStyles.label,
                                          ),
                                          const SizedBox(width: 8),
                                          StatusBadge(
                                            label: point.isEstimated ? 'Estimé' : 'Mesuré',
                                            color: point.isEstimated
                                                ? SportEnergyColors.warning
                                                : SportEnergyColors.success,
                                          ),
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      SportEnergyCard(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: const [
                                Icon(Icons.info_outline, color: SportEnergyColors.info, size: 20),
                                SizedBox(width: 8),
                                Expanded(
                                  child: Text('Limites de l’IMC', style: SportEnergyTextStyles.sectionTitle),
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            for (final limit in limits)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 6),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('• ', style: SportEnergyTextStyles.bodyMuted),
                                    Expanded(
                                      child: Text(limit, style: SportEnergyTextStyles.bodyMuted),
                                    ),
                                  ],
                                ),
                              ),
                            if (disclaimer.isNotEmpty) ...[
                              const SizedBox(height: 4),
                              Text(
                                disclaimer,
                                style: SportEnergyTextStyles.caption.copyWith(
                                  color: SportEnergyColors.warning,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      PrimaryActionButton(
                        label: 'Ajouter une mesure',
                        icon: Icons.add_chart,
                        onPressed: _openAddMeasurement,
                      ),
                      if (_analytics?.weightSeries.isNotEmpty ?? false) ...[
                        const SizedBox(height: 12),
                        Text(
                          'Dernière mesure de poids : ${_fmtDate(weightDate)}'
                          '${_analytics!.weightChangeCurrent != null ? ' • Variation période : ${_analytics!.weightChangeCurrent! > 0 ? '+' : ''}${_fmtNum(_analytics!.weightChangeCurrent)} kg' : ''}',
                          style: SportEnergyTextStyles.caption,
                          textAlign: TextAlign.center,
                        ),
                      ],
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
    );
  }
}

class _MetricTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final String sub;
  final Color accent;

  const _MetricTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.sub,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    return SportEnergyCard(
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, size: 17, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  label,
                  style: SportEnergyTextStyles.caption,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: SportEnergyTextStyles.cardTitle,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            sub,
            style: SportEnergyTextStyles.caption.copyWith(fontSize: 10.5),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}

/// Étape 3 — Historique des mesures de poids et courbe de progression.
class WeightHistoryPage extends StatefulWidget {
  const WeightHistoryPage({super.key});

  @override
  State<WeightHistoryPage> createState() => _WeightHistoryPageState();
}

class _WeightHistoryPageState extends State<WeightHistoryPage> {
  final _service = const AthleteProfileService();
  bool _loading = true;
  String? _error;
  AthleteAnalytics? _analytics;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final data = await _service.getAnalytics(period: '1y');
      if (!mounted) return;
      setState(() {
        _analytics = data;
        _loading = false;
      });
    } on MongoApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de charger l’historique du poids.';
        _loading = false;
      });
    }
  }

  Future<void> _openAddMeasurement() async {
    await Navigator.pushNamed(context, AppRoutes.addMeasurement);
    if (mounted) _load();
  }

  @override
  Widget build(BuildContext context) {
    final analytics = _analytics;
    final points = analytics?.weightSeries ?? const <AnalyticsSeriesPoint>[];
    final latest = analytics?.bodyLatest ?? const <String, dynamic>{};
    final weight = latest['weightKg'] as num?;
    final weightDate = latest['weightDate']?.toString();

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Suivi du poids'),
        backgroundColor: SportEnergyColors.background,
        actions: [
          IconButton(
            tooltip: 'Rafraîchir',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const LoadingState(message: 'Chargement de l’historique du poids…')
          : _error != null
              ? ErrorState(message: _error!, onRetry: _load)
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      if (points.isEmpty && weight == null)
                        EmptyState(
                          icon: Icons.monitor_weight_outlined,
                          title: 'Aucune mesure de poids',
                          subtitle:
                              'Enregistrez votre première pesée pour suivre votre évolution et votre variation sur chaque période.',
                          actionLabel: 'Ajouter une mesure',
                          onAction: _openAddMeasurement,
                        )
                      else ...[
                        SportEnergyCard(
                          borderColor: SportEnergyColors.lime.withValues(alpha: 0.3),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const Text('Poids actuel', style: SportEnergyTextStyles.label),
                                    const SizedBox(height: 4),
                                    Text(
                                      weight == null ? '—' : '${_fmtNum(weight.toDouble())} kg',
                                      style: SportEnergyTextStyles.metricLarge.copyWith(fontSize: 28),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      weightDate == null
                                          ? 'Dernière mesure non datée'
                                          : 'Dernière mesure : ${_fmtDate(weightDate)}',
                                      style: SportEnergyTextStyles.caption,
                                    ),
                                  ],
                                ),
                              ),
                              if (analytics?.weightChangeCurrent != null)
                                StatusBadge(
                                  label:
                                      '${analytics!.weightChangeCurrent! > 0 ? '+' : ''}${_fmtNum(analytics.weightChangeCurrent)} kg',
                                  color: analytics.weightChangeCurrent! <= 0
                                      ? SportEnergyColors.success
                                      : SportEnergyColors.warning,
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        BiChartCard(
                          title: 'Courbe de progression du poids',
                          subtitle: '${points.length} point(s) sur 12 mois',
                          height: 210,
                          child: points.isEmpty
                              ? const Center(
                                  child: Text(
                                    'Aucune mesure de poids sur les 12 derniers mois.',
                                    style: SportEnergyTextStyles.bodyMuted,
                                    textAlign: TextAlign.center,
                                  ),
                                )
                              : BiAreaTrendChart(
                                  values: points.map((e) => e.value).toList(),
                                  xLabels: points
                                      .map((e) => '${e.dateTime.day}/${e.dateTime.month}')
                                      .toList(),
                                  unitSuffix: 'kg',
                                  lineColor: SportEnergyColors.emerald,
                                ),
                        ),
                        const SizedBox(height: 12),
                        BiChartCard(
                          title: 'Historique des mesures',
                          subtitle: '${points.length} mesure(s) de poids',
                          child: points.isEmpty
                              ? const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 14),
                                  child: Text(
                                    'Les mesures de poids enregistrées apparaîtront ici.',
                                    style: SportEnergyTextStyles.bodyMuted,
                                  ),
                                )
                              : Column(
                                  children: points.reversed.map((point) {
                                    return Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Row(
                                        children: [
                                          Expanded(
                                            child: Text(
                                              _fmtDate(point.date),
                                              style: SportEnergyTextStyles.body,
                                            ),
                                          ),
                                          Text(
                                            '${_fmtNum(point.value)} ${point.unit}',
                                            style: SportEnergyTextStyles.label,
                                          ),
                                          if (point.isEstimated) ...[
                                            const SizedBox(width: 6),
                                            const StatusBadge(
                                              label: 'Estimé',
                                              color: SportEnergyColors.warning,
                                            ),
                                          ],
                                        ],
                                      ),
                                    );
                                  }).toList(),
                                ),
                        ),
                      ],
                      const SizedBox(height: 16),
                      PrimaryActionButton(
                        label: 'Ajouter une mesure',
                        icon: Icons.add,
                        onPressed: _openAddMeasurement,
                      ),
                      const SizedBox(height: 20),
                    ],
                  ),
                ),
    );
  }
}

/// Étape 3 — Régularité : jours d'activité, absences, tendances et comparaison.
class RegularityDetailPage extends StatefulWidget {
  const RegularityDetailPage({super.key, this.period = '3m'});

  final String period;

  @override
  State<RegularityDetailPage> createState() => _RegularityDetailPageState();
}

class _RegularityDetailPageState extends State<RegularityDetailPage> {
  final _service = const AthleteProfileService();
  bool _loading = true;
  String? _error;
  late String _period;
  AthleteAnalytics? _analytics;

  @override
  void initState() {
    super.initState();
    _period = widget.period;
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final data = await _service.getAnalytics(period: _period);
      if (!mounted) return;
      setState(() {
        _analytics = data;
        _loading = false;
      });
    } on MongoApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de charger la régularité.';
        _loading = false;
      });
    }
  }

  void _changePeriod(String period) {
    if (_period == period) return;
    setState(() => _period = period);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final analytics = _analytics;
    final current = analytics?.regularityPercent ?? 0;
    final previous = analytics?.previousRegularityPercent ?? 0;
    final delta = analytics == null ? null : current - previous;

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Régularité'),
        backgroundColor: SportEnergyColors.background,
        actions: [
          IconButton(
            tooltip: 'Rafraîchir',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: const [
                ('30d', '30 jours'),
                ('3m', '3 mois'),
                ('6m', '6 mois'),
                ('1y', '1 an'),
              ].map((entry) {
                final selected = _period == entry.$1;
                return ChoiceChip(
                  label: Text(entry.$2),
                  selected: selected,
                  onSelected: (_) => _changePeriod(entry.$1),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _loading
                ? const LoadingState(message: 'Chargement de la régularité…')
                : _error != null
                    ? ErrorState(message: _error!, onRetry: _load)
                    : analytics == null
                        ? const SizedBox.shrink()
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView(
                              padding: const EdgeInsets.all(16),
                              children: [
                                if (!analytics.activityAvailable)
                                  EmptyState(
                                    icon: Icons.event_busy_outlined,
                                    title: 'Aucune activité sur cette période',
                                    subtitle:
                                        'Les jours actifs, absences et tendances apparaîtront dès qu’une séance sera enregistrée.',
                                    actionLabel: 'Voir mes séances',
                                    onAction: () => Navigator.pushNamed(context, AppRoutes.workouts),
                                  )
                                else ...[
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _MetricTile(
                                          icon: Icons.event_available,
                                          label: 'Jours actifs',
                                          value: '${analytics.activeDays}',
                                          sub: 'sur ${analytics.daysInRange} jours',
                                          accent: SportEnergyColors.lime,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _MetricTile(
                                          icon: Icons.event_busy_outlined,
                                          label: 'Absences',
                                          value: '${analytics.absences}',
                                          sub: 'jours sans séance',
                                          accent: SportEnergyColors.warning,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: _MetricTile(
                                          icon: Icons.local_fire_department_outlined,
                                          label: 'Série en cours',
                                          value: '${analytics.currentStreakDays} j',
                                          sub: 'record ${analytics.longestStreakDays} j',
                                          accent: SportEnergyColors.error,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: _MetricTile(
                                          icon: Icons.percent,
                                          label: 'Régularité',
                                          value: '${current.toStringAsFixed(0)} %',
                                          sub: delta == null
                                              ? 'période précédente : ${previous.toStringAsFixed(0)} %'
                                              : '${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)} pts vs précédent',
                                          accent: SportEnergyColors.info,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  BiChartCard(
                                    title: 'Calendrier d’activité',
                                    subtitle:
                                        'Du ${_fmtDate(analytics.range.from)} au ${_fmtDate(analytics.range.to)} — intensité par jour',
                                    child: _ActivityCalendar(calendar: analytics.calendar),
                                  ),
                                  const SizedBox(height: 12),
                                  BiChartCard(
                                    title: 'Tendance hebdomadaire',
                                    subtitle: 'Jours actifs par semaine (7 jours max)',
                                    height: 190,
                                    child: BiAreaTrendChart(
                                      values: analytics.weeklyActiveDays
                                          .map((e) => e.activeDays.toDouble())
                                          .toList(),
                                      xLabels: analytics.weeklyActiveDays
                                          .map((e) => e.label.isEmpty ? e.weekStart : e.label)
                                          .toList(),
                                      unitSuffix: 'j',
                                      lineColor: SportEnergyColors.emerald,
                                      integerAxis: true,
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  BiChartCard(
                                    title: 'Répartition par jour de la semaine',
                                    subtitle: 'Nombre de séances par jour',
                                    height: 190,
                                    child: BiBarComparisonChart(
                                      items: analytics.weekdayDistribution
                                          .map((e) => BiCategoryValue(
                                                label: e.weekday,
                                                value: e.count.toDouble(),
                                                color: SportEnergyColors.lime,
                                              ))
                                          .toList(),
                                      unitSuffix: 'séances',
                                      emptyMessage: 'Aucune séance répartie par jour.',
                                    ),
                                  ),
                                ],
                                const SizedBox(height: 20),
                              ],
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}

class _ActivityCalendar extends StatelessWidget {
  final List<AnalyticsCalendarDay> calendar;

  const _ActivityCalendar({required this.calendar});

  Color _levelColor(int level) {
    switch (level) {
      case 1:
        return SportEnergyColors.lime.withValues(alpha: 0.30);
      case 2:
        return SportEnergyColors.lime.withValues(alpha: 0.55);
      case 3:
        return SportEnergyColors.lime.withValues(alpha: 0.78);
      case 4:
        return SportEnergyColors.lime;
      default:
        return SportEnergyColors.outline.withValues(alpha: 0.35);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (calendar.isEmpty) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 14),
        child: Text(
          'Aucune journée à afficher sur cette période.',
          style: SportEnergyTextStyles.bodyMuted,
        ),
      );
    }
    // Regroupe par semaine (colonnes de 7 jours, lundi → dimanche)
    final weeks = <List<AnalyticsCalendarDay>>[];
    var currentWeek = <AnalyticsCalendarDay>[];
    for (final day in calendar) {
      if (currentWeek.isNotEmpty && day.weekday == 0 && currentWeek.length >= 7) {
        weeks.add(currentWeek);
        currentWeek = <AnalyticsCalendarDay>[];
      }
      if (currentWeek.isEmpty && weeks.isEmpty && day.weekday != 0) {
        // première semaine partielle : complète avec des cases vides virtuelles
        for (int i = 0; i < day.weekday; i++) {
          currentWeek.add(AnalyticsCalendarDay(
            date: '',
            weekday: i,
            sessions: 0,
            minutes: 0,
            calories: 0,
            level: -1,
          ));
        }
      }
      currentWeek.add(day);
      if (currentWeek.length == 7) {
        weeks.add(currentWeek);
        currentWeek = <AnalyticsCalendarDay>[];
      }
    }
    if (currentWeek.isNotEmpty) {
      final lastWeekday = currentWeek.last.weekday;
      for (int i = lastWeekday + 1; i < 7; i++) {
        currentWeek.add(AnalyticsCalendarDay(
          date: '',
          weekday: i,
          sessions: 0,
          minutes: 0,
          calories: 0,
          level: -1,
        ));
      }
      weeks.add(currentWeek);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: ['L', 'M', 'M', 'J', 'V', 'S', 'D']
              .map((d) => Expanded(
                    child: Center(
                      child: Text(
                        d,
                        style: SportEnergyTextStyles.caption.copyWith(fontSize: 10),
                      ),
                    ),
                  ))
              .toList(),
        ),
        const SizedBox(height: 4),
        for (final week in weeks)
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Row(
              children: week.map((day) {
                if (day.level < 0 || day.date.isEmpty) {
                  return Expanded(child: const AspectRatio(aspectRatio: 1.5, child: SizedBox.shrink()));
                }
                return Expanded(
                  child: Tooltip(
                    message:
                        '${_fmtDate(day.date)} — ${day.sessions} séance(s), ${_fmtNum(day.minutes)} min',
                    triggerMode: TooltipTriggerMode.tap,
                    child: Container(
                      margin: const EdgeInsets.all(2),
                      constraints: const BoxConstraints(minHeight: 16),
                      height: 18,
                      decoration: BoxDecoration(
                        color: _levelColor(day.level),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ),
        const SizedBox(height: 6),
        Row(
          children: [
            Text('Moins', style: SportEnergyTextStyles.caption.copyWith(fontSize: 10)),
            const SizedBox(width: 6),
            for (int level = 0; level <= 4; level++) ...[
              Container(
                width: 12,
                height: 12,
                decoration: BoxDecoration(
                  color: _levelColor(level),
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              const SizedBox(width: 4),
            ],
            const SizedBox(width: 4),
            Text('Plus', style: SportEnergyTextStyles.caption.copyWith(fontSize: 10)),
            const Spacer(),
            Text(
              'Touchez un jour pour le détail',
              style: SportEnergyTextStyles.caption.copyWith(fontSize: 10),
            ),
          ],
        ),
      ],
    );
  }
}

/// Étape 3 — Historique des séances avec analyses comparatives réelles.
class TrainingHistoryPage extends StatefulWidget {
  const TrainingHistoryPage({super.key});

  @override
  State<TrainingHistoryPage> createState() => _TrainingHistoryPageState();
}

class _TrainingHistoryPageState extends State<TrainingHistoryPage> {
  final _service = const AthleteProfileService();
  bool _loading = true;
  String? _error;
  late String _period;
  AthleteAnalytics? _analytics;
  List<Map<String, dynamic>> _items = const [];

  @override
  void initState() {
    super.initState();
    _period = '30d';
    _load();
  }

  Future<void> _load() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    try {
      final results = await Future.wait<dynamic>([
        _service.getAnalytics(period: _period),
        _service.listActivity(limit: 50),
      ]);
      if (!mounted) return;
      setState(() {
        _analytics = results[0] as AthleteAnalytics;
        _items = results[1] as List<Map<String, dynamic>>;
        _loading = false;
      });
    } on MongoApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de charger l’historique des séances.';
        _loading = false;
      });
    }
  }

  void _changePeriod(String period) {
    if (_period == period) return;
    setState(() => _period = period);
    _load();
  }

  @override
  Widget build(BuildContext context) {
    final analytics = _analytics;
    final sessionsKpi = analytics?.kpi('sessions');
    final minutesKpi = analytics?.kpi('minutes');
    final caloriesKpi = analytics?.kpi('calories');

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'Historique des séances',
            style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700),
            maxLines: 1,
          ),
        ),
        backgroundColor: SportEnergyColors.background,
        actions: [
          IconButton(
            tooltip: 'Rafraîchir',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
            child: Wrap(
              spacing: 6,
              runSpacing: 6,
              children: const [
                ('7d', '7 jours'),
                ('30d', '30 jours'),
                ('3m', '3 mois'),
              ].map((entry) {
                return ChoiceChip(
                  label: Text(entry.$2),
                  selected: _period == entry.$1,
                  onSelected: (_) => _changePeriod(entry.$1),
                );
              }).toList(),
            ),
          ),
          Expanded(
            child: _loading
                ? const LoadingState(message: 'Chargement des séances…')
                : _error != null
                    ? ErrorState(message: _error!, onRetry: _load)
                    : analytics == null
                        ? const SizedBox.shrink()
                        : RefreshIndicator(
                            onRefresh: _load,
                            child: ListView(
                              padding: const EdgeInsets.all(16),
                              children: [
                                if (sessionsKpi != null && minutesKpi != null && caloriesKpi != null)
                                  Row(
                                    children: [
                                      Expanded(
                                        child: BiKpiSparkCard(
                                          label: 'Séances',
                                          value: sessionsKpi.formattedValue(),
                                          icon: Icons.fitness_center,
                                          accentColor: SportEnergyColors.lime,
                                          badgeText: _deltaLabel(sessionsKpi).contains('Pas de')
                                              ? null
                                              : _deltaLabel(sessionsKpi),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: BiKpiSparkCard(
                                          label: 'Durée',
                                          value: '${minutesKpi.formattedValue()} min',
                                          icon: Icons.timer_outlined,
                                          accentColor: SportEnergyColors.info,
                                          badgeText: _deltaLabel(minutesKpi).contains('Pas de')
                                              ? null
                                              : _deltaLabel(minutesKpi),
                                        ),
                                      ),
                                    ],
                                  ),
                                const SizedBox(height: 10),
                                if (!analytics.activityAvailable)
                                  EmptyState(
                                    icon: Icons.history,
                                    title: 'Aucune séance sur cette période',
                                    subtitle:
                                        'Terminez une séance ou ajoutez une activité pour alimenter l’historique et les graphiques.',
                                    actionLabel: 'Aller aux programmes',
                                    onAction: () => Navigator.pushNamed(context, AppRoutes.workouts),
                                  )
                                else ...[
                                  BiChartCard(
                                    title: 'Séances par semaine',
                                    subtitle: 'Période courante vs période précédente équivalente',
                                    height: 245,
                                    child: BiGroupedBarChart(
                                      labels: analytics.weekly
                                          .asMap()
                                          .entries
                                          .map((e) => e.value.label.isEmpty
                                              ? e.value.weekStart
                                              : 'S${e.key + 1}')
                                          .toList(),
                                      seriesNames: const ['Période actuelle', 'Période précédente'],
                                      values: [
                                        analytics.weekly
                                            .map((e) => e.sessions.toDouble())
                                            .toList(),
                                        List.generate(
                                          analytics.weekly.length,
                                          (index) => index < analytics.previousWeekly.length
                                              ? analytics.previousWeekly[index].sessions.toDouble()
                                              : 0.0,
                                        ),
                                      ],
                                      unitSuffix: 'séances',
                                      emptyMessage: 'Aucune séance hebdomadaire disponible.',
                                    ),
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Expanded(
                                        child: BiChartCard(
                                          title: 'Répartition par type',
                                          subtitle: 'Nombre de séances',
                                          height: 190,
                                          child: BiDonutBreakdownChart(
                                            centerLabel: 'séances',
                                            slices: analytics.byType
                                                .asMap()
                                                .entries
                                                .map((entry) => BiCategoryValue(
                                                      label: entry.value.label,
                                                      value: entry.value.count.toDouble(),
                                                      color: SportEnergyColors
                                                          .chartSeries[entry.key %
                                                              SportEnergyColors.chartSeries.length],
                                                    ))
                                                .toList(),
                                            emptyMessage: 'Aucun type d’activité enregistré.',
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  if (analytics.byIntensity.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    BiChartCard(
                                      title: 'Intensité des séances',
                                      subtitle: 'Répartition des séances par intensité déclarée',
                                      height: 180,
                                      child: BiStackedBarChart(
                                        labels: const ['Répartition'],
                                        segments: [
                                          analytics.byIntensity
                                              .map((e) => e.count.toDouble())
                                              .toList(),
                                        ],
                                        colors: const [
                                          SportEnergyColors.emerald,
                                          SportEnergyColors.warning,
                                          SportEnergyColors.error,
                                          SportEnergyColors.info,
                                        ],
                                        legendNames: analytics.byIntensity
                                            .map((e) => e.label)
                                            .toList(),
                                      ),
                                    ),
                                  ],
                                  if (analytics.scatter.isNotEmpty) ...[
                                    const SizedBox(height: 12),
                                    BiChartCard(
                                      title: 'Durée × Calories brûlées',
                                      subtitle: 'Corrélation observée sur les séances de la période',
                                      height: 210,
                                      child: BiScatterPlotChart(
                                        points: analytics.scatter
                                            .map((item) => BiScatterPoint(
                                                  x: (item['x'] as num?)?.toDouble() ?? 0,
                                                  y: (item['y'] as num?)?.toDouble() ?? 0,
                                                  label: '${item['label'] ?? ''} — ${item['type'] ?? ''}',
                                                  color: SportEnergyColors.lime,
                                                ))
                                            .toList(),
                                        xUnit: 'min',
                                        yUnit: 'kcal',
                                      ),
                                    ),
                                  ],
                                ],
                                const SizedBox(height: 14),
                                const SectionHeader(title: 'Séances enregistrées'),
                                const SizedBox(height: 8),
                                if (_items.isEmpty)
                                  const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 12),
                                    child: Text(
                                      'Aucune séance dans l’historique.',
                                      style: SportEnergyTextStyles.bodyMuted,
                                    ),
                                  )
                                else
                                  ..._items.map((item) => Padding(
                                        padding: const EdgeInsets.only(bottom: 10),
                                        child: SportEnergyCard(
                                          padding: const EdgeInsets.all(12),
                                          child: Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(8),
                                                decoration: BoxDecoration(
                                                  color: SportEnergyColors.lime.withValues(alpha: 0.12),
                                                  borderRadius: BorderRadius.circular(10),
                                                ),
                                                child: const Icon(
                                                  Icons.fitness_center,
                                                  color: SportEnergyColors.lime,
                                                  size: 18,
                                                ),
                                              ),
                                              const SizedBox(width: 10),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment: CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      analyticsActivityTypeLabel(
                                                          item['activityType']?.toString() ?? 'workout'),
                                                      style: SportEnergyTextStyles.label,
                                                    ),
                                                    const SizedBox(height: 2),
                                                    Text(
                                                      '${_fmtDate(item['performedAt']?.toString())} • ${_fmtNum((item['durationMinutes'] as num?)?.toDouble())} min${item['caloriesBurned'] != null ? ' • ${_fmtNum((item['caloriesBurned'] as num?)?.toDouble())} kcal' : ''}',
                                                      style: SportEnergyTextStyles.caption,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                              StatusBadge(
                                                label: analyticsIntensityLabel(
                                                    item['intensity']?.toString() ?? ''),
                                                color: SportEnergyColors.info,
                                              ),
                                            ],
                                          ),
                                        ),
                                      )),
                                const SizedBox(height: 20),
                              ],
                            ),
                          ),
          ),
        ],
      ),
    );
  }
}
