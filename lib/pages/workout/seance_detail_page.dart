import 'package:material_ui/material_ui.dart';
import '../../models/workout.dart';
import '../../services/workout_service.dart';

class SeanceDetailPage extends StatelessWidget {
  final String seanceId;

  const SeanceDetailPage({super.key, required this.seanceId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Détails de la séance'),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
      ),
      body: FutureBuilder<Workout?>(
        future: WorkoutService().getWorkoutById(seanceId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(
              child: Text('Erreur lors du chargement : ${snapshot.error}'),
            );
          }
          final seance = snapshot.data;
          if (seance == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.fitness_center, size: 64, color: Colors.grey),
                    const SizedBox(height: 16),
                    Text(
                      'Séance introuvable ($seanceId)',
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  ],
                ),
              ),
            );
          }

          return SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Card(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          seance.name,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          seance.description,
                          style: TextStyle(color: Colors.grey[700]),
                        ),
                        const SizedBox(height: 16),
                        Wrap(
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            Chip(
                              avatar: const Icon(Icons.timer, size: 18),
                              label: Text('${seance.totalDuration} min'),
                            ),
                            Chip(
                              avatar: const Icon(Icons.local_fire_department, size: 18),
                              label: Text('${seance.caloriesBurned} kcal'),
                            ),
                            Chip(
                              avatar: const Icon(Icons.speed, size: 18),
                              label: Text(seance.difficulty),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                const Text(
                  'Exercices de la séance',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                if (seance.exercises.isEmpty)
                  const Text('Aucun exercice associé à cette séance.')
                else
                  ...seance.exercises.map(
                    (ex) => Card(
                      margin: const EdgeInsets.only(bottom: 10),
                      child: ListTile(
                        leading: const CircleAvatar(
                          backgroundColor: Color(0xFF2E7D32),
                          child: Icon(Icons.fitness_center, color: Colors.white, size: 18),
                        ),
                        title: Text(ex.name),
                        subtitle: Text('${ex.sets} séries • ${ex.repetitions} reps • ${ex.duration}s'),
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
