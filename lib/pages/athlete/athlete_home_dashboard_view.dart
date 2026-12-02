import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import '../../providers/athlete_dashboard_provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/workout_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/connectivity_banner.dart';
import '../../widgets/common/sport_energy_ui.dart';

class AthleteHomeDashboardView extends StatelessWidget {
  const AthleteHomeDashboardView({super.key});

  void _showAssignedWorkouts(BuildContext context, String athleteId) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Mes entraînements assignés'),
        content: SizedBox(
          width: double.maxFinite,
          child: FutureBuilder(
            future: WorkoutService().getProgramsForAthlete(athleteId),
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting) {
                return const SizedBox(height: 120, child: LoadingState());
              }
              if (snapshot.hasError) {
                return ErrorState(message: 'Erreur : ${snapshot.error}');
              }
              final workouts = snapshot.data ?? [];
              if (workouts.isEmpty) {
                return const EmptyState(
                  icon: Icons.fitness_center,
                  title: 'Aucun entraînement assigné',
                );
              }
              return ListView.builder(
                shrinkWrap: true,
                itemCount: workouts.length,
                itemBuilder: (context, index) {
                  final workout = workouts[index];
                  return SportEnergyCard(
                    margin: const EdgeInsets.only(bottom: 10),
                    padding: const EdgeInsets.all(12),
                    onTap: () {
                      Navigator.pop(ctx);
                      Navigator.pushNamed(
                        context,
                        '/workout/detail',
                        arguments: workout.id,
                      );
                    },
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                workout.name,
                                style: SportEnergyTextStyles.cardTitle.copyWith(fontSize: 15),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                workout.description,
                                style: SportEnergyTextStyles.bodyMuted,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 10),
                        StatusBadge(
                          label: '${workout.totalDuration} min',
                          color: SportEnergyColors.lime,
                        ),
                      ],
                    ),
                  );
                },
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AthleteDashboardProvider>(
      builder: (context, dashboard, _) {
        if (dashboard.isLoading) {
          return const Scaffold(
            backgroundColor: SportEnergyColors.background,
            body: LoadingState(message: 'Chargement de votre tableau de bord...'),
          );
        }
        if (dashboard.errorMessage != null) {
          return Scaffold(
            backgroundColor: SportEnergyColors.background,
            body: ErrorState(
              message: dashboard.errorMessage!,
              onRetry: dashboard.loadDashboard,
            ),
          );
        }

        final user = Provider.of<AuthProvider>(context, listen: false).user!;
        final today = dashboard.todayWorkout;

        return Scaffold(
          backgroundColor: SportEnergyColors.background,
          appBar: AppBar(
            title: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Bonjour, ${user.prenom}',
                  style: SportEnergyTextStyles.headline,
                ),
                const Text(
                  'PRÊT POUR L’EFFORT',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.4,
                    color: SportEnergyColors.lime,
                  ),
                ),
              ],
            ),
            actions: [
              IconButton(
                icon: const Icon(Icons.accessibility_new_rounded, color: SportEnergyColors.lime),
                tooltip: 'Carte musculaire 3D',
                onPressed: () => Navigator.pushNamed(context, '/athlete/muscle-map'),
              ),
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const ConnectivityBanner(),

                // Today's Hero Card with Progress Ring
                SportEnergyCard(
                  elevated: true,
                  borderColor: SportEnergyColors.lime.withValues(alpha: 0.35),
                  padding: const EdgeInsets.all(18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                StatusBadge(
                                  label: today != null ? 'SÉANCE DU JOUR' : 'RÉCUPÉRATION',
                                  icon: today != null
                                      ? Icons.local_fire_department
                                      : Icons.nights_stay_outlined,
                                  color: today != null
                                      ? SportEnergyColors.lime
                                      : SportEnergyColors.info,
                                ),
                                const SizedBox(height: 10),
                                Text(
                                  today != null
                                      ? today.name
                                      : 'Jour de repos actif',
                                  style: SportEnergyTextStyles.headline,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                if (today != null) ...[
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 12,
                                    runSpacing: 6,
                                    children: [
                                      _HeroMeta(
                                        icon: Icons.timer_outlined,
                                        text: '${today.durationMinutes} min',
                                      ),
                                      _HeroMeta(
                                        icon: Icons.trending_up,
                                        text: today.difficulty,
                                      ),
                                    ],
                                  ),
                                ],
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          ProgressRing(
                            progress: dashboard.goalProgress,
                            size: 74,
                            subLabel: 'Objectif',
                          ),
                        ],
                      ),
                      if (today != null) ...[
                        const SizedBox(height: 16),
                        PrimaryActionButton(
                          label: 'Commencer maintenant',
                          icon: Icons.play_arrow_rounded,
                          onPressed: () {
                            Navigator.pushNamed(
                              context,
                              '/athlete/active_session',
                              arguments: today,
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),

                const SizedBox(height: 24),
                const SectionHeader(title: 'Mon Progrès'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: MetricCard(
                        icon: Icons.fitness_center,
                        value: '${dashboard.workoutsThisWeek}',
                        label: 'Séances / sem.',
                        accentColor: SportEnergyColors.lime,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MetricCard(
                        icon: Icons.local_fire_department,
                        value: '${dashboard.caloriesBurned}',
                        label: 'Calories',
                        accentColor: SportEnergyColors.warning,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: MetricCard(
                        icon: Icons.flag_outlined,
                        value: '${(dashboard.goalProgress * 100).round()}%',
                        label: 'Objectif',
                        accentColor: SportEnergyColors.success,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),
                const SectionHeader(title: 'Assistant IA'),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: _AiShortcutCard(
                        icon: Icons.local_dining_outlined,
                        title: 'Calculer les Calories',
                        subtitle: 'Analysez vos repas',
                        accent: SportEnergyColors.lime,
                        onTap: () => Navigator.pushNamed(
                          context,
                          '/athlete/calories-calculator',
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _AiShortcutCard(
                        icon: Icons.psychology_outlined,
                        title: 'Ask Me Gym',
                        subtitle: 'Posez vos questions',
                        accent: SportEnergyColors.info,
                        onTap: () => Navigator.pushNamed(
                          context,
                          '/athlete/ask-me-gym',
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 24),
                const SectionHeader(title: 'Actions Rapides'),
                const SizedBox(height: 12),
                _QuickActionTile(
                  icon: Icons.accessibility_new,
                  title: 'Carte musculaire 3D',
                  subtitle: 'Explorez les groupes musculaires',
                  accent: SportEnergyColors.lime,
                  onTap: () => Navigator.pushNamed(context, '/athlete/muscle-map'),
                ),
                _QuickActionTile(
                  icon: Icons.assignment_outlined,
                  title: 'Mes Entraînements',
                  subtitle: 'Voir tous vos entraînements assignés',
                  accent: SportEnergyColors.info,
                  onTap: () => _showAssignedWorkouts(context, user.idUtilisateur),
                ),
                _QuickActionTile(
                  icon: Icons.bar_chart_rounded,
                  title: 'Mes Statistiques',
                  subtitle: 'Analysez votre progression',
                  accent: SportEnergyColors.success,
                  onTap: () => Navigator.pushNamed(context, '/performance/statistiques'),
                ),
                _QuickActionTile(
                  icon: Icons.monitor_heart_outlined,
                  title: 'Score de récupération',
                  subtitle: 'Évaluez votre récupération',
                  accent: SportEnergyColors.success,
                  onTap: () => Navigator.pushNamed(context, '/athlete/recovery-score'),
                ),
                _QuickActionTile(
                  icon: Icons.healing_outlined,
                  title: 'Signaler une douleur',
                  subtitle: 'Obtenez des exercices adaptés',
                  accent: SportEnergyColors.warning,
                  onTap: () => Navigator.pushNamed(context, '/athlete/pain-report'),
                ),
                _QuickActionTile(
                  icon: Icons.picture_as_pdf_outlined,
                  title: 'Télécharger Mon Rapport',
                  subtitle: 'PDF avec tous vos détails',
                  accent: SportEnergyColors.error,
                  onTap: () => _downloadPDFReport(context, dashboard),
                ),

                const SizedBox(height: 20),
                const SectionHeader(title: 'Mes Plats'),
                const SizedBox(height: 12),
                if (dashboard.assignedMeals.isEmpty)
                  const SportEnergyCard(
                    child: EmptyState(
                      icon: Icons.restaurant_menu,
                      title: 'Aucun plat assigné',
                      subtitle: 'Votre nutritionniste vous assignera des plats bientôt.',
                    ),
                  )
                else
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: List.generate(
                        dashboard.assignedMeals.length,
                        (index) {
                          final meal = dashboard.assignedMeals[index];
                          final Color calorieColor;
                          if (meal.calories < 200) {
                            calorieColor = SportEnergyColors.success;
                          } else if (meal.calories < 500) {
                            calorieColor = SportEnergyColors.warning;
                          } else {
                            calorieColor = SportEnergyColors.error;
                          }

                          return SportEnergyCard(
                            margin: EdgeInsets.only(
                              right: index == dashboard.assignedMeals.length - 1 ? 0 : 12,
                            ),
                            padding: const EdgeInsets.all(16),
                            onTap: () => _showMealDetails(context, meal),
                            child: SizedBox(
                              width: 248,
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          meal.name,
                                          style: SportEnergyTextStyles.cardTitle,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      StatusBadge(
                                        label: '${meal.calories} kcal',
                                        color: calorieColor,
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    meal.description,
                                    style: SportEnergyTextStyles.bodyMuted,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  const SizedBox(height: 12),
                                  Row(
                                    children: [
                                      _MacroColumn(label: 'Protéines', value: '${meal.protein}g'),
                                      _MacroColumn(label: 'Glucides', value: '${meal.carbs}g'),
                                      _MacroColumn(label: 'Lipides', value: '${meal.fats}g'),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showMealDetails(BuildContext context, dynamic meal) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(meal.name),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(meal.description, style: SportEnergyTextStyles.bodyMuted),
              const SizedBox(height: 18),
              const Text(
                'Informations Nutritionnelles',
                style: SportEnergyTextStyles.cardTitle,
              ),
              const SizedBox(height: 12),
              _buildNutritionRow('Calories', '${meal.calories} kcal', SportEnergyColors.warning),
              _buildNutritionRow('Protéines', '${meal.protein}g', SportEnergyColors.error),
              _buildNutritionRow('Glucides', '${meal.carbs}g', SportEnergyColors.info),
              _buildNutritionRow('Lipides', '${meal.fats}g', SportEnergyColors.lime),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Widget _buildNutritionRow(String label, String value, Color color) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: SportEnergyTextStyles.body),
          StatusBadge(label: value, color: color),
        ],
      ),
    );
  }

  void _downloadPDFReport(BuildContext context, AthleteDashboardProvider dashboard) async {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => const AlertDialog(
        content: Row(
          children: [
            CircularProgressIndicator(color: SportEnergyColors.lime),
            SizedBox(width: 16),
            Text('Génération du PDF...'),
          ],
        ),
      ),
    );

    try {
      final pdfFile = await dashboard.generateAthleteReport();
      if (context.mounted) Navigator.pop(context);

      if (pdfFile != null && context.mounted) {
        showDialog(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('PDF Généré'),
            content: const Text('Votre rapport PDF a été généré avec succès !'),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Fermer'),
              ),
              ElevatedButton.icon(
                onPressed: () async {
                  Navigator.pop(ctx);
                  try {
                    await SharePlus.instance.share(
                      ShareParams(
                        files: [XFile(pdfFile.path)],
                        text: 'Mon rapport de suivi athlète',
                      ),
                    );
                  } catch (e) {
                    if (context.mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text('Erreur : $e')),
                      );
                    }
                  }
                },
                icon: const Icon(Icons.share),
                label: const Text('Partager'),
              ),
            ],
          ),
        );
      } else if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erreur lors de la génération du PDF'),
            backgroundColor: SportEnergyColors.error,
          ),
        );
      }
    } catch (e) {
      if (context.mounted) {
        Navigator.pop(context);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erreur : $e'),
            backgroundColor: SportEnergyColors.error,
          ),
        );
      }
    }
  }
}

