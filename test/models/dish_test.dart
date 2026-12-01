import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/data/dishes_data.dart';

void main() {
  group('allDishes', () {
    test('list is not empty', () {
      expect(allDishes, isNotEmpty);
    });

    test('contains items in Plat principal or Entree category', () {
      final targetCategories = {'Plat principal', 'Entree'};
      final hasTarget = allDishes.any((d) => targetCategories.contains(d.category));
      expect(hasTarget, isTrue,
          reason: 'allDishes must contain at least one item with category '
              '"Plat principal" or "Entree"');
    });

    test('all dishes have defaultPortionG greater than 0', () {
      for (final dish in allDishes) {
        expect(dish.defaultPortionG, greaterThan(0),
            reason: 'Dish "${dish.name}" has defaultPortionG <= 0');
      }
    });

    test('all dishes have a non-empty name', () {
      for (final dish in allDishes) {
        expect(dish.name.trim(), isNotEmpty,
            reason: 'Found a dish with an empty name');
      }
    });

    test('all dishes have a non-empty category', () {
      for (final dish in allDishes) {
        expect(dish.category.trim(), isNotEmpty,
            reason: 'Dish "${dish.name}" has an empty category');
      }
    });
  });
}
