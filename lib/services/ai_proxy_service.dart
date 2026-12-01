import 'package:flutter/foundation.dart';
import 'supabase_service.dart';
import 'groq_service.dart';
import 'connectivity_service.dart';

/// Service proxy IA qui route les requêtes vers :
/// 1. La Supabase Edge Function si Supabase est configuré
/// 2. GroqService direct en fallback (clé côté client — à révoquer en production)
class AiProxyService {
  static final AiProxyService _instance = AiProxyService._internal();
  factory AiProxyService() => _instance;
  AiProxyService._internal();

  final GroqService _fallback = GroqService();

  /// Calcule les calories via le proxy (ou GroqService en fallback).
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
        debugPrint('[AiProxy] Edge Function indisponible, fallback Groq direct: $e');
      }
    }

    debugPrint('[AiProxy] Utilisation du fallback GroqService direct.');
    return _fallback.calculateCalories(dishesWithPortions);
  }

  /// Répond aux questions fitness via le proxy (ou GroqService en fallback).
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
        debugPrint('[AiProxy] Edge Function indisponible, fallback Groq direct: $e');
      }
    }

    return _fallback.askGymQuestion(question);
  }
}
