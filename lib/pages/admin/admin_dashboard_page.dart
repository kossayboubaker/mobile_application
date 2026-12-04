import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/admin_dashboard_provider.dart';
import '../../routes/app_routes.dart';
import '../../widgets/common/loading_indicator.dart';
import '../../theme/sport_energy_colors.dart';

class AdminDashboardPage extends StatefulWidget {
  const AdminDashboardPage({super.key});

  @override
  State<AdminDashboardPage> createState() => _AdminDashboardPageState();
}

class _AdminDashboardPageState extends State<AdminDashboardPage> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<AdminDashboardProvider>().loadDashboardStats();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Administration'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
      ),
      body: Consumer<AdminDashboardProvider>(
        builder: (context, provider, child) {
          if (provider.isLoading) {
            return const LoadingIndicator();
          }

          if (provider.errorMessage != null) {
            return Center(
              child: Text('Erreur: ${provider.errorMessage}'),
            );
          }

          return Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [SportEnergyColors.lime, SportEnergyColors.limeMuted],
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Panneau d\'Administration',
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: SportEnergyColors.onLime,
                        ),
                      ),
                      SizedBox(height: 8),
                      Text(
                        'Gérez les utilisateurs, rôles et paramètres système',
                        style: TextStyle(
                          fontSize: 16,
                          color: SportEnergyColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),

                // Stats Cards
                Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        'Utilisateurs',
                        provider.totalUsers.toString(),
                        Icons.people,
                        Colors.blue,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: _buildStatCard(
                        'Équipes',
                        provider.totalTeams.toString(),
                        Icons.groups,
                        Colors.green,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Admin Functions Grid
                Expanded(
                  child: GridView.count(
                    crossAxisCount: 2,
                    crossAxisSpacing: 16,
                    mainAxisSpacing: 16,
                    children: [
                      _buildAdminFunctionCard(
                        context,
                        'Gestion Utilisateurs',
                        Icons.manage_accounts,
                        Colors.blue,
                        () => Navigator.pushNamed(context, AppRoutes.adminUserManagement),
                      ),
                      _buildAdminFunctionCard(
                        context,
                        'Gestion Rôles',
                        Icons.security,
                        Colors.orange,
                        () => Navigator.pushNamed(context, AppRoutes.adminRoleManagement),
                      ),
                      _buildAdminFunctionCard(
                        context,
                        'Logs d\'Audit',
                        Icons.history,
                        Colors.purple,
                        () => Navigator.pushNamed(context, AppRoutes.adminAuditLogs),
                      ),
                      _buildAdminFunctionCard(
                        context,
                        'Paramètres',
                        Icons.settings,
                        Colors.teal,
                        () => Navigator.pushNamed(context, AppRoutes.adminSettings),
                      ),
                      _buildAdminFunctionCard(
                        context,
                        'Gestion Équipes',
                        Icons.groups,
                        Colors.indigo,
                        () => Navigator.pushNamed(context, AppRoutes.adminTeamManagement),
                      ),
                    _buildAdminFunctionCard(
                        context,
                        "Programmes d'Entraînement",
                        Icons.fitness_center,
                        Colors.blueGrey,
                        () => Navigator.pushNamed(context, AppRoutes.adminProgramManagement),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildStatCard(String title, String value, IconData icon, Color color) {
    return Card(
      elevation: 4,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(
              value,
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              title,
              style: TextStyle(
                fontSize: 14,
                color: SportEnergyColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAdminFunctionCard(
    BuildContext context,
    String title,
    IconData icon,
    Color color,
    VoidCallback onTap,
  ) {
    return Card(
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Container(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 30, color: color),
              ),
              const SizedBox(height: 12),
              Text(
                title,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}