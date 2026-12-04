import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';

class NutritionTipsPage extends StatelessWidget {
  const NutritionTipsPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Conseils Nutrition'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildTipCard(
            'Hydratation',
            Icons.water_drop,
            'Buvez au moins 2L d\'eau par jour. L\'eau aide à métaboliser les graisses et à maintenir l\'énergie.',
          ),
          _buildTipCard(
            'Protéines',
            Icons.fitness_center,
            'Consommez des protéines à chaque repas pour maintenir la masse musculaire et favoriser la satiété.',
          ),
          _buildTipCard(
            'Fibres',
            Icons.grain,
            'Les fibres améliorent la digestion et aident à contrôler la faim. Privilégiez les légumes et céréales complètes.',
          ),
          _buildTipCard(
            'Repas équilibrés',
            Icons.balance,
            'Chaque repas devrait contenir des protéines, glucides complexes et graisses saines.',
          ),
          _buildTipCard(
            'Collations intelligentes',
            Icons.apple,
            'Préparez des collations saines à l\'avance pour éviter les mauvais choix impulsifs.',
          ),
        ],
      ),
    );
  }

  Widget _buildTipCard(String title, IconData icon, String content) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 40, color: SportEnergyColors.lime),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    content,
                    style: const TextStyle(
                      fontSize: 14,
                      color: SportEnergyColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}