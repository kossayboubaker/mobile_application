import '../models/exercise.dart';
import '../models/exercise_media.dart';
import '../models/feature_content.dart';
import 'feature_content_repository.dart';

class ExerciseCatalogRepository {
  final FeatureContentRepository _contentRepository;
  Future<List<Exercise>>? _cachedExercises;

  ExerciseCatalogRepository({
    FeatureContentRepository contentRepository = const FeatureContentRepository(),
  }) : _contentRepository = contentRepository;

  Future<List<Exercise>> loadExercises() {
    final cached = _cachedExercises;
    if (cached != null) return cached;

    final loading = _loadExercises();
    _cachedExercises = loading;
    return loading.catchError((Object error, StackTrace stackTrace) {
      _cachedExercises = null;
      Error.throwWithStackTrace(error, stackTrace);
    });
  }

  Future<List<Exercise>> _loadExercises() async {
    final records = await _contentRepository.loadPublished(
      feature: 'exercise_catalog',
    );
    return records.map(parseExercise).toList(growable: false);
  }

  static Exercise parseExercise(FeatureContentRecord record) {
    final values = record.payload;
    String requiredString(String field) {
      final value = values[field];
      if (value is! String || value.trim().isEmpty) {
        throw FormatException('Exercise field "$field" is required.');
      }
      return value.trim();
    }

    String optionalString(String field) {
      final value = values[field];
      if (value == null) return '';
      if (value is! String) {
        throw FormatException('Exercise field "$field" must be a string.');
      }
      return value.trim();
    }

    int number(String field, {int fallback = 0}) {
      final value = values[field];
      if (value == null) return fallback;
      if (value is! num || !value.isFinite || value < 0) {
        throw FormatException('Exercise field "$field" must be non-negative.');
      }
      return value.toInt();
    }

    final name = requiredString('name');
    final category = requiredString('category');
    final difficulty = optionalString('difficulty');
    final image = _parseAsset(values['image']);
    final video = _parseAsset(values['video'], isVideo: true);

    return Exercise(
      id: record.key,
      name: name,
      category: category,
      description: optionalString('description'),
      imageUrl: image?.url ?? '',
      videoUrl: video?.url ?? '',
      difficulty: difficulty,
      duration: number('duration'),
      repetitions: number('repetitions'),
      sets: number('sets'),
      instructions: _stringList(values['instructions'], 'instructions'),
      muscleGroups: _stringList(values['muscleGroups'], 'muscleGroups'),
      equipment: optionalString('equipment'),
      media: image == null && video == null
          ? null
          : ExerciseMedia(image: image, video: video),
      metadataSource: optionalString('metadataSource'),
      metadataSourceUrl: optionalString('metadataSourceUrl'),
      metadataAuthor: optionalString('metadataAuthor'),
      metadataLicense: optionalString('metadataLicense'),
      metadataLicenseUrl: optionalString('metadataLicenseUrl'),
    );
  }

  static LicensedExerciseAsset? _parseAsset(
    Object? value, {
    bool isVideo = false,
  }) {
    if (value == null) return null;
    if (value is! Map) {
      throw const FormatException('Exercise media entry must be an object.');
    }
    final data = Map<String, Object?>.from(value);
    final duration = data['durationSeconds'];
    if (duration != null && duration is! num) {
      throw const FormatException('Media duration must be numeric.');
    }
    String requiredString(String field) {
      final item = data[field];
      if (item is! String || item.trim().isEmpty) {
        throw FormatException('Exercise media field "$field" is required.');
      }
      return item.trim();
    }

    final author = data['author'];
    final url = Uri.tryParse(requiredString('url'));
    final licenseUrl = Uri.tryParse(requiredString('licenseUrl'));
    final sourceUrl = Uri.tryParse(requiredString('sourceUrl'));
    if (url?.scheme != 'https' ||
        url?.host.isEmpty != false ||
        licenseUrl?.scheme != 'https' ||
        licenseUrl?.host.isEmpty != false ||
        sourceUrl?.scheme != 'https' ||
        sourceUrl?.host.isEmpty != false) {
      throw const FormatException(
        'Exercise media and provenance URLs must use HTTPS.',
      );
    }
    return LicensedExerciseAsset(
      url: url.toString(),
      author: author is String && author.trim().isNotEmpty
          ? author.trim()
          : null,
      license: requiredString('license'),
      licenseUrl: licenseUrl.toString(),
      sourceUrl: sourceUrl.toString(),
      durationSeconds: isVideo && duration is num
          ? duration.toDouble()
          : null,
    );
  }

  static List<String> _stringList(Object? value, String field) {
    if (value == null) return const [];
    if (value is! List || value.any((item) => item is! String)) {
      throw FormatException('Exercise $field must be a list of strings.');
    }
    return List<String>.from(value);
  }
}
