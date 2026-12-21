import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/models/feature_content.dart';
import 'package:projetmobile/services/exercise_catalog_repository.dart';

void main() {
  const record = FeatureContentRecord(
    feature: 'exercise_catalog',
    key: 'hammer_curl',
    locale: 'fr',
    targetRole: 'all',
    sortOrder: 1,
    payload: {
      'name': 'Curl marteau',
      'category': 'Musculation',
      'description': 'Flexion de coude avec haltères.',
      'difficulty': 'Débutant',
      'duration': 10,
      'repetitions': 12,
      'sets': 3,
      'muscleGroups': ['Biceps'],
      'equipment': 'Haltères',
      'instructions': ['Garder les coudes près du corps.'],
      'metadataSource': 'Coach',
      'metadataSourceUrl': 'https://example.test/exercise',
      'metadataLicense': 'CC BY 4.0',
      'metadataLicenseUrl': 'https://creativecommons.org/licenses/by/4.0/',
      'image': {
        'url': 'https://cdn.example.test/curl.jpg',
        'author': 'Coach',
        'license': 'CC BY 4.0',
        'licenseUrl': 'https://creativecommons.org/licenses/by/4.0/',
        'sourceUrl': 'https://example.test/curl',
      },
      'video': {
        'url': 'https://cdn.example.test/curl.mp4',
        'author': 'Coach',
        'license': 'CC BY 4.0',
        'licenseUrl': 'https://creativecommons.org/licenses/by/4.0/',
        'sourceUrl': 'https://example.test/curl-video',
        'durationSeconds': 10.37,
      },
    },
  );

  test('maps CMS records and keeps image/video provenance', () {
    final exercise = ExerciseCatalogRepository.parseExercise(record);

    expect(exercise.id, 'hammer_curl');
    expect(exercise.name, 'Curl marteau');
    expect(exercise.muscleGroups, ['Biceps']);
    expect(exercise.media?.image?.license, 'CC BY 4.0');
    expect(exercise.media?.video?.author, 'Coach');
    expect(exercise.media?.video?.durationSeconds, 10.37);
  });

  test('rejects exercise media without HTTPS provenance', () {
    final payload = Map<String, Object?>.from(record.payload);
    payload['video'] = {
      'url': 'http://cdn.example.test/curl.mp4',
      'license': 'CC BY 4.0',
      'licenseUrl': 'https://creativecommons.org/licenses/by/4.0/',
      'sourceUrl': 'https://example.test/curl-video',
    };
    final invalid = FeatureContentRecord(
      feature: record.feature,
      key: record.key,
      locale: record.locale,
      targetRole: record.targetRole,
      sortOrder: record.sortOrder,
      payload: payload,
    );

    expect(
      () => ExerciseCatalogRepository.parseExercise(invalid),
      throwsFormatException,
    );
  });

  test('rejects malformed exercise records instead of fabricating defaults', () {
    const invalid = FeatureContentRecord(
      feature: 'exercise_catalog',
      key: 'missing-name',
      locale: 'fr',
      targetRole: 'all',
      sortOrder: 0,
      payload: {'category': 'Musculation'},
    );

    expect(
      () => ExerciseCatalogRepository.parseExercise(invalid),
      throwsFormatException,
    );
  });
}
