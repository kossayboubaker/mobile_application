import 'package:flutter/foundation.dart';
import 'supabase_service.dart';
import 'connectivity_service.dart';

/// Service proxy IA qui route les requêtes vers la Supabase Edge Function
/// (clé API côté serveur uniquement, jamais embarquée dans le client).
class AiProxyService {
  static final AiProxyService _instance = AiProxyService._internal();
  factory AiProxyService() => _instance;
  AiProxyService._internal();

  static const String _unavailableMessage =
      'Service IA temporairement indisponible. Réessayez dans quelques instants.';

  /// Calcule les calories via le proxy Edge Function.
  Future<String> calculateCalories(List<Map<String, dynamic>> dishesWithPortions) async {
    if (!ConnectivityService().isOnline) {
      return 'Service IA indisponible hors connexion. Votre demande a été mise en file d\'attente.';
    }

    if (SupabaseService.isConfigured) {
      try {
        final client = SupabaseService.client!;
        final response = await client.functions.invoke(
          'ai-calories',
          body: {'dishes': dishesWithPortions},
        );
        if (response.data != null) {
          final data = response.data as Map<String, dynamic>;
          final result = data['result'] as String?;
          if (result != null && result.isNotEmpty) {
            debugPrint('[AiProxy] Réponse calories via Edge Function (${data['tokens_used'] ?? 0} tokens)');
            return result;
          }
        }
      } catch (e) {
        debugPrint('[AiProxy] Edge Function indisponible: $e');
      }
    }

    return _unavailableMessage;
  }

  /// Répond aux questions fitness via le proxy Edge Function.
  Future<String> askGymQuestion(String question) async {
    if (!ConnectivityService().isOnline) {
      return 'Service IA indisponible hors connexion. Votre demande a été mise en file d\'attente.';
    }

    if (SupabaseService.isConfigured) {
      try {
        final client = SupabaseService.client!;
        final response = await client.functions.invoke(
          'ai-ask',
          body: {'question': question},
        );
        if (response.data != null) {
          final data = response.data as Map<String, dynamic>;
          final result = data['result'] as String?;
          if (result != null && result.isNotEmpty) {
            debugPrint('[AiProxy] Réponse ask via Edge Function');
            return result;
          }
        }
      } catch (e) {
        debugPrint('[AiProxy] Edge Function indisponible: $e');
      }
    }

    return _unavailableMessage;
  }
}
