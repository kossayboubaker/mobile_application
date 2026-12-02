import 'package:material_ui/material_ui.dart';
import '../../models/workout.dart';
import '../../services/workout_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/sport_energy_ui.dart';

class SeanceDetailPage extends StatelessWidget {
  final String seanceId;

  const SeanceDetailPage({super.key, required this.seanceId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Détails de la séance'),
      ),
      body: FutureBuilder<Workout?>(
        future: WorkoutService().getWorkoutById(seanceId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const LoadingState();
          }
          if (snapshot.hasError) {
            return ErrorState(
              message: 'Erreur lors du chargement : ${snapshot.error}',
            );
          }
          final seance = snapshot.data;
          if (seance == null) {
            return EmptyState(
              icon: Icons.fitness_center,
              title: 'Séance introuvable ($seanceId)',
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SportEnergyCard(
                  elevated: true,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        seance.name,
                        style: SportEnergyTextStyles.headline,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        seance.description,
                        style: SportEnergyTextStyles.bodyMuted,
                      ),
                      const SizedBox(height: 16),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          StatusBadge(
                            icon: Icons.timer_outlined,
                            label: '${seance.totalDuration} min',
                            color: SportEnergyColors.lime,
                          ),
                          StatusBadge(
                            icon: Icons.local_fire_department_outlined,
                            label: '${seance.caloriesBurned} kcal',
                            color: SportEnergyColors.warning,
                          ),
                          StatusBadge(
                            icon: Icons.speed,
                            label: seance.difficulty,
                            color: SportEnergyColors.difficultyColor(seance.difficulty),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                const SectionHeader(title: 'Exercices de la séance'),
                const SizedBox(height: 12),
                if (seance.exercises.isEmpty)
                  const SportEnergyCard(
                    child: EmptyState(
                      icon: Icons.fitness_center,
                      title: 'Aucun exercice associé à cette séance.',
                    ),
                  )
                else
                  ...seance.exercises.map(
                    (ex) => SportEnergyCard(
                      margin: const EdgeInsets.only(bottom: 10),
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor: SportEnergyColors.lime.withValues(alpha: 0.16),
                            child: const Icon(
                              Icons.fitness_center,
                              color: SportEnergyColors.lime,
                              size: 18,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(ex.name, style: SportEnergyTextStyles.cardTitle.copyWith(fontSize: 15)),
                                const SizedBox(height: 4),
                                Text(
                                  '${ex.sets} séries • ${ex.repetitions} reps • ${ex.duration}s',
                                  style: SportEnergyTextStyles.bodyMuted,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      ),
    );
  }
}
