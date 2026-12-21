import 'dart:convert';

import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/meal_analysis.dart';
import 'supabase_service.dart';

class MealAnalysisException implements Exception {
  final String message;

  const MealAnalysisException(this.message);

  @override
  String toString() => message;
}

class MealAnalysisService {
  static const int maxPhotoBytes = 4 * 1024 * 1024;
  static const String fdcAttribution =
      'U.S. Department of Agriculture, Agricultural Research Service. '
      'FoodData Central, 2019. fdc.nal.usda.gov.';
  static const String openFoodFactsAttribution = 'Open Food Facts';

  Future<MealPhotoAnalysisResult> analyzePhoto(XFile image) async {
    final size = await image.length();
    if (size <= 0 || size > maxPhotoBytes) {
      throw const MealAnalysisException('La photo doit peser moins de 4 Mo.');
    }
    final bytes = await image.readAsBytes();
    final encoded = base64Encode(bytes);
    final dataUrl = 'data:image/jpeg;base64,$encoded';
    final response = await _invoke('ai-meal-analysis', {
      'imageDataUrl': dataUrl,
    });
    final rawItems = response['items'];
    if (rawItems is! List) {
      throw const FormatException(
        'La réponse IA ne contient pas de suggestions valides.',
      );
    }
    final items = rawItems
        .map((item) {
          if (item is! Map) {
            throw const FormatException('Suggestion alimentaire invalide.');
          }
          return MealFoodSuggestion.fromJson(Map<String, Object?>.from(item));
        })
        .toList(growable: false);
    final modelVersion = response['modelVersion'];
    if (modelVersion is! String || modelVersion.isEmpty) {
      throw const FormatException('Version du modèle de vision manquante.');
    }
    return MealPhotoAnalysisResult(items: items, modelVersion: modelVersion);
  }

  Future<List<FoodNutritionRecord>> searchFdc(String query) async {
    final response = await _invoke('nutrition-search', {
      'source': 'fdc',
      'query': _validateQuery(query),
    });
    return _parseFoods(response);
  }

  Future<FoodNutritionRecord?> lookupOpenFoodFacts(String barcode) async {
    final normalized = barcode.trim();
    if (!RegExp(r'^\d{8,14}$').hasMatch(normalized)) {
      throw ArgumentError('Le code-barres doit contenir 8 à 14 chiffres.');
    }
    final response = await _invoke('nutrition-search', {
      'source': 'openfoodfacts',
      'barcode': normalized,
    });
    final food = response['food'];
    if (food == null) return null;
    if (food is! Map) {
      throw const FormatException('La réponse Open Food Facts est invalide.');
    }
    return FoodNutritionRecord.fromJson(Map<String, Object?>.from(food));
  }

  Future<Map<String, Object?>> _invoke(
    String function,
    Map<String, Object?> body,
  ) async {
    if (!SupabaseService.isConfigured || SupabaseService.client == null) {
      throw const MealAnalysisException(
        'Le service nutritionnel n’est pas configuré. Aucune estimation locale de remplacement ne sera inventée.',
      );
    }
    try {
      final result = await SupabaseService.client!.functions.invoke(
        function,
        body: body,
      );
      if (result.data is! Map) {
        throw const FormatException('Réponse nutritionnelle invalide.');
      }
      final response = Map<String, Object?>.from(result.data as Map);
      if (response['error'] is String) {
        throw MealAnalysisException(response['error'] as String);
      }
      return response;
    } on FunctionException catch (error) {
      debugPrint(
        'Nutrition function $function failed with status ${error.status}: ${error.reasonPhrase}',
      );
      throw const MealAnalysisException(
        'Le service nutritionnel est indisponible. Réessaie plus tard.',
      );
    }
  }

  List<FoodNutritionRecord> _parseFoods(Map<String, Object?> response) {
    final rawFoods = response['foods'];
    if (rawFoods is! List) {
      throw const FormatException(
        'La réponse USDA ne contient pas de résultats.',
      );
    }
    return rawFoods
        .map((food) {
          if (food is! Map) {
            throw const FormatException('Enregistrement USDA invalide.');
          }
          return FoodNutritionRecord.fromJson(Map<String, Object?>.from(food));
        })
        .toList(growable: false);
  }

  String _validateQuery(String value) {
    final query = value.trim();
    if (query.length < 2 || query.length > 120) {
      throw ArgumentError('La recherche doit contenir de 2 à 120 caractères.');
    }
    return query;
  }
}
