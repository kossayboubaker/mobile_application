import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:projetmobile/pages/athlete/athlete_home_dashboard_view.dart';
import '../../models/training_program.dart';
import '../../models/utilisateur.dart';
import '../../models/workout.dart';
import '../../providers/athlete_dashboard_provider.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/coach_service.dart';
import '../../services/feature_content_repository.dart';
import '../../services/workout_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';
import '../../widgets/action_button.dart';
import '../../widgets/charts/sport_bi_charts.dart';
import '../../widgets/coach/coach_hub_card.dart';
import '../../widgets/common/sport_3d_poster_carousel.dart';
import '../../widgets/common/sport_3d_showcase_stage.dart';
import '../../widgets/common/sport_energy_ui.dart';
import '../../widgets/sport_category_card.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  List<Workout> _workouts = [];
  List<TrainingProgram> _coachPrograms = [];
  List<Utilisateur> _coachAthletes = [];
  late Future<List<SportCategory>> _categoriesFuture;
  bool _loadingBi = true;

  @override
  void initState() {
    super.initState();
    _categoriesFuture = _loadCategories();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _scaleAnimation = Tween<double>(begin: 0.96, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();
    _loadWorkspaceMetrics();
  }

  Future<List<SportCategory>> _loadCategories() async {
    final records = await const FeatureContentRepository().loadPublished(
      feature: 'home_categories',
    );
    return List.generate(
      records.length,
      (index) => SportCategory.fromContent(records[index], index),
    );
  }

  Future<void> _loadWorkspaceMetrics() async {
    try {
      final results = await Future.wait([
        WorkoutService().getAllWorkouts(),
        CoachService().getMyPrograms(),
        CoachService().getAthletesForCoach(),
      ]);
      if (mounted) {
        setState(() {
          _workouts = results[0] as List<Workout>;
          _coachPrograms = results[1] as List<TrainingProgram>;
          _coachAthletes = results[2] as List<Utilisateur>;
          _loadingBi = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingBi = false);
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  void _animateButton() {
    _animationController.reset();
    _animationController.forward();
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context, listen: false);
    if (auth.user?.role.toLowerCase().contains('athlete') ?? false) {
      return ChangeNotifierProvider<AthleteDashboardProvider>(
        create: (_) => AthleteDashboardProvider(auth),
        child: const AthleteHomeDashboardView(),
      );
    }

    final isCoach = auth.user?.role.toLowerCase().contains('coach') ?? false;
    final campaignRole = auth.user?.role.toLowerCase() ?? 'all';
    final totalCalories = _workouts.fold<int>(
      0,
      (sum, w) => sum + w.caloriesBurned,
    );

    final Map<String, int> diffCounts = {};
    for (final w in _workouts) {
      final key = w.difficulty.trim().isEmpty ? 'Autre' : w.difficulty.trim();
      diffCounts[key] = (diffCounts[key] ?? 0) + 1;
    }
    final diffSlices = diffCounts.entries.map((e) {
      return BiCategoryValue(
        label: e.key,
        value: e.value.toDouble(),
        color: SportEnergyColors.difficultyColor(e.key),
      );
    }).toList();

    final durationBars = _workouts.take(5).toList().asMap().entries.map((e) {
      return BiCategoryValue(
        label: e.value.name,
        value: e.value.durationMinutes.toDouble(),
        color: SportEnergyColors
            .chartSeries[e.key % SportEnergyColors.chartSeries.length],
      );
    }).toList();

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Sport Energy'),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.group_outlined,
              color: SportEnergyColors.lime,
            ),
            tooltip: 'Communauté',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.teams),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(SportEnergySpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ScaleTransition(
              scale: _scaleAnimation,
              child: Interactive3DTiltCard(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    StatusBadge(
                      label: isCoach ? 'ESPACE COACH PRO' : 'SPORT ENERGY',
                      icon: Icons.bolt_rounded,
                      color: SportEnergyColors.lime,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Bienvenue à Sport Energy !',
                      style: SportEnergyTextStyles.displayLarge,
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Pilotez vos programmes, suivez vos athlètes et explorez les performances.',
                      style: SportEnergyTextStyles.bodyMuted,
                    ),
                    const SizedBox(height: 16),
                    GradientActionButton(
                      label: 'OUVRIR LES PROGRAMMES',
                      icon: Icons.play_arrow_rounded,
                      onPressed: () {
                        _animateButton();
                        Navigator.pushNamed(context, AppRoutes.workouts);
                      },
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
            const Sport3DShowcaseStage(),
            const SizedBox(height: 16),
            const Sport3DPosterCarousel(),
            const SizedBox(height: 20),
            if (isCoach) const CoachHubCard(),
            const SectionHeader(title: 'Catégories'),
            const SizedBox(height: 12),
            _buildCategories(),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Campagnes'),
            const SizedBox(height: 12),
            Sport3DPosterCarousel(role: campaignRole),
            const SizedBox(height: 24),
            const SectionHeader(title: 'Tableau Power BI'),
            const SizedBox(height: 12),
            if (_loadingBi)
              const LoadingState()
            else ...[
              Row(
                children: [
                  Expanded(
                    child: BiKpiSparkCard(
                      label: 'Séances',
                      value: '${_workouts.length}',
                      icon: Icons.fitness_center,
                      accentColor: SportEnergyColors.lime,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BiKpiSparkCard(
                      label: isCoach ? 'Mes Prog.' : 'Athlètes',
                      value: isCoach
                          ? '${_coachPrograms.length}'
                          : '${_coachAthletes.length}',
                      icon: Icons.assignment_outlined,
                      accentColor: SportEnergyColors.emerald,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BiKpiSparkCard(
                      label: 'Kcal',
                      value: '$totalCalories',
                      icon: Icons.local_fire_department,
                      accentColor: SportEnergyColors.warning,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              BiChartCard(
                title: 'Durée des séances (min)',
                subtitle: 'Catalogue SQLite en direct',
                height: 185,
                child: BiBarComparisonChart(
                  items: durationBars,
                  unitSuffix: 'min',
                ),
              ),
              const SizedBox(height: 14),
              BiChartCard(
                title: 'Répartition par niveau',
                subtitle: '${_workouts.length} programme(s)',
                child: BiDonutBreakdownChart(
                  slices: diffSlices,
                  centerLabel: 'Total',
                ),
              ),
            ],
            const SizedBox(height: 24),
            const SectionHeader(title: 'Actions rapides'),
            const SizedBox(height: 12),
            Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                ActionButton(
                  icon: Icons.calendar_today,
                  label: 'Planning',
                  color: SportEnergyColors.info,
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.workouts),
                ),
                ActionButton(
                  icon: Icons.bar_chart,
                  label: 'Progrès BI',
                  color: SportEnergyColors.emerald,
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.progressCharts),
                ),
                ActionButton(
                  icon: Icons.group,
                  label: 'Communauté',
                  color: SportEnergyColors.warning,
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.teams),
                ),
                ActionButton(
                  icon: Icons.dynamic_feed,
                  label: 'Publications',
                  color: SportEnergyColors.info,
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.publications),
                ),
                ActionButton(
                  icon: Icons.menu_book,
                  label: 'Catalogue',
                  color: SportEnergyColors.emerald,
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.catalogue),
                ),
                ActionButton(
                  icon: Icons.settings,
                  label: 'Profil',
                  color: SportEnergyColors.lime,
                  onPressed: () =>
                      Navigator.pushNamed(context, AppRoutes.profile),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCategories() {
    return SizedBox(
      height: 112,
      child: FutureBuilder<List<SportCategory>>(
        future: _categoriesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text(
                'Les catégories ne peuvent pas être chargées.',
                style: SportEnergyTextStyles.bodyMuted,
              ),
            );
          }
          final categories = snapshot.data ?? const <SportCategory>[];
          if (categories.isEmpty) {
            return const Center(
              child: Text(
                'Aucune catégorie publiée.',
                style: SportEnergyTextStyles.bodyMuted,
              ),
            );
          }
          return ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: categories.length,
            itemBuilder: (context, index) =>
                SportCategoryCard(category: categories[index]),
          );
        },
      ),
    );
  }
}
