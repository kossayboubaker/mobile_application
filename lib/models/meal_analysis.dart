import 'dart:convert';

class MealFoodSuggestion {
  final String name;
  final List<String> alternatives;
  final double portionMinG;
  final double portionMaxG;
  final double? visualConfidence;

  const MealFoodSuggestion({
    required this.name,
    required this.alternatives,
    required this.portionMinG,
    required this.portionMaxG,
    required this.visualConfidence,
  });

  factory MealFoodSuggestion.fromJson(Map<String, Object?> json) {
    final name = json['name'];
    final alternatives = json['alternatives'];
    final min = json['portionMinG'];
    final max = json['portionMaxG'];
    final confidence = json['visualConfidence'];
    if (name is! String ||
        name.trim().isEmpty ||
        name.length > 120 ||
        alternatives is! List ||
        alternatives.length > 5 ||
        alternatives.any((value) => value is! String) ||
        min is! num ||
        max is! num ||
        confidence is! num ||
        !min.isFinite ||
        !max.isFinite ||
        !confidence.isFinite ||
        min < 1 ||
        max < min ||
        max > 3000 ||
        confidence < 0 ||
        confidence > 1) {
      throw const FormatException('Suggestion alimentaire invalide.');
    }

    return MealFoodSuggestion(
      name: name.trim(),
      alternatives: alternatives.cast<String>(),
      portionMinG: min.toDouble(),
      portionMaxG: max.toDouble(),
      visualConfidence: confidence.toDouble(),
    );
  }
}

class MealPhotoAnalysisResult {
  final List<MealFoodSuggestion> items;
  final String modelVersion;

  const MealPhotoAnalysisResult({
    required this.items,
    required this.modelVersion,
  });
}

class FoodNutritionValues {
  final double? energyKcal;
  final double? proteinG;
  final double? carbohydrateG;
  final double? fatG;

  const FoodNutritionValues({
    required this.energyKcal,
    required this.proteinG,
    required this.carbohydrateG,
    required this.fatG,
  });

  factory FoodNutritionValues.fromJson(Map<String, Object?> json) {
    double? value(String key) {
      final item = json[key];
      if (item == null) return null;
      if (item is! num || !item.isFinite || item < 0) {
        throw const FormatException('Valeur nutritionnelle invalide.');
      }
      return item.toDouble();
    }

    return FoodNutritionValues(
      energyKcal: value('energyKcal'),
      proteinG: value('proteinG'),
      carbohydrateG: value('carbohydrateG'),
      fatG: value('fatG'),
    );
  }

  bool get isComplete =>
      energyKcal != null &&
      proteinG != null &&
      carbohydrateG != null &&
      fatG != null;

  Map<String, Object?> toJson() => {
    'energyKcal': energyKcal,
    'proteinG': proteinG,
    'carbohydrateG': carbohydrateG,
    'fatG': fatG,
  };
}

class FoodNutritionRecord {
  final String source;
  final String sourceId;
  final String name;
  final String dataType;
  final String sourceUrl;
  final FoodNutritionValues nutrientsPer100G;

  const FoodNutritionRecord({
    required this.source,
    required this.sourceId,
    required this.name,
    required this.dataType,
    required this.sourceUrl,
    required this.nutrientsPer100G,
  });

  factory FoodNutritionRecord.fromJson(Map<String, Object?> json) {
    final source = json['source'];
    final sourceId = json['sourceId'];
    final name = json['name'];
    final dataType = json['dataType'];
    final sourceUrl = json['sourceUrl'];
    final nutrients = json['nutrientsPer100G'];
    if (source is! String ||
        sourceId is! String ||
        name is! String ||
        dataType is! String ||
        sourceUrl is! String ||
        nutrients is! Map) {
      throw const FormatException('Source nutritionnelle invalide.');
    }
    return FoodNutritionRecord(
      source: source,
      sourceId: sourceId,
      name: name,
      dataType: dataType,
      sourceUrl: sourceUrl,
      nutrientsPer100G: FoodNutritionValues.fromJson(
        Map<String, Object?>.from(nutrients),
      ),
    );
  }

  Map<String, Object?> toJson() => {
    'source': source,
    'sourceId': sourceId,
    'name': name,
    'dataType': dataType,
    'sourceUrl': sourceUrl,
    'nutrientsPer100G': nutrientsPer100G.toJson(),
  };
}

class ConfirmedMealFood {
  final String name;
  final double portionMinG;
  final double portionMaxG;
  final double? visualConfidence;
  final FoodNutritionRecord nutritionSource;

  const ConfirmedMealFood({
    required this.name,
    required this.portionMinG,
    required this.portionMaxG,
    required this.visualConfidence,
    required this.nutritionSource,
  });

  Map<String, Object?> toJson() => {
    'name': name,
    'portionMinG': portionMinG,
    'portionMaxG': portionMaxG,
    'visualConfidence': visualConfidence,
    'nutritionSource': nutritionSource.toJson(),
  };
}

class MealAnalysisSummary {
  final String id;
  final DateTime analyzedAt;
  final String source;
  final List<ConfirmedMealFood> foods;
  final MealNutritionRange nutritionRange;
  final String modelVersion;
  final String consentRef;

  const MealAnalysisSummary({
    required this.id,
    required this.analyzedAt,
    required this.source,
    required this.foods,
    required this.nutritionRange,
    required this.modelVersion,
    required this.consentRef,
  });

