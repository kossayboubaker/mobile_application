import 'package:flutter/foundation.dart';
import 'mongo_api_service.dart';
import 'connectivity_service.dart';

/// Service proxy IA qui route les requêtes vers l'API MongoDB
/// (clé fournisseur côté serveur uniquement, jamais embarquée dans le client).
class AiProxyService {
  static final AiProxyService _instance = AiProxyService._internal();
  factory AiProxyService() => _instance;
  AiProxyService._internal();

  static const String _unavailableMessage =
      'Service IA temporairement indisponible. Réessayez dans quelques instants.';

  /// Calcule les calories via le serveur (calcul déterministe CIQUAL 2025).
  Future<String> calculateCalories(
    List<Map<String, dynamic>> dishesWithPortions,
  ) async {
    if (!ConnectivityService().isOnline) {
      return 'Service IA indisponible hors connexion.';
    }
    try {
      final data = await MongoApiService.postJson(
        '/ai/calories',
        {'dishes': dishesWithPortions},
        timeout: const Duration(seconds: 30),
      );
      final result = data['result'];
      if (result is String && result.isNotEmpty) {
        debugPrint('[AiProxy] Réponse calories via API MongoDB (${data['model']})');
        return result;
      }
    } on MongoApiException catch (error) {
      debugPrint('[AiProxy] Endpoint calories indisponible: ${error.message}');
    } catch (_) {
      debugPrint('[AiProxy] Endpoint calories indisponible.');
    }
    return _unavailableMessage;
  }

  /// Répond aux questions fitness via l'API (RAG exercices + CIQUAL).
  Future<String> askGymQuestion(String question) async {
    if (!ConnectivityService().isOnline) {
      return 'Service IA indisponible hors connexion.';
    }
    try {
      final data = await MongoApiService.postJson(
        '/ai/ask',
        {'question': question},
        timeout: const Duration(seconds: 45),
      );
      final result = data['result'];
      if (result is String && result.isNotEmpty) {
        debugPrint('[AiProxy] Réponse ask via API MongoDB (${data['model']})');
        return result;
      }
    } on MongoApiException catch (error) {
      debugPrint('[AiProxy] Endpoint ask indisponible: ${error.message}');
    } catch (_) {
      debugPrint('[AiProxy] Endpoint ask indisponible.');
    }
    return _unavailableMessage;
  }
}
