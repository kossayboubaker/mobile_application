import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../services/coach_service.dart';
import '../models/workout.dart';
import '../providers/auth_provider.dart';

class WorkoutCard extends StatelessWidget {
  final Workout workout;

  const WorkoutCard({super.key, required this.workout});

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      elevation: 4,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () {
          Navigator.pushNamed(
            context,
            '/workout/detail',
            arguments: workout.id,
          );
        },
        child: Column(
          // Use min so the card doesn't try to expand beyond its content.
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Image handling: handle empty, local assets and remote URLs safely.
            Builder(builder: (context) {
              final img = workout.imageUrl;
              const double imageHeight = 110;

              if (img.isEmpty) {
                return ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  child: Container(
                    height: imageHeight,
                    width: double.infinity,
                    color: Colors.grey.shade300,
                    child: const Icon(
                      Icons.image,
                      size: 48,
                      color: Colors.white70,
                    ),
                  ),
                );
              }

              if (img.startsWith('assets/') || img.startsWith('/') || img.startsWith('file://')) {
                final assetPath = img.startsWith('assets/') ? img : img.replaceFirst('file://', '');
                return ClipRRect(
                  borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                  child: Image.asset(
                    assetPath,
                    height: imageHeight,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    errorBuilder: (ctx, err, stack) => Container(
                      height: imageHeight,
                      width: double.infinity,
                      color: Colors.grey.shade300,
                      child: const Icon(Icons.broken_image, size: 40, color: Colors.white70),
                    ),
                  ),
                );
              }

              return ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                child: Image.network(
                  img,
                  height: imageHeight,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => Container(
                    height: imageHeight,
                    width: double.infinity,
                    color: Colors.grey.shade300,
                    child: const Icon(Icons.broken_image, size: 40, color: Colors.white70),
                  ),
                  loadingBuilder: (context, child, loadingProgress) {
                    if (loadingProgress == null) return child;
                    return Container(
                      height: imageHeight,
                      width: double.infinity,
                      color: Colors.grey.shade200,
                      child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                    );
                  },
                ),
              );
            }),
            Padding(
              padding: const EdgeInsets.all(8),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    workout.name,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    workout.description,
                    style: const TextStyle(fontSize: 12),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 6),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Text(
                          workout.difficulty,
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            fontSize: 12,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${workout.totalDuration} min',
                        style: const TextStyle(fontSize: 12),
                      ),
                    ],
                  ),
                  if (Provider.of<AuthProvider>(context, listen: false).canManageWorkouts) ...[
                    const SizedBox(height: 4),
                    // View assigned athletes button (only for admins, not for athletes)
                    Align(
                      alignment: Alignment.centerRight,
                      child: TextButton.icon(
                        icon: const Icon(Icons.group, size: 18),
                        label: const Text('View', style: TextStyle(fontSize: 11)),
                        onPressed: () async {
                          final athletes = await CoachService().getAssignedAthletesForProgram(workout.id);
                          if (!context.mounted) return;
                          showDialog(
                            context: context,
                            builder: (ctx) => AlertDialog(
                              title: Text('Assigned Athletes for "${workout.name}"'),
                              content: SizedBox(
                                width: double.maxFinite,
                                child: athletes.isEmpty
                                    ? const Text('No athletes assigned')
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
                                              tooltip: 'Unassign',
                                              onPressed: () async {
                                                final confirm = await showDialog<bool>(
                                                  context: context,
                                                  builder: (ctx) => AlertDialog(
                                                    title: const Text('Confirm unassign'),
                                                    content: Text('Remove ${a.nom} ${a.prenom} from "${workout.name}"?'),
                                                    actions: [
                                                      TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
                                                      TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Unassign', style: TextStyle(color: Colors.red))),
                                                    ],
                                                  ),
                                                );
                                                if (confirm != true) return;
                                                final ok = await CoachService().removeProgramAssignment(workout.id, a.idUtilisateur);
                                                if (!context.mounted) return;
                                                Navigator.pop(context); // close the assigned dialog
                                                ScaffoldMessenger.of(context).showSnackBar(
                                                  SnackBar(content: Text(ok ? 'Unassigned successfully' : 'Unassign failed')),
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
                                  child: const Text('Close'),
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