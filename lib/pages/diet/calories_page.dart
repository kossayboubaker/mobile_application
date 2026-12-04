import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';

class CaloriesPage extends StatefulWidget {
  const CaloriesPage({super.key});

  @override
  State<CaloriesPage> createState() => _CaloriesPageState();
}

class _CaloriesPageState extends State<CaloriesPage> {
  final List<FoodItem> _foodItems = [];
  double _totalCalories = 0;
  double _dailyGoal = 2000;
  final List<FoodItem> _commonFoods = [
    FoodItem(name: 'Pomme', calories: 52, category: 'Fruits'),
    FoodItem(name: 'Banane', calories: 89, category: 'Fruits'),
    FoodItem(name: 'Poulet grillé (100g)', calories: 165, category: 'Protéines'),
    FoodItem(name: 'Riz brun (100g)', calories: 111, category: 'Céréales'),
    FoodItem(name: 'Œuf', calories: 78, category: 'Protéines'),
    FoodItem(name: 'Avocat', calories: 160, category: 'Fruits'),
    FoodItem(name: 'Pain complet', calories: 265, category: 'Céréales'),
    FoodItem(name: 'Saumon (100g)', calories: 208, category: 'Protéines'),
    FoodItem(name: 'Brocoli (100g)', calories: 34, category: 'Légumes'),
    FoodItem(name: 'Yaourt grec', calories: 59, category: 'Laitage'),
  ];

  void _addFoodItem(FoodItem foodItem) {
    setState(() {
      _foodItems.add(foodItem);
      _totalCalories += foodItem.calories;
    });
  }

  void _removeFoodItem(int index) {
    setState(() {
      _totalCalories -= _foodItems[index].calories;
      _foodItems.removeAt(index);
    });
  }

  void _clearAllFoods() {
    setState(() {
      _foodItems.clear();
      _totalCalories = 0;
    });
  }

  void _showAddFoodDialog() {
    showDialog(
      context: context,
      builder: (context) => AddFoodDialog(
        commonFoods: _commonFoods,
        onAdd: _addFoodItem,
      ),
    );
  }

  void _showQuickAddDialog() {
    showModalBottomSheet(
      context: context,
      builder: (context) => QuickAddBottomSheet(
        commonFoods: _commonFoods,
        onAdd: _addFoodItem,
      ),
    );
  }

  void _showGoalSettingDialog() {
    showDialog(
      context: context,
      builder: (context) => GoalSettingDialog(
        currentGoal: _dailyGoal,
        onGoalChanged: (newGoal) {
          setState(() {
            _dailyGoal = newGoal;
          });
        },
      ),
    );
  }

  double get _progressPercentage {
    return _totalCalories / _dailyGoal;
  }