  factory MealAnalysisSummary.fromRow(Map<String, Object?> row) {
    final id = row['id'];
    final analyzedAt = row['analyzedAt'];
    final source = row['source'];
    final rawFoods = row['confirmedFoods'];
    final rawRange = row['nutritionRange'];
    final modelVersion = row['modelVersion'];
    final consentRef = row['consentRef'];
    if (id is! String ||
        analyzedAt is! String ||
        source is! String ||
        rawFoods is! String ||
        rawRange is! String ||
        modelVersion is! String ||
        consentRef is! String) {
      throw const FormatException('Entrée du journal nutritionnel invalide.');
    }

    final foodsJson = jsonDecode(rawFoods);
    final rangeJson = jsonDecode(rawRange);
    if (foodsJson is! List || rangeJson is! Map) {
      throw const FormatException('Résumé nutritionnel invalide.');
    }
    final foods = foodsJson
        .map((food) {
          if (food is! Map) {
            throw const FormatException('Aliment confirmé invalide.');
          }
          final values = Map<String, Object?>.from(food);
          final name = values['name'];
          final min = values['portionMinG'];
          final max = values['portionMaxG'];
          final confidence = values['visualConfidence'];
          final sourceRecord = values['nutritionSource'];
          if (name is! String ||
              min is! num ||
              max is! num ||
              (confidence != null && confidence is! num) ||
              sourceRecord is! Map) {
            throw const FormatException('Aliment confirmé invalide.');
          }
          return ConfirmedMealFood(
            name: name,
            portionMinG: min.toDouble(),
            portionMaxG: max.toDouble(),
            visualConfidence: (confidence as num?)?.toDouble(),
            nutritionSource: FoodNutritionRecord.fromJson(
              Map<String, Object?>.from(sourceRecord),
            ),
          );
        })
        .toList(growable: false);

    final values = Map<String, Object?>.from(rangeJson);
    double number(String key) {
      final value = values[key];
      if (value is! num || !value.isFinite || value < 0) {
        throw const FormatException('Fourchette nutritionnelle invalide.');
      }
      return value.toDouble();
    }

    return MealAnalysisSummary(
      id: id,
      analyzedAt: DateTime.parse(analyzedAt),
      source: source,
      foods: foods,
      nutritionRange: MealNutritionRange(
        energyMinKcal: number('energyMinKcal'),
        energyMaxKcal: number('energyMaxKcal'),
        proteinMinG: number('proteinMinG'),
        proteinMaxG: number('proteinMaxG'),
        carbohydrateMinG: number('carbohydrateMinG'),
        carbohydrateMaxG: number('carbohydrateMaxG'),
        fatMinG: number('fatMinG'),
        fatMaxG: number('fatMaxG'),
      ),
      modelVersion: modelVersion,
      consentRef: consentRef,
    );
  }
}

class MealNutritionRange {
  final double energyMinKcal;
  final double energyMaxKcal;
  final double proteinMinG;
  final double proteinMaxG;
  final double carbohydrateMinG;
  final double carbohydrateMaxG;
  final double fatMinG;
  final double fatMaxG;

  const MealNutritionRange({
    required this.energyMinKcal,
    required this.energyMaxKcal,
    required this.proteinMinG,
    required this.proteinMaxG,
    required this.carbohydrateMinG,
    required this.carbohydrateMaxG,
    required this.fatMinG,
    required this.fatMaxG,
  });

  factory MealNutritionRange.calculate(List<ConfirmedMealFood> foods) {
    if (foods.isEmpty) {
      throw ArgumentError('Confirme au moins un aliment.');
    }
    for (final food in foods) {
      if (food.name.trim().isEmpty ||
          !food.portionMinG.isFinite ||
          !food.portionMaxG.isFinite ||
          food.portionMinG < 1 ||
          food.portionMaxG < food.portionMinG ||
          food.portionMaxG > 3000 ||
          !food.nutritionSource.nutrientsPer100G.isComplete) {
        throw ArgumentError(
          'Une portion ou une source nutritionnelle est invalide.',
        );
      }
    }

    double total(double? Function(FoodNutritionValues) nutrient, bool maximum) {
      return foods.fold(0, (sum, food) {
        final values = food.nutritionSource.nutrientsPer100G;
        final per100G = nutrient(values)!;
        final grams = maximum ? food.portionMaxG : food.portionMinG;
        return sum + per100G * grams / 100;
      });
    }

    return MealNutritionRange(
      energyMinKcal: total((value) => value.energyKcal, false),
      energyMaxKcal: total((value) => value.energyKcal, true),
      proteinMinG: total((value) => value.proteinG, false),
      proteinMaxG: total((value) => value.proteinG, true),
      carbohydrateMinG: total((value) => value.carbohydrateG, false),
      carbohydrateMaxG: total((value) => value.carbohydrateG, true),
      fatMinG: total((value) => value.fatG, false),
      fatMaxG: total((value) => value.fatG, true),
    );
  }

  Map<String, Object?> toJson() => {
    'energyMinKcal': energyMinKcal,
    'energyMaxKcal': energyMaxKcal,
    'proteinMinG': proteinMinG,
    'proteinMaxG': proteinMaxG,
    'carbohydrateMinG': carbohydrateMinG,
    'carbohydrateMaxG': carbohydrateMaxG,
    'fatMinG': fatMinG,
    'fatMaxG': fatMaxG,
  };
}
