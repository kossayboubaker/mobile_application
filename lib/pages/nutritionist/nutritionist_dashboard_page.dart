import 'package:material_ui/material_ui.dart';
import '../../models/meal.dart';
import '../../models/utilisateur.dart';
import '../../services/database_helper.dart';
import '../../services/nutrition_service.dart';
import '../../services/user_directory_repository.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';
import '../../widgets/charts/sport_bi_charts.dart';
import '../../widgets/common/sport_energy_ui.dart';

class NutritionistDashboardPage extends StatefulWidget {
  const NutritionistDashboardPage({super.key});

  @override
  State<NutritionistDashboardPage> createState() =>
      _NutritionistDashboardPageState();
}

class _NutritionistDashboardPageState extends State<NutritionistDashboardPage> {
  final NutritionService _nutritionService = NutritionService();
  final DatabaseHelper _db = DatabaseHelper();
  List<Meal> _meals = [];
  List<Utilisateur> _athletes = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    await _nutritionService.init();
    final meals = await _nutritionService.getAllMeals();
    List<Utilisateur> users;
    try {
      users = await const UserDirectoryRepository().fetchByRole('Athlete');
    } catch (_) {
      try {
        users = await _db.getAllUsers();
      } catch (_) {
        users = const [];
      }
    }
    final athletes =
        users.where((u) => u.role.toLowerCase().contains('athlete')).toList();

    if (mounted) {
      setState(() {
        _meals = meals;
        _athletes = athletes;
        isLoading = false;
      });
    }
  }

  String _imcCategory(Utilisateur athlete) {
    if (athlete.weight == null ||
        athlete.height == null ||
        athlete.height! <= 0) {
      return 'N/A';
    }
    final h = athlete.height! / 100;
    final imc = athlete.weight! / (h * h);
    if (imc < 18.5) return 'Sous-poids';
    if (imc < 25) return 'Normal';
    if (imc < 30) return 'Surpoids';
    return 'Obésité';
  }

  @override
  Widget build(BuildContext context) {
    final avgCalories = _meals.isEmpty
        ? 0
        : (_meals.fold<int>(0, (s, m) => s + m.calories) / _meals.length)
            .round();
    final totalProtein = _meals.fold<double>(0, (s, m) => s + m.protein);
    final totalCarbs = _meals.fold<double>(0, (s, m) => s + m.carbs);
    final totalFats = _meals.fold<double>(0, (s, m) => s + m.fats);

    final macroSlices = [
      BiCategoryValue(
        label: 'Protéines',
        value: totalProtein,
        color: SportEnergyColors.lime,
      ),
      BiCategoryValue(
        label: 'Glucides',
        value: totalCarbs,
        color: SportEnergyColors.emerald,
      ),
      BiCategoryValue(
        label: 'Lipides',
        value: totalFats,
        color: SportEnergyColors.warning,
      ),
    ];

    final Map<String, int> imcCounts = {};
    for (final a in _athletes) {
      final cat = _imcCategory(a);
      imcCounts[cat] = (imcCounts[cat] ?? 0) + 1;
    }
    final imcBars = imcCounts.entries.toList().asMap().entries.map((entry) {
      return BiCategoryValue(
        label: entry.value.key,
        value: entry.value.value.toDouble(),
        color: SportEnergyColors
            .chartSeries[entry.key % SportEnergyColors.chartSeries.length],
      );
    }).toList();

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Nutritionniste BI'),
        centerTitle: false,
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded, color: SportEnergyColors.lime),
            onPressed: _loadStats,
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(SportEnergySpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Interactive3DTiltCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const StatusBadge(
                    label: 'NUTRITION ANALYTICS',
                    icon: Icons.eco_outlined,
                    color: SportEnergyColors.emerald,
                  ),
                  const SizedBox(height: SportEnergySpacing.md),
                  const Text(
                    'Bienvenue !',
                    style: SportEnergyTextStyles.displayLarge,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Pilotez vos plans nutritionnels et suivez les métriques de vos athlètes.',
                    style: SportEnergyTextStyles.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            if (!isLoading) ...[
              Row(
                children: [
                  Expanded(
                    child: BiKpiSparkCard(
                      icon: Icons.restaurant_menu,
                      label: 'Plats',
                      value: '${_meals.length}',
                      accentColor: SportEnergyColors.lime,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BiKpiSparkCard(
                      icon: Icons.people,
                      label: 'Athlètes',
                      value: '${_athletes.length}',
                      accentColor: SportEnergyColors.emerald,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BiKpiSparkCard(
                      icon: Icons.local_fire_department,
                      label: 'Kcal moy.',
                      value: '$avgCalories',
                      accentColor: SportEnergyColors.warning,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              BiChartCard(
                title: 'Balance Macros du Catalogue',
                subtitle: '${_meals.length} plat(s) enregistré(s)',
                child: BiDonutBreakdownChart(
                  slices: macroSlices,
                  centerLabel: 'g total',
                  emptyMessage: 'Ajoutez des plats pour voir la répartition.',
                ),
              ),
              const SizedBox(height: 16),
              BiChartCard(
                title: 'Distribution IMC des Athlètes',
                subtitle: '${_athletes.length} athlète(s)',
                height: 185,
                child: BiBarComparisonChart(
                  items: imcBars,
                  emptyMessage: 'Aucun athlète enregistré.',
                ),
              ),
            ] else
              const LoadingState(),

            const SizedBox(height: 24),
            const SectionHeader(title: 'Actions rapides'),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ActionTile(
                    icon: Icons.add_circle_outline,
                    label: 'Ajouter un plat',
                    onTap: () => Navigator.pushNamed(context, '/nutritionist/meals'),
                    color: SportEnergyColors.lime,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ActionTile(
                    icon: Icons.assignment_ind,
                    label: 'Voir les athlètes',
                    onTap: () =>
                        Navigator.pushNamed(context, '/nutritionist/athletes'),
                    color: SportEnergyColors.emerald,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 28),

            // Feature Cards
            Text(
              'Fonctionnalités',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _FeatureCard(
              icon: Icons.restaurant_menu,
              title: 'Gérer les plats',
              description: 'Créez, modifiez et supprimez les plans de repas',
              onTap: () => Navigator.pushNamed(context, '/nutritionist/meals'),
            ),
            const SizedBox(height: 12),
            _FeatureCard(
              icon: Icons.people,
              title: 'Liste des athlètes',
              description: 'Consultez les athlètes et assignez des plats',
              onTap: () => Navigator.pushNamed(context, '/nutritionist/athletes'),
            ),
            const SizedBox(height: 12),
            _FeatureCard(
              icon: Icons.analytics,
              title: 'Suivi nutritionnel',
              description: 'Analysez les plans nutritionnels assignés',
              onTap: () => Navigator.pushNamed(context, '/meal-plan'),
            ),
          ],
        ),
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final Color color;

  const _ActionTile({required this.icon, required this.label, required this.onTap, required this.color});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SportEnergyColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: SportEnergyColors.outline),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: color, size: 28),
              ),
              const SizedBox(height: 12),
              Text(
                label,
                textAlign: TextAlign.center,
                style: SportEnergyTextStyles.cardTitle.copyWith(fontSize: 13),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _FeatureCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onTap;

  const _FeatureCard({required this.icon, required this.title, required this.description, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: SportEnergyColors.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: SportEnergyColors.outline),
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: SportEnergyColors.lime.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(icon, color: SportEnergyColors.lime, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(title, style: SportEnergyTextStyles.cardTitle.copyWith(fontSize: 15)),
                    const SizedBox(height: 4),
                    Text(description, style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12)),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}
