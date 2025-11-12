import '../models/exercise.dart';

class ExerciseDataService {
  static List<Exercise> getExercises() {
    return [
      Exercise(
        id: '1',
        name: 'Push Up',
        category: 'Poitrine',
        description: 'Exercice de base pour développer la poitrine et les bras',
        imageUrl: 'https://images.unsplash.com/photo-1571019613454-1cb2f99b2d8b',
        videoUrl: 'https://example.com/pushup.mp4',
        difficulty: 'Débutant',
        duration: 10,
        repetitions: 15,
        sets: 3,
        instructions: [
          'Placez vos mains à plat sur le sol, écartées de la largeur des épaules',
          'Gardez votre corps droit comme une planche',
          'Descendez jusqu\'à ce que votre poitrine effleure le sol',
          'Remontez en poussant sur vos bras'
        ],
      ),
      Exercise(
        id: '2',
        name: 'Pull Up',
        category: 'Dos',
        description: 'Exercice excellent pour le développement du dos',
        imageUrl: 'https://images.unsplash.com/photo-1536922246289-88c42f957773',
        videoUrl: 'https://example.com/pullup.mp4',
        difficulty: 'Intermédiaire',
        duration: 15,
        repetitions: 8,
        sets: 4,
        instructions: [
          'Saisissez la barre avec les paumes tournées vers vous',
          'Croisez les jambes pour plus de stabilité',
          'Tirez jusqu\'à ce que votre menton dépasse la barre',
          'Redescendez lentement en contrôlant le mouvement'
        ],
      ),
      Exercise(
        id: '3',
        name: 'Squat',
        category: 'Jambes',
        description: 'Exercice fondamental pour les jambes',
        imageUrl: 'https://images.unsplash.com/photo-1534367507877-0edd93bd013b',
        videoUrl: 'https://example.com/squat.mp4',
        difficulty: 'Débutant',
        duration: 12,
        repetitions: 12,
        sets: 3,
        instructions: [
          'Placez vos pieds écartés à la largeur des épaules',
          'Gardez le dos droit et regardez devant vous',
          'Descendez comme pour vous asseoir sur une chaise',
          'Remontez en poussant sur vos talons'
        ],
      ),
      Exercise(
        id: '4',
        name: 'Burpees',
        category: 'Cardio',
        description: 'Exercice complet pour le cardio et la force',
        imageUrl: 'https://images.unsplash.com/photo-1571019614240-c5e475a0a0b7',
        videoUrl: 'https://example.com/burpees.mp4',
        difficulty: 'Intermédiaire',
        duration: 20,
        repetitions: 10,
        sets: 4,
        instructions: [
          'Commencez debout, puis accroupissez-vous',
          'Placez vos mains au sol et lancez vos pieds en arrière',
          'Faites une pompe',
          'Ramenez vos pieds et sautez',
        ],
      ),
    ];
  }

  // Removed getWorkouts and getDiets: use WorkoutService and DietService instead
}