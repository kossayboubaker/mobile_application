import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../providers/auth_provider.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/social_button.dart';
import '../../routes/app_routes.dart';
import '../../services/workout_service.dart';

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
      return const Center(child: CircularProgressIndicator());
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          // En-tête du profil
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF2E7D32), Color(0xFF4CAF50)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.green.withValues(alpha: 0.3),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Column(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundImage: user.profileImage != null
                      ? NetworkImage(user.profileImage!)
                      : null,
                  child: user.profileImage == null
                      ? Icon(Icons.account_circle, size: 50, color: Colors.white)
                      : null,
                ),
                const SizedBox(height: 16),
                Text(
                  '${user.nom} ${user.prenom}',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  user.email,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'Membre depuis ${user.createdAt.year}',
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    Column(
                      children: [
                        Text(
                          '42',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Séances',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        Text(
                          '12',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Semaines',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      children: [
                        Text(
                          '5',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        Text(
                          'Badges',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.white70,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 24),
          // Coach: List workouts button
          if (Provider.of<AuthProvider>(context, listen: false).canManageWorkouts) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.fitness_center),
                label: const Text('Liste des entraînements'),
                onPressed: () => Navigator.pushNamed(context, AppRoutes.workouts),
              ),
            ),
            const SizedBox(height: 16),
          ],
          
          // Athlete: View assigned workouts button
          if (user.role.toLowerCase().contains('athlete')) ...[
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.assignment),
                label: const Text('Mes entraînements assignés'),
                onPressed: () => _showAssignedWorkouts(context, user.idUtilisateur),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4285F4),
                  foregroundColor: Colors.white,
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],

          // Statistiques
          const Text(
            'Mes Statistiques',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          GridView.count(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            children: [
              StatCard(
                title: 'Distance',
                value: '156 km',
                icon: Icons.directions_run,
                color: const Color(0xFF4285F4),
              ),
              StatCard(
                title: 'Calories',
                value: '12,450',
                icon: Icons.local_fire_department,
                color: const Color(0xFFEA4335),
              ),
              StatCard(
                title: 'Temps',
                value: '42 h',
                icon: Icons.timer,
                color: const Color(0xFFFBBC05),
              ),
              StatCard(
                title: 'Défi',
                value: '8/10',
                icon: Icons.emoji_events,
                color: const Color(0xFF34A853),
              ),
            ],
          ),
          const SizedBox(height: 24),

          // Liens et paramètres
          const Text(
            'Liens Utiles',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withValues(alpha: 0.2),
                  blurRadius: 10,
                  offset: const Offset(0, 5),
                ),
              ],
            ),
            child: Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              clipBehavior: Clip.antiAlias,
              child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.fitness_center, color: Color(0xFF2E7D32)),
                  title: const Text('Programmes d\'entraînement'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Navigator.pushNamed(context, AppRoutes.workouts),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.restaurant, color: Color(0xFF2E7D32)),
                  title: const Text('Nutrition et régime'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Navigator.pushNamed(context, AppRoutes.diet),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.help, color: Color(0xFF2E7D32)),
                  title: const Text('Centre d\'aide'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => _launchURL('https://sportenergy.com/help'),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.share, color: Color(0xFF2E7D32)),
                  title: const Text('Partager l\'application'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => _shareApp(context),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.star, color: Color(0xFFFF9800)),
                  title: const Text('Sport Energy Premium ⭐'),
                  subtitle: const Text('Passez au Premium'),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Navigator.pushNamed(context, AppRoutes.subscription),
                ),
                if (isAdmin) ...[
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.admin_panel_settings, color: Color(0xFF2E7D32)),
                    title: const Text('Administration'),
                    subtitle: const Text('Accès aux fonctionnalités administrateur'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => Navigator.pushNamed(context, AppRoutes.adminDashboard),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.manage_accounts, color: Color(0xFF2E7D32)),
                    title: const Text('Gestion Utilisateurs'),
                    subtitle: const Text('Gérer les comptes utilisateur'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => Navigator.pushNamed(context, AppRoutes.adminUserManagement),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.security, color: Color(0xFF2E7D32)),
                    title: const Text('Gestion Rôles'),
                    subtitle: const Text('Configurer les permissions'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => Navigator.pushNamed(context, AppRoutes.adminRoleManagement),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.history, color: Color(0xFF2E7D32)),
                    title: const Text('Logs d\'Audit'),
                    subtitle: const Text('Consulter l\'historique système'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => Navigator.pushNamed(context, AppRoutes.adminAuditLogs),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.settings, color: Color(0xFF2E7D32)),
                    title: const Text('Paramètres Système'),
                    subtitle: const Text('Configuration générale'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => Navigator.pushNamed(context, AppRoutes.adminSettings),
                  ),
                  const Divider(height: 1),
                  ListTile(
                    leading: const Icon(Icons.cloud_sync, color: Color(0xFF2E7D32)),
                    title: const Text('Statut Backend & IA'),
                    trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                    onTap: () => Navigator.pushNamed(context, AppRoutes.adminBackendStatus),
                  ),
                ],
              ],
            ),
          ),
          ),
          const SizedBox(height: 24),

          // Réseaux sociaux
          const Text(
            'Nous suivre',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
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
            child: ElevatedButton(
              onPressed: () => _showLogoutDialog(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEA4335),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Déconnexion',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}