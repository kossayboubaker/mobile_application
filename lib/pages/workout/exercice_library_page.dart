import 'package:flutter/material.dart';
import '../../models/exercise.dart';
import '../../services/exercise_data.dart';
import '../../widgets/exercise_card.dart';

/// Displays the full library of available exercises.
class ExerciceLibraryPage extends StatelessWidget {
  const ExerciceLibraryPage({super.key});

  @override
  Widget build(BuildContext context) {
    final List<Exercise> exercises = ExerciseDataService.getExercises();
    return Scaffold(
      appBar: AppBar(
        title: const Text('Bibliothèque d\'exercices'),
        backgroundColor: const Color(0xFF2E7D32),
      ),
      body: ListView.builder(
        padding: const EdgeInsets.all(16),
        itemCount: exercises.length,
        itemBuilder: (context, index) {
          return GestureDetector(
            onTap: () {
              Navigator.pushNamed(
                context,
                '/exercice/detail',
                arguments: exercises[index].id,
              );
            },
            child: ExerciseCard(exercise: exercises[index]),
          );
        },
      ),
    );
  }
}