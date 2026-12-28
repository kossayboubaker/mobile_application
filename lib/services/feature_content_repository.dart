import 'package:flutter/foundation.dart';

import '../models/feature_content.dart';
import 'mongo_api_service.dart';

class FeatureContentException implements Exception {
  final String message;

  const FeatureContentException(this.message);

  @override
  String toString() => message;
}

class FeatureContentRepository {
  const FeatureContentRepository();

  Future<List<FeatureContentRecord>> loadPublished({
    required String feature,
    String locale = 'fr',
    String role = 'all',
  }) async {
    try {
      final data = await MongoApiService.getJson(
        '/feature-content',
        query: {'feature': feature, 'locale': locale, 'role': role},
      );
      final items = data['items'];
      if (items is! List) {
        throw const FormatException('La réponse de contenu est invalide.');
      }

      return items.map((item) {
        if (item is! Map) {
          throw const FormatException('Enregistrement de contenu invalide.');
        }
        return FeatureContentRecord.fromJson(
          Map<String, Object?>.from(item),
        );
      }).toList(growable: false);
    } on FeatureContentException {
      rethrow;
    } on FormatException {
      rethrow;
    } catch (error, stackTrace) {
      debugPrint('Feature content load failed for $feature: $error');
      Error.throwWithStackTrace(
        FeatureContentException(
          'Impossible de charger le contenu de cette fonctionnalité.',
        ),
        stackTrace,
      );
    }
  }
}
