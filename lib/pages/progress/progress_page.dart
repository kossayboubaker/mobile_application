import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/database_helper.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';
import '../../widgets/charts/sport_bi_charts.dart';
import '../../widgets/common/sport_energy_ui.dart';

class ProgressPage extends StatefulWidget {
  const ProgressPage({super.key});

  @override
  State<ProgressPage> createState() => _ProgressPageState();
}

class _ProgressPageState extends State<ProgressPage> {
  int _measurementsCount = 0;
  int _rpeCount = 0;
  int _assignedProgramsCount = 0;
  double? _latestImc;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadSummary();
  }

  Future<void> _loadSummary() async {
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
      db.getProgramIdsForAthlete(userId),
    ]);

    final measurements = results[0] as List<Map<String, Object?>>;
    final rpe = results[1] as List<Map<String, Object?>>;
    final programs = results[2] as List<String>;

    double? imc;
    if (measurements.isNotEmpty) {
      imc = (measurements.last['imc'] as num?)?.toDouble();
    }

    if (mounted) {
      setState(() {
        _measurementsCount = measurements.length;
        _rpeCount = rpe.length;
        _assignedProgramsCount = programs.length;
        _latestImc = imc;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(title: const Text('Mes Progrès')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(SportEnergySpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Interactive3DTiltCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const StatusBadge(
                    label: 'SUIVI PERFORMANCE',
                    icon: Icons.insights_rounded,
                    color: SportEnergyColors.lime,
                  ),
                  const SizedBox(height: SportEnergySpacing.md),
                  const Text(
                    'Vos Progrès en Temps Réel',
                    style: SportEnergyTextStyles.headline,
                  ),
                  const SizedBox(height: SportEnergySpacing.xs),
                  const Text(
                    'Visualisez vos mesures, votre charge RPE et votre récupération.',
                    style: SportEnergyTextStyles.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: SportEnergySpacing.xl),
            const SectionHeader(title: 'Indicateurs clés'),
            const SizedBox(height: SportEnergySpacing.md),
            if (_loading)
              const LoadingState()
            else
              Row(
                children: [
                  Expanded(
                    child: BiKpiSparkCard(
                      label: 'Mesures',
                      value: '$_measurementsCount',
                      icon: Icons.straighten_rounded,
                      accentColor: SportEnergyColors.lime,
                    ),
                  ),
                  const SizedBox(width: SportEnergySpacing.sm),
                  Expanded(
                    child: BiKpiSparkCard(
                      label: 'Retours RPE',
                      value: '$_rpeCount',
                      icon: Icons.speed_rounded,
                      accentColor: SportEnergyColors.emerald,
                    ),
                  ),
                  const SizedBox(width: SportEnergySpacing.sm),
                  Expanded(
                    child: BiKpiSparkCard(
                      label: 'Dernier IMC',
                      value: _latestImc != null
                          ? _latestImc!.toStringAsFixed(1)
                          : 'N/A',
                      icon: Icons.monitor_weight_outlined,
                      accentColor: SportEnergyColors.info,
                      badgeText: '$_assignedProgramsCount prog.',
                    ),
                  ),
                ],
              ),
            const SizedBox(height: SportEnergySpacing.xl),
            const SectionHeader(title: 'Outils d’analyse'),
            const SizedBox(height: SportEnergySpacing.md),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: SportEnergySpacing.md,
              mainAxisSpacing: SportEnergySpacing.md,
              childAspectRatio: 1.15,
              children: [
                _ProgressTile(
                  title: 'Graphiques BI',
                  subtitle: 'Courbes & tendances',
                  icon: Icons.show_chart_rounded,
                  accent: SportEnergyColors.lime,
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.progressCharts),
                ),
                _ProgressTile(
                  title: 'Métriques Corps',
                  subtitle: 'Poids, taille & IMC',
                  icon: Icons.monitor_weight_outlined,
                  accent: SportEnergyColors.emerald,
                  onTap: () =>
                      Navigator.pushNamed(context, AppRoutes.bodyMetrics),
                ),
                _ProgressTile(
                  title: 'Score Récup.',
                  subtitle: 'État de forme',
                  icon: Icons.monitor_heart_outlined,
                  accent: SportEnergyColors.info,
                  onTap: () => Navigator.pushNamed(
                    context,
                    '/athlete/recovery-score',
                  ),
                ),
                _ProgressTile(
                  title: 'Retour RPE',
                  subtitle: 'Évaluer l’effort',
                  icon: Icons.bolt_rounded,
                  accent: SportEnergyColors.warning,
                  onTap: () => Navigator.pushNamed(
                    context,
                    '/athlete/rpe-feedback',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProgressTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const _ProgressTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SportEnergyCard(
      onTap: onTap,
      padding: const EdgeInsets.all(SportEnergySpacing.lg),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: SportEnergyRadius.mdAll,
            ),
            child: Icon(icon, size: 24, color: accent),
          ),
          const SizedBox(height: SportEnergySpacing.md),
          Text(
            title,
            style: SportEnergyTextStyles.cardTitle.copyWith(fontSize: 15),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 2),
          Text(
            subtitle,
            style: SportEnergyTextStyles.caption,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
