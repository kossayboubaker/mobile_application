import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/data/tunisian_dishes_data.dart';

void main() {
  group('TunisianDishesData', () {
    test('contient au moins 20 plats', () {
      expect(tunisianDishes.length, greaterThanOrEqualTo(20));
    });

    test('contient du couscous', () {
      final couscous = tunisianDishes.where(
        (d) => d.name.toLowerCase().contains('couscous'),
      ).toList();
      expect(couscous, isNotEmpty);
    });

    test('tous les plats ont une portion > 0', () {
      for (final dish in tunisianDishes) {
        expect(dish.defaultPortionG, greaterThan(0),
            reason: '${dish.name} a une portion invalide');
      }
    });

    test('tous les plats ont une catégorie non vide', () {
      for (final dish in tunisianDishes) {
        expect(dish.category, isNotEmpty,
            reason: '${dish.name} n\'a pas de catégorie');
      }
    });

    test('contient des plats de catégorie Plat principal', () {
      final mainDishes = tunisianDishes.where(
        (d) => d.category == 'Plat principal',
      ).toList();
      expect(mainDishes, isNotEmpty);
    });
  });
}
