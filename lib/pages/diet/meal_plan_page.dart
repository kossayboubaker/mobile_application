import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';

class MealPlanPage extends StatelessWidget {
  const MealPlanPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Plan Repas'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildMealCard(
            'Petit-déjeuner',
            '07:00',
            'Omelette aux légumes, Toast complet, Fruit',
            '350 cal',
            Icons.breakfast_dining,
            const Color(0xFFFFB74D),
          ),
          _buildMealCard(
            'Collation',
            '10:00',
            'Yaourt grec, Amandes',
            '180 cal',
            Icons.local_cafe,
            const Color(0xFF4FC3F7),
          ),
          _buildMealCard(
            'Déjeuner',
            '13:00',
            'Poulet grillé, Quinoa, Légumes vapeur',
            '450 cal',
            Icons.lunch_dining,
            const Color(0xFF81C784),
          ),
          _buildMealCard(
            'Collation',
            '16:00',
            'Shaker protéiné, Pomme',
            '220 cal',
            Icons.cake,
            const Color(0xFFBA68C8),
          ),
          _buildMealCard(
            'Dîner',
            '19:00',
            'Poisson au four, Patate douce, Salade',
            '400 cal',
            Icons.dinner_dining,
            const Color(0xFF7986CB),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {},
        backgroundColor: SportEnergyColors.lime,
        child: const Icon(Icons.add, color: SportEnergyColors.onLime),
      ),
    );
  }

  Widget _buildMealCard(String meal, String time, String description, String calories, IconData icon, Color color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    meal,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Text(
                    time,
                    style: const TextStyle(
                      color: SportEnergyColors.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(description),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: SportEnergyColors.lime,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                calories,
                style: const TextStyle(
                  color: SportEnergyColors.onLime,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}