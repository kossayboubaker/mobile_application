import 'package:material_ui/material_ui.dart';
import '../../models/exercise.dart';
import '../../services/exercise_data.dart';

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
      appBar: AppBar(
        title: Text(exercise.name),
        backgroundColor: const Color(0xFF2E7D32),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (exercise.imageUrl.isNotEmpty)
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.network(exercise.imageUrl),
              ),
            const SizedBox(height: 16),
            Text(
              exercise.description,
              style: const TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            Text('Difficulté : ${exercise.difficulty}'),
            Text('Durée : ${exercise.duration} s'),
            Text('Répétitions : ${exercise.repetitions}'),
            Text('Séries : ${exercise.sets}'),
            const SizedBox(height: 20),
            const Text(
              'Instructions',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            for (var step in exercise.instructions)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Text('• $step'),
              ),
          ],
        ),
      ),
    );
  }
}