import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../models/workout.dart';
import '../../services/workout_service.dart';
import '../../services/coach_service.dart';
import '../../models/utilisateur.dart';
import '../../widgets/workout_card.dart';
import '../../widgets/add_edit_workout_dialog.dart';
import '../../providers/auth_provider.dart';
import '../coach/assign_program_dialog.dart';
import '../../theme/sport_energy_colors.dart';

class WorkoutPage extends StatefulWidget {
  const WorkoutPage({super.key});

  @override
  State<WorkoutPage> createState() => _WorkoutPageState();
}

class _WorkoutPageState extends State<WorkoutPage> {
  @override
  Widget build(BuildContext context) {
    final authProvider = Provider.of<AuthProvider>(context);
    final canEditWorkouts = authProvider.canManageWorkouts;

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Programmes'),
        actions: [
          IconButton(
            icon: const Icon(Icons.video_library_outlined),
            tooltip: 'Bibliothèque d\'exercices',
            onPressed: () =>
                Navigator.pushNamed(context, '/exercice/library'),
          ),
          if (canEditWorkouts) ...[
          IconButton(
            icon: const Icon(Icons.group),
            tooltip: 'Voir toutes les assignations',
            onPressed: () async {
              // Fetch all workouts and their assigned athletes
              final workouts = await WorkoutService().getAllWorkouts();
              if (!context.mounted) return;
              showDialog(
                context: context,
                builder: (ctx) => AlertDialog(
                  title: const Text('Toutes les assignations'),
                  content: SizedBox(
                    width: double.maxFinite,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: workouts.map((w) {
                          return FutureBuilder<List<Utilisateur>>(
                            future: CoachService().getAssignedAthletesForProgram(w.id),
                            builder: (context, snap) {
                              if (!snap.hasData) return const SizedBox.shrink();
                              final athletes = snap.data!;
                              return ExpansionTile(
                                title: Text(w.name),
                                subtitle: Text('${athletes.length} assigné(s)'),
                                children: athletes.isEmpty
                                    ? [const ListTile(title: Text('Aucun athlète assigné'))]
                                    : athletes.map((a) => ListTile(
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
                                                content: Text('Retirer ${a.nom} ${a.prenom} de "${w.name}" ?'),
                                                actions: [
                                                  TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Annuler')),
                                                  TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Retirer', style: TextStyle(color: Colors.red))),
                                                ],
                                              ),
                                            );
                                            if (confirm != true) return;
                                            final ok = await CoachService().removeProgramAssignment(w.id, a.idUtilisateur);
                                            if (!context.mounted) return;
                                            Navigator.pop(context); // close dialog
                                            ScaffoldMessenger.of(context).showSnackBar(
                                              SnackBar(content: Text(ok ? 'Athlète retiré avec succès' : 'Échec du retrait')),
                                            );
                                          },
                                        ),
                                      )).toList(),
                              );
                            },
                          );
                        }).toList(),
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Close')),
                  ],
                ),
              );
            },
          ),
          IconButton(
            icon: const Icon(Icons.add),
            onPressed: () => _showAddWorkoutDialog(context),
          ),
          ],
        ],
      ),
      body: FutureBuilder<List<Workout>>(
        future: authProvider.user != null && authProvider.user!.role.toLowerCase().contains('athlete')
            ? WorkoutService().getProgramsForAthlete(authProvider.user!.idUtilisateur)
            : WorkoutService().getAllWorkouts(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Erreur : ${snapshot.error}'));
          }
          final workouts = snapshot.data ?? [];
          if (workouts.isEmpty) {
            if (canEditWorkouts) {
              return const Center(child: Text('Aucun programme trouvé'));
            }
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(
                      Icons.fitness_center,
                      size: 48,
                      color: SportEnergyColors.lime,
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Aucun programme assigné pour le moment',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: SportEnergyColors.textPrimary,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'En attendant, explorez la bibliothèque d’exercices avec vidéos.',
                      textAlign: TextAlign.center,
                      style: TextStyle(color: SportEnergyColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () =>
                          Navigator.pushNamed(context, '/exercice/library'),
                      icon: const Icon(Icons.video_library_outlined),
                      label: const Text('Explorer les exercices & vidéos'),
                    ),
                  ],
                ),
              ),
            );
          }
          return GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 14,
              mainAxisSpacing: 14,
              mainAxisExtent: canEditWorkouts ? 276 : 236,
            ),
            itemCount: workouts.length,
            itemBuilder: (context, index) {
              final workout = workouts[index];
              return GestureDetector(
                onLongPress: canEditWorkouts ? () => _showWorkoutOptions(context, workout) : null,
                child: Stack(
                  children: [
                    WorkoutCard(workout: workout),
                    if (canEditWorkouts)
                      Positioned(
                        top: 8,
                        right: 8,
                        child: GestureDetector(
                          onTap: () => _showWorkoutOptions(context, workout),
                          child: Container(
                            padding: const EdgeInsets.all(6),
                            decoration: const BoxDecoration(
                              color: Color(0xFFFF9800),
                              shape: BoxShape.circle,
                            ),
                            child: const Icon(
                              Icons.edit,
                              size: 16,
                              color: SportEnergyColors.surface,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _showAddWorkoutDialog(BuildContext context) async {
    final result = await showDialog(
      context: context,
      builder: (context) => const AddEditWorkoutDialog(),
    );

    if (result == true) {
      setState(() {}); // Refresh the list
    }
  }

  void _showWorkoutOptions(BuildContext context, Workout workout) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('Modifier'),
              onTap: () async {
                Navigator.pop(context);
                final result = await showDialog(
                  context: context,
                  builder: (context) => AddEditWorkoutDialog(workout: workout),
                );
                if (result == true) {
                  setState(() {}); // Refresh the list
                }
              },
            ),
            ListTile(
              leading: const Icon(Icons.assignment),
              title: const Text('Assign'),
              onTap: () {
                Navigator.pop(context);
                showDialog(
                  context: context,
                  builder: (ctx) => AssignProgramDialog(
                    programId: workout.id,
                    programName: workout.name,
                  ),
                );
              },
            ),
            ListTile(
              leading: const Icon(Icons.group),
              title: const Text('Assigned Athletes'),
              onTap: () async {
                Navigator.pop(context);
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
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('Supprimer', style: TextStyle(color: Colors.red)),
              onTap: () {
                Navigator.pop(context);
                _showDeleteConfirmation(context, workout);
              },
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(BuildContext context, Workout workout) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text('Êtes-vous sûr de vouloir supprimer "${workout.name}" ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await WorkoutService().deleteWorkout(workout.id);
        if (!mounted) return;
        setState(() {}); // Refresh the list
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Programme supprimé avec succès')),
        );
      } catch (e) {
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la suppression: $e')),
        );
      }
    }
  }
}