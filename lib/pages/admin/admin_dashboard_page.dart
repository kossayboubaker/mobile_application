import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../models/utilisateur.dart';
import '../../models/workout.dart';
import '../../providers/admin_dashboard_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/admin_service.dart';
import '../../services/workout_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';
import '../../widgets/charts/sport_bi_charts.dart';
import '../../widgets/common/loading_indicator.dart';
import '../../widgets/common/sport_energy_ui.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  List<Utilisateur> _users = [];
  List<Workout> _workouts = [];
  bool _analyticsLoading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _refreshAll();
    });
  }

  Future<void> _refreshAll() async {
    final provider = context.read<AdminDashboardProvider>();
    await provider.loadDashboardStats();
    try {
      final results = await Future.wait([
        AdminService().getAllUsers(),
        WorkoutService().getAllWorkouts(),
      ]);
      if (mounted) {
        setState(() {
          _users = results[0] as List<Utilisateur>;
          _workouts = results[1] as List<Workout>;
          _analyticsLoading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _analyticsLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeUsers = _users.where((u) => u.isActive).length;
    final inactiveUsers = _users.length - activeUsers;

    final Map<String, int> roleCounts = {};
    for (final u in _users) {
      final role = u.role.trim().isEmpty ? 'Autre' : u.role.trim();
      roleCounts[role] = (roleCounts[role] ?? 0) + 1;
    }

    final roleSlices = roleCounts.entries.toList().asMap().entries.map((entry) {
      return BiCategoryValue(
        label: entry.value.key,
        value: entry.value.value.toDouble(),
        color: SportEnergyColors
            .chartSeries[entry.key % SportEnergyColors.chartSeries.length],
      );
    }).toList();

    final statusBars = [
      BiCategoryValue(
        label: 'Actifs',
        value: activeUsers.toDouble(),
        color: SportEnergyColors.lime,
      ),
      BiCategoryValue(
        label: 'Inactifs',
        value: inactiveUsers.toDouble(),
        color: SportEnergyColors.error,
      ),
      BiCategoryValue(
        label: 'Workouts',
        value: _workouts.length.toDouble(),
        color: SportEnergyColors.emerald,
      ),
    ];

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Administration'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: SportEnergyColors.lime),
            tooltip: 'Actualiser',
            onPressed: _refreshAll,
          ),
        ],
      ),
      body: Consumer<AdminDashboardProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const LoadingIndicator();
          }

          if (provider.errorMessage != null) {
            return ErrorState(
              message: 'Erreur : ${provider.errorMessage}',
              onRetry: _refreshAll,
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(SportEnergySpacing.lg),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Interactive3DTiltCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const StatusBadge(
                        label: 'CENTRE DE CONTRÔLE BI',
                        icon: Icons.shield_outlined,
                        color: SportEnergyColors.lime,
                      ),
                      const SizedBox(height: SportEnergySpacing.md),
                      const Text(
                        'Panneau d’Administration',
                        style: SportEnergyTextStyles.headline,
                      ),
                      const SizedBox(height: SportEnergySpacing.xs),
                      const Text(
                        'Supervision temps réel des utilisateurs, rôles et catalogue.',
                        style: SportEnergyTextStyles.bodyMuted,
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: SportEnergySpacing.xl),
                Row(
                  children: [
                    Expanded(
                      child: BiKpiSparkCard(
                        label: 'Utilisateurs',
                        value: provider.totalUsers.toString(),
                        icon: Icons.people_outline_rounded,
                        accentColor: SportEnergyColors.lime,
                        badgeText: '$activeUsers actifs',
                      ),
                    ),
                    const SizedBox(width: SportEnergySpacing.md),
                    Expanded(
                      child: BiKpiSparkCard(
                        label: 'Programmes',
                        value: _workouts.length.toString(),
                        icon: Icons.fitness_center_rounded,
                        accentColor: SportEnergyColors.emerald,
                        badgeText: '${provider.totalTeams} équipes',
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: SportEnergySpacing.lg),
                if (!_analyticsLoading) ...[
                  BiChartCard(
                    title: 'Répartition par rôle',
                    subtitle: '${_users.length} compte(s) enregistré(s)',
                    child: BiDonutBreakdownChart(
                      slices: roleSlices,
                      centerLabel: 'Comptes',
                    ),
                  ),
                  const SizedBox(height: SportEnergySpacing.lg),
                  BiChartCard(
                    title: 'Santé des comptes & Catalogue',
                    subtitle: 'Données SQLite en direct',
                    height: 185,
                    child: BiBarComparisonChart(items: statusBars),
                  ),
                  const SizedBox(height: SportEnergySpacing.xl),
                ],
                const SectionHeader(title: 'Gestion système'),
                const SizedBox(height: SportEnergySpacing.md),
                GridView.count(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  crossAxisCount: 2,
                  crossAxisSpacing: SportEnergySpacing.md,
                  mainAxisSpacing: SportEnergySpacing.md,
                  childAspectRatio: 1.25,
                  children: [
                    _AdminActionTile(
                      title: 'Utilisateurs',
                      icon: Icons.manage_accounts_outlined,
                      accent: SportEnergyColors.lime,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.adminUserManagement,
                      ),
                    ),
                    _AdminActionTile(
                      title: 'Rôles & Accès',
                      icon: Icons.security_outlined,
                      accent: SportEnergyColors.emerald,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.adminRoleManagement,
                      ),
                    ),
                    _AdminActionTile(
                      title: 'Logs d’Audit',
                      icon: Icons.history_rounded,
                      accent: SportEnergyColors.info,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.adminAuditLogs,
                      ),
                    ),
                    _AdminActionTile(
                      title: 'Paramètres',
                      icon: Icons.settings_outlined,
                      accent: SportEnergyColors.warning,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.adminSettings,
                      ),
                    ),
                    _AdminActionTile(
                      title: 'Équipes',
                      icon: Icons.groups_outlined,
                      accent: SportEnergyColors.violet,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.adminTeamManagement,
                      ),
                    ),
                    _AdminActionTile(
                      title: 'Programmes',
                      icon: Icons.fitness_center_rounded,
                      accent: SportEnergyColors.limeMuted,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.adminProgramManagement,
                      ),
                    ),
                    _AdminActionTile(
                      title: 'Médias cloud',
                      icon: Icons.video_library_rounded,
                      accent: SportEnergyColors.info,
                      onTap: () => Navigator.pushNamed(
                        context,
                        AppRoutes.adminMedia,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _AdminActionTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const _AdminActionTile({
    required this.title,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SportEnergyCard(
      onTap: onTap,
      padding: const EdgeInsets.all(SportEnergySpacing.md),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: SportEnergyRadius.mdAll,
            ),
            child: Icon(icon, size: 26, color: accent),
          ),
          const SizedBox(height: SportEnergySpacing.sm),
          Text(
            title,
            style: SportEnergyTextStyles.cardTitle.copyWith(fontSize: 14),
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
