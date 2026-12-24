import '../models/exercise.dart';
import '../models/exercise_media.dart';
import '../models/feature_content.dart';
import 'feature_content_repository.dart';
import 'mongo_api_service.dart';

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

    String optionalStringValue(Object? value, String field) {
      if (value == null) return '';
      if (value is! String) {
        throw FormatException('Exercise field "$field" must be a string.');
      }
      return value.trim();
    }

    String optionalString(String field) {
      return optionalStringValue(values[field], field);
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
    final image = _parseAsset(_field(values, const ['image']));
    final video = _parseAsset(
      _field(values, const ['video']),
      isVideo: true,
    );
    final rawLocalVideo = _field(values, const ['localVideo', 'local_video']);
    final localVideoUrl = rawLocalVideo is String &&
            rawLocalVideo.startsWith('/media/')
        ? '${MongoApiService.baseUrl}$rawLocalVideo'
        : null;

    return Exercise(
      id: record.key,
      name: name,
      category: category,
      description: optionalString('description'),
      imageUrl: image?.url ?? '',
      videoUrl: localVideoUrl ?? video?.url ?? '',
      difficulty: difficulty,
      duration: number('duration'),
      repetitions: number('repetitions'),
      sets: number('sets'),
      instructions: _stringList(
        _field(values, const ['instructions']),
        'instructions',
      ),
      muscleGroups: {
        ..._stringList(
          _field(values, const ['muscleGroups']),
          'muscleGroups',
        ),
        ..._stringList(
          _field(values, const ['primary_muscles']),
          'primary_muscles',
        ),
        ..._stringList(
          _field(values, const ['secondary_muscles']),
          'secondary_muscles',
        ),
      }.toList(growable: false),
      equipment: optionalString('equipment'),
      media: image == null && video == null
          ? null
          : ExerciseMedia(image: image, video: video),
      metadataSource: optionalStringValue(
        _field(values, const ['metadataSource', 'metadata_source']),
        'metadataSource',
      ),
      metadataSourceUrl: optionalStringValue(
        _field(values, const [
          'metadataSourceUrl',
          'metadata_source_url',
        ]),
        'metadataSourceUrl',
      ),
      metadataAuthor: optionalStringValue(
        _field(values, const ['metadataAuthor', 'metadata_author']),
        'metadataAuthor',
      ),
      metadataLicense: optionalStringValue(
        _field(values, const ['metadataLicense', 'metadata_license']),
        'metadataLicense',
      ),
      metadataLicenseUrl: optionalStringValue(
        _field(values, const [
          'metadataLicenseUrl',
          'metadata_license_url',
        ]),
        'metadataLicenseUrl',
      ),
    );
  }

  /// Reads the first present payload key among [aliases]. Payloads may come
  /// from hand-authored rows (camelCase) or from the dataset export pipeline
  /// (snake_case); both conventions are accepted.
  static Object? _field(
    Map<String, Object?> values,
    List<String> aliases,
  ) {
    for (final alias in aliases) {
      if (values.containsKey(alias)) return values[alias];
    }
    return null;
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
    final duration = _field(data, const [
      'durationSeconds',
      'duration_seconds',
    ]);
    if (duration != null && duration is! num) {
      throw const FormatException('Media duration must be numeric.');
    }
    String requiredAssetString(List<String> aliases) {
      for (final alias in aliases) {
        final item = data[alias];
        if (item is String && item.trim().isNotEmpty) return item.trim();
      }
      throw FormatException(
        'Exercise media field "${aliases.join('/')}" is required.',
      );
    }

    final author = _field(data, const ['author']);
    final url = Uri.tryParse(requiredAssetString(const ['url']));
    final licenseUrl = Uri.tryParse(
      requiredAssetString(const ['licenseUrl', 'license_url']),
    );
    final sourceUrl = Uri.tryParse(
      requiredAssetString(const ['sourceUrl', 'source_url']),
    );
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
      license: requiredAssetString(const ['license']),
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
