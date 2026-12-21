import 'exercise_media.dart';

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
  final ExerciseMedia? media;
  final String? metadataSource;
  final String? metadataSourceUrl;
  final String? metadataAuthor;
  final String? metadataLicense;
  final String? metadataLicenseUrl;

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
    this.media,
    this.metadataSource,
    this.metadataSourceUrl,
    this.metadataAuthor,
    this.metadataLicense,
    this.metadataLicenseUrl,
  });
}