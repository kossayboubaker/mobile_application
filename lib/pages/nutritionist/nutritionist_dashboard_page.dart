import 'package:material_ui/material_ui.dart';
import '../../services/nutrition_service.dart';
import '../../services/database_helper.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';

class NutritionistDashboardPage extends StatefulWidget {
  const NutritionistDashboardPage({super.key});

  @override
  State<NutritionistDashboardPage> createState() => _NutritionistDashboardPageState();
}

class _NutritionistDashboardPageState extends State<NutritionistDashboardPage> {
  final NutritionService _nutritionService = NutritionService();
  final DatabaseHelper _db = DatabaseHelper();
  int mealsCount = 0;
  int athletesCount = 0;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadStats();
  }

  Future<void> _loadStats() async {
    await _nutritionService.init();
    final meals = await _nutritionService.getAllMeals();
    final users = await _db.getAllUsers();
    final athletes = users.where((u) => u.role.toLowerCase().contains('athlete')).toList();

    setState(() {
      mealsCount = meals.length;
      athletesCount = athletes.length;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Tableau de bord Nutritionniste'),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Welcome Card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: SportEnergyColors.surfaceElevated,
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: SportEnergyColors.lime.withValues(alpha: 0.35),
                ),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Bienvenue !',
                    style: SportEnergyTextStyles.displayLarge,
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Gérez les plans nutritionnels de vos athlètes',
                    style: SportEnergyTextStyles.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Stats Row
            if (!isLoading)
              Row(
                children: [
                  Expanded(
                    child: _StatCard(
                      icon: Icons.restaurant_menu,
                      label: 'Plats',
                      value: mealsCount.toString(),
                      color: SportEnergyColors.warning,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _StatCard(
                      icon: Icons.people,
                      label: 'Athlètes',
                      value: athletesCount.toString(),
                      color: SportEnergyColors.lime,
                    ),
                  ),
                ],
              )
            else
              Row(
                children: [
                  Expanded(child: Container(height: 100, decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: SportEnergyColors.surface))),
                  const SizedBox(width: 12),
                  Expanded(child: Container(height: 100, decoration: BoxDecoration(borderRadius: BorderRadius.circular(12), color: SportEnergyColors.surface))),
                ],
              ),

            const SizedBox(height: 28),

            // Quick Actions
            Text(
              'Actions rapides',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _ActionTile(
                    icon: Icons.add_circle_outline,
                    label: 'Ajouter un plat',
                    onTap: () => Navigator.pushNamed(context, '/nutritionist/meals'),
                    color: Colors.orange,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _ActionTile(
                    icon: Icons.assignment_ind,
                    label: 'Voir les athlètes',
                    onTap: () => Navigator.pushNamed(context, '/nutritionist/athletes'),
                    color: Colors.blue,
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

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({required this.icon, required this.label, required this.value, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SportEnergyColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: SportEnergyColors.outline),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 12),
          Text(value, style: SportEnergyTextStyles.metricLarge),
          const SizedBox(height: 4),
          Text(label, style: SportEnergyTextStyles.bodyMuted),
        ],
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
