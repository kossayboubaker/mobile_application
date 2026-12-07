import 'package:material_ui/material_ui.dart';
import '../../models/workout.dart';
import '../../routes/app_routes.dart';
import '../../services/workout_service.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/sport_energy_ui.dart';
import '../../widgets/common/sport_image.dart';

class WorkoutDetailPage extends StatelessWidget {
  final String workoutId;

  const WorkoutDetailPage({super.key, required this.workoutId});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Workout?>(
      future: WorkoutService().getWorkoutById(workoutId),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Scaffold(
            backgroundColor: SportEnergyColors.background,
            appBar: AppBar(title: const Text('Programme')),
            body: const LoadingState(message: 'Chargement du programme...'),
          );
        }
        if (snapshot.hasError) {
          return Scaffold(
            backgroundColor: SportEnergyColors.background,
            appBar: AppBar(title: const Text('Programme')),
            body: ErrorState(message: 'Erreur : ${snapshot.error}'),
          );
        }
        if (snapshot.data == null) {
          return Scaffold(
            backgroundColor: SportEnergyColors.background,
            appBar: AppBar(title: const Text('Programme')),
            body: const EmptyState(
              icon: Icons.fitness_center,
              title: 'Programme non trouvé',
            ),
          );
        }
        final workout = snapshot.data!;
        final diffColor = SportEnergyColors.difficultyColor(workout.difficulty);
        return Scaffold(
          backgroundColor: SportEnergyColors.background,
          appBar: AppBar(
            title: Text(workout.name),
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(18),
                  child: Stack(
                    children: [
                      if (workout.imageUrl.trim().startsWith('http'))
                        SportImage(
                          imageUrl: workout.imageUrl,
                          height: 190,
                          width: double.infinity,
                          iconSize: 56,
                        )
                      else
                        Image.asset(
                          'assets/images/posters/poster_strength.jpg',
                          height: 190,
                          width: double.infinity,
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => SportImage(
                            imageUrl: workout.imageUrl,
                            height: 190,
                            width: double.infinity,
                            iconSize: 56,
                          ),
                        ),
                      Positioned.fill(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                Colors.transparent,
                                SportEnergyColors.background.withValues(alpha: 0.72),
                              ],
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SportEnergyCard(
                  elevated: true,
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        workout.description,
                        style: SportEnergyTextStyles.body,
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          StatusBadge(
                            icon: Icons.timer_outlined,
                            label: '${workout.totalDuration} min',
                            color: SportEnergyColors.lime,
                          ),
                          StatusBadge(
                            icon: Icons.signal_cellular_alt,
                            label: workout.difficulty,
                            color: diffColor,
                          ),
                          StatusBadge(
                            icon: Icons.local_fire_department_outlined,
                            label: '${workout.caloriesBurned} kcal brûlées',
                            color: SportEnergyColors.warning,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      PrimaryActionButton(
                        label: 'Commencer la séance',
                        icon: Icons.play_arrow_rounded,
                        onPressed: () {
                          Navigator.pushNamed(
                            context,
                            AppRoutes.activeSession,
                            arguments: workout,
                          );
                        },
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 22),
                SectionHeader(title: 'Exercices (${workout.exercises.length})'),
                const SizedBox(height: 12),
                if (workout.exercises.isEmpty)
                  const SportEnergyCard(
                    child: EmptyState(
                      icon: Icons.fitness_center,
                      title: 'Aucun exercice dans ce programme.',
                    ),
                  )
                else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: workout.exercises.length,
                    itemBuilder: (context, index) {
                      final exercise = workout.exercises[index];
                      final exDiffColor =
                          SportEnergyColors.difficultyColor(exercise.difficulty);
                      return SportEnergyCard(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        onTap: () {
                          Navigator.pushNamed(
                            context,
                            '/exercice/detail',
                            arguments: exercise.id,
                          );
                        },
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    exercise.name,
                                    style: SportEnergyTextStyles.cardTitle,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                StatusBadge(
                                  label: exercise.difficulty,
                                  color: exDiffColor,
                                ),
                              ],
                            ),
                            const SizedBox(height: 8),
                            Text(
                              exercise.description,
                              style: SportEnergyTextStyles.bodyMuted,
                            ),
                            const SizedBox(height: 12),
                            Wrap(
                              spacing: 8,
                              runSpacing: 6,
                              children: [
                                _buildInfoChip(Icons.timer, '${exercise.duration}s'),
                                _buildInfoChip(Icons.repeat, '${exercise.repetitions} rép'),
                                _buildInfoChip(Icons.fitness_center, '${exercise.sets} séries'),
                              ],
                            ),
                            if (exercise.instructions.isNotEmpty) ...[
                              const SizedBox(height: 12),
                              const Text(
                                'Instructions :',
                                style: SportEnergyTextStyles.label,
                              ),
                              const SizedBox(height: 6),
                              ...exercise.instructions.map(
                                (instruction) => Padding(
                                  padding: const EdgeInsets.only(bottom: 4),
                                  child: Row(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      const Text(
                                        '• ',
                                        style: TextStyle(color: SportEnergyColors.lime),
                                      ),
                                      Expanded(
                                        child: Text(
                                          instruction,
                                          style: SportEnergyTextStyles.body,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildInfoChip(IconData icon, String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: SportEnergyColors.surfaceElevated,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: SportEnergyColors.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: SportEnergyColors.limeMuted),
          const SizedBox(width: 4),
          Text(
            text,
            style: SportEnergyTextStyles.label.copyWith(
              color: SportEnergyColors.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}