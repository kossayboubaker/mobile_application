import 'package:flutter/foundation.dart';

import '../models/feature_content.dart';
import 'supabase_service.dart';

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
    final client = SupabaseService.client;
    if (client == null) {
      throw const FeatureContentException(
        'Le contenu dynamique nécessite une configuration Supabase.',
      );
    }

    try {
      final response = await client.rpc(
        'get_feature_content',
        params: {
          'p_feature': feature,
          'p_locale': locale,
          'p_role': role,
        },
      );
      if (response is! List) {
        throw const FormatException('La réponse de contenu est invalide.');
      }

      return response.map((item) {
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
