import 'package:material_ui/material_ui.dart';

import '../../models/athlete_classification.dart';
import '../../models/athlete_measurement.dart';
import '../../models/athlete_profile.dart';
import '../../models/fitness_goal.dart';
import '../../routes/app_routes.dart';
import '../../services/athlete_profile_service.dart';
import '../../services/mongo_api_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/charts/sport_bi_charts.dart';
import '../../widgets/common/sport_energy_ui.dart';

/// Étape 5 Phase 3 — Dashboard athlète 360° : profil, classification, objectifs,
/// mesures et graphiques Power BI (ligne, barres, camembert, radar, aire).
class AthleteDashboard360Page extends StatefulWidget {
  const AthleteDashboard360Page({super.key});

  @override
  State<AthleteDashboard360Page> createState() =>
      _AthleteDashboard360PageState();
}

class _AthleteDashboard360PageState extends State<AthleteDashboard360Page> {
  static const List<MapEntry<String, String>> _ranges = [
    MapEntry('7d', '7 jours'),
    MapEntry('30d', '30 jours'),
    MapEntry('3m', '3 mois'),
    MapEntry('6m', '6 mois'),
    MapEntry('1y', '1 an'),
  ];

  final _service = const AthleteProfileService();

  bool _loading = true;
  bool _loadingRange = false;
  String? _error;
  String _rangeKey = '30d';

