import 'dart:async';
import 'dart:convert';
import 'dart:io' show Platform;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import 'token_storage.dart';

class MongoApiException implements Exception {
  final String message;
  final int? statusCode;

  const MongoApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Client HTTP de l'API Sport Energy adossée à MongoDB.
///
/// URL configurable via --dart-define=MONGO_API_URL=http://host:3000.
/// Par défaut : 10.0.2.2:3000 sur l'émulateur Android, localhost sinon.
class MongoApiService {
  static const String _configuredUrl = String.fromEnvironment(
    'MONGO_API_URL',
    defaultValue: '',
  );

  static final TokenStorage _tokenStorage = TokenStorage();
  static String? _token;
  static String? _refreshToken;
  static Future<bool>? _refreshInFlight;

  static String get baseUrl {
    if (_configuredUrl.isNotEmpty) {
      return _configuredUrl.replaceAll(RegExp(r'/+$'), '');
    }
    if (!kIsWeb && Platform.isAndroid) {
      return 'http://10.0.2.2:3000';
    }
    return 'http://localhost:3000';
  }

  static bool get isConfigured => baseUrl.isNotEmpty;
  static String? get token => _token;
  static bool get hasSession => _token != null && _token!.isNotEmpty;
  static bool get hasRefreshToken => _refreshToken != null && _refreshToken!.isNotEmpty;

  static Future<void> setToken(String? token) async {
    _token = (token == null || token.isEmpty) ? null : token;
    if (_token == null) {
      await _tokenStorage.delete();
    } else {
      await _tokenStorage.write(_token!);
    }
  }

  static Future<void> setRefreshToken(String? refreshToken) async {
    _refreshToken = (refreshToken == null || refreshToken.isEmpty) ? null : refreshToken;
    if (_refreshToken == null) {
      await _tokenStorage.deleteRefreshToken();
    } else {
      await _tokenStorage.writeRefreshToken(_refreshToken!);
    }
  }

  /// Oublie le jeton d'accès pour ce processus sans effacer la copie chiffrée.
  static void clearMemoryToken() {
    _token = null;
  }

  /// Efface la session complète (mémoire + Keystore).
  static Future<void> clearSession() async {
    _token = null;
    _refreshToken = null;
    await _tokenStorage.clearAll();
  }

  static Future<void> initialize() async {
    debugPrint('[MongoApiService] API MongoDB: $baseUrl');
    final storedToken = await _tokenStorage.read();
    if (storedToken != null && storedToken.isNotEmpty) {
      _token = storedToken;
    }
    final storedRefresh = await _tokenStorage.readRefreshToken();
    if (storedRefresh != null && storedRefresh.isNotEmpty) {
      _refreshToken = storedRefresh;
    }
  }

  /// Renouvelle la paire de jetons. Un seul renouvellement concurrent à la fois
  /// (un jeton de rafraîchissement est à rotation unique).
  static Future<bool> tryRefreshSession() {
    final inFlight = _refreshInFlight;
    if (inFlight != null) return inFlight;
    final future = _performRefresh().whenComplete(() {
      _refreshInFlight = null;
    });
    _refreshInFlight = future;
    return future;
  }

