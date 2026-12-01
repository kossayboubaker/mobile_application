import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/widgets/imc_card.dart';

void main() {
  group('IMCData', () {
    test('calcule IMC correctement', () {
      final data = IMCData(height: 175, weight: 70, age: 25, gender: 'Homme');
      expect(data.calculateIMC()!, closeTo(22.86, 0.1));
    });

    test('retourne null si taille nulle', () {
      final data = IMCData(height: null, weight: 70, age: null, gender: null);
      expect(data.calculateIMC(), isNull);
    });

    test('retourne null si poids nul', () {
      final data = IMCData(height: 175, weight: null, age: null, gender: null);
      expect(data.calculateIMC(), isNull);
    });

    test('statut Sous-poids pour IMC < 18.5', () {
      final data = IMCData(height: 180, weight: 55, age: null, gender: null);
      final (status, _) = data.getIMCStatus();
      expect(status, 'Sous-poids');
    });

    test('statut Normal pour IMC entre 18.5 et 25', () {
      final data = IMCData(height: 175, weight: 70, age: null, gender: null);
      final (status, _) = data.getIMCStatus();
      expect(status, 'Normal');
    });

    test('statut Surpoids pour IMC entre 25 et 30', () {
      final data = IMCData(height: 170, weight: 76, age: null, gender: null);
      final (status, _) = data.getIMCStatus();
      expect(status, 'Surpoids');
    });

    test('statut Obésité pour IMC >= 30', () {
      final data = IMCData(height: 165, weight: 90, age: null, gender: null);
      final (status, _) = data.getIMCStatus();
      expect(status, 'Obésité');
    });
  });
}
