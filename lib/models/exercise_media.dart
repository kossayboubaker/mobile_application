class LicensedExerciseAsset {
  final String url;
  final String? author;
  final String license;
  final String licenseUrl;
  final String sourceUrl;
  final double? durationSeconds;

  const LicensedExerciseAsset({
    required this.url,
    required this.license,
    required this.licenseUrl,
    required this.sourceUrl,
    this.author,
    this.durationSeconds,
  });
}

class ExerciseMedia {
  final LicensedExerciseAsset? image;
  final LicensedExerciseAsset? video;

  const ExerciseMedia({this.image, this.video});
}