  Color get _progressColor {
    if (_progressPercentage < 0.7) return Colors.green;
    if (_progressPercentage < 0.9) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Suivi des Calories'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: _showGoalSettingDialog,
            tooltip: 'Objectif quotidien',
          ),
          if (_foodItems.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete),
              onPressed: _clearAllFoods,
              tooltip: 'Effacer tout',
            ),
        ],
      ),
      body: Column(
        children: [
          // Carte de progression
          Card(
            margin: const EdgeInsets.all(16),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  const Text(
                    'Calories Consommées',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 16),
                  // Cercle de progression
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 150,
                        height: 150,
                        child: CircularProgressIndicator(
                          value: _progressPercentage.clamp(0.0, 1.0),
                          strokeWidth: 12,
                          backgroundColor: SportEnergyColors.surfaceElevated,
                          valueColor: AlwaysStoppedAnimation<Color>(_progressColor),
                        ),
                      ),
                      Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            '${_totalCalories.toInt()}',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: SportEnergyColors.lime,
                            ),
                          ),
                          Text(
                            '/ ${_dailyGoal.toInt()} cal',
                            style: const TextStyle(
                              fontSize: 14,
                              color: SportEnergyColors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${(_progressPercentage * 100).toInt()}%',
                            style: TextStyle(
                              fontSize: 12,
                              color: _progressColor,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  // Statistiques rapides
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      _buildStatItem('${_foodItems.length}', 'Aliments'),
                      _buildStatItem('${(_dailyGoal - _totalCalories).toInt()}', 'Reste'),
                      _buildStatItem(_getMealCount().toString(), 'Repas'),
                    ],
                  ),
                ],
              ),
            ),
          ),

          // Répartition par catégorie
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                const Text(
                  'Répartition:',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _buildCategoryDistribution(),
                ),
              ],
            ),
          ),

          const SizedBox(height: 16),

          // Liste des aliments
          Expanded(
            child: _foodItems.isEmpty
                ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.restaurant,
                    size: 64,
                    color: SportEnergyColors.textSecondary,
                  ),
                  SizedBox(height: 16),
                  Text(
                    'Aucun aliment ajouté',
                    style: TextStyle(
                      fontSize: 18,
                      color: SportEnergyColors.textSecondary,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Appuyez sur + pour commencer',
                    style: TextStyle(
                      color: SportEnergyColors.textSecondary,
                    ),
                  ),
                ],
              ),
            )
                : ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: _foodItems.length,
              itemBuilder: (context, index) {
                final foodItem = _foodItems[index];
                return _buildFoodItemCard(foodItem, index);
              },
            ),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisAlignment: MainAxisAlignment.end,
        children: [
          FloatingActionButton.small(
            onPressed: _showQuickAddDialog,
            backgroundColor: Colors.orange,
            foregroundColor: Colors.white,
            heroTag: 'quick_add',
            child: const Icon(Icons.fastfood),
          ),
          const SizedBox(height: 8),
          FloatingActionButton(
            onPressed: _showAddFoodDialog,
            backgroundColor: SportEnergyColors.lime,
            foregroundColor: SportEnergyColors.onLime,
            child: const Icon(Icons.add),
          ),
        ],
      ),
    );
  }

  Widget _buildStatItem(String value, String label) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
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

  Widget _buildCategoryDistribution() {
    final categoryTotals = <String, double>{};

    for (final food in _foodItems) {
      categoryTotals.update(
        food.category,
            (value) => value + food.calories,
        ifAbsent: () => food.calories,
      );
    }

    if (categoryTotals.isEmpty) {
      return const Text(
        'Aucune donnée',
        style: TextStyle(color: SportEnergyColors.textSecondary),
      );
    }

    return Wrap(
      spacing: 8,
      runSpacing: 4,
      children: categoryTotals.entries.map((entry) {
        return Chip(
          label: Text('${entry.key}: ${entry.value.toInt()}cal'),
          backgroundColor: _getCategoryColor(entry.key),
          labelStyle: const TextStyle(fontSize: 12, color: SportEnergyColors.textPrimary),
        );
      }).toList(),
    );
  }

  Color _getCategoryColor(String category) {
    switch (category) {
      case 'Fruits':
        return Colors.green;
      case 'Protéines':
        return Colors.red;
      case 'Céréales':
        return Colors.amber;
      case 'Légumes':
        return Colors.lightGreen;
      case 'Laitage':
        return Colors.blue;
      default:
        return SportEnergyColors.textSecondary;
    }
  }

  Widget _buildFoodItemCard(FoodItem foodItem, int index) {
    return Card(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        leading: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: _getCategoryColor(foodItem.category).withValues(alpha: 0.2),
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.restaurant,
            color: _getCategoryColor(foodItem.category),
          ),
        ),
        title: Text(foodItem.name),
        subtitle: Text('${foodItem.category} • ${foodItem.calories.toInt()} calories'),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              '${foodItem.calories.toInt()}',
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                color: SportEnergyColors.lime,
              ),
            ),
            const SizedBox(width: 8),
            IconButton(
              icon: const Icon(Icons.delete, color: Colors.red, size: 20),
              onPressed: () => _removeFoodItem(index),
            ),
          ],
        ),
      ),
    );
  }

  int _getMealCount() {
    // Simuler le nombre de repas basé sur le nombre d'aliments
    if (_foodItems.isEmpty) return 0;
    if (_foodItems.length <= 3) return 1;
    if (_foodItems.length <= 6) return 2;
    return 3;
  }
}

class FoodItem {
  final String name;
  final double calories;
  final String category;

  FoodItem({
    required this.name,
    required this.calories,
    required this.category,
  });
}

class AddFoodDialog extends StatefulWidget {
  final List<FoodItem> commonFoods;
  final Function(FoodItem) onAdd;

  const AddFoodDialog({
    super.key,
    required this.commonFoods,
    required this.onAdd,
  });

  @override
  State<AddFoodDialog> createState() => _AddFoodDialogState();
}

class _AddFoodDialogState extends State<AddFoodDialog> {
  final _nameController = TextEditingController();
  final _caloriesController = TextEditingController();
  String _selectedCategory = 'Fruits';
  final List<String> _categories = [
    'Fruits',
    'Protéines',
    'Céréales',
    'Légumes',
    'Laitage',
    'Autre'
  ];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Ajouter un Aliment'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Aliments courants
            const Text(
              'Aliments courants:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 100,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: widget.commonFoods.length,
                itemBuilder: (context, index) {
                  final food = widget.commonFoods[index];
                  return InkWell(
                    onTap: () {
                      widget.onAdd(food);
                      Navigator.pop(context);
                    },
                    child: Container(
                      margin: const EdgeInsets.only(right: 8),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.green[50],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            food.name,
                            style: const TextStyle(fontSize: 12),
                          ),
                          Text(
                            '${food.calories.toInt()}cal',
                            style: const TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.bold,
                              color: SportEnergyColors.lime,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            const Divider(),
            const SizedBox(height: 16),
            // Formulaire personnalisé
            TextField(
              controller: _nameController,
              decoration: const InputDecoration(
                labelText: 'Nom de l\'aliment',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _caloriesController,
              decoration: const InputDecoration(
                labelText: 'Calories',
                border: OutlineInputBorder(),
                suffixText: 'cal',
              ),
              keyboardType: TextInputType.number,
            ),
            const SizedBox(height: 16),
            DropdownButtonFormField(
              initialValue: _selectedCategory,
              items: _categories.map((category) {
                return DropdownMenuItem(
                  value: category,
                  child: Text(category),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedCategory = value!;
                });
              },
              decoration: const InputDecoration(
                labelText: 'Catégorie',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: () {
            if (_nameController.text.isNotEmpty &&
                _caloriesController.text.isNotEmpty) {
              final foodItem = FoodItem(
                name: _nameController.text,
                calories: double.parse(_caloriesController.text),
                category: _selectedCategory,
              );
              widget.onAdd(foodItem);
              Navigator.pop(context);
            }
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: SportEnergyColors.lime,
            foregroundColor: SportEnergyColors.onLime,
          ),
          child: const Text('Ajouter'),
        ),
      ],
    );
  }
}

class QuickAddBottomSheet extends StatelessWidget {
  final List<FoodItem> commonFoods;
  final Function(FoodItem) onAdd;

  const QuickAddBottomSheet({
    super.key,
    required this.commonFoods,
    required this.onAdd,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Ajout Rapide',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 3,
              crossAxisSpacing: 8,
              mainAxisSpacing: 8,
              childAspectRatio: 1.2,
            ),
            itemCount: commonFoods.length,
            itemBuilder: (context, index) {
              final food = commonFoods[index];
              return Card(
                child: InkWell(
                  onTap: () {
                    onAdd(food);
                    Navigator.pop(context);
                  },
                  child: Padding(
                    padding: const EdgeInsets.all(8),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          food.name,
                          style: const TextStyle(fontSize: 12),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${food.calories.toInt()}cal',
                          style: const TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: SportEnergyColors.lime,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}

class GoalSettingDialog extends StatefulWidget {
  final double currentGoal;
  final Function(double) onGoalChanged;

  const GoalSettingDialog({
    super.key,
    required this.currentGoal,
    required this.onGoalChanged,
  });

  @override
  State<GoalSettingDialog> createState() => _GoalSettingDialogState();
}

class _GoalSettingDialogState extends State<GoalSettingDialog> {
  late double _goal;

  @override
  void initState() {
    super.initState();
    _goal = widget.currentGoal;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Objectif Calorique Quotidien'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${_goal.toInt()} calories',
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: SportEnergyColors.lime,
            ),
          ),
          const SizedBox(height: 16),
          Slider(
            value: _goal,
            min: 1000,
            max: 4000,
            divisions: 30,
            label: _goal.toInt().toString(),
            onChanged: (value) {
              setState(() {
                _goal = value;
              });
            },
          ),
          const SizedBox(height: 8),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('1000 cal'),
              Text('4000 cal'),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Annuler'),
        ),
        ElevatedButton(
          onPressed: () {
            widget.onGoalChanged(_goal);
            Navigator.pop(context);
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: SportEnergyColors.lime,
            foregroundColor: SportEnergyColors.onLime,
          ),
          child: const Text('Sauvegarder'),
        ),
      ],
    );
  }
}