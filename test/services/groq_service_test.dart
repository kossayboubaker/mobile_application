import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/services/groq_service.dart';

void main() {
  group('GroqService - configuration', () {
    test('instanciation sans crash', () {
      final service = GroqService();
      expect(service, isNotNull);
    });
  });
}
