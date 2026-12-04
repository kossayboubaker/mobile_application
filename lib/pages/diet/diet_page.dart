import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';

class DietPage extends StatelessWidget {
  const DietPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Nutrition'),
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
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Votre Nutrition',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: SportEnergyColors.onLime,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Suivez votre alimentation et restez en forme',
                    style: TextStyle(
                      fontSize: 16,
                      color: SportEnergyColors.textPrimary.withValues(alpha: 0.9),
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
                    'Plan Repas',
                    Icons.restaurant_menu,
                    const Color(0xFF4285F4),
                        () => Navigator.pushNamed(context, '/meal-plan'),
                  ),
                  _buildFeatureCard(
                    context,
                    'Conseils Nutrition',
                    Icons.lightbulb,
                    const Color(0xFFEA4335),
                        () => Navigator.pushNamed(context, '/nutrition-tips'),
                  ),
                  _buildFeatureCard(
                    context,
                    'Suivi Eau',
                    Icons.water_drop,
                    const Color(0xFF34A853),
                        () => Navigator.pushNamed(context, '/water-tracker'),
                  ),
                  _buildFeatureCard(
                    context,
                    'Calories',
                    Icons.local_fire_department,
                    const Color(0xFFFF9800),
                        () => Navigator.pushNamed(context, '/calories'),
                  ),
                  _buildFeatureCard(
                    context,
                    'Mode Ramadan',
                    Icons.nightlight_round,
                    SportEnergyColors.lime,
                        () => Navigator.pushNamed(context, '/ramadan-mode'),
                  ),
                  _buildFeatureCard(
                    context,
                    'Mon journal 📓',
                    Icons.menu_book,
                    const Color(0xFF795548),
                        () => Navigator.pushNamed(context, '/diet/meal-journal'),
                  ),
                  _buildFeatureCard(
                    context,
                    'Scan produit 🔍',
                    Icons.qr_code_scanner,
                    const Color(0xFF607D8B),
                        () => Navigator.pushNamed(context, '/diet/barcode-scan'),
                  ),
                ],
              ),
            ),

            // Statistiques rapides
            const SizedBox(height: 24),
            const Text(
              'Aujourd\'hui',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildStatItem('1850', 'Calories'),
                _buildStatItem('125g', 'Protéines'),
                _buildStatItem('2.1L', 'Eau'),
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