class _HeroMeta extends StatelessWidget {
  final IconData icon;
  final String text;

  const _HeroMeta({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: SportEnergyColors.limeMuted),
        const SizedBox(width: 5),
        Text(text, style: SportEnergyTextStyles.bodyMuted),
      ],
    );
  }
}

class _QuickActionTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _QuickActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SportEnergyCard(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(14),
      onTap: onTap,
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: accent, size: 22),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: SportEnergyTextStyles.cardTitle.copyWith(fontSize: 15)),
                const SizedBox(height: 2),
                Text(subtitle, style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12)),
              ],
            ),
          ),
          const Icon(
            Icons.arrow_forward_ios_rounded,
            color: SportEnergyColors.textSecondary,
            size: 16,
          ),
        ],
      ),
    );
  }
}

class _AiShortcutCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final Color accent;
  final VoidCallback onTap;

  const _AiShortcutCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return SportEnergyCard(
      padding: const EdgeInsets.all(16),
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 28, color: accent),
          ),
          const SizedBox(height: 12),
          Text(
            title,
            style: SportEnergyTextStyles.cardTitle.copyWith(fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 11),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}

class _MacroColumn extends StatelessWidget {
  final String label;
  final String value;

  const _MacroColumn({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: SportEnergyTextStyles.label.copyWith(fontSize: 10)),
          const SizedBox(height: 2),
          Text(
            value,
            style: SportEnergyTextStyles.metricMedium.copyWith(fontSize: 13),
          ),
        ],
      ),
    );
  }
}