  AthleteProfile? _profile;
  AthleteAssessment? _assessment;
  ActivitySummary _summary = ActivitySummary.empty();
  List<FitnessGoal> _goals = [];
  List<AthleteMeasurement> _weightSeries = [];
  List<AthleteMeasurement> _recentMeasurements = [];
  bool _evaluating = false;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<void> _loadAll() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    if (!AthleteProfileService.isAvailable) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final results = await Future.wait<dynamic>([
        _service.getProfile(),
        _service.getCurrentAssessment(),
        _service.listGoals(),
        _service.listMeasurements(limit: 12),
        _service.getActivitySummary(range: _rangeKey),
        _service.measurementSeries(type: 'weight', range: _rangeKey),
      ]);
      if (!mounted) return;
      setState(() {
        _profile = results[0] as AthleteProfile;
        _assessment = results[1] as AthleteAssessment;
        _goals = results[2] as List<FitnessGoal>;
        _recentMeasurements = results[3] as List<AthleteMeasurement>;
        _summary = results[4] as ActivitySummary;
        _weightSeries = results[5] as List<AthleteMeasurement>;
        _loading = false;
      });
    } on MongoApiException catch (error) {
      if (mounted) {
        setState(() {
          _error = error.message;
          _loading = false;
        });
      }
    }
  }

  Future<void> _loadRange(String rangeKey) async {
    setState(() {
      _rangeKey = rangeKey;
      _loadingRange = true;
    });
    try {
      final results = await Future.wait<dynamic>([
        _service.getActivitySummary(range: rangeKey),
        _service.measurementSeries(type: 'weight', range: rangeKey),
      ]);
      if (!mounted) return;
      setState(() {
        _summary = results[0] as ActivitySummary;
        _weightSeries = results[1] as List<AthleteMeasurement>;
        _loadingRange = false;
      });
    } on MongoApiException catch (error) {
      if (!mounted) return;
      setState(() => _loadingRange = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _evaluate() async {
    setState(() => _evaluating = true);
    try {
      final assessment = await _service.evaluateClassification();
      if (!mounted) return;
      setState(() {
        _assessment = assessment;
        _evaluating = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            'Classification mise à jour : ${assessment.levelLabel} '
            '(${assessment.score.toStringAsFixed(1)}/100).',
          ),
        ),
      );
    } on MongoApiException catch (error) {
      if (!mounted) return;
      setState(() => _evaluating = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _open(String route) async {
    await Navigator.pushNamed(context, route);
    if (mounted) await _loadAll();
  }

  static String _shortDate(DateTime? date) {
    if (date == null) return '—';
    return '${date.day.toString().padLeft(2, '0')}/'
        '${date.month.toString().padLeft(2, '0')}';
  }

  static String _fmt(double? value) {
    if (value == null) return '—';
    if (value == value.roundToDouble()) return value.toStringAsFixed(0);
    return value.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Dashboard Athlète 360°'),
        backgroundColor: SportEnergyColors.background,
        actions: [
          IconButton(
            tooltip: 'Rafraîchir',
            onPressed: _loading ? null : _loadAll,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: !AthleteProfileService.isAvailable
          ? const EmptyState(
              icon: Icons.cloud_off,
              title: 'Serveur non connecté',
              subtitle:
                  'Le dashboard 360° nécessite une connexion au serveur Sport Energy.',
            )
          : _loading
              ? const LoadingState(message: 'Chargement du dashboard athlète…')
              : _error != null
                  ? ErrorState(message: _error!, onRetry: _loadAll)
                  : RefreshIndicator(
                      onRefresh: _loadAll,
                      child: ListView(
                        padding: const EdgeInsets.all(16),
                        children: [
                          _buildPhysicalProfileCard(),
                          const SizedBox(height: 14),
                          _buildClassificationCard(),
                          const SizedBox(height: 14),
                          _buildRangeSelector(),
                          const SizedBox(height: 12),
                          _buildKpis(),
                          const SizedBox(height: 14),
                          _buildWeightChart(),
                          const SizedBox(height: 14),
                          _buildWeeklyBarChart(),
                          const SizedBox(height: 14),
                          _buildActivityPieChart(),
                          const SizedBox(height: 14),
                          _buildMonthlyTrendChart(),
                          const SizedBox(height: 14),
                          _buildCalendarCard(),
                          const SizedBox(height: 14),
                          _buildRegularityCard(),
                          const SizedBox(height: 14),
                          _buildMonthlyTable(),
                          const SizedBox(height: 14),
                          _buildGoalsSection(),
                          const SizedBox(height: 14),
                          _buildMeasurementsSection(),
                          const SizedBox(height: 28),
                        ],
                      ),
                    ),
    );
  }

  // ---------- Profil physique ----------

  Widget _buildPhysicalProfileCard() {
    final profile = _profile;
    if (profile == null) return const SizedBox.shrink();
    final age = profile.age;
    return SportEnergyCard(
      padding: const EdgeInsets.all(16),
      borderColor: SportEnergyColors.lime.withValues(alpha: 0.3),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.person_outline, color: SportEnergyColors.lime),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Profil physique',
                  style: SportEnergyTextStyles.sectionTitle,
                ),
              ),
              TextButton.icon(
                onPressed: () => _open(AppRoutes.smartAthleteProfile),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Modifier'),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '${profile.nom} ${profile.prenom}'.trim().isEmpty
                ? 'Athlète'
                : '${profile.nom} ${profile.prenom}'.trim(),
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w700,
              color: SportEnergyColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (age != null)
                StatusBadge(
                  label: '$age ans',
                  color: SportEnergyColors.info,
                ),
              if (profile.gender != null)
                StatusBadge(
                  label: AthleteProfile.genderLabel(profile.gender),
                  color: SportEnergyColors.textSecondary,
                ),
              if (profile.heightCm != null)
                StatusBadge(
                  label: '${_fmt(profile.heightCm)} cm',
                  color: SportEnergyColors.emerald,
                ),
              if (profile.currentWeightKg != null)
                StatusBadge(
                  label: '${_fmt(profile.currentWeightKg)} kg',
                  color: SportEnergyColors.emerald,
                ),
              if (profile.bmi != null)
                StatusBadge(
                  label: 'IMC ${_fmt(profile.bmi)} • ${profile.bmiCategory ?? '—'}',
                  color: SportEnergyColors.lime,
                ),
              StatusBadge(
                label: AthleteProfile.sportLevelLabel(profile.sportLevel),
                color: SportEnergyColors.violet,
              ),
            ],
          ),
          if (profile.sportsPracticed.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              'Sports : ${profile.sportsPracticed.join(', ')}',
              style: SportEnergyTextStyles.bodyMuted,
            ),
          ],
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (profile.profileCompleteness / 100).clamp(0.0, 1.0),
                    minHeight: 8,
                    backgroundColor: SportEnergyColors.surfaceElevated,
                    color: SportEnergyColors.lime,
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Text(
                'Profil ${profile.profileCompleteness} %',
                style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12),
              ),
            ],
          ),
          if (profile.personalGoals.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: profile.personalGoals
                  .map(
                    (goal) => StatusBadge(
                      label: AthleteProfile.goalTypeLabel(goal),
                      color: SportEnergyColors.emerald,
                    ),
                  )
                  .toList(),
            ),
          ],
        ],
      ),
    );
  }

  // ---------- Classification et radar ----------

  Widget _buildClassificationCard() {
    final assessment = _assessment;
    if (assessment == null) return const SizedBox.shrink();
    final profile = _profile;
    final hasCapabilities = (profile?.sportLevel != null) ||
        (profile?.sportsPracticed.isNotEmpty ?? false) ||
        assessment.hasDeclaredCapabilities;
    return SportEnergyCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.military_tech_outlined,
                  color: SportEnergyColors.lime),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Niveau sportif',
                  style: SportEnergyTextStyles.sectionTitle,
                ),
              ),
              TextButton.icon(
                onPressed: _evaluating ? null : _evaluate,
                icon: _evaluating
                    ? const SizedBox(
                        width: 14,
                        height: 14,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.autorenew, size: 16),
                label: const Text('Réévaluer'),
              ),
            ],
          ),
          if (!assessment.persisted)
            const Padding(
              padding: EdgeInsets.only(bottom: 6),
              child: Text(
                'Aperçu non enregistré — lancez une évaluation pour conserver ce niveau.',
                style: SportEnergyTextStyles.bodyMuted,
              ),
            ),
          Row(
            children: [
              BiRadialGauge(
                progress: (assessment.score / 100).clamp(0.0, 1.0),
                valueLabel: assessment.score.toStringAsFixed(0),
                subLabel: 'Score / 100',
                size: 120,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      assessment.levelLabel,
                      style: SportEnergyTextStyles.headline.copyWith(
                        color: SportEnergyColors.lime,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Programme : ${assessment.programTierLabel}',
                      style: SportEnergyTextStyles.bodyMuted,
                    ),
                    if (assessment.weeklySessions > 0) ...[
                      const SizedBox(height: 4),
                      Text(
                        '${assessment.weeklySessions} séances/sem. • '
                        '${assessment.sessionMinutes} min • '
                        '${assessment.intensityLabel}',
                        style: SportEnergyTextStyles.bodyMuted,
                      ),
                    ],
                    if (assessment.previousLevel != null &&
                        assessment.previousLevel != assessment.level) ...[
                      const SizedBox(height: 6),
                      StatusBadge(
                        label:
                            'Évolution : ${AthleteProfile.sportLevelLabel(assessment.previousLevel)} → ${assessment.levelLabel}',
                        color: SportEnergyColors.success,
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (assessment.explanation.isNotEmpty)
            ...assessment.explanation.map(
              (line) => Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• ', style: SportEnergyTextStyles.bodyMuted),
                    Expanded(
                      child: Text(
                        line,
                        style: SportEnergyTextStyles.bodyMuted
                            .copyWith(fontSize: 12.5),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          const SizedBox(height: 8),
          const Text(
            'Capacités sportives (radar)',
            style: SportEnergyTextStyles.label,
          ),
          const SizedBox(height: 6),
          if (hasCapabilities)
            BiRadarProfileChart(
              axes: assessment.dimensionAxisLabels,
              values: assessment.dimensionValues,
            )
          else
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: Text(
                'Capacités non mesurées — déclarez votre niveau et votre expérience sportive dans le profil sportif pour afficher le radar.',
                style: SportEnergyTextStyles.bodyMuted,
              ),
            ),
          const SizedBox(height: 4),
          Text(
            'Moteur déterministe ${assessment.engine} — aucun modèle IA.',
            style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 11),
          ),
        ],
      ),
    );
  }

  // ---------- Filtres ----------

  Widget _buildRangeSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Expanded(
              child: Text(
                'Période analysée',
                style: SportEnergyTextStyles.sectionTitle,
              ),
            ),
            if (_loadingRange)
              const SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: _ranges.map((entry) {
            final selected = _rangeKey == entry.key;
            return ChoiceChip(
              label: Text(entry.value),
              selected: selected,
              showCheckmark: false,
              selectedColor: SportEnergyColors.lime,
              backgroundColor: SportEnergyColors.surface,
              labelStyle: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: selected
                    ? SportEnergyColors.onLime
                    : SportEnergyColors.textSecondary,
              ),
              side: BorderSide(
                color: selected
                    ? SportEnergyColors.lime
                    : SportEnergyColors.outline,
              ),
              onSelected: (_) => _loadRange(entry.key),
            );
          }).toList(),
        ),
      ],
    );
  }

  // ---------- KPIs ----------

  Widget _buildKpis() {
    final totals = _summary.totals;
    final regularity = _summary.regularity;
    final activeGoals = _goals.where((g) => g.isActive).length;
    final achievedGoals = _goals.where((g) => g.isAchieved).length;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: BiKpiSparkCard(
                label: 'Séances',
                value: '${totals.sessionsCount}',
                icon: Icons.fitness_center,
                accentColor: SportEnergyColors.lime,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: BiKpiSparkCard(
                label: 'Minutes actives',
                value: _fmt(totals.totalMinutes),
                icon: Icons.timer_outlined,
                accentColor: SportEnergyColors.emerald,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: BiKpiSparkCard(
                label: 'Régularité',
                value: '${regularity.regularityPercent.toStringAsFixed(0)}%',
                icon: Icons.event_repeat,
                accentColor: SportEnergyColors.info,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: BiKpiSparkCard(
                label: 'Objectifs actifs',
                value: '$activeGoals',
                icon: Icons.flag_outlined,
                accentColor: SportEnergyColors.violet,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: BiKpiSparkCard(
                label: 'Objectifs atteints',
                value: '$achievedGoals',
                icon: Icons.emoji_events_outlined,
                accentColor: SportEnergyColors.success,
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---------- Graphique ligne : poids ----------

  Widget _buildWeightChart() {
    final points = _weightSeries;
    final values = points.map((p) => p.value).toList();
    final labels = points.map((p) => _shortDate(p.measuredAt)).toList();
    String subtitle = 'Évolution du poids sur la période';
    if (values.length >= 2) {
      final delta = values.last - values.first;
      final sign = delta > 0 ? '+' : '';
      subtitle =
          '${_fmt(values.first)} kg → ${_fmt(values.last)} kg ($sign${_fmt(delta)} kg)';
    } else if (values.isEmpty) {
      subtitle = 'Aucune pesée enregistrée sur cette période';
    }
    return BiChartCard(
      title: 'Évolution du poids',
      subtitle: subtitle,
      child: BiAreaTrendChart(
        values: values,
        xLabels: labels,
        lineColor: SportEnergyColors.lime,
        unitSuffix: ' kg',
        emptyMessage: 'Ajoutez des mesures de poids pour voir la courbe.',
      ),
    );
  }

  // ---------- Graphique barres : activité hebdomadaire ----------

  Widget _buildWeeklyBarChart() {
    final weeks = _summary.weekly.length > 8
        ? _summary.weekly.sublist(_summary.weekly.length - 8)
        : _summary.weekly;
    final items = weeks
        .map(
          (week) => BiCategoryValue(
            label: _shortDate(DateTime.tryParse(week.weekStart)),
            value: week.minutes,
            color: SportEnergyColors.emerald,
          ),
        )
        .toList();
    return BiChartCard(
      title: 'Activité hebdomadaire',
      subtitle: 'Minutes d\'activité par semaine (8 dernières semaines)',
      child: BiBarComparisonChart(
        items: items,
        unitSuffix: ' min',
        emptyMessage: 'Aucune activité sur cette période.',
      ),
    );
  }

  // ---------- Graphique camembert : répartition ----------

  Widget _buildActivityPieChart() {
    final buckets = _summary.byType;
    final slices = <BiCategoryValue>[];
    for (var i = 0; i < buckets.length; i++) {
      slices.add(
        BiCategoryValue(
          label: ActivityTypeBucket.typeLabel(buckets[i].type),
          value: buckets[i].count.toDouble(),
          color: SportEnergyColors
              .chartSeries[i % SportEnergyColors.chartSeries.length],
        ),
      );
    }
    return BiChartCard(
      title: 'Répartition des activités',
      subtitle: 'Nombre de séances par type d\'activité',
      child: BiDonutBreakdownChart(
        slices: slices,
        centerLabel: '${_summary.totals.sessionsCount} séances',
        emptyMessage: 'Aucune activité enregistrée sur cette période.',
      ),
    );
  }

  // ---------- Graphique aire : tendance mensuelle ----------

  Widget _buildMonthlyTrendChart() {
    final months = _summary.monthly;
    final values = months.map((m) => m.sessions.toDouble()).toList();
    final labels = months.map((m) {
      final parts = m.month.split('-');
      if (parts.length != 2) return m.month;
      return '${parts[1]}/${parts[0].substring(2)}';
    }).toList();
    return BiChartCard(
      title: 'Tendance de progression',
      subtitle: 'Séances par mois',
      child: BiAreaTrendChart(
        values: values,
        xLabels: labels,
        lineColor: SportEnergyColors.info,
        unitSuffix: ' séances',
        emptyMessage: 'Aucune tendance mensuelle disponible.',
      ),
    );
  }

  // ---------- Calendrier ----------

  Widget _buildCalendarCard() {
    final dates = _summary.calendar
        .map((c) => c.parsedDate)
        .whereType<DateTime>()
        .toList();
    return BiChartCard(
      title: 'Calendrier d\'activité',
      subtitle: 'Jours actifs sur la période',
      child: BiCalendarHeatmap(
        eventDates: dates,
        activeColor: SportEnergyColors.lime,
        emptyMessage: 'Aucune activité datée sur cette période.',
      ),
    );
  }

  // ---------- Régularité ----------

  Widget _buildRegularityCard() {
    final reg = _summary.regularity;
    return SportEnergyCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Indicateurs de régularité',
              style: SportEnergyTextStyles.sectionTitle),
          const SizedBox(height: 12),
          Row(
            children: [
              BiRadialGauge(
                progress: (reg.regularityPercent / 100).clamp(0.0, 1.0),
                valueLabel: '${reg.regularityPercent.toStringAsFixed(0)}%',
                subLabel: 'Semaines actives',
                size: 130,
                startColor: SportEnergyColors.info,
                endColor: SportEnergyColors.lime,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _regularityRow(
                      Icons.local_fire_department_outlined,
                      'Série actuelle',
                      '${reg.currentStreakWeeks} semaine(s)',
                    ),
                    _regularityRow(
                      Icons.event_available_outlined,
                      'Semaines actives',
                      '${reg.activeWeeks} / ${reg.weeksTracked}',
                    ),
                    _regularityRow(
                      Icons.show_chart,
                      'Moyenne hebdomadaire',
                      '${reg.sessionsPerWeekAvg.toStringAsFixed(1)} séance(s)',
                    ),
                    _regularityRow(
                      Icons.calendar_month_outlined,
                      'Jours actifs',
                      '${_summary.totals.activeDays} jour(s)',
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _regularityRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          Icon(icon, size: 16, color: SportEnergyColors.textSecondary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              label,
              style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w700,
              color: SportEnergyColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Statistiques mensuelles ----------

  Widget _buildMonthlyTable() {
    final monthly = _summary.monthly.reversed.take(6).toList();
    return BiDataTableCard(
      title: 'Statistiques mensuelles',
      columns: const ['Mois', 'Séances', 'Minutes', 'Calories'],
      rows: monthly
          .map(
            (m) => [
              m.month,
              '${m.sessions}',
              _fmt(m.minutes),
              _fmt(m.calories),
            ],
          )
          .toList(),
    );
  }

  // ---------- Objectifs ----------

  Widget _buildGoalsSection() {
    final active = _goals.where((g) => g.isActive).toList();
    final achieved = _goals.where((g) => g.isAchieved).toList();
    return SportEnergyCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Objectifs',
                  style: SportEnergyTextStyles.sectionTitle,
                ),
              ),
              TextButton(
                onPressed: () => _open(AppRoutes.fitnessGoals),
                child: const Text('Gérer'),
              ),
            ],
          ),
          if (active.isEmpty && achieved.isEmpty)
            const Text(
              'Aucun objectif défini. Créez un objectif réaliste dans « Mes Objectifs ».',
              style: SportEnergyTextStyles.bodyMuted,
            ),
          ...active.map((goal) => _goalRow(goal)),
          if (achieved.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text('Objectifs atteints', style: SportEnergyTextStyles.label),
            const SizedBox(height: 6),
            ...achieved.map((goal) => _goalRow(goal)),
          ],
        ],
      ),
    );
  }

  Widget _goalRow(FitnessGoal goal) {
    final progress = (goal.progressPercent / 100).clamp(0.0, 1.0);
    final color =
        goal.isAchieved ? SportEnergyColors.success : SportEnergyColors.lime;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  goal.title,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    color: SportEnergyColors.textPrimary,
                  ),
                ),
              ),
              StatusBadge(label: goal.statusLabel, color: color),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${goal.typeLabel} • Cible ${goal.targetDate}'
            '${goal.hasNumericTarget ? ' • ${_fmt(goal.startValue)} → ${_fmt(goal.targetValue)} ${goal.unit}' : ''}',
            style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12),
          ),
          const SizedBox(height: 5),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 6,
              backgroundColor: SportEnergyColors.surfaceElevated,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  // ---------- Historique des mesures ----------

  Widget _buildMeasurementsSection() {
    final rows = _recentMeasurements
        .take(8)
        .map(
          (m) => [
            AthleteMeasurement.typeLabel(m.type),
            '${_fmt(m.value)} ${m.unit}',
            m.measuredDate,
            AthleteMeasurement.validationLabel(m.validationStatus),
          ],
        )
        .toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Historique des mesures',
                style: SportEnergyTextStyles.sectionTitle,
              ),
            ),
            TextButton.icon(
              onPressed: () => _open(AppRoutes.addMeasurement),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Ajouter'),
            ),
          ],
        ),
        const SizedBox(height: 8),
        BiDataTableCard(
          title: 'Dernières mesures corporelles',
          columns: const ['Mesure', 'Valeur', 'Date', 'Statut'],
          rows: rows,
        ),
      ],
    );
  }
}
