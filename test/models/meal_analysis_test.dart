import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/models/meal_analysis.dart';

void main() {
  group('MealFoodSuggestion', () {
    test('parses visual candidates without accepting nutrition estimates', () {
      final suggestion = MealFoodSuggestion.fromJson({
        'name': 'couscous',
        'alternatives': ['semoule', 'riz'],
        'portionMinG': 180,
        'portionMaxG': 260,
        'visualConfidence': 0.62,
      });

      expect(suggestion.name, 'couscous');
      expect(suggestion.portionMinG, 180);
      expect(suggestion.portionMaxG, 260);
      expect(suggestion.visualConfidence, 0.62);
    });

    test('rejects invalid portion ranges and confidence values', () {
      expect(
        () => MealFoodSuggestion.fromJson({
          'name': 'repas',
          'alternatives': [],
          'portionMinG': 250,
          'portionMaxG': 150,
          'visualConfidence': 0.8,
        }),
        throwsFormatException,
      );
      expect(
        () => MealFoodSuggestion.fromJson({
          'name': 'repas',
          'alternatives': [],
          'portionMinG': 100,
          'portionMaxG': 150,
          'visualConfidence': 1.4,
        }),
        throwsFormatException,
      );
    });
  });

  test(
    'calculates nutrition bounds from selected source records and portions',
    () {
      final food = ConfirmedMealFood(
        name: 'Riz cuit',
        portionMinG: 100,
        portionMaxG: 150,
        visualConfidence: 0.9,
        nutritionSource: const FoodNutritionRecord(
          source: 'USDA FoodData Central',
          sourceId: '123',
          name: 'Rice, white, cooked',
          dataType: 'Survey (FNDDS)',
          sourceUrl: 'https://fdc.nal.usda.gov/food/123',
          nutrientsPer100G: FoodNutritionValues(
            energyKcal: 130,
            proteinG: 2.7,
            carbohydrateG: 28,
            fatG: 0.3,
          ),
        ),
      );

      final result = MealNutritionRange.calculate([food]);
      expect(result.energyMinKcal, 130);
      expect(result.energyMaxKcal, 195);
      expect(result.carbohydrateMinG, 28);
      expect(result.carbohydrateMaxG, 42);
    },
  );

  test('does not calculate totals when a source nutrient is missing', () {
    final food = ConfirmedMealFood(
      name: 'Aliment',
      portionMinG: 100,
      portionMaxG: 100,
      visualConfidence: 0.5,
      nutritionSource: const FoodNutritionRecord(
        source: 'USDA FoodData Central',
        sourceId: '456',
        name: 'Food with incomplete nutrition',
        dataType: 'Foundation',
        sourceUrl: 'https://fdc.nal.usda.gov/food/456',
        nutrientsPer100G: FoodNutritionValues(
          energyKcal: 100,
          proteinG: null,
          carbohydrateG: 10,
          fatG: 2,
        ),
      ),
    );

    expect(() => MealNutritionRange.calculate([food]), throwsArgumentError);
  });
}
