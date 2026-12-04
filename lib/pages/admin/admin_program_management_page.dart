import 'package:material_ui/material_ui.dart';
import '../../models/workout.dart';
import '../../services/workout_service.dart';
import '../../theme/sport_energy_colors.dart';

class AdminProgramManagementPage extends StatefulWidget {
  const AdminProgramManagementPage({super.key});

  @override
  State<AdminProgramManagementPage> createState() =>
      _AdminProgramManagementPageState();
}

class _AdminProgramManagementPageState
    extends State<AdminProgramManagementPage> {
  late Future<List<Workout>> _future;

  @override
  void initState() {
    super.initState();
    _future = WorkoutService().getAllWorkouts();
  }

  void _refresh() {
    setState(() {
      _future = WorkoutService().getAllWorkouts();
    });
  }

  Future<void> _confirmDelete(BuildContext context, Workout workout) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (dlgCtx) => AlertDialog(
        title: const Text('Supprimer le programme'),
        content: Text('Supprimer "${workout.name}" ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dlgCtx, true),
            child: const Text(
              'Supprimer',
              style: TextStyle(color: Colors.red),
            ),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await WorkoutService().deleteWorkout(workout.id);
      if (context.mounted) {
        _refresh();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Programmes'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
      ),
      body: FutureBuilder<List<Workout>>(
        future: _future,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text('Erreur : ${snapshot.error}'),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: _refresh,
                    child: const Text('Réessayer'),
                  ),
                ],
              ),
            );
          }
          final workouts = snapshot.data ?? [];
          if (workouts.isEmpty) {
            return const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.fitness_center, size: 64, color: SportEnergyColors.textSecondary),
                  SizedBox(height: 16),
                  Text('Aucun programme trouvé'),
                ],
              ),
            );
          }
          return ListView.builder(
            itemCount: workouts.length,
            padding: const EdgeInsets.symmetric(vertical: 8),
            itemBuilder: (context, index) {
              final workout = workouts[index];
              return Card(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: ListTile(
                  title: Text(workout.name),
                  subtitle: Text(
                    'Difficulté: ${workout.difficulty} • Exercices: ${workout.exercises.length}',
                  ),
                  trailing: IconButton(
                    icon: const Icon(Icons.delete, color: Colors.red),
                    onPressed: () => _confirmDelete(context, workout),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}