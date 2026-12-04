class Exercise {
  final String id;
  final String name;
  final String category;
  final String description;
  final String imageUrl;
  final String videoUrl;
  final String difficulty;
  final int duration;
  final List<String> instructions;
  final int repetitions;
  final int sets;
  final List<String> muscleGroups;
  final String equipment;

  Exercise({
    required this.id,
    required this.name,
    required this.category,
    required this.description,
    required this.imageUrl,
    required this.videoUrl,
    required this.difficulty,
    required this.duration,
    required this.instructions,
    this.repetitions = 10,
    this.sets = 3,
    this.muscleGroups = const [],
    this.equipment = 'Non spécifié',
  });
}