import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/services/supabase_service.dart';

void main() {
  group('SupabaseService', () {
    test('isConfigured retourne false sans --dart-define', () {
      expect(SupabaseService.isConfigured, false);
    });

    test('client retourne null si non configuré', () {
      expect(SupabaseService.client, isNull);
    });

    test('hasSession retourne false si non configuré', () {
      expect(SupabaseService.hasSession, false);
    });
  });
}
