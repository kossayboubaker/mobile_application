import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/providers/auth_provider.dart';
import 'package:projetmobile/services/mongo_api_service.dart';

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

    test('logout remet l\'état à zéro', () async {
      await provider.logout();
      expect(provider.isAuthenticated, false);
      expect(provider.user, isNull);
    });

    test(
      'inscription échoue proprement si le serveur MongoDB est injoignable',
      () async {
        await provider.register(
          nom: 'Test',
          prenom: 'User',
          email: 'test@example.test',
          password: 'motdepasse-securise',
        );

        expect(provider.errorMessage, isNotNull);
        expect(MongoApiService.hasSession, false);
        expect(provider.isAuthenticated, false);
        expect(provider.user, isNull);
      },
    );

    test('canManageWorkouts est false sans utilisateur', () {
      expect(provider.canManageWorkouts, false);
    });

    test(
      'login refusé : état d’erreur sans session ni token fabriqué',
      () async {
        await provider.login(
          email: 'inconnu@example.test',
          password: 'motdepasse',
        );

        expect(provider.errorMessage, isNotNull);
        expect(provider.user, isNull);
        expect(provider.isAuthenticated, false);
        expect(provider.isLoading, false);
      },
    );
  });
}
