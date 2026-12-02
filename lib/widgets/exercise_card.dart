import 'package:material_ui/material_ui.dart';
import '../models/exercise.dart';
import '../theme/sport_energy_colors.dart';
import '../theme/sport_energy_text_styles.dart';
import 'common/sport_energy_ui.dart';

class ExerciseCard extends StatelessWidget {
  final Exercise exercise;

  const ExerciseCard({super.key, required this.exercise});

  @override
  Widget build(BuildContext context) {
    final diffColor = SportEnergyColors.difficultyColor(exercise.difficulty);
    return SportEnergyCard(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 54,
                height: 54,
                decoration: BoxDecoration(
                  color: SportEnergyColors.lime.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: SportEnergyColors.lime.withValues(alpha: 0.25),
                  ),
                ),
                child: const Icon(
                  Icons.fitness_center,
                  color: SportEnergyColors.lime,
                  size: 26,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      exercise.name,
                      style: SportEnergyTextStyles.cardTitle,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      exercise.category,
                      style: SportEnergyTextStyles.bodyMuted,
                    ),
                  ],
                ),
              ),
              StatusBadge(label: exercise.difficulty, color: diffColor),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            exercise.description,
            style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 13.5),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              _metaItem(Icons.timer_outlined, '${exercise.duration} s'),
              _metaItem(Icons.repeat, '${exercise.sets} x ${exercise.repetitions}'),
              if (exercise.videoUrl.isNotEmpty)
                _metaItem(Icons.play_circle_outline, 'Tutoriel'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _metaItem(IconData icon, String label) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 15, color: SportEnergyColors.limeMuted),
        const SizedBox(width: 5),
        Text(
          label,
          style: SportEnergyTextStyles.label,
        ),
      ],
    );
  }
}