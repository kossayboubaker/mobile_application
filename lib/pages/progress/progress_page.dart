import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';

class ProgressPage extends StatelessWidget {
  const ProgressPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mes Progrès'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête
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
                    'Vos Progrès',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: SportEnergyColors.onLime,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Suivez votre évolution et restez motivé',
                    style: TextStyle(
                      fontSize: 16,
                      color: SportEnergyColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Cartes de fonctionnalités
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: [
                  _buildFeatureCard(
                    context,
                    'Graphiques',
                    Icons.show_chart,
                    const Color(0xFF4285F4),
                        () => Navigator.pushNamed(context, '/progress-charts'),
                  ),
                  _buildFeatureCard(
                    context,
                    'Métriques Corps',
                    Icons.monitor_weight,
                    const Color(0xFFEA4335),
                        () => Navigator.pushNamed(context, '/body-metrics'),
                  ),
                  _buildFeatureCard(
                    context,
                    'Photos',
                    Icons.photo_camera,
                    const Color(0xFFFBBC05),
                        () {},
                  ),
                  _buildFeatureCard(
                    context,
                    'Objectifs',
                    Icons.flag,
                    const Color(0xFF34A853),
                        () {},
                  ),
                ],
              ),
            ),

            // Résumé rapide
            const SizedBox(height: 24),
            const Text(
              'Résumé Hebdomadaire',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('5', 'Séances'),
                _buildStatItem('4.2kg', 'Perdu'),
                _buildStatItem('85%', 'Objectif'),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureCard(BuildContext context, String title, IconData icon, Color color, VoidCallback onTap) {
    return Card(
      elevation: 4,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: color),
            const SizedBox(height: 8),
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
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: SportEnergyColors.lime,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: SportEnergyColors.textSecondary,
          ),
        ),
      ],
    );
  }
}