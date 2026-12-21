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

  test('parses snake_case payloads emitted by the dataset export script', () {
    const exported = FeatureContentRecord(
      feature: 'exercise_catalog',
      key: 'ex_wger_10',
      locale: 'fr',
      targetRole: 'all',
      sortOrder: 0,
      payload: {
        'name': 'Push-up',
        'name_fr': 'Pompes',
        'category': 'Chest',
        'difficulty': 'beginner',
        'equipment': 'bodyweight',
        'primary_muscles': ['Pectorals'],
        'secondary_muscles': ['Triceps'],
        'instructions': ['Keep the body straight.'],
        'metadata_source': 'wger',
        'metadata_source_url': 'https://wger.de/',
        'metadata_license': 'CC-BY-SA 4',
        'metadata_license_url':
            'https://creativecommons.org/licenses/by-sa/4.0/',
        'metadata_author': 'Exercise author',
        'image': {
          'url': 'https://wger.de/media/exercise-images/10/a.webp',
          'author': 'Image author',
          'license': 'CC-BY-SA 4',
          'license_url': 'https://creativecommons.org/licenses/by-sa/4.0/',
          'source_url': 'https://wger.de/',
        },
        'video': {
          'url': 'https://wger.de/media/exercise-video/10/a.mp4',
          'author': 'Video author',
          'license': 'CC-BY-SA 4',
          'license_url': 'https://creativecommons.org/licenses/by-sa/4.0/',
          'source_url': 'https://wger.de/media/exercise-video/10/a.mp4',
          'duration_seconds': 12.5,
        },
      },
    );

    final exercise = ExerciseCatalogRepository.parseExercise(exported);

    expect(exercise.id, 'ex_wger_10');
    expect(exercise.muscleGroups, ['Pectorals', 'Triceps']);
    expect(exercise.metadataSource, 'wger');
    expect(exercise.metadataSourceUrl, 'https://wger.de/');
    expect(exercise.metadataLicense, 'CC-BY-SA 4');
    expect(exercise.metadataLicenseUrl,
        'https://creativecommons.org/licenses/by-sa/4.0/');
    expect(exercise.metadataAuthor, 'Exercise author');
    expect(exercise.media?.image?.url,
        'https://wger.de/media/exercise-images/10/a.webp');
    expect(exercise.media?.image?.licenseUrl,
        'https://creativecommons.org/licenses/by-sa/4.0/');
    expect(exercise.media?.image?.sourceUrl, 'https://wger.de/');
    expect(exercise.media?.video?.durationSeconds, 12.5);
    expect(exercise.imageUrl,
        'https://wger.de/media/exercise-images/10/a.webp');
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
