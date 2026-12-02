import 'package:material_ui/material_ui.dart';
import '../../models/workout.dart';
import '../../models/exercise.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/sport_energy_ui.dart';
import '../../widgets/common/sport_image.dart';

class ActiveSessionPage extends StatelessWidget {
  final Workout workout;
  const ActiveSessionPage({super.key, required this.workout});

  @override
  Widget build(BuildContext context) {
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
            // Header card
            SportEnergyCard(
              elevated: true,
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SportImage(
                    imageUrl: workout.imageUrl,
                    height: 160,
                    width: double.infinity,
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(18)),
                    iconSize: 48,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          workout.name,
                          style: SportEnergyTextStyles.headline,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          workout.description,
                          style: SportEnergyTextStyles.bodyMuted,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _InfoChip(icon: Icons.timer, label: '${workout.durationMinutes} min'),
                            _InfoChip(icon: Icons.whatshot, label: '${workout.caloriesBurned} kcal'),
                            _InfoChip(icon: Icons.assessment, label: workout.difficulty),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: PrimaryActionButton(
                                label: "Commencer l'entraînement",
                                icon: Icons.play_arrow_rounded,
                                onPressed: workout.exercises.isEmpty
                                    ? null
                                    : () {
                                        final first = workout.exercises.first;
                                        Navigator.pushNamed(context, '/exercice/detail', arguments: first.id);
                                      },
                              ),
                            ),
                            const SizedBox(width: 10),
                            SecondaryActionButton(
                              label: 'Partager',
                              icon: Icons.share_outlined,
                              onPressed: () {
                                final summary = '${workout.name} - ${workout.durationMinutes}min - ${workout.caloriesBurned}kcal';
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Résumé : $summary')),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            const SectionHeader(title: 'Séances / Exercices'),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: workout.exercises.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final Exercise ex = workout.exercises[index];
                return SportEnergyCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () {
                    Navigator.pushNamed(context, '/exercice/detail', arguments: ex.id);
                  },
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SportImage(
                        imageUrl: ex.imageUrl,
                        width: 64,
                        height: 64,
                        borderRadius: BorderRadius.circular(12),
                        iconSize: 26,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(ex.name, style: SportEnergyTextStyles.cardTitle),
                            const SizedBox(height: 4),
                            Text(
                              ex.description,
                              style: SportEnergyTextStyles.bodyMuted,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _SmallInfo(label: '${ex.duration} min'),
                                _SmallInfo(label: '${ex.sets} x ${ex.repetitions}'),
                                _SmallInfo(label: ex.difficulty),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(
                          Icons.play_circle_fill,
                          color: SportEnergyColors.lime,
                          size: 32,
                        ),
                        onPressed: () {
                          Navigator.pushNamed(context, '/exercice/detail', arguments: ex.id);
                        },
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            // Notes / Tips
            SportEnergyCard(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Text('Conseils', style: SportEnergyTextStyles.cardTitle),
                  SizedBox(height: 8),
                  Text(
                    'Respirez correctement, gardez une posture droite et adaptez les charges à votre niveau.',
                    style: SportEnergyTextStyles.bodyMuted,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            // Evaluate session
            SecondaryActionButton(
              label: 'Évaluer ma séance',
              icon: Icons.star_outline_rounded,
              fullWidth: true,
              onPressed: () => Navigator.pushNamed(context, '/athlete/rpe-feedback'),
            ),

            const SizedBox(height: 36),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: SportEnergyColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SportEnergyColors.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: SportEnergyColors.lime),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: SportEnergyColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SmallInfo extends StatelessWidget {
  final String label;
  const _SmallInfo({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: SportEnergyColors.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SportEnergyColors.outline),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          color: SportEnergyColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
