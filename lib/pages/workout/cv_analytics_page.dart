import 'package:material_ui/material_ui.dart';

import '../../services/database_helper.dart';
import '../../services/pose_cv_analytics.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';
import '../../widgets/charts/sport_bi_charts.dart';
import '../../widgets/common/sport_energy_ui.dart';

typedef PoseSessionLoader = Future<List<PoseCvSession>> Function();

class CvAnalyticsPage extends StatefulWidget {
  final String userId;
  final PoseSessionLoader? loader;

  const CvAnalyticsPage({super.key, required this.userId, this.loader});

  @override
  State<CvAnalyticsPage> createState() => _CvAnalyticsPageState();
}

class _CvAnalyticsPageState extends State<CvAnalyticsPage> {
  BiPeriodFilter _period = BiPeriodFilter.days30;
  List<PoseCvSession> _sessions = const [];
  bool _loading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final loader = widget.loader ?? _defaultLoader;
      final sessions = await loader();
      if (!mounted) return;
      setState(() {
        _sessions = sessions;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'Impossible de charger l’historique des analyses.';
        _loading = false;
      });
    }
  }

  Future<List<PoseCvSession>> _defaultLoader() async {
    final rows = await DatabaseHelper().getPoseSessionsForUser(widget.userId);
    return rows
        .map(PoseCvSession.fromRow)
        .whereType<PoseCvSession>()
        .toList(growable: false);
  }

  String _two(int value) => value.toString().padLeft(2, '0');

  String _dateLabel(DateTime value) =>
      '${_two(value.day)}/${_two(value.month)} ${_two(value.hour)}:${_two(value.minute)}';

  String _shortDate(DateTime value) =>
      '${_two(value.day)}/${_two(value.month)}';

  String _duration(double seconds) {
    final total = seconds.round();
    final minutes = total ~/ 60;
    final rest = total % 60;
    return minutes > 0 ? '${minutes}m ${_two(rest)}s' : '${rest}s';
  }

  String _number(double? value, {String suffix = ''}) =>
      value == null ? '—' : '${value.toStringAsFixed(1)}$suffix';

  String _deltaLabel(double? value) {
    if (value == null) return '—';
    final prefix = value > 0 ? '+' : '';
    return '$prefix${value.toStringAsFixed(1)} %';
  }

  @override
  Widget build(BuildContext context) {
    final analytics = PoseCvAnalytics.compute(
      _sessions,
      periodDays: _period.days,
    );
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Statistiques CV'),
        actions: [
          IconButton(
            tooltip: 'Actualiser',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _loading
          ? const Center(
              child: CircularProgressIndicator(color: SportEnergyColors.lime),
            )
          : _error != null
              ? _buildError()
              : RefreshIndicator(
                  color: SportEnergyColors.lime,
                  backgroundColor: SportEnergyColors.surface,
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.all(SportEnergySpacing.lg),
                    children: [
                      _buildIntro(),
                      const SizedBox(height: SportEnergySpacing.md),
                      BiPeriodFilterBar(
                        selected: _period,
                        onChanged: (value) => setState(() => _period = value),
                        title: 'Période',
                      ),
                      const SizedBox(height: SportEnergySpacing.lg),
                      if (_sessions.isEmpty)
                        _buildEmpty()
                      else
                        ..._buildAnalytics(analytics),
                      const SizedBox(height: 24),
                    ],
                  ),
                ),
    );
  }

  Widget _buildError() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.cloud_off_outlined,
              size: 42,
              color: SportEnergyColors.warning,
            ),
            const SizedBox(height: 10),
            Text(_error!, textAlign: TextAlign.center),
            const SizedBox(height: 12),
            FilledButton.icon(
              onPressed: _load,
              icon: const Icon(Icons.refresh),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildIntro() {
    return SportEnergyCard(
      padding: const EdgeInsets.all(14),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.info_outline, color: SportEnergyColors.lime, size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'Estimations géométriques issues de l’analyse de mouvement (heuristique, '
              'non médicale). Les séances en comptage manuel n’ont ni amplitude ni score '
              'de qualité : elles ne sont jamais extrapolées.',
              style: SportEnergyTextStyles.caption,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return SportEnergyCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          const Icon(
            Icons.insights_outlined,
            size: 46,
            color: SportEnergyColors.lime,
          ),
          const SizedBox(height: 12),
          Text(
            'Aucune séance d’analyse corporelle enregistrée',
            style: SportEnergyTextStyles.cardTitle,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Lance une analyse caméra ou un comptage manuel depuis une fiche d’exercice, '
            'puis sauvegarde la séance pour voir apparaître les graphiques.',
            textAlign: TextAlign.center,
            style: SportEnergyTextStyles.bodyMuted,
          ),
        ],
      ),
    );
  }

  List<Widget> _buildAnalytics(PoseCvAnalytics analytics) {
    final current = analytics.current;
    final sessions = analytics.currentSessions;
    final withReps = sessions.where((s) => s.repetitions > 0).toList();
    final recentBars = withReps.length > 10
        ? withReps.sublist(withReps.length - 10)
        : withReps;
    final amplitudeSessions = sessions
        .where((s) => s.effectiveAmplitude != null)
        .toList(growable: false);
    final qualitySessions = sessions
        .where((s) => s.qualityScore != null)
        .toList(growable: false);
    final errorSlices = analytics.errorDistribution;
    final errorColors = [
      SportEnergyColors.error,
      SportEnergyColors.warning,
      SportEnergyColors.info,
      const Color(0xFFA78BFA),
      SportEnergyColors.emerald,
      SportEnergyColors.lime,
    ];

    return [
      GridView(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 10,
          mainAxisSpacing: 10,
          mainAxisExtent: sessions.length >= 2 ? 160 : 126,
        ),
        children: [
          BiKpiSparkCard(
            label: 'Séances',
            value: '${current.sessions}',
            icon: Icons.event_available_outlined,
            accentColor: SportEnergyColors.lime,
            sparkPoints: [
              for (final session in sessions) session.repetitions.toDouble(),
            ],
          ),
          BiKpiSparkCard(
            label: 'Répétitions',
            value: '${current.repetitions}',
            icon: Icons.repeat_rounded,
            accentColor: SportEnergyColors.info,
            sparkPoints: [
              for (final session in sessions) session.durationSeconds,
            ],
          ),
          BiKpiSparkCard(
            label: 'Qualité moy.',
            value: _number(current.averageQualityScore),
            icon: Icons.verified_outlined,
            accentColor: SportEnergyColors.emerald,
            badgeText: current.sessionsWithQuality > 0
                ? '${current.sessionsWithQuality} séance(s)'
                : null,
            sparkPoints: [
              for (final session in qualitySessions) session.qualityScore!,
            ],
          ),
          BiKpiSparkCard(
            label: 'Amplitude moy.',
            value: _number(current.averageAmplitudeDegrees, suffix: '°'),
            icon: Icons.straighten_rounded,
            accentColor: SportEnergyColors.warning,
            badgeText: current.sessionsWithAmplitude > 0
                ? '${current.sessionsWithAmplitude} séance(s)'
                : null,
            sparkPoints: [
              for (final session in amplitudeSessions)
                session.effectiveAmplitude!,
            ],
          ),
        ],
      ),
      const SizedBox(height: SportEnergySpacing.lg),
      BiChartCard(
        title: 'Répétitions par séance',
        subtitle: '10 dernières séances avec répétitions complètes',
        height: 210,
        child: BiBarComparisonChart(
          items: [
            for (var i = 0; i < recentBars.length; i++)
              BiCategoryValue(
                label: _shortDate(recentBars[i].endedAt),
                value: recentBars[i].repetitions.toDouble(),
                color: i == recentBars.length - 1
                    ? SportEnergyColors.lime
                    : SportEnergyColors.emerald,
              ),
          ],
          emptyMessage: 'Aucune répétition complète comptée sur la période.',
        ),
      ),
      const SizedBox(height: SportEnergySpacing.lg),
      BiChartCard(
        title: 'Amplitude dans le temps',
        subtitle: 'Amplitude articulaire moyenne par séance (°)',
        height: 210,
        child: BiAreaTrendChart(
          values: [
            for (final session in amplitudeSessions)
              session.effectiveAmplitude!,
          ],
          xLabels: [
            for (final session in amplitudeSessions)
              _shortDate(session.endedAt),
          ],
          lineColor: SportEnergyColors.info,
          unitSuffix: '°',
          emptyMessage:
              'Aucune amplitude mesurée sur la période (comptage manuel ou mouvement non détecté).',
        ),
      ),
      const SizedBox(height: SportEnergySpacing.lg),
      BiChartCard(
        title: 'Score de qualité estimé',
        subtitle: 'Heuristique géométrique : amplitude (70 %) + posture (30 %)',
        child: current.averageQualityScore == null
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'Aucun score calculé : aucune séance avec répétitions complètes.',
                    textAlign: TextAlign.center,
                    style: SportEnergyTextStyles.bodyMuted,
                  ),
                ),
              )
            : Row(
                children: [
                  BiRadialGauge(
                    progress: current.averageQualityScore! / 100.0,
                    valueLabel: _number(current.averageQualityScore),
                    subLabel: 'Moyenne / 100',
                    size: 132,
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          current.averageQualityScore! >= 85
                              ? 'Très bon'
                              : current.averageQualityScore! >= 70
                                  ? 'Bon'
                                  : current.averageQualityScore! >= 50
                                      ? 'Correct'
                                      : 'À améliorer',
                          style: SportEnergyTextStyles.headline.copyWith(
                            color: SportEnergyColors.lime,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Moyenne sur ${current.sessionsWithQuality} séance(s) analysée(s) '
                          'avec comptage automatique. Les répétitions incomplètes ne sont '
                          'jamais comptées.',
                          style: SportEnergyTextStyles.caption,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
      ),
      if (qualitySessions.length >= 2) ...[
        const SizedBox(height: SportEnergySpacing.lg),
        BiChartCard(
          title: 'Progression de la qualité',
          subtitle: 'Score estimé par séance',
          height: 190,
          child: BiAreaTrendChart(
            values: [for (final s in qualitySessions) s.qualityScore!],
            xLabels: [for (final s in qualitySessions) _shortDate(s.endedAt)],
            lineColor: SportEnergyColors.lime,
            unitSuffix: '/100',
            emptyMessage: 'Pas assez de séances pour tracer une progression.',
          ),
        ),
      ],
      const SizedBox(height: SportEnergySpacing.lg),
      BiChartCard(
        title: 'Répartition des erreurs détectées',
        subtitle: 'Erreurs techniques cumulées sur la période',
        child: errorSlices.isEmpty
            ? const Padding(
                padding: EdgeInsets.symmetric(vertical: 20),
                child: Center(
                  child: Text(
                    'Aucune erreur technique détectée sur la période.',
                    style: SportEnergyTextStyles.bodyMuted,
                  ),
                ),
              )
            : BiDonutBreakdownChart(
                slices: [
                  for (var i = 0; i < errorSlices.length; i++)
                    BiCategoryValue(
                      label: errorSlices[i].key,
                      value: errorSlices[i].value.toDouble(),
                      color: errorColors[i % errorColors.length],
                    ),
                ],
                centerLabel: 'Erreurs',
              ),
      ),
      const SizedBox(height: SportEnergySpacing.lg),
      BiChartCard(
        title: 'Régularité des analyses',
        subtitle: 'Jours avec au moins une séance enregistrée (28 derniers jours)',
        child: BiCalendarHeatmap(
          eventDates: [for (final s in _sessions) s.endedAt],
        ),
      ),
      const SizedBox(height: SportEnergySpacing.lg),
      BiChartCard(
        title: 'Comparaison de périodes',
        subtitle: _period.days == null
            ? 'Sélectionne 7J, 30J ou 90J pour comparer avec la période précédente'
            : 'Période actuelle vs période précédente équivalente',
        child: _buildComparisonTable(analytics),
      ),
      const SizedBox(height: SportEnergySpacing.lg),
      BiDataTableCard(
        title: 'Détail des séances',
        columns: const [
          'Date',
          'Exercice',
          'Rép.',
          'Maintien',
          'Amplitude',
          'Qualité',
          'Erreur principale',
        ],
        rows: [
          for (final session in sessions.reversed)
            [
              _dateLabel(session.endedAt),
              session.exerciseName,
              session.source == 'manual'
                  ? '${session.repetitions} (manuel)'
                  : '${session.repetitions}',
              session.holdSeconds != null && session.holdSeconds! > 0
                  ? '${session.holdSeconds!.toStringAsFixed(1)} s'
                  : '—',
              _number(session.effectiveAmplitude, suffix: '°'),
              _number(session.qualityScore),
              session.errors.isEmpty ? '—' : session.errors.first.label,
            ],
        ],
      ),
    ];
  }

  Widget _buildComparisonTable(PoseCvAnalytics analytics) {
    if (_period.days == null) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: Text(
          'La comparaison nécessite une période bornée (7J, 30J ou 90J).',
          style: SportEnergyTextStyles.bodyMuted,
        ),
      );
    }
    final current = analytics.current;
    final previous = analytics.previous;
    final rows = <List<String>>[
      [
        'Séances',
        '${current.sessions}',
        '${previous.sessions}',
        _deltaLabel(analytics.deltaPercent['sessions']),
      ],
      [
        'Répétitions',
        '${current.repetitions}',
        '${previous.repetitions}',
        _deltaLabel(analytics.deltaPercent['repetitions']),
      ],
      [
        'Durée totale',
        _duration(current.totalDurationSeconds),
        _duration(previous.totalDurationSeconds),
        '—',
      ],
      [
        'Qualité moyenne',
        _number(current.averageQualityScore),
        _number(previous.averageQualityScore),
        _deltaLabel(analytics.deltaPercent['averageQualityScore']),
      ],
      [
        'Amplitude moyenne',
        _number(current.averageAmplitudeDegrees, suffix: '°'),
        _number(previous.averageAmplitudeDegrees, suffix: '°'),
        _deltaLabel(analytics.deltaPercent['averageAmplitudeDegrees']),
      ],
    ];
    return Table(
      columnWidths: const {
        0: FlexColumnWidth(1.35),
        1: FlexColumnWidth(0.95),
        2: FlexColumnWidth(1.25),
        3: FlexColumnWidth(1),
      },
      children: [
        TableRow(
          children: [
            _cell('Indicateur', header: true),
            _cell('Actuelle', header: true),
            _cell('Précédente', header: true),
            _cell('Évolution', header: true),
          ],
        ),
        for (final row in rows)
          TableRow(
            children: [
              _cell(row[0]),
              _cell(row[1]),
              _cell(row[2]),
              _cell(row[3], accent: true),
            ],
          ),
      ],
    );
  }

  Widget _cell(String value, {bool header = false, bool accent = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 7, horizontal: 4),
      child: Text(
        value,
        style: header
            ? SportEnergyTextStyles.label.copyWith(color: SportEnergyColors.lime)
            : SportEnergyTextStyles.body.copyWith(
                fontSize: 12.5,
                color: accent
                    ? SportEnergyColors.lime
                    : SportEnergyColors.textPrimary,
                fontWeight: accent ? FontWeight.w700 : FontWeight.w500,
              ),
      ),
    );
  }
}
