import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/services/ai_proxy_service.dart';

void main() {
  group('AiProxyService', () {
    test('instantiation sans crash', () {
      final service = AiProxyService();
      expect(service, isNotNull);
    });
  });
}
