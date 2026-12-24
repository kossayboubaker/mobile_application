import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Conserve la paire de jetons (accès + rafraîchissement) dans le Keystore
/// Android / Keychain iOS.
///
/// Toute erreur de plateforme (plugin absent en test, Keystore corrompu) est
/// absorbée : la session reste utilisable en mémoire pour la durée du processus.
class TokenStorage {
  static const String _accessKey = 'sport_energy.auth_token';
  static const String _refreshKey = 'sport_energy.refresh_token';

  final FlutterSecureStorage _storage;

  const TokenStorage([this._storage = const FlutterSecureStorage()]);

  Future<String?> _read(String key) async {
    try {
      final value = await _storage.read(key: key);
      return (value == null || value.isEmpty) ? null : value;
    } catch (error) {
      debugPrint('[TokenStorage] Lecture du jeton impossible: $error');
      return null;
    }
  }

  Future<void> _write(String key, String value) async {
    try {
      await _storage.write(key: key, value: value);
    } catch (error) {
      debugPrint('[TokenStorage] Écriture du jeton impossible: $error');
    }
  }

  Future<void> _delete(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (error) {
      debugPrint('[TokenStorage] Suppression du jeton impossible: $error');
    }
  }

  Future<String?> read() => _read(_accessKey);
  Future<void> write(String token) => _write(_accessKey, token);
  Future<void> delete() => _delete(_accessKey);

  Future<String?> readRefreshToken() => _read(_refreshKey);
  Future<void> writeRefreshToken(String token) => _write(_refreshKey, token);
  Future<void> deleteRefreshToken() => _delete(_refreshKey);

  Future<void> clearAll() async {
    await delete();
    await deleteRefreshToken();
  }
}
