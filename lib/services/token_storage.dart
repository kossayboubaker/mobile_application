import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Conserve le jeton JWT dans le Keystore Android / Keychain iOS.
///
/// Toute erreur de plateforme (plugin absent en test, Keystore corrompu) est
/// absorbée : la session reste utilisable en mémoire pour la durée du processus.
class TokenStorage {
  static const String _key = 'sport_energy.auth_token';

  final FlutterSecureStorage _storage;

  const TokenStorage([this._storage = const FlutterSecureStorage()]);

  Future<String?> read() async {
    try {
      final value = await _storage.read(key: _key);
      return (value == null || value.isEmpty) ? null : value;
    } catch (error) {
      debugPrint('[TokenStorage] Lecture du jeton impossible: $error');
      return null;
    }
  }

  Future<void> write(String token) async {
    try {
      await _storage.write(key: _key, value: token);
    } catch (error) {
      debugPrint('[TokenStorage] Écriture du jeton impossible: $error');
    }
  }

  Future<void> delete() async {
    try {
      await _storage.delete(key: _key);
    } catch (error) {
      debugPrint('[TokenStorage] Suppression du jeton impossible: $error');
    }
  }
}
