import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/widgets/imc_card.dart';

void main() {
  group('Validation IMC bornes', () {
    test('taille null et poids null → IMC null', () {
      final data = IMCData(height: null, weight: null, age: null, gender: null);
      expect(data.calculateIMC(), isNull);
    });

    test('poids null → IMC null', () {
      final data = IMCData(height: 175, weight: null, age: null, gender: null);
      expect(data.calculateIMC(), isNull);
    });

    test('taille null → IMC null', () {
      final data = IMCData(height: null, weight: 70, age: null, gender: null);
      expect(data.calculateIMC(), isNull);
    });

    test('valeurs valides → IMC non null', () {
      final data = IMCData(height: 170, weight: 65, age: null, gender: null);
      expect(data.calculateIMC(), isNotNull);
    });

    test('getIMCStatus retourne Non calculé si taille null', () {
      final data = IMCData(height: null, weight: 70, age: null, gender: null);
      final (status, _) = data.getIMCStatus();
      expect(status, 'Non calculé');
    });
  });
}
