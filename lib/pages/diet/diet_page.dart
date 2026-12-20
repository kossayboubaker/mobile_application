import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/nutrition_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';
import '../../widgets/charts/sport_bi_charts.dart';
import '../../widgets/common/sport_energy_ui.dart';

class DietPage extends StatefulWidget {
  const DietPage({super.key});

  @override
  State<DietPage> createState() => _DietPageState();
}

class _DietPageState extends State<DietPage> {
  int _assignedMealsCount = 0;
  int _assignedCalories = 0;
  double _assignedProteins = 0;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadNutritionSummary();
  }

  Future<void> _loadNutritionSummary() async {
    final userId =
        Provider.of<AuthProvider>(context, listen: false).user?.idUtilisateur;
    if (userId == null) {
      if (mounted) setState(() => _loading = false);
      return;
    }

    try {
      final service = NutritionService();
      await service.init();
      final meals = await service.getMealsForAthlete(userId);
      int kcal = 0;
      double protein = 0;
      for (final m in meals) {
        kcal += (m['calories'] as num?)?.toInt() ?? 0;
        protein += (m['protein'] as num?)?.toDouble() ?? 0.0;
      }
      if (mounted) {
        setState(() {
          _assignedMealsCount = meals.length;
          _assignedCalories = kcal;
          _assignedProteins = protein;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(title: const Text('Nutrition')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(SportEnergySpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Interactive3DTiltCard(
              glowColor: SportEnergyColors.emerald,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const StatusBadge(
                    label: 'NUTRITION & HYDRATATION',
                    icon: Icons.eco_outlined,
                    color: SportEnergyColors.emerald,
                  ),
                  const SizedBox(height: SportEnergySpacing.md),
                  const Text(
                    'Votre Nutrition',
                    style: SportEnergyTextStyles.displayLarge,
                  ),
                  const SizedBox(height: 6),
                  const Text(
                    'Suivez votre alimentation, hydratation et plans assignés.',
                    style: SportEnergyTextStyles.bodyMuted,
                  ),
                ],
              ),
            ),
            const SizedBox(height: SportEnergySpacing.xl),
            const SectionHeader(title: 'Résumé Assigné'),
            const SizedBox(height: SportEnergySpacing.md),
            if (_loading)
              const LoadingState()
            else
              Row(
                children: [
                  Expanded(
                    child: BiKpiSparkCard(
                      label: 'Plats assignés',
                      value: '$_assignedMealsCount',
                      icon: Icons.restaurant_menu_rounded,
                      accentColor: SportEnergyColors.lime,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BiKpiSparkCard(
                      label: 'Calories',
                      value: '$_assignedCalories',
                      icon: Icons.local_fire_department_rounded,
                      accentColor: SportEnergyColors.warning,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BiKpiSparkCard(
                      label: 'Protéines',
                      value: '${_assignedProteins.toStringAsFixed(0)}g',
                      icon: Icons.bolt_rounded,
                      accentColor: SportEnergyColors.emerald,
                    ),
                  ),
                ],
              ),
            const SizedBox(height: SportEnergySpacing.xl),
            const SectionHeader(title: 'Outils Nutrition'),
            const SizedBox(height: SportEnergySpacing.md),
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: SportEnergySpacing.md,
              mainAxisSpacing: SportEnergySpacing.md,
              childAspectRatio: 1.2,
              children: [
                _DietTile(
                  title: 'Plan Repas',
                  icon: Icons.restaurant_menu_rounded,
                  accent: SportEnergyColors.lime,
                  onTap: () => Navigator.pushNamed(context, '/meal-plan'),
                ),
                _DietTile(
                  title: 'Conseils',
                  icon: Icons.lightbulb_outline_rounded,
                  accent: SportEnergyColors.info,
                  onTap: () => Navigator.pushNamed(context, '/nutrition-tips'),
                ),
                _DietTile(
                  title: 'Suivi Eau',
                  icon: Icons.water_drop_outlined,
                  accent: SportEnergyColors.emerald,
                  onTap: () => Navigator.pushNamed(context, '/water-tracker'),
                ),
                _DietTile(
                  title: 'Calories',
                  icon: Icons.local_fire_department_outlined,
                  accent: SportEnergyColors.warning,
                  onTap: () => Navigator.pushNamed(context, '/calories'),
                ),
                _DietTile(
                  title: 'Mode Ramadan',
                  icon: Icons.nightlight_round,
                  accent: SportEnergyColors.limeMuted,
                  onTap: () => Navigator.pushNamed(context, '/ramadan-mode'),
                ),
                _DietTile(
                  title: 'Mon Journal',
                  icon: Icons.menu_book_rounded,
                  accent: SportEnergyColors.violet,
                  onTap: () => Navigator.pushNamed(context, '/diet/meal-journal'),
                ),
                _DietTile(
                  title: 'Scan Produit',
                  icon: Icons.qr_code_scanner_rounded,
                  accent: SportEnergyColors.info,
                  onTap: () => Navigator.pushNamed(context, '/diet/barcode-scan'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DietTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final Color accent;
  final VoidCallback onTap;

  const _DietTile({
    required this.title,
    required this.icon,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SportEnergyCard(
      onTap: onTap,
      padding: const EdgeInsets.all(SportEnergySpacing.md),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(11),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: SportEnergyRadius.mdAll,
            ),
            child: Icon(icon, size: 26, color: accent),
          ),
          const SizedBox(height: SportEnergySpacing.sm),
          Text(
            title,
            style: SportEnergyTextStyles.cardTitle.copyWith(fontSize: 14),
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
