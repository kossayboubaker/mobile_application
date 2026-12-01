import 'package:flutter_test/flutter_test.dart';
import 'package:projetmobile/models/utilisateur.dart';

void main() {
  group('Utilisateur', () {
    final baseJson = {
      'idUtilisateur': 'u-001',
      'nom': 'Dupont',
      'prenom': 'Jean',
      'email': 'jean.dupont@example.com',
      'motDePasse': 'secret123',
      'role': 'Athlete',
      'createdAt': '2024-01-15T10:00:00.000',
      'isActive': 1,
      'preferences': '{}',
      'profileImage': null,
      'bio': null,
      'height': 180.5,
      'weight': 75.0,
      'age': 25,
      'gender': 'Male',
    };

    test('fromJson creates a valid Utilisateur from a JSON map', () {
      final user = Utilisateur.fromJson(baseJson);

      expect(user.idUtilisateur, equals('u-001'));
      expect(user.nom, equals('Dupont'));
      expect(user.prenom, equals('Jean'));
      expect(user.email, equals('jean.dupont@example.com'));
      expect(user.motDePasse, equals('secret123'));
      expect(user.role, equals('Athlete'));
      expect(user.createdAt, equals(DateTime.parse('2024-01-15T10:00:00.000')));
      expect(user.isActive, isTrue);
      expect(user.height, equals(180.5));
      expect(user.weight, equals(75.0));
      expect(user.age, equals(25));
      expect(user.gender, equals('Male'));
    });

    test('fromJson treats isActive == 0 as false', () {
      final json = Map<String, dynamic>.from(baseJson)..['isActive'] = 0;
      final user = Utilisateur.fromJson(json);
      expect(user.isActive, isFalse);
    });

    test('toJson includes height and weight fields', () {
      final user = Utilisateur.fromJson(baseJson);
      final json = user.toJson();

      expect(json.containsKey('height'), isTrue);
      expect(json.containsKey('weight'), isTrue);
      expect(json['height'], equals(180.5));
      expect(json['weight'], equals(75.0));
    });

    test('toJson round-trips core fields correctly', () {
      final user = Utilisateur.fromJson(baseJson);
      final json = user.toJson();

      expect(json['idUtilisateur'], equals('u-001'));
      expect(json['nom'], equals('Dupont'));
      expect(json['email'], equals('jean.dupont@example.com'));
      expect(json['role'], equals('Athlete'));
      // isActive is stored as int (1/0)
      expect(json['isActive'], equals(1));
    });

    test('copyWith updates only the specified fields', () {
      final user = Utilisateur.fromJson(baseJson);
      final updated = user.copyWith(nom: 'Martin', weight: 80.0);

      expect(updated.nom, equals('Martin'));
      expect(updated.weight, equals(80.0));
      // All other fields remain unchanged
      expect(updated.idUtilisateur, equals(user.idUtilisateur));
      expect(updated.prenom, equals(user.prenom));
      expect(updated.email, equals(user.email));
      expect(updated.role, equals(user.role));
      expect(updated.height, equals(user.height));
      expect(updated.age, equals(user.age));
      expect(updated.gender, equals(user.gender));
      expect(updated.isActive, equals(user.isActive));
    });

    test('copyWith with no arguments returns equivalent object', () {
      final user = Utilisateur.fromJson(baseJson);
      final copy = user.copyWith();

      expect(copy.idUtilisateur, equals(user.idUtilisateur));
      expect(copy.nom, equals(user.nom));
      expect(copy.height, equals(user.height));
      expect(copy.weight, equals(user.weight));
    });
  });
}
