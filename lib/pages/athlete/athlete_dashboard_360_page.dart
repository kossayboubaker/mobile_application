import 'dart:io';

import 'package:material_ui/material_ui.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../../models/athlete_analytics.dart';
import '../../models/athlete_classification.dart';
import '../../models/athlete_measurement.dart';
import '../../models/athlete_profile.dart';
import '../../routes/app_routes.dart';
import '../../services/athlete_profile_service.dart';
import '../../services/mongo_api_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/charts/sport_analytics_charts.dart';
import '../../widgets/charts/sport_bi_charts.dart';
import '../../widgets/common/sport_energy_ui.dart';
import 'analytics_drilldown_pages.dart';

/// Dashboard athlète professionnel (Étapes 2 à 6) : moteur analytique réel,
/// 7 sections, cartes cliquables avec drill-down, graphiques variés et
/// comparaison avec la période précédente.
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
    MapEntry('custom', 'Personnalisé'),
  ];

  final _service = const AthleteProfileService();

  bool _loading = true;
  bool _loadingRange = false;
  bool _exporting = false;
  String? _error;
  String _rangeKey = '30d';
  DateTime? _customFrom;
  DateTime? _customTo;

  AthleteProfile? _profile;
  AthleteAssessment? _assessment;
  AthleteAnalytics? _analytics;
  List<AthleteMeasurement> _recentMeasurements = [];
  bool _evaluating = false;

  @override
  void initState() {
    super.initState();
    _loadAll();
  }

  Future<AthleteAnalytics> _fetchAnalytics(String period) {
    final from = period == 'custom' && _customFrom != null ? _dateIso(_customFrom!) : null;
    final to = period == 'custom' && _customTo != null ? _dateIso(_customTo!) : null;
    return _service.getAnalytics(period: period, from: from, to: to);
  }

  static String _dateIso(DateTime date) =>
      '${date.year.toString().padLeft(4, '0')}-'
      '${date.month.toString().padLeft(2, '0')}-'
      '${date.day.toString().padLeft(2, '0')}';

  Future<void> _loadAll({bool silent = false}) async {
    if (!silent) {
      setState(() {
        _loading = true;
        _error = null;
      });
    }
    if (!AthleteProfileService.isAvailable) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final results = await Future.wait<dynamic>([
        _service.getProfile(),
        _service.getCurrentAssessment(),
        _service.listMeasurements(limit: 12),
        _fetchAnalytics(_rangeKey),
      ]);
      if (!mounted) return;
      setState(() {
        _profile = results[0] as AthleteProfile;
        _assessment = results[1] as AthleteAssessment;
        _recentMeasurements = results[2] as List<AthleteMeasurement>;
        _analytics = results[3] as AthleteAnalytics;
        _loading = false;
        _error = null;
      });
    } on MongoApiException catch (error) {
      if (!mounted) return;
      if (silent && _analytics != null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error.message)),
        );
        return;
      }
      setState(() {
        _error = error.message;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      if (silent && _analytics != null) return;
      setState(() {
        _error = 'Impossible de charger le dashboard analytique.';
        _loading = false;
      });
    }
  }

  Future<void> _loadRange(String rangeKey) async {
    setState(() {
      _rangeKey = rangeKey;
      _loadingRange = true;
    });
    try {
      final analytics = await _fetchAnalytics(rangeKey);
      if (!mounted) return;
      setState(() {
        _analytics = analytics;
        _loadingRange = false;
      });
    } on MongoApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loadingRange = false;
        if (_rangeKey == 'custom') _rangeKey = '30d';
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    }
  }

  Future<void> _pickCustomRange() async {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final initialFrom = _customFrom ?? today.subtract(const Duration(days: 29));
    final initialTo = _customTo ?? today;
    final picked = await showDateRangePicker(
      context: context,
      firstDate: today.subtract(const Duration(days: 729)),
      lastDate: today,
      initialDateRange: DateTimeRange(
        start: initialFrom.isAfter(today) ? today : initialFrom,
        end: initialTo.isAfter(today) ? today : initialTo,
      ),
      helpText: 'Période personnalisée',
      saveText: 'Appliquer',
    );
    if (picked == null) return;
    setState(() {
      _customFrom = picked.start;
      _customTo = picked.end;
    });
    await _loadRange('custom');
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
    if (mounted) await _loadAll(silent: true);
  }

  Future<void> _openPage(Widget page) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => page));
    if (mounted) await _loadAll(silent: true);
  }

  Future<void> _exportCsv() async {
    if (_exporting) return;
    setState(() => _exporting = true);
    try {
      final bytes = await _service.exportAnalyticsCsv(
        period: _rangeKey,
        from: _rangeKey == 'custom' && _customFrom != null ? _dateIso(_customFrom!) : null,
        to: _rangeKey == 'custom' && _customTo != null ? _dateIso(_customTo!) : null,
      );
      final dir = await getTemporaryDirectory();
      final range = _analytics?.range;
      final name = 'sport-energy-analytics-${range?.from ?? 'export'}-${range?.to ?? ''}.csv';
      final file = File('${dir.path}${Platform.pathSeparator}$name');
      await file.writeAsBytes(bytes, flush: true);
      await SharePlus.instance.share(
        ShareParams(
          files: [XFile(file.path, mimeType: 'text/csv')],
          text: 'Export analytique Sport Energy (${range?.label ?? _rangeKey})',
        ),
      );
      if (mounted) {
        setState(() => _exporting = false);
      }
    } on MongoApiException catch (error) {
      if (!mounted) return;
      setState(() => _exporting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(error.message)),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _exporting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Export CSV impossible sur cet appareil.')),
      );
    }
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

  static String _fmtDateString(String? raw) {
    if (raw == null || raw.isEmpty) return '—';
    final parsed = DateTime.tryParse(raw);
    if (parsed == null) return raw;
    return '${parsed.day.toString().padLeft(2, '0')}/'
        '${parsed.month.toString().padLeft(2, '0')}/${parsed.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            'Dashboard Athlète 360°',
            style: TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
            maxLines: 1,
          ),
        ),
        backgroundColor: SportEnergyColors.background,
        actions: [
          IconButton(
            tooltip: 'Programme d\'entraînement',
            onPressed: () => _open(AppRoutes.athleteProgram),
            icon: const Icon(Icons.assignment_outlined),
          ),
          IconButton(
            tooltip: 'Exporter en CSV',
            onPressed: _loading || _exporting ? null : _exportCsv,
            icon: _exporting
                ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.download_outlined),
          ),
          IconButton(
            tooltip: 'Rafraîchir',
            onPressed: _loading ? null : () => _loadAll(),
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: !AthleteProfileService.isAvailable
          ? const EmptyState(
              icon: Icons.cloud_off,
              title: 'Serveur non connecté',
              subtitle:
                  'Le dashboard analytique nécessite une connexion au serveur Sport Energy.',
            )
          : _loading
              ? const LoadingState(message: 'Chargement du dashboard athlète…')
              : _error != null
                  ? ErrorState(message: _error!, onRetry: () => _loadAll())
                  : RefreshIndicator(
                      onRefresh: () => _loadAll(),
                      child: ListView(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                        children: [
                          _buildOverviewHeader(),
                          const SizedBox(height: 14),
                          _buildComparisonBanner(),
                          const SizedBox(height: 12),
                          _buildKpiGrid(),
                          const SizedBox(height: 14),
                          _buildQuickCards(),
                          const SizedBox(height: 22),
                          _sectionTitle('Composition corporelle', Icons.monitor_weight_outlined),
                          const SizedBox(height: 10),
                          _buildBodyComposition(),
                          const SizedBox(height: 22),
                          _sectionTitle('Performance d’entraînement', Icons.bolt_outlined),
                          const SizedBox(height: 10),
                          _buildTrainingPerformance(),
                          const SizedBox(height: 22),
                          _sectionTitle('Activité & régularité', Icons.event_repeat),
                          const SizedBox(height: 10),
                          _buildActivityConsistency(),
                          const SizedBox(height: 22),
                          _sectionTitle('Objectifs & progression', Icons.flag_outlined),
                          const SizedBox(height: 10),
                          _buildGoalsProgress(),
                          const SizedBox(height: 22),
                          _sectionTitle('Répartition des entraînements', Icons.pie_chart_outline),
                          const SizedBox(height: 10),
                          _buildTrainingDistribution(),
                          const SizedBox(height: 22),
                          _sectionTitle('Récupération & bien-être', Icons.spa_outlined),
                          const SizedBox(height: 10),
                          _buildRecoveryWellness(),
                          const SizedBox(height: 22),
                          _sectionTitle('Mesures corporelles récentes', Icons.straighten),
                          const SizedBox(height: 10),
                          _buildMeasurementsSection(),
                        ],
                      ),
                    ),
    );
  }

  Widget _sectionTitle(String title, IconData icon) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: SportEnergyColors.lime.withValues(alpha: 0.12),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: SportEnergyColors.lime),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            style: SportEnergyTextStyles.sectionTitle,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  // ---------- 1. Vue d'ensemble ----------

  Widget _buildOverviewHeader() {
    final profile = _profile;
    final assessment = _assessment;
    if (profile == null) return const SizedBox.shrink();
    final age = profile.age;
    return SportEnergyCard(
      borderColor: SportEnergyColors.lime.withValues(alpha: 0.3),
      padding: const EdgeInsets.all(16),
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
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              TextButton.icon(
                onPressed: () => _open(AppRoutes.smartAthleteProfile),
                icon: const Icon(Icons.edit_outlined, size: 16),
                label: const Text('Modifier'),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            '${profile.nom} ${profile.prenom}'.trim().isEmpty
                ? 'Athlète'
                : '${profile.nom} ${profile.prenom}'.trim(),
            style: const TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.w700,
              color: SportEnergyColors.textPrimary,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              if (age != null)
                StatusBadge(label: '$age ans', color: SportEnergyColors.info),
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
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: (profile.profileCompleteness / 100).clamp(0.0, 1.0).toDouble(),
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
          if (assessment != null) ...[
            const Divider(height: 26, color: SportEnergyColors.outline),
            Row(
              children: [
                BiRadialGauge(
                  progress: (assessment.score / 100).clamp(0.0, 1.0).toDouble(),
                  valueLabel: assessment.score.toStringAsFixed(0),
                  subLabel: '/ 100',
                  size: 96,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        assessment.levelLabel,
                        style: SportEnergyTextStyles.cardTitle.copyWith(
                          color: SportEnergyColors.lime,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Programme : ${assessment.programTierLabel}'
                        '${assessment.weeklySessions > 0 ? ' • ${assessment.weeklySessions} séances/sem.' : ''}',
                        style: SportEnergyTextStyles.caption,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (!assessment.persisted)
                        Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(
                            'Aperçu non enregistré',
                            style: SportEnergyTextStyles.caption.copyWith(
                              color: SportEnergyColors.warning,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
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
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildComparisonBanner() {
    final analytics = _analytics;
    if (analytics == null) return const SizedBox.shrink();
    final range = analytics.range;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Période : ${range.label}',
                style: SportEnergyTextStyles.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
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
        const SizedBox(height: 2),
        Text(
          'Du ${_fmtDateString(range.from)} au ${_fmtDateString(range.to)} • comparé au ${_fmtDateString(range.previousFrom)} – ${_fmtDateString(range.previousTo)}',
          style: SportEnergyTextStyles.caption,
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: _ranges.map((entry) {
              final selected = _rangeKey == entry.key;
              return Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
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
                  onSelected: (_) {
                    if (entry.key == 'custom') {
                      _pickCustomRange();
                    } else {
                      _loadRange(entry.key);
                    }
                  },
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _buildKpiGrid() {
    final analytics = _analytics;
    if (analytics == null) return const SizedBox.shrink();
    final sessions = analytics.kpi('sessions');
    final minutes = analytics.kpi('minutes');
    final calories = analytics.kpi('calories');
    final activeDays = analytics.kpi('activeDays');

    Widget card(AnalyticsKpi? kpi, IconData icon, Color color, VoidCallback onTap,
        {String Function(AnalyticsKpi)? valueBuilder}) {
      if (kpi == null) return const SizedBox.shrink();
      final value = valueBuilder != null ? valueBuilder(kpi) : kpi.formattedValue();
      String? badge;
      if (kpi.deltaPercent != null) {
        final pct = kpi.deltaPercent!;
        badge = '${pct > 0 ? '+' : ''}${pct.toStringAsFixed(0)}%';
      } else if (kpi.value != null &&
          kpi.value! > 0 &&
          (kpi.previous == null || kpi.previous == 0)) {
        badge = 'Nouveau';
      }
      return BiKpiSparkCard(
        label: kpi.label,
        value: value,
        icon: icon,
        accentColor: color,
        badgeText: badge,
        onTap: onTap,
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: card(sessions, Icons.fitness_center, SportEnergyColors.lime,
                  () => _openPage(const TrainingHistoryPage())),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: card(
                minutes,
                Icons.timer_outlined,
                SportEnergyColors.emerald,
                () => _openPage(const TrainingHistoryPage()),
                valueBuilder: (k) => '${k.formattedValue()} min',
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: card(
                calories,
                Icons.local_fire_department_outlined,
                SportEnergyColors.warning,
                () => _openPage(const TrainingHistoryPage()),
                valueBuilder: (k) => '${k.formattedValue()} kcal',
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: card(
                activeDays,
                Icons.event_available_outlined,
                SportEnergyColors.info,
                () => _openPage(const RegularityDetailPage()),
                valueBuilder: (k) => '${k.formattedValue()} / ${analytics.range.days} j',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuickCards() {
    final analytics = _analytics;
    if (analytics == null) return const SizedBox.shrink();
    final latest = analytics.bodyLatest;
    final bmi = (latest['bmi'] as num?)?.toDouble();
    final bmiCategory = latest['bmiCategory']?.toString();
    final weight = (latest['weightKg'] as num?)?.toDouble();
    final weightDate = latest['weightDate']?.toString();
    final goalCounts = analytics.goalCounts;

    Widget tile({
      required IconData icon,
      required String label,
      required String value,
      required String subtitle,
      required Color color,
      required VoidCallback onTap,
    }) {
      return SportEnergyCard(
        onTap: onTap,
        padding: const EdgeInsets.all(13),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(6),
                  decoration: BoxDecoration(
                    color: color.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(icon, size: 16, color: color),
                ),
                const Spacer(),
                const Icon(Icons.chevron_right, size: 18, color: SportEnergyColors.textSecondary),
              ],
            ),
            const SizedBox(height: 8),
            Text(label, style: SportEnergyTextStyles.caption, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(value, style: SportEnergyTextStyles.cardTitle, maxLines: 1, overflow: TextOverflow.ellipsis),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: SportEnergyTextStyles.caption.copyWith(fontSize: 10.5),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
          ],
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: tile(
                icon: Icons.calculate_outlined,
                label: 'IMC',
                value: bmi == null ? 'Non disponible' : _fmt(bmi),
                subtitle: bmi == null
                    ? 'Ajouter taille et poids'
                    : '${bmiCategory ?? 'Non interprété'} • voir le détail',
                color: SportEnergyColors.lime,
                onTap: () => _openPage(const BmiDetailPage()),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: tile(
                icon: Icons.monitor_weight_outlined,
                label: 'Poids',
                value: weight == null ? 'Non disponible' : '${_fmt(weight)} kg',
                subtitle: weight == null
                    ? 'Aucune pesée enregistrée'
                    : 'Dernière mesure ${_fmtDateString(weightDate)}',
                color: SportEnergyColors.emerald,
                onTap: () => _openPage(const WeightHistoryPage()),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: tile(
                icon: Icons.flag_outlined,
                label: 'Objectifs',
                value: '${goalCounts['active'] ?? 0} actif(s)',
                subtitle: '${goalCounts['achieved'] ?? 0} atteint(s) • ${goalCounts['cancelled'] ?? 0} abandonné(s)',
                color: SportEnergyColors.violet,
                onTap: () => _open(AppRoutes.fitnessGoals),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: tile(
                icon: Icons.event_repeat,
                label: 'Régularité',
                value: '${analytics.regularityPercent.toStringAsFixed(0)} %',
                subtitle: '${analytics.activeDays} jour(s) actif(s) • ${analytics.absences} absence(s)',
                color: SportEnergyColors.info,
                onTap: () => _openPage(const RegularityDetailPage()),
              ),
            ),
          ],
        ),
      ],
    );
  }

  // ---------- 2. Composition corporelle ----------

  Widget _buildBodyComposition() {
    final analytics = _analytics;
    if (analytics == null) return const SizedBox.shrink();
    final weightPoints = analytics.weightSeries;
    final latest = analytics.bodyLatest;
    final weight = (latest['weightKg'] as num?)?.toDouble();
    final height = (latest['heightCm'] as num?)?.toDouble();
    final bmi = (latest['bmi'] as num?)?.toDouble();
    final waist = (latest['waistCm'] as num?)?.toDouble();
    final bodyFat = (latest['bodyFatPercent'] as num?)?.toDouble();
    final muscle = (latest['muscleMassKg'] as num?)?.toDouble();
    final bmiHistory = analytics.bmiHistory;

    String weightSubtitle;
    if (weightPoints.length >= 2) {
      final delta = weightPoints.last.value - weightPoints.first.value;
      weightSubtitle =
          '${_fmt(weightPoints.first.value)} kg → ${_fmt(weightPoints.last.value)} kg (${delta > 0 ? '+' : ''}${_fmt(delta)} kg)';
    } else if (weightPoints.length == 1) {
      weightSubtitle = '1 mesure sur la période';
    } else {
      weightSubtitle = 'Aucune pesée sur cette période';
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _MiniMetric(
                label: 'Poids',
                value: weight == null ? '—' : '${_fmt(weight)} kg',
                sub: analytics.weightChangeCurrent == null
                    ? 'Variation indisponible'
                    : 'Variation ${analytics.weightChangeCurrent! > 0 ? '+' : ''}${_fmt(analytics.weightChangeCurrent)} kg',
                color: SportEnergyColors.emerald,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MiniMetric(
                label: 'IMC',
                value: bmi == null ? '—' : _fmt(bmi),
                sub: weight == null || height == null
                    ? 'Taille ou poids manquant'
                    : 'Taille ${_fmt(height)} cm',
                color: SportEnergyColors.lime,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: _MiniMetric(
                label: 'Tour de taille',
                value: waist == null ? '—' : '${_fmt(waist)} cm',
                sub: waist == null ? 'Non renseigné' : 'Dernière mesure',
                color: SportEnergyColors.info,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MiniMetric(
                label: 'Masse grasse',
                value: bodyFat == null ? '—' : '${_fmt(bodyFat)} %',
                sub: muscle == null ? 'Masse musculaire : —' : 'Masse musculaire ${_fmt(muscle)} kg',
                color: SportEnergyColors.warning,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        BiChartCard(
          title: 'Évolution du poids',
          subtitle: weightSubtitle,
          trailing: TextButton(
            onPressed: () => _openPage(const WeightHistoryPage()),
            child: const Text('Détail'),
          ),
          height: 200,
          child: weightPoints.isEmpty
              ? Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Text(
                        'Aucune mesure de poids sur cette période.',
                        style: SportEnergyTextStyles.bodyMuted,
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      SecondaryActionButton(
                        label: 'Ajouter une mesure',
                        icon: Icons.add,
                        onPressed: () => _open(AppRoutes.addMeasurement),
                      ),
                    ],
                  ),
                )
              : BiAreaTrendChart(
                  values: weightPoints.map((p) => p.value).toList(),
                  xLabels: weightPoints
                      .map((p) => _shortDate(DateTime.tryParse(p.date)))
                      .toList(),
                  lineColor: SportEnergyColors.lime,
                  unitSuffix: ' kg',
                ),
        ),
        if (bmiHistory.isNotEmpty) ...[
          const SizedBox(height: 12),
          BiChartCard(
            title: 'Évolution de l’IMC',
            subtitle: '${bmiHistory.length} mesure(s) sur 12 mois',
            trailing: TextButton(
              onPressed: () => _openPage(const BmiDetailPage()),
              child: const Text('Détail'),
            ),
            height: 180,
            child: BiAreaTrendChart(
              values: bmiHistory.map((p) => p.value).toList(),
              xLabels: bmiHistory
                  .map((p) => _shortDate(DateTime.tryParse(p.date)))
                  .toList(),
              lineColor: SportEnergyColors.emerald,
              unitSuffix: ' kg/m²',
            ),
          ),
        ],
      ],
    );
  }

  // ---------- 3. Performance d'entraînement ----------

  Widget _buildTrainingPerformance() {
    final analytics = _analytics;
    if (analytics == null) return const SizedBox.shrink();
    final summaries = analytics.kpi('sessions');
    final avgDuration = analytics.totals['sessions'] != null &&
            (analytics.totals['sessions'] as num) > 0
        ? (analytics.totals['totalMinutes'] as num).toDouble() /
            (analytics.totals['sessions'] as num).toDouble()
        : null;

    final weeklyLabels = analytics.weekly.asMap().entries
        .map((e) => e.value.label.isEmpty ? e.value.weekStart : e.value.label)
        .toList();
    final weeklyCurrent = analytics.weekly.map((e) => e.minutes).toList();
    final weeklyPrevious = List<double>.generate(
      analytics.weekly.length,
      (index) => index < analytics.previousWeekly.length
          ? analytics.previousWeekly[index].minutes
          : 0.0,
    );
    final currentTotal = weeklyCurrent.fold<double>(0, (a, b) => a + b);
    final previousTotal = weeklyPrevious.fold<double>(0, (a, b) => a + b);
    final deltaPct = previousTotal > 0
        ? ((currentTotal - previousTotal) / previousTotal * 100)
        : null;

    final List<({String label, int sessions})> monthly =
        _monthlyFromCalendar(analytics.calendar);
    final isNewVolume = previousTotal == 0 && currentTotal > 0;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _MiniMetric(
                label: 'Durée moy./séance',
                value: avgDuration == null ? '—' : '${_fmt(avgDuration)} min',
                sub: '${summaries?.formattedValue() ?? '0'} séance(s) sur la période',
                color: SportEnergyColors.info,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MiniMetric(
                label: 'Évolution du volume',
                value: deltaPct == null
                    ? (isNewVolume ? 'Nouveau' : '—')
                    : '${deltaPct > 0 ? '+' : ''}${_fmt(deltaPct)} %',
                sub: isNewVolume
                    ? 'Aucun volume sur la période précédente'
                    : 'Minutes vs période précédente',
                color: isNewVolume || (deltaPct != null && deltaPct >= 0)
                    ? SportEnergyColors.success
                    : SportEnergyColors.warning,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        BiChartCard(
          title: 'Volume hebdomadaire',
          subtitle: 'Minutes / semaine vs précédente',
          trailing: TextButton(
            onPressed: () => _openPage(const TrainingHistoryPage()),
            child: const Text('Séances'),
          ),
          height: 245,
          child: BiGroupedBarChart(
            labels: weeklyLabels,
            seriesNames: const ['Période actuelle', 'Période précédente'],
            values: [weeklyCurrent, weeklyPrevious],
            unitSuffix: 'min',
            emptyMessage: 'Aucune activité hebdomadaire sur cette période.',
          ),
        ),
        if (monthly.isNotEmpty) ...[
          const SizedBox(height: 12),
          BiChartCard(
            title: 'Tendance mensuelle',
            subtitle: 'Séances par mois (données réelles du calendrier)',
            height: 180,
            child: BiAreaTrendChart(
              values: monthly.map((m) => m.sessions.toDouble()).toList(),
              xLabels: monthly.map((m) => m.label).toList(),
              lineColor: SportEnergyColors.info,
              unitSuffix: ' séances',
              integerAxis: true,
              emptyMessage: 'Aucune tendance mensuelle disponible.',
            ),
          ),
        ],
        if (analytics.scatter.isNotEmpty) ...[
          const SizedBox(height: 12),
          BiChartCard(
            title: 'Durée × Calories',
            subtitle: 'Une séance = un point réel de la période',
            height: 200,
            child: BiScatterPlotChart(
              points: analytics.scatter
                  .map((item) => BiScatterPoint(
                        x: (item['x'] as num?)?.toDouble() ?? 0,
                        y: (item['y'] as num?)?.toDouble() ?? 0,
                        label: '${item['label'] ?? ''} — ${analyticsActivityTypeLabel(item['type']?.toString() ?? '')}',
                        color: SportEnergyColors.lime,
                      ))
                  .toList(),
              xUnit: 'min',
              yUnit: 'kcal',
            ),
          ),
        ],
      ],
    );
  }

  List<({String label, int sessions})> _monthlyFromCalendar(
      List<AnalyticsCalendarDay> calendar) {
    final map = <String, int>{};
    for (final day in calendar) {
      if (day.date.length < 7) continue;
      final key = day.date.substring(0, 7);
      map[key] = (map[key] ?? 0) + day.sessions;
    }
    final keys = map.keys.toList()..sort();
    return keys.map((key) {
      final parts = key.split('-');
      final label = parts.length == 2 ? '${parts[1]}/${parts[0].substring(2)}' : key;
      return (label: label, sessions: map[key] ?? 0);
    }).toList();
  }

  // ---------- 4. Activité & régularité ----------

  Widget _buildActivityConsistency() {
    final analytics = _analytics;
    if (analytics == null) return const SizedBox.shrink();
    final eventDates = analytics.calendar
        .where((day) => day.sessions > 0)
        .map((day) => day.dateTime)
        .toList();
    final recentCalendar = analytics.calendar.length > 28
        ? analytics.calendar.sublist(analytics.calendar.length - 28)
        : analytics.calendar;
    final recentDates = recentCalendar
        .where((day) => day.sessions > 0)
        .map((day) => day.dateTime)
        .toList();
    final delta = analytics.regularityPercent - analytics.previousRegularityPercent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SportEnergyCard(
          onTap: () => _openPage(const RegularityDetailPage()),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Indicateurs de régularité',
                      style: SportEnergyTextStyles.sectionTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: SportEnergyColors.textSecondary),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  BiRadialGauge(
                    progress: (analytics.regularityPercent / 100).clamp(0.0, 1.0).toDouble(),
                    valueLabel: '${analytics.regularityPercent.toStringAsFixed(0)}%',
                    subLabel: 'Jours actifs',
                    size: 112,
                    startColor: SportEnergyColors.info,
                    endColor: SportEnergyColors.lime,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      children: [
                        _regularityRow(
                          Icons.event_available_outlined,
                          'Jours actifs',
                          '${analytics.activeDays} / ${analytics.daysInRange}',
                        ),
                        _regularityRow(
                          Icons.event_busy_outlined,
                          'Absences',
                          '${analytics.absences} jour(s)',
                        ),
                        _regularityRow(
                          Icons.local_fire_department_outlined,
                          'Série en cours',
                          '${analytics.currentStreakDays} jour(s)',
                        ),
                        _regularityRow(
                          Icons.emoji_events_outlined,
                          'Record de série',
                          '${analytics.longestStreakDays} jour(s)',
                        ),
                        _regularityRow(
                          Icons.compare_arrows,
                          'Évolution',
                          '${delta >= 0 ? '+' : ''}${delta.toStringAsFixed(1)} pts',
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        BiChartCard(
          title: 'Calendrier d’activité',
          subtitle: '28 derniers jours',
          trailing: TextButton(
            onPressed: () => _openPage(const RegularityDetailPage()),
            child: const Text('Détail'),
          ),
          child: recentDates.isEmpty
              ? const Padding(
                  padding: EdgeInsets.symmetric(vertical: 14),
                  child: Text(
                    'Aucune activité enregistrée sur les 28 derniers jours.',
                    style: SportEnergyTextStyles.bodyMuted,
                    textAlign: TextAlign.center,
                  ),
                )
              : BiCalendarHeatmap(
                  eventDates: recentDates,
                  activeColor: SportEnergyColors.lime,
                  emptyMessage: 'Aucune activité datée.',
                ),
        ),
        if (eventDates.isEmpty) ...[
          const SizedBox(height: 12),
          EmptyState(
            icon: Icons.event_busy_outlined,
            title: 'Aucune activité sur cette période',
            subtitle:
                'Enregistrez une séance pour visualiser vos jours actifs, absences et tendances.',
            actionLabel: 'Voir les programmes',
            onAction: () => _open(AppRoutes.workouts),
          ),
        ],
      ],
    );
  }

  Widget _regularityRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Icon(icon, size: 14, color: SportEnergyColors.textSecondary),
          const SizedBox(width: 5),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 11.5),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: SportEnergyColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }

  // ---------- 5. Objectifs & progression ----------

  Widget _buildGoalsProgress() {
    final analytics = _analytics;
    if (analytics == null) return const SizedBox.shrink();
    final counts = analytics.goalCounts;
    final total = counts['total'] ?? 0;
    final active = counts['active'] ?? 0;
    final achieved = counts['achieved'] ?? 0;
    final inProgress = analytics.goals
        .where((g) => g.effectiveStatus == 'active' && g.progressPercent > 0)
        .length;
    final activeGoals = analytics.goals.where((g) => g.effectiveStatus == 'active').toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SportEnergyCard(
          onTap: () => _open(AppRoutes.fitnessGoals),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Synthèse des objectifs',
                      style: SportEnergyTextStyles.sectionTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  TextButton(
                    onPressed: () => _open(AppRoutes.fitnessGoals),
                    child: const Text('Gérer'),
                  ),
                ],
              ),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: [
                  StatusBadge(label: 'Total $total', color: SportEnergyColors.textSecondary),
                  StatusBadge(label: 'Actifs $active', color: SportEnergyColors.lime),
                  StatusBadge(label: 'Atteints $achieved', color: SportEnergyColors.success),
                  StatusBadge(
                    label: 'Abandonnés ${counts['cancelled'] ?? 0}',
                    color: SportEnergyColors.error,
                  ),
                  if ((counts['expired'] ?? 0) > 0)
                    StatusBadge(
                      label: 'Expirés ${counts['expired']}',
                      color: SportEnergyColors.warning,
                    ),
                ],
              ),
              const SizedBox(height: 12),
              if (analytics.averageGoalProgress != null)
                Text(
                  'Progression moyenne des objectifs actifs : ${analytics.averageGoalProgress!.toStringAsFixed(0)} %',
                  style: SportEnergyTextStyles.bodyMuted,
                ),
              const SizedBox(height: 8),
              BiFunnelChart(
                stages: [
                  BiCategoryValue(
                    label: 'Objectifs définis',
                    value: total.toDouble(),
                    color: SportEnergyColors.info,
                  ),
                  BiCategoryValue(
                    label: 'Objectifs actifs',
                    value: active.toDouble(),
                    color: SportEnergyColors.lime,
                  ),
                  BiCategoryValue(
                    label: 'En progression',
                    value: inProgress.toDouble(),
                    color: SportEnergyColors.violet,
                  ),
                  BiCategoryValue(
                    label: 'Objectifs atteints',
                    value: achieved.toDouble(),
                    color: SportEnergyColors.success,
                  ),
                ],
                unitSuffix: 'obj.',
                emptyMessage: 'Aucun objectif défini pour le moment.',
              ),
              if (total == 0) ...[
                const SizedBox(height: 8),
                SecondaryActionButton(
                  label: 'Créer un objectif',
                  icon: Icons.add,
                  onPressed: () => _open(AppRoutes.fitnessGoals),
                ),
              ],
            ],
          ),
        ),
        if (activeGoals.isNotEmpty) ...[
          const SizedBox(height: 12),
          SportEnergyCard(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('Objectifs actifs', style: SportEnergyTextStyles.label),
                const SizedBox(height: 10),
                ...activeGoals.take(5).map((goal) => Padding(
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
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              StatusBadge(
                                label: goal.daysRemaining != null
                                    ? '${goal.daysRemaining} j'
                                    : 'Actif',
                                color: goal.realistic
                                    ? SportEnergyColors.lime
                                    : SportEnergyColors.warning,
                              ),
                            ],
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${goal.typeLabel} • cible ${_fmtDateString(goal.targetDate)}'
                            '${goal.currentValue != null && goal.targetValue != null ? ' • ${_fmt(goal.currentValue)} → ${_fmt(goal.targetValue)} ${goal.unit ?? ''}' : ''}',
                            style: SportEnergyTextStyles.caption,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          const SizedBox(height: 5),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(6),
                            child: LinearProgressIndicator(
                              value: (goal.progressPercent / 100).clamp(0.0, 1.0).toDouble(),
                              minHeight: 6,
                              backgroundColor: SportEnergyColors.surfaceElevated,
                              color: SportEnergyColors.lime,
                            ),
                          ),
                        ],
                      ),
                    )),
              ],
            ),
          ),
        ],
      ],
    );
  }

  // ---------- 6. Répartition des entraînements ----------

  Widget _buildTrainingDistribution() {
    final analytics = _analytics;
    if (analytics == null) return const SizedBox.shrink();
    final slices = analytics.byType.asMap().entries.map((entry) {
      return BiCategoryValue(
        label: entry.value.label,
        value: entry.value.count.toDouble(),
        color: SportEnergyColors.chartSeries[entry.key % SportEnergyColors.chartSeries.length],
      );
    }).toList();
    final intensity = analytics.byIntensity;
    final typeWaterfall = analytics.byType.take(6).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        BiChartCard(
          title: 'Répartition des activités',
          subtitle: 'Nombre de séances par type sur la période',
          child: BiDonutBreakdownChart(
            slices: slices,
            centerLabel: '${analytics.kpi('sessions')?.formattedValue() ?? '0'} séances',
            emptyMessage: 'Aucune activité enregistrée sur cette période.',
          ),
        ),
        if (intensity.isNotEmpty) ...[
          const SizedBox(height: 12),
          BiChartCard(
            title: 'Répartition par intensité',
            subtitle: 'Séances par niveau d’intensité déclaré',
            height: 160,
            child: BiStackedBarChart(
              labels: const ['Répartition'],
              segments: [intensity.map((e) => e.count.toDouble()).toList()],
              colors: const [
                SportEnergyColors.emerald,
                SportEnergyColors.warning,
                SportEnergyColors.error,
                SportEnergyColors.info,
              ],
              legendNames: intensity.map((e) => e.label).toList(),
            ),
          ),
        ],
        if (typeWaterfall.isNotEmpty) ...[
          const SizedBox(height: 12),
          BiChartCard(
            title: 'Décomposition des séances',
            subtitle: 'Contribution de chaque type d’activité au total',
            height: 210,
            child: BiWaterfallChart(
              deltas: typeWaterfall.asMap().entries.map((entry) {
                return BiCategoryValue(
                  label: entry.value.label,
                  value: entry.value.count.toDouble(),
                  color: SportEnergyColors.chartSeries[entry.key % SportEnergyColors.chartSeries.length],
                );
              }).toList(),
              totalLabel: 'Total',
              unitSuffix: 'séances',
              emptyMessage: 'Aucune séance à décomposer.',
            ),
          ),
        ],
      ],
    );
  }

  // ---------- 7. Récupération & bien-être ----------

  Widget _buildRecoveryWellness() {
    final analytics = _analytics;
    if (analytics == null) return const SizedBox.shrink();
    final loadPoints = analytics.weeklyLoad;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: _MiniMetric(
                label: 'Indice de charge',
                value: _fmt(analytics.loadIndex),
                sub: 'Minutes pondérées par intensité',
                color: SportEnergyColors.warning,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _MiniMetric(
                label: 'Jours de repos',
                value: '${analytics.restDays} jour(s)',
                sub: '${analytics.hardDays} jour(s) intense(s)',
                color: SportEnergyColors.success,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (loadPoints.isNotEmpty)
          BiChartCard(
            title: 'Charge hebdomadaire',
            subtitle: 'Indice de charge estimé à partir des séances réelles',
            height: 180,
            child: BiAreaTrendChart(
              values: loadPoints.map((p) => p.load).toList(),
              xLabels: loadPoints.map((p) => p.label.isEmpty ? p.weekStart : p.label).toList(),
              lineColor: SportEnergyColors.warning,
              emptyMessage: 'Aucune séance sur cette période.',
            ),
          ),
        const SizedBox(height: 12),
        SportEnergyCard(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: const [
                  Icon(Icons.monitor_heart_outlined, size: 18, color: SportEnergyColors.info),
                  SizedBox(width: 6),
                  Expanded(
                    child: Text('Signaux de récupération', style: SportEnergyTextStyles.label),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Seules les données réellement disponibles sont affichées. Les signaux non collectés restent explicitement indisponibles — aucune valeur n’est simulée.',
                style: SportEnergyTextStyles.caption,
              ),
              const SizedBox(height: 10),
              ...analytics.recoverySignals.map((signal) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        signal.available ? Icons.check_circle_outline : Icons.info_outline,
                        size: 15,
                        color: signal.available
                            ? SportEnergyColors.success
                            : SportEnergyColors.textSecondary,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              signal.available
                                  ? '${signal.label} : ${_fmt(signal.value)} ${signal.unit == 'jours' && signal.value == 1 ? 'jour' : signal.unit}'
                                  : '${signal.label} : indisponible',
                              style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12.5),
                            ),
                            Text(
                              signal.note,
                              style: SportEnergyTextStyles.caption.copyWith(fontSize: 10.5),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),
      ],
    );
  }

  // ---------- Mesures récentes ----------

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
                'Mesures récentes',
                style: SportEnergyTextStyles.cardTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            TextButton.icon(
              onPressed: () => _open(AppRoutes.addMeasurement),
              icon: const Icon(Icons.add, size: 16),
              label: const Text('Ajouter'),
            ),
          ],
        ),
        const SizedBox(height: 6),
        BiDataTableCard(
          title: 'Historique des mesures corporelles',
          columns: const ['Mesure', 'Valeur', 'Date', 'Statut'],
          rows: rows,
        ),
      ],
    );
  }
}

class _MiniMetric extends StatelessWidget {
  final String label;
  final String value;
  final String sub;
  final Color color;

  const _MiniMetric({
    required this.label,
    required this.value,
    required this.sub,
    required this.color,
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
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle),
              ),
              const SizedBox(width: 5),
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
          const SizedBox(height: 6),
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
