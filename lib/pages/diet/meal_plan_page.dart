import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../models/meal.dart';
import '../../providers/auth_provider.dart';
import '../../services/nutrition_service.dart';
import '../../theme/sport_energy_colors.dart';

class MealPlanPage extends StatefulWidget {
  const MealPlanPage({super.key});

  @override
  State<MealPlanPage> createState() => _MealPlanPageState();
}

class _MealPlanPageState extends State<MealPlanPage> {
  late Future<List<Map<String, dynamic>>> _mealsFuture;
  String? _userId;

  @override
  void initState() {
    super.initState();
    final auth = Provider.of<AuthProvider>(context, listen: false);
    _userId = auth.user?.idUtilisateur ?? '';
    _reload();
  }

  void _reload() {
    setState(() {
      _mealsFuture = NutritionService().getMealsForAthlete(_userId ?? '');
    });
  }

  Future<void> _showAddMealDialog() async {
    final nameCtrl = TextEditingController();
    final descCtrl = TextEditingController();
    final calCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Ajouter un repas'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: const InputDecoration(labelText: 'Nom du repas'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: descCtrl,
              decoration: const InputDecoration(labelText: 'Description'),
              maxLines: 2,
            ),
            const SizedBox(height: 8),
            TextField(
              controller: calCtrl,
              decoration: const InputDecoration(labelText: 'Calories (kcal)'),
              keyboardType: TextInputType.number,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Ajouter'),
          ),
        ],
      ),
    );

    if (confirmed == true &&
        nameCtrl.text.trim().isNotEmpty &&
        _userId != null &&
        _userId!.isNotEmpty) {
      final nutrition = NutritionService();
      await nutrition.init();
      final meal = Meal(
        id: const Uuid().v4(),
        name: nameCtrl.text.trim(),
        description: descCtrl.text.trim(),
        calories: int.tryParse(calCtrl.text.trim()) ?? 0,
        protein: 0,
        carbs: 0,
        fats: 0,
      );
      await nutrition.createMeal(meal);
      await nutrition.assignMealToAthlete(
        mealId: meal.id,
        athleteId: _userId!,
      );
      _reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Plan Repas')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: _mealsFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Erreur : ${snapshot.error}',
                style: const TextStyle(color: SportEnergyColors.error),
              ),
            );
          }
          final meals = snapshot.data ?? [];
          if (meals.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'Aucun repas assigné par votre nutritionniste',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: SportEnergyColors.textSecondary,
                    fontSize: 16,
                  ),
                ),
              ),
            );
          }
          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: meals.length,
            itemBuilder: (context, index) {
              final m = meals[index];
              final name = m['name'] as String? ?? '';
              final description = m['description'] as String? ?? '';
              final calories = m['calories'] as int? ?? 0;
              return _buildMealCard(
                name,
                description,
                '$calories cal',
                Icons.restaurant_menu,
                _mealColor(index),
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddMealDialog,
        backgroundColor: SportEnergyColors.lime,
        child: const Icon(Icons.add, color: SportEnergyColors.onLime),
      ),
    );
  }

  Color _mealColor(int index) {
    const colors = [
      Color(0xFFFFB74D),
      Color(0xFF4FC3F7),
      Color(0xFF81C784),
      Color(0xFFBA68C8),
      Color(0xFF7986CB),
    ];
    return colors[index % colors.length];
  }

  Widget _buildMealCard(
    String meal,
    String description,
    String calories,
    IconData icon,
    Color color,
  ) {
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
                  if (description.isNotEmpty)
                    Text(
                      description,
                      style: const TextStyle(
                        color: SportEnergyColors.textSecondary,
                      ),
                    ),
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
