import 'package:material_ui/material_ui.dart';
import '../../services/nutrition_service.dart';
import '../../models/meal.dart';
import 'package:uuid/uuid.dart';

class NutritionistMealsPage extends StatefulWidget {
  const NutritionistMealsPage({super.key});

  @override
  State<NutritionistMealsPage> createState() => _NutritionistMealsPageState();
}

class _NutritionistMealsPageState extends State<NutritionistMealsPage> {
  final NutritionService _service = NutritionService();
  List<Meal> meals = [];
  bool isLoading = true;
  String searchQuery = '';

  @override
  void initState() {
    super.initState();
    _service.init().then((_) => _loadMeals());
  }

  Future<void> _loadMeals() async {
    setState(() => isLoading = true);
    final items = await _service.getAllMeals();
    setState(() {
      meals = items;
      isLoading = false;
    });
  }

  Future<void> _showCreateEditDialog({Meal? meal}) async {
    final nameCtrl = TextEditingController(text: meal?.name ?? '');
    final descCtrl = TextEditingController(text: meal?.description ?? '');
    final calCtrl = TextEditingController(text: meal?.calories.toString() ?? '0');
    final protCtrl = TextEditingController(text: meal?.protein.toString() ?? '0');
    final carbsCtrl = TextEditingController(text: meal?.carbs.toString() ?? '0');
    final fatsCtrl = TextEditingController(text: meal?.fats.toString() ?? '0');

    final result = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(meal == null ? 'Créer un plat' : 'Modifier le plat', style: const TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF4CAF50))),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameCtrl, decoration: InputDecoration(labelText: 'Nom', prefixIcon: const Icon(Icons.restaurant_menu))),
              const SizedBox(height: 12),
              TextField(controller: descCtrl, decoration: InputDecoration(labelText: 'Description', prefixIcon: const Icon(Icons.description))),
              const SizedBox(height: 12),
              TextField(controller: calCtrl, decoration: InputDecoration(labelText: 'Calories', prefixIcon: const Icon(Icons.whatshot)), keyboardType: TextInputType.number),
              const SizedBox(height: 12),
              TextField(controller: protCtrl, decoration: InputDecoration(labelText: 'Protéines (g)', prefixIcon: const Icon(Icons.fitness_center)), keyboardType: TextInputType.number),
              const SizedBox(height: 12),
              TextField(controller: carbsCtrl, decoration: InputDecoration(labelText: 'Glucides (g)', prefixIcon: const Icon(Icons.grain)), keyboardType: TextInputType.number),
              const SizedBox(height: 12),
              TextField(controller: fatsCtrl, decoration: InputDecoration(labelText: 'Lipides (g)', prefixIcon: const Icon(Icons.oil_barrel)), keyboardType: TextInputType.number),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4CAF50)),
            child: const Text('Enregistrer', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (result == true) {
      final id = meal?.id ?? const Uuid().v4();
      final newMeal = Meal(
        id: id,
        name: nameCtrl.text.trim(),
        description: descCtrl.text.trim(),
        calories: int.tryParse(calCtrl.text) ?? 0,
        protein: double.tryParse(protCtrl.text) ?? 0,
        carbs: double.tryParse(carbsCtrl.text) ?? 0,
        fats: double.tryParse(fatsCtrl.text) ?? 0,
      );

      if (meal == null) {
        await _service.createMeal(newMeal);
      } else {
        await _service.updateMeal(newMeal);
      }
      await _loadMeals();
    }
  }

  Future<void> _confirmDelete(Meal meal) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer le plat', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
        content: Text('Êtes-vous sûr de vouloir supprimer "${meal.name}" ?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
          ElevatedButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Supprimer', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (ok == true) {
      await _service.deleteMeal(meal.id);
      await _loadMeals();
    }
  }

  List<Meal> get filteredMeals => meals
      .where((m) =>
          m.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
          m.description.toLowerCase().contains(searchQuery.toLowerCase()))
      .toList();

  Color _getCalorieColor(int calories) {
    if (calories < 200) return Colors.green;
    if (calories < 500) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF5F5F5),
      appBar: AppBar(
        title: const Text('Gérer les plats'),
        backgroundColor: const Color(0xFF4CAF50),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Search bar
            TextField(
              onChanged: (v) => setState(() => searchQuery = v),
              decoration: InputDecoration(
                hintText: 'Rechercher un plat...',
                prefixIcon: const Icon(Icons.search, color: Color(0xFF4CAF50)),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                filled: true,
                fillColor: Colors.white,
              ),
            ),
            const SizedBox(height: 16),
            Expanded(
              child: isLoading
                  ? const Center(child: CircularProgressIndicator(valueColor: AlwaysStoppedAnimation<Color>(Color(0xFF4CAF50))))
                  : filteredMeals.isEmpty
                      ? Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.no_meals, size: 64, color: Colors.grey[300]),
                              const SizedBox(height: 12),
                              Text('Aucun plat trouvé', style: TextStyle(color: Colors.grey[600], fontSize: 16)),
                            ],
                          ),
                        )
                      : ListView.builder(
                          itemCount: filteredMeals.length,
                          itemBuilder: (context, index) {
                            final m = filteredMeals[index];
                            return Card(
                              elevation: 2,
                              margin: const EdgeInsets.only(bottom: 12),
                              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                              child: ListTile(
                                contentPadding: const EdgeInsets.all(12),
                                leading: Container(
                                  padding: const EdgeInsets.all(8),
                                  decoration: BoxDecoration(
                                    color: _getCalorieColor(m.calories).withValues(alpha: 0.2),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(Icons.restaurant_menu, color: _getCalorieColor(m.calories), size: 24),
                                ),
                                title: Text(m.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                                subtitle: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    const SizedBox(height: 4),
                                    Text(m.description, maxLines: 1, overflow: TextOverflow.ellipsis),
                                    const SizedBox(height: 6),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                          decoration: BoxDecoration(
                                            color: _getCalorieColor(m.calories).withValues(alpha: 0.3),
                                            borderRadius: BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            '${m.calories} kcal',
                                            style: TextStyle(color: _getCalorieColor(m.calories), fontWeight: FontWeight.bold, fontSize: 12),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text('P: ${m.protein.toStringAsFixed(1)}g', style: const TextStyle(fontSize: 11, color: Colors.blue)),
                                        const SizedBox(width: 8),
                                        Text('C: ${m.carbs.toStringAsFixed(1)}g', style: const TextStyle(fontSize: 11, color: Colors.orange)),
                                      ],
                                    ),
                                  ],
                                ),
                                trailing: PopupMenuButton<String>(
                                  onSelected: (v) async {
                                    if (v == 'edit') await _showCreateEditDialog(meal: m);
                                    if (v == 'delete') await _confirmDelete(m);
                                  },
                                  itemBuilder: (_) => [
                                    const PopupMenuItem(value: 'edit', child: Row(children: [Icon(Icons.edit), SizedBox(width: 8), Text('Modifier')])),
                                    const PopupMenuItem(value: 'delete', child: Row(children: [Icon(Icons.delete, color: Colors.red), SizedBox(width: 8), Text('Supprimer')])),
                                  ],
                                ),
                              ),
                            );
                          },
                        ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => _showCreateEditDialog(),
        backgroundColor: const Color(0xFF4CAF50),
        child: const Icon(Icons.add, color: Colors.white),
      ),
    );
  }
}

