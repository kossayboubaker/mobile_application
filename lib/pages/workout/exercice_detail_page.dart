import 'package:material_ui/material_ui.dart';
import '../../models/exercise.dart';
import '../../services/exercise_data.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/sport_energy_ui.dart';
import '../../widgets/common/sport_image.dart';

class ExerciceDetailPage extends StatelessWidget {
  final String exerciceId;

  const ExerciceDetailPage({super.key, required this.exerciceId});

  @override
  Widget build(BuildContext context) {
    final exercise = ExerciseDataService
        .getExercises()
        .firstWhere((e) => e.id == exerciceId, orElse: () => Exercise(
              id: exerciceId,
              name: 'Exercice inconnu',
              category: '',
              description: '',
              imageUrl: '',
              videoUrl: '',
              difficulty: '',
              duration: 0,
              repetitions: 0,
              sets: 0,
              instructions: [],
            ));

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: Text(exercise.name),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SportImage(
              imageUrl: exercise.imageUrl,
              height: 190,
              width: double.infinity,
              borderRadius: BorderRadius.circular(18),
              iconSize: 56,
            ),
            const SizedBox(height: 16),
            SportEnergyCard(
              elevated: true,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (exercise.category.isNotEmpty) ...[
                    StatusBadge(
                      label: exercise.category,
                      icon: Icons.category_outlined,
                      color: SportEnergyColors.lime,
                    ),
                    const SizedBox(height: 10),
                  ],
                  Text(
                    exercise.description.isNotEmpty
                        ? exercise.description
                        : 'Description non disponible.',
                    style: SportEnergyTextStyles.body,
                  ),
                  const SizedBox(height: 16),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StatusBadge(
                        icon: Icons.signal_cellular_alt,
                        label: exercise.difficulty.isNotEmpty ? exercise.difficulty : 'N/A',
                        color: SportEnergyColors.difficultyColor(exercise.difficulty),
                      ),
                      StatusBadge(
                        icon: Icons.timer_outlined,
                        label: '${exercise.duration} s',
                        color: SportEnergyColors.lime,
                      ),
                      StatusBadge(
                        icon: Icons.repeat,
                        label: '${exercise.repetitions} rép',
                        color: SportEnergyColors.info,
                      ),
                      StatusBadge(
                        icon: Icons.fitness_center,
                        label: '${exercise.sets} séries',
                        color: SportEnergyColors.warning,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),
            const SectionHeader(title: 'Instructions'),
            const SizedBox(height: 10),
            SportEnergyCard(
              padding: const EdgeInsets.all(16),
              child: exercise.instructions.isEmpty
                  ? const Text(
                      'Aucune instruction enregistrée.',
                      style: SportEnergyTextStyles.bodyMuted,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < exercise.instructions.length; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 12,
                                  backgroundColor: SportEnergyColors.lime.withValues(alpha: 0.16),
                                  child: Text(
                                    '${i + 1}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: SportEnergyColors.lime,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    exercise.instructions[i],
                                    style: SportEnergyTextStyles.body,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}