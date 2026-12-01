import 'package:material_ui/material_ui.dart';
import '../models/diet.dart';

class DietCard extends StatelessWidget {
  final Diet diet;

  const DietCard({super.key, required this.diet});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: const Color(0xFFFF9800).withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Icon(Icons.restaurant,
                      color: Color(0xFFFF9800), size: 30),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        diet.name,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        diet.type,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[600],
                        ),
                      ),
                    ],
                  ),
                ),
                Chip(
                  label: Text('${diet.dailyCalories} kcal/jour'),
                  backgroundColor: const Color(0xFFFF9800).withValues(alpha: 0.2),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              diet.description,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Repas de la journée:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            ...diet.meals.map((meal) => ListTile(
              leading: const Icon(Icons.restaurant_menu, size: 20),
              title: Text('${meal.name} (${meal.time})'),
              subtitle: Text(meal.description),
              trailing: Text('${meal.calories} kcal'),
            )),
          ],
        ),
      ),
    );
  }
}