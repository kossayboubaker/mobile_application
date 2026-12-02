import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/social_button.dart';
import '../../routes/app_routes.dart';
import '../../services/workout_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/sport_energy_ui.dart';

class ProfilePage extends StatelessWidget {
  const ProfilePage({super.key});

  Future<void> _launchURL(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri)) {
      throw Exception('Could not launch $url');
    }
  }

  void _showLogoutDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Déconnexion'),
        content: const Text('Êtes-vous sûr de vouloir vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context); // Fermer la dialog
              _logout(context); // Rediriger vers login
            },
            child: const Text(
              'Déconnexion',
              style: TextStyle(color: Color(0xFFEA4335)),
            ),
          ),
        ],
      ),
    );
  }

  void _logout(BuildContext context) {
    Provider.of<AuthProvider>(context, listen: false).logout();
    Navigator.pushNamedAndRemoveUntil(
        context,
        '/login',
            (route) => false
    );
  }


  void _shareApp(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Partager l\'application'),
        content: const Text('Fonctionnalité de partage à implémenter'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _showAssignedWorkouts(BuildContext context, String athleteId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mes entraînements assignés'),
        content: SizedBox(
          width: double.maxFinite,
          child: FutureBuilder(
            future: WorkoutService().getProgramsForAthlete(athleteId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) {
                return Center(child: Text('Erreur: ${snapshot.error}'));
              }
              final workouts = snapshot.data ?? [];
              if (workouts.isEmpty) {
                return const Center(child: Text('Aucun entraînement assigné'));
              }
              return ListView.builder(
                shrinkWrap: true,
                itemCount: workouts.length,
                itemBuilder: (context, index) {
                  final workout = workouts[index];
                  return Card(
                    margin: const EdgeInsets.only(bottom: 12),
                    child: ListTile(
                      title: Text(workout.name),
                      subtitle: Text(workout.description),
                      trailing: Text('${workout.totalDuration} min'),
                      onTap: () {
                        Navigator.pop(ctx);
                        Navigator.pushNamed(
                          context,
                          '/workout/detail',
                          arguments: workout.id,
                        );
                      },
                    ),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);
    final user = auth.user;
    final isAdmin = user?.role == 'Administrator' || user?.role == 'Superuser';

    if (user == null) {
      return const LoadingState();
    }
    return Container(
      color: SportEnergyColors.background,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // En-tête du profil
            SportEnergyCard(
              elevated: true,
              borderColor: SportEnergyColors.lime.withValues(alpha: 0.35),
              padding: const EdgeInsets.all(20),
              child: SizedBox(
                width: double.infinity,
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 44,
                      backgroundColor: SportEnergyColors.surface,
                      backgroundImage: user.profileImage != null
                          ? NetworkImage(user.profileImage!)
                          : null,
                      child: user.profileImage == null
                          ? const Icon(
                              Icons.person_outline,
                              size: 44,
                              color: SportEnergyColors.lime,
                            )
                          : null,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      '${user.nom} ${user.prenom}',
                      style: SportEnergyTextStyles.headline,
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.email,
                      style: SportEnergyTextStyles.bodyMuted,
                    ),
                    const SizedBox(height: 8),
                    StatusBadge(
                      label: '${user.role} • Membre depuis ${user.createdAt.year}',
                      color: SportEnergyColors.lime,
                    ),
                    const SizedBox(height: 18),
                    const Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _ProfileCounter(value: '42', label: 'Séances'),
                        _ProfileCounter(value: '12', label: 'Semaines'),
                        _ProfileCounter(value: '5', label: 'Badges'),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            if (Provider.of<AuthProvider>(context, listen: false).canManageWorkouts) ...[
              PrimaryActionButton(
                icon: Icons.fitness_center,
                label: 'Liste des entraînements',
                onPressed: () => Navigator.pushNamed(context, AppRoutes.workouts),
              ),
              const SizedBox(height: 14),
            ],
            if (user.role.toLowerCase().contains('athlete')) ...[
              PrimaryActionButton(
                icon: Icons.assignment_outlined,
                label: 'Mes entraînements assignés',
                onPressed: () => _showAssignedWorkouts(context, user.idUtilisateur),
              ),
              const SizedBox(height: 14),
            ],

            // Statistiques
            const SectionHeader(title: 'Mes Statistiques'),
            const SizedBox(height: 12),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              children: const [
                StatCard(
                  title: 'Distance',
                  value: '156 km',
                  icon: Icons.directions_run,
                  color: SportEnergyColors.info,
                ),
                StatCard(
                  title: 'Calories',
                  value: '12,450',
                  icon: Icons.local_fire_department,
                  color: SportEnergyColors.warning,
                ),
                StatCard(
                  title: 'Temps',
                  value: '42 h',
                  icon: Icons.timer,
                  color: SportEnergyColors.lime,
                ),
                StatCard(
                  title: 'Défi',
                  value: '8/10',
                  icon: Icons.emoji_events,
                  color: SportEnergyColors.success,
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Liens et paramètres
            const SectionHeader(title: 'Liens Utiles'),
            const SizedBox(height: 12),
            SportEnergyCard(
              padding: EdgeInsets.zero,
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.fitness_center, color: SportEnergyColors.lime),
                    title: const Text('Programmes d\'entraînement'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => Navigator.pushNamed(context, AppRoutes.workouts),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.restaurant, color: SportEnergyColors.lime),
                    title: const Text('Nutrition et régime'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => Navigator.pushNamed(context, AppRoutes.diet),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.help_outline, color: SportEnergyColors.lime),
                    title: const Text('Centre d\'aide'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => _launchURL('https://sportenergy.com/help'),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.share_outlined, color: SportEnergyColors.lime),
                    title: const Text('Partager l\'application'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => _shareApp(context),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.star_outline, color: SportEnergyColors.warning),
                    title: const Text('Sport Energy Premium'),
                    subtitle: const Text('Passez au Premium'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => Navigator.pushNamed(context, AppRoutes.subscription),
                  ),
                  if (isAdmin) ...[
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.admin_panel_settings, color: SportEnergyColors.lime),
                      title: const Text('Administration'),
                      subtitle: const Text('Accès aux fonctionnalités administrateur'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => Navigator.pushNamed(context, AppRoutes.adminDashboard),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.manage_accounts, color: SportEnergyColors.lime),
                      title: const Text('Gestion Utilisateurs'),
                      subtitle: const Text('Gérer les comptes utilisateur'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => Navigator.pushNamed(context, AppRoutes.adminUserManagement),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.security, color: SportEnergyColors.lime),
                      title: const Text('Gestion Rôles'),
                      subtitle: const Text('Configurer les permissions'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => Navigator.pushNamed(context, AppRoutes.adminRoleManagement),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.history, color: SportEnergyColors.lime),
                      title: const Text('Logs d\'Audit'),
                      subtitle: const Text('Consulter l\'historique système'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => Navigator.pushNamed(context, AppRoutes.adminAuditLogs),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.settings, color: SportEnergyColors.lime),
                      title: const Text('Paramètres Système'),
                      subtitle: const Text('Configuration générale'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => Navigator.pushNamed(context, AppRoutes.adminSettings),
                    ),
                    const Divider(height: 1),
                    ListTile(
                      leading: const Icon(Icons.cloud_sync, color: SportEnergyColors.lime),
                      title: const Text('Statut Backend & IA'),
                      trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                      onTap: () => Navigator.pushNamed(context, AppRoutes.adminBackendStatus),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Réseaux sociaux
            const SectionHeader(title: 'Nous suivre'),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                SocialButton(
                  icon: Icons.facebook,
                  color: const Color(0xFF3b5998),
                  onPressed: () => _launchURL('https://facebook.com/sportenergy'),
                ),
                SocialButton(
                  icon: Icons.camera_alt,
                  color: const Color(0xFFE1306C),
                  onPressed: () => _launchURL('https://instagram.com/sportenergy'),
                ),
                SocialButton(
                  icon: Icons.play_arrow,
                  color: const Color(0xFFFF0000),
                  onPressed: () => _launchURL('https://youtube.com/sportenergy'),
                ),
                SocialButton(
                  icon: Icons.chat,
                  color: const Color(0xFF1DA1F2),
                  onPressed: () => _launchURL('https://twitter.com/sportenergy'),
                ),
              ],
            ),
            const SizedBox(height: 24),

            // Bouton de déconnexion
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: () => _showLogoutDialog(context),
                icon: const Icon(Icons.logout, color: SportEnergyColors.error),
                label: const Text(
                  'Déconnexion',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: SportEnergyColors.error,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: SportEnergyColors.error.withValues(alpha: 0.6),
                  ),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

class _ProfileCounter extends StatelessWidget {
  final String value;
  final String label;

  const _ProfileCounter({required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: SportEnergyTextStyles.metricMedium.copyWith(
            color: SportEnergyColors.lime,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12),
        ),
      ],
    );
  }
}