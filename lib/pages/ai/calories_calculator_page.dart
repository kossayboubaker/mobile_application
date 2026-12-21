import 'package:material_ui/material_ui.dart';
import '../../data/dishes_data.dart';
import '../../routes/app_routes.dart';
import '../../services/ai_proxy_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/connectivity_banner.dart';
import '../../widgets/common/sport_energy_ui.dart';

class CaloriesCalculatorPage extends StatefulWidget {
  const CaloriesCalculatorPage({super.key});

  @override
  State<CaloriesCalculatorPage> createState() => _CaloriesCalculatorPageState();
}

class _CaloriesCalculatorPageState extends State<CaloriesCalculatorPage> {
  /// Each entry: {'name': String, 'portionG': double}
  final List<Map<String, dynamic>> selectedDishes = [];
  bool isLoading = false;
  String? result;
  final AiProxyService _aiService = AiProxyService();
  String searchQuery = '';

  bool _isDishSelected(String name) =>
      selectedDishes.any((d) => d['name'] == name);

  void _toggleDish(Dish dish) {
    setState(() {
      if (_isDishSelected(dish.name)) {
        selectedDishes.removeWhere((d) => d['name'] == dish.name);
      } else {
        selectedDishes.add({
          'name': dish.name,
          'portionG': dish.defaultPortionG,
        });
      }
    });
  }

  void _updatePortion(String dishName, double portionG) {
    setState(() {
      final idx = selectedDishes.indexWhere((d) => d['name'] == dishName);
      if (idx != -1) {
        selectedDishes[idx] = {'name': dishName, 'portionG': portionG};
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final filteredDishes = allDishes
        .where((dish) =>
            dish.name.toLowerCase().contains(searchQuery.toLowerCase()) ||
            dish.description.toLowerCase().contains(searchQuery.toLowerCase()))
        .toList();

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Calculateur de Calories'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ConnectivityBanner(),
              const SizedBox(height: 14),
              PrimaryActionButton(
                label: 'Ouvrir le calcul sourcé',
                icon: Icons.photo_camera_outlined,
                onPressed: () => Navigator.pushNamed(
                  context,
                  AppRoutes.mealPhotoAnalysis,
                ),
              ),
              const SizedBox(height: 22),
              TextField(
                style: const TextStyle(color: SportEnergyColors.textPrimary),
                onChanged: (value) => setState(() => searchQuery = value),
                decoration: const InputDecoration(
                  hintText: 'Rechercher un plat...',
                  prefixIcon: Icon(Icons.search, color: SportEnergyColors.lime),
                ),
              ),
              const SizedBox(height: 22),

              const SectionHeader(title: 'Sélectionnez les plats'),
              const SizedBox(height: 12),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 1.15,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: filteredDishes.length,
                itemBuilder: (context, index) {
                  final dish = filteredDishes[index];
                  final isSelected = _isDishSelected(dish.name);

                  return SportEnergyCard(
                    onTap: () => _toggleDish(dish),
                    elevated: isSelected,
                    borderColor: isSelected
                        ? SportEnergyColors.lime
                        : SportEnergyColors.outline,
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Text(
                          dish.emoji,
                          style: const TextStyle(fontSize: 30),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          dish.name,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: isSelected
                                ? SportEnergyColors.lime
                                : SportEnergyColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          dish.description,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 10.5),
                        ),
                      ],
                    ),
                  );
                },
              ),
              const SizedBox(height: 22),

              // Selected Dishes Summary with Portion Sliders
              if (selectedDishes.isNotEmpty) ...[
                SportEnergyCard(
                  elevated: true,
                  borderColor: SportEnergyColors.lime.withValues(alpha: 0.45),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Plats sélectionnés (${selectedDishes.length})',
                        style: SportEnergyTextStyles.cardTitle.copyWith(
                          color: SportEnergyColors.lime,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ...selectedDishes.map((d) {
                        final name = d['name'] as String;
                        final portionG = (d['portionG'] as num).toDouble();
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    name,
                                    style: SportEnergyTextStyles.body.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${portionG.toStringAsFixed(0)} g',
                                  style: SportEnergyTextStyles.metricMedium.copyWith(
                                    fontSize: 14,
                                    color: SportEnergyColors.lime,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                GestureDetector(
                                  onTap: () {
                                    setState(() {
                                      selectedDishes
                                          .removeWhere((e) => e['name'] == name);
                                    });
                                  },
                                  child: const Icon(
                                    Icons.close,
                                    color: SportEnergyColors.textSecondary,
                                    size: 18,
                                  ),
                                ),
                              ],
                            ),
                            Slider(
                              value: portionG,
                              min: 50,
                              max: 500,
                              divisions: 90,
                              activeColor: SportEnergyColors.lime,
                              inactiveColor: SportEnergyColors.outline,
                              label: '${portionG.toStringAsFixed(0)} g',
                              onChanged: (val) => _updatePortion(name, val),
                            ),
                            const Divider(height: 8),
                          ],
                        );
                      }),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Calculate Button
              if (selectedDishes.isNotEmpty)
                PrimaryActionButton(
                  label: isLoading ? 'Calcul en cours...' : 'Calculer les calories',
                  icon: Icons.calculate_outlined,
                  isLoading: isLoading,
                  onPressed: isLoading ? null : _calculateCalories,
                ),

              const SizedBox(height: 20),

              // Result Display
              if (result != null) ...[
                SportEnergyCard(
                  elevated: true,
                  borderColor: SportEnergyColors.success.withValues(alpha: 0.6),
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Row(
                        children: [
                          Icon(
                            Icons.check_circle,
                            color: SportEnergyColors.success,
                            size: 22,
                          ),
                          SizedBox(width: 8),
                          Text(
                            'Résultat du calcul',
                            style: SportEnergyTextStyles.cardTitle,
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),
                      Text(
                        result!,
                        style: SportEnergyTextStyles.body.copyWith(height: 1.55),
                      ),
                    ],
                  ),
                ),
              ],

              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _calculateCalories() async {
    setState(() => isLoading = true);
    try {
      final response = await _aiService.calculateCalories(selectedDishes);
      setState(() => result = response);
    } catch (e) {
      setState(() => result = 'Erreur: $e');
    } finally {
      setState(() => isLoading = false);
    }
  }
}
