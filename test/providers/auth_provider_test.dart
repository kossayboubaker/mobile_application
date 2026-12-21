import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/providers/auth_provider.dart';

void main() {
  group('AuthProvider', () {
    late AuthProvider provider;

    setUp(() {
      provider = AuthProvider();
    });

    test('état initial : non authentifié', () {
      expect(provider.isAuthenticated, false);
      expect(provider.user, isNull);
      expect(provider.isLoading, false);
      expect(provider.errorMessage, isNull);
    });

    test('logout remet l\'état à zéro', () {
      provider.logout();
      expect(provider.isAuthenticated, false);
      expect(provider.user, isNull);
    });

    test('canManageWorkouts est false sans utilisateur', () {
      expect(provider.canManageWorkouts, false);
    });

    test('login refusé : état d’erreur sans session ni token fabriqué', () async {
      await provider.login(
        email: 'inconnu@example.test',
        password: 'motdepasse',
      );

      expect(provider.errorMessage, isNotNull);
      expect(provider.user, isNull);
      expect(provider.isAuthenticated, false);
      expect(provider.isLoading, false);
    });
  });
}
