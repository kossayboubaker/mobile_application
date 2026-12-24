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

  static Future<void> setToken(String? token) async {
    _token = (token == null || token.isEmpty) ? null : token;
    if (_token == null) {
      await _tokenStorage.delete();
    } else {
      await _tokenStorage.write(_token!);
    }
  }

  /// Oublie le jeton pour ce processus sans effacer la copie chiffrée.
  static void clearMemoryToken() {
    _token = null;
  }

  static Future<void> initialize() async {
    debugPrint('[MongoApiService] API MongoDB: $baseUrl');
    final storedToken = await _tokenStorage.read();
    if (storedToken != null && storedToken.isNotEmpty) {
      _token = storedToken;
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
  }) async {
    final client = http.Client();
    try {
      final request = http.Request(method, uri(path, query))
        ..headers.addAll(_headers(json: body != null, auth: auth));
      if (body != null) request.body = jsonEncode(body);
      final streamed = await client.send(request).timeout(timeout);
      final response = await http.Response.fromStream(streamed).timeout(timeout);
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
    Duration timeout = const Duration(seconds: 20),
  }) =>
      _send('POST', path, body: body, auth: auth, timeout: timeout);

  static Future<Map<String, dynamic>> patchJson(
    String path,
    Map<String, dynamic> body, {
    bool auth = true,
  }) =>
      _send('PATCH', path, body: body, auth: auth);

  static Future<Map<String, dynamic>> deleteJson(
    String path, {
    bool auth = true,
  }) =>
      _send('DELETE', path, auth: auth);

  static Future<Map<String, dynamic>> health() => getJson('/health');
}
