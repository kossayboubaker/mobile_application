import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../services/coach_service.dart';
import '../models/workout.dart';
import '../providers/auth_provider.dart';
import '../theme/sport_energy_colors.dart';
import '../theme/sport_energy_text_styles.dart';
import 'common/sport_image.dart';

class WorkoutCard extends StatelessWidget {
  final Workout workout;

  const WorkoutCard({super.key, required this.workout});

  @override
  Widget build(BuildContext context) {
    final diffColor = SportEnergyColors.difficultyColor(workout.difficulty);
    return Card(
      margin: EdgeInsets.zero,
      color: SportEnergyColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: const BorderSide(color: SportEnergyColors.outline),
      ),
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: () {
          Navigator.pushNamed(
            context,
            '/workout/detail',
            arguments: workout.id,
          );
        },
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SportImage(
              imageUrl: workout.imageUrl,
              height: 100,
              width: double.infinity,
              iconSize: 38,
            ),
            Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    workout.name,
                    style: SportEnergyTextStyles.cardTitle.copyWith(fontSize: 14),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    workout.description,
                    style: SportEnergyTextStyles.bodyMuted.copyWith(fontSize: 12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: diffColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: diffColor.withValues(alpha: 0.35),
                            ),
                          ),
                          child: Text(
                            workout.difficulty,
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 11,
                              color: diffColor,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.schedule,
                            size: 13,
                            color: SportEnergyColors.limeMuted,
                          ),
                          const SizedBox(width: 3),
                          Text(
                            '${workout.totalDuration} min',
                            style: SportEnergyTextStyles.label.copyWith(
                              color: SportEnergyColors.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (Provider.of<AuthProvider>(context, listen: false).canManageWorkouts) ...[
                    const SizedBox(height: 4),
                    // Voir les athlètes assignés (coachs et admins uniquement)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        style: TextButton.styleFrom(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                          visualDensity: VisualDensity.compact,
                        ),
                        icon: const Icon(Icons.group, size: 16),
                        label: const Text('Athlètes', style: TextStyle(fontSize: 11)),
                        onPressed: () async {
                          final athletes = await CoachService().getAssignedAthletesForProgram(workout.id);
                          if (!context.mounted) return;
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text('Athlètes assignés : "${workout.name}"'),
                              content: SizedBox(
                                width: double.maxFinite,
                                child: athletes.isEmpty
                                    ? const Text('Aucun athlète assigné')
                                    : ListView.builder(
                                        shrinkWrap: true,
                                        itemCount: athletes.length,
                                        itemBuilder: (context, index) {
                                          final a = athletes[index];
                                          return ListTile(
                                            title: Text('${a.nom} ${a.prenom}'),
                                            subtitle: Text(a.email),
                                            trailing: IconButton(
                                              icon: const Icon(Icons.remove_circle, color: Colors.red),
                                              tooltip: 'Retirer',
                                              onPressed: () async {
                                                final confirm = await showDialog<bool>(
                                                  context: context,
                                                  builder: (ctx) => AlertDialog(
                                                    title: const Text('Confirmer le retrait'),
                                                    content: Text('Retirer ${a.nom} ${a.prenom} de "${workout.name}" ?'),
                                                    actions: [
                                                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
                                                      TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Retirer', style: TextStyle(color: Colors.red))),
                                                    ],
                                                  ),
                                                );
                                                if (confirm != true) return;
                                                final ok = await CoachService().removeProgramAssignment(workout.id, a.idUtilisateur);
                                                if (!context.mounted) return;
                                                Navigator.pop(context);
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(content: Text(ok ? 'Athlète retiré avec succès' : 'Échec du retrait')),
                                                );
                                              },
                                            ),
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
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}