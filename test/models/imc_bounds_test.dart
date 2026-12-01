import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/widgets/imc_card.dart';

void main() {
  group('IMCData — validation des bornes', () {
    test('taille 50 cm est valide (borne basse)', () {
      final data = IMCData(height: 50, weight: 20, age: null, gender: null);
      expect(data.calculateIMC(), isNotNull);
    });

    test('taille 280 cm est valide (borne haute)', () {
      final data = IMCData(height: 280, weight: 100, age: null, gender: null);
      expect(data.calculateIMC(), isNotNull);
    });

    test('poids 2 kg est valide (borne basse)', () {
      final data = IMCData(height: 100, weight: 2, age: null, gender: null);
      expect(data.calculateIMC(), isNotNull);
    });

    test('calcul précis : 70kg / (1.75m)² = 22.86', () {
      final data = IMCData(height: 175, weight: 70, age: null, gender: null);
      final imc = data.calculateIMC()!;
      expect(imc, closeTo(22.86, 0.01));
    });

    test('calcul précis : 90kg / (1.65m)² = 33.06 → Obésité', () {
      final data = IMCData(height: 165, weight: 90, age: null, gender: null);
      final (category, _) = data.getIMCStatus();
      expect(category, 'Obésité');
    });

    test('calcul précis : 55kg / (1.80m)² = 16.97 → Sous-poids', () {
      final data = IMCData(height: 180, weight: 55, age: null, gender: null);
      final (category, _) = data.getIMCStatus();
      expect(category, 'Sous-poids');
    });
  });
}