  static Future<bool> _performRefresh() async {
    final refresh = _refreshToken ?? await _tokenStorage.readRefreshToken();
    if (refresh == null || refresh.isEmpty) return false;
    _refreshToken = refresh;
    try {
      final data = await _send(
        'POST',
        '/auth/refresh',
        body: {'refreshToken': refresh},
        timeout: const Duration(seconds: 10),
      );
      final newToken = data['token'];
      final newRefresh = data['refreshToken'];
      if (newToken is! String || newToken.isEmpty || newRefresh is! String || newRefresh.isEmpty) {
        return false;
      }
      await setToken(newToken);
      await setRefreshToken(newRefresh);
      return true;
    } on MongoApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        await clearSession();
      }
      return false;
    } catch (error) {
      debugPrint('[MongoApiService] Renouvellement de session échoué: $error');
      return false;
    }
  }

  /// Révoque la session courante côté serveur (best effort, courte durée).
  static Future<void> revokeSessionOnServer() async {
    final refresh = _refreshToken ?? await _tokenStorage.readRefreshToken();
    if (refresh == null || refresh.isEmpty) return;
    try {
      await _send(
        'POST',
        '/auth/logout',
        body: {'refreshToken': refresh},
        timeout: const Duration(seconds: 5),
      );
    } catch (error) {
      debugPrint('[MongoApiService] Déconnexion serveur ignorée: $error');
    }
  }

  static Uri uri(String path, [Map<String, String>? query]) {
    final normalized = path.startsWith('/') ? path : '/$path';
    final parsed = Uri.parse('$baseUrl/api$normalized');
    if (query == null || query.isEmpty) return parsed;
    return parsed.replace(queryParameters: query);
  }

  static Map<String, String> _headers({bool json = true, bool auth = false}) {
    final headers = <String, String>{'Accept': 'application/json'};
    if (json) headers['Content-Type'] = 'application/json';
    if (auth && _token != null) headers['Authorization'] = 'Bearer $_token';
    return headers;
  }

  static Map<String, dynamic> _decode(http.Response response) {
    Map<String, dynamic> data = const {};
    if (response.body.isNotEmpty) {
      try {
        final decoded = jsonDecode(utf8.decode(response.bodyBytes));
        if (decoded is Map<String, dynamic>) {
          data = decoded;
        } else if (decoded is List) {
          data = {'items': decoded};
        }
      } catch (_) {
        // Réponse non JSON : traitée comme une erreur ci-dessous.
      }
    }
    if (response.statusCode < 200 || response.statusCode >= 300) {
      final message = data['error'] is String
          ? data['error'] as String
          : 'Erreur serveur (${response.statusCode}).';
      throw MongoApiException(message, statusCode: response.statusCode);
    }
    return data;
  }

  static Future<Map<String, dynamic>> _send(
    String method,
    String path, {
    Map<String, String>? query,
    Map<String, dynamic>? body,
    bool auth = false,
    Duration timeout = const Duration(seconds: 20),
    bool retried = false,
  }) async {
    final client = http.Client();
    try {
      final request = http.Request(method, uri(path, query))
        ..headers.addAll(_headers(json: body != null, auth: auth));
      if (body != null) request.body = jsonEncode(body);
      final streamed = await client.send(request).timeout(timeout);
      final response = await http.Response.fromStream(streamed).timeout(timeout);
      if (response.statusCode == 401 && auth && !retried && path != '/auth/refresh') {
        final refreshed = await tryRefreshSession();
        if (refreshed) {
          return await _send(
            method,
            path,
            query: query,
            body: body,
            auth: auth,
            timeout: timeout,
            retried: true,
          );
        }
      }
      return _decode(response);
    } on MongoApiException {
      rethrow;
    } on TimeoutException {
      throw const MongoApiException(
        'Le serveur Sport Energy ne répond pas. Réessaie plus tard.',
      );
    } on http.ClientException catch (error) {
      throw MongoApiException('Serveur Sport Energy inaccessible: ${error.message}');
    } on Exception catch (error) {
      throw MongoApiException('Serveur Sport Energy inaccessible: $error');
    } finally {
      client.close();
    }
  }

  static Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? query,
    bool auth = false,
    Duration timeout = const Duration(seconds: 20),
  }) =>
      _send('GET', path, query: query, auth: auth, timeout: timeout);

  static Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> body, {
    bool auth = false,
    Map<String, String>? query,
    Duration timeout = const Duration(seconds: 20),
  }) =>
      _send('POST', path, query: query, body: body, auth: auth, timeout: timeout);

  static Future<Map<String, dynamic>> patchJson(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) =>
      _send('PATCH', path, body: body, auth: auth);

  static Future<Map<String, dynamic>> putJson(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) =>
      _send('PUT', path, body: body, auth: auth);

  static Future<Map<String, dynamic>> deleteJson(
    String path, {
    bool auth = true,
  }) =>
      _send('DELETE', path, auth: auth);

  /// Télécharge une ressource binaire authentifiée (ex. export CSV analytique).
  static Future<List<int>> getBytes(
    String path, {
    Map<String, String>? query,
    bool auth = true,
    Duration timeout = const Duration(seconds: 20),
  }) async {
    final client = http.Client();
    try {
      Future<http.Response> attempt() {
        final request = http.Request('GET', uri(path, query))
          ..headers.addAll(_headers(json: false, auth: auth));
        return client.send(request).timeout(timeout).then(http.Response.fromStream);
      }

      var response = await attempt().timeout(timeout);
      if (response.statusCode == 401 && auth) {
        final refreshed = await tryRefreshSession();
        if (refreshed) response = await attempt().timeout(timeout);
      }
      if (response.statusCode < 200 || response.statusCode >= 300) {
        String message = 'Erreur serveur (${response.statusCode}).';
        try {
          final decoded = jsonDecode(utf8.decode(response.bodyBytes));
          if (decoded is Map && decoded['error'] is String) {
            message = decoded['error'] as String;
          }
        } catch (_) {}
        throw MongoApiException(message, statusCode: response.statusCode);
      }
      return response.bodyBytes;
    } on MongoApiException {
      rethrow;
    } on TimeoutException {
      throw const MongoApiException(
        'Le serveur Sport Energy ne répond pas. Réessaie plus tard.',
      );
    } on Exception catch (error) {
      throw MongoApiException('Serveur Sport Energy inaccessible: $error');
    } finally {
      client.close();
    }
  }

  static Future<Map<String, dynamic>> health() => getJson('/health');
}
