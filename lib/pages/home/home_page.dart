import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../providers/athlete_dashboard_provider.dart';
import '../../widgets/coach/coach_hub_card.dart';
import 'package:projetmobile/pages/athlete/athlete_home_dashboard_view.dart';
import '../../widgets/sport_category_card.dart';
import '../../widgets/action_button.dart';
import '../../widgets/stat_card.dart';
import '../../routes/app_routes.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/sport_energy_ui.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;

  // UTILISEZ SportCategory DEPUIS LE FICHIER IMPORTÉ
  final List<SportCategory> categories = [
    SportCategory('Fitness', Icons.fitness_center, const Color(0xFF4285F4)),
    SportCategory('Running', Icons.directions_run, const Color(0xFFEA4335)),
    SportCategory('Yoga', Icons.self_improvement, const Color(0xFFFBBC05)),
    SportCategory('Cycling', Icons.directions_bike, const Color(0xFF34A853)),
    SportCategory('Swimming', Icons.pool, const Color(0xFF9B59B6)),
  ];

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 500),
    );
    _scaleAnimation = Tween<double>(begin: 0.95, end: 1.0).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _animationController.forward();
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
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Sport Energy'),
        actions: [
          IconButton(
            icon: const Icon(Icons.group_outlined, color: SportEnergyColors.lime),
            tooltip: 'Communauté',
            onPressed: () => Navigator.pushNamed(context, AppRoutes.teams),
          ),
        ],
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header avec animation
              ScaleTransition(
                scale: _scaleAnimation,
                child: SportEnergyCard(
                  elevated: true,
                  borderColor: SportEnergyColors.lime.withValues(alpha: 0.35),
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const StatusBadge(
                        label: 'SPORT ENERGY',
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
                        'Découvrez nos programmes d\'entraînement et défiez vos limites !',
                        style: SportEnergyTextStyles.bodyMuted,
                      ),
                      if (!(auth.user?.role.toLowerCase().contains('athlete') ?? false)) ...[
                        const SizedBox(height: 16),
                        PrimaryActionButton(
                          label: 'COMMENCER MAINTENANT',
                          icon: Icons.play_arrow_rounded,
                          onPressed: () {
                            _animateButton();
                            Navigator.pushNamed(context, AppRoutes.workouts);
                          },
                        ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),
              if (auth.user?.role.toLowerCase().contains('coach') ?? false)
                const CoachHubCard(),

              // Catégories de sport
              const SectionHeader(title: 'Catégories'),
              const SizedBox(height: 12),
              SizedBox(
                height: 112,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: categories.length,
                  itemBuilder: (context, index) {
                    return SportCategoryCard(category: categories[index]);
                  },
                ),
              ),
              const SizedBox(height: 24),

              // Programme du jour
              const SectionHeader(title: 'Programme du jour'),
              const SizedBox(height: 12),
              SportEnergyCard(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Container(
                      width: 72,
                      height: 72,
                      decoration: BoxDecoration(
                        color: SportEnergyColors.lime.withValues(alpha: 0.14),
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: SportEnergyColors.lime.withValues(alpha: 0.35),
                        ),
                      ),
                      child: const Icon(
                        Icons.directions_run,
                        size: 36,
                        color: SportEnergyColors.lime,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text(
                            'Course à intervalle',
                            style: SportEnergyTextStyles.cardTitle,
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            '30 minutes • Niveau Intermédiaire',
                            style: SportEnergyTextStyles.bodyMuted,
                          ),
                          const SizedBox(height: 10),
                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: const LinearProgressIndicator(
                              value: 0.7,
                              minHeight: 7,
                              backgroundColor: SportEnergyColors.surfaceElevated,
                              valueColor: AlwaysStoppedAnimation<Color>(
                                SportEnergyColors.lime,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 24),

              // Boutons d'action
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
                    onPressed: () {
                      _animateButton();
                      Navigator.pushNamed(context, AppRoutes.workouts);
                    },
                  ),
                  ActionButton(
                    icon: Icons.bar_chart,
                    label: 'Progrès',
                    color: SportEnergyColors.success,
                    onPressed: () {
                      _animateButton();
                      Navigator.pushNamed(context, AppRoutes.progressCharts);
                    },
                  ),
                  ActionButton(
                    icon: Icons.group,
                    label: 'Communauté',
                    color: SportEnergyColors.warning,
                    onPressed: () {
                      _animateButton();
                      Navigator.pushNamed(context, AppRoutes.teams);
                    },
                  ),
                  ActionButton(
                    icon: Icons.settings,
                    label: 'Profil',
                    color: SportEnergyColors.lime,
                    onPressed: () {
                      _animateButton();
                      Navigator.pushNamed(context, AppRoutes.profile);
                    },
                  ),
                ],
              ),
              const SizedBox(height: 24),

              // Statistiques
              const SectionHeader(title: 'Aperçu Général'),
              const SizedBox(height: 12),
              GridView.count(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                crossAxisCount: 2,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                children: const [
                  StatCard(
                    title: 'Distance',
                    value: '156 km',
                    icon: Icons.directions_run,
                    color: SportEnergyColors.info,
                  ),
                  StatCard(
                    title: 'Calories',
                    value: '12,450',
                    icon: Icons.local_fire_department,
                    color: SportEnergyColors.warning,
                  ),
                  StatCard(
                    title: 'Temps',
                    value: '42 h',
                    icon: Icons.timer,
                    color: SportEnergyColors.lime,
                  ),
                  StatCard(
                    title: 'Défi',
                    value: '8/10',
                    icon: Icons.emoji_events,
                    color: SportEnergyColors.success,
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ⚠️ SUPPRIMEZ CETTE CLASSE - ELLE EST DÉJÀ DANS sport_category_card.dart
// class SportCategory {
//   final String name;
//   final IconData icon;
//   final Color color;
//
//   SportCategory(this.name, this.icon, this.color);
// }