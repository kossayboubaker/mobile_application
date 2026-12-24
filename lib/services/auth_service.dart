import 'dart:async';
import 'package:flutter/foundation.dart';

import '../models/utilisateur.dart';
import 'database_helper.dart';
import 'mongo_api_service.dart';
import 'password_hasher.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;

  final DatabaseHelper _dbHelper = DatabaseHelper();

  Utilisateur? _currentUser;
  DateTime? _expiryTime;
  Timer? _authTimer;

  AuthService._internal() {
    _currentUser = null;
  }

  Utilisateur? get currentUser => _currentUser;
  bool get isAuthenticated {
    if (_currentUser == null) return false;
    if (_expiryTime != null) return _expiryTime!.isAfter(DateTime.now());
    return MongoApiService.hasSession;
  }

  Future<Utilisateur> register({
    required String nom,
    required String prenom,
    required String email,
    required String password,
    String role = 'Athlete',
    Map<String, dynamic>? preferences,
    String? profileImage,
    String? bio,
  }) async {
    if (!_isValidEmail(email)) {
      throw ArgumentError('Invalid email format');
    }

    final data = await MongoApiService.postJson('/auth/register', {
      'nom': nom.trim(),
      'prenom': prenom.trim(),
      'email': email.trim(),
      'password': password,
      'role': role,
      'preferences': preferences ?? const {},
      'profileImage': profileImage,
      'bio': bio,
    });
    final token = data['token'];
    final rawUser = data['user'];
    if (token is! String || rawUser is! Map) {
      throw StateError('Le serveur n’a pas retourné de compte utilisateur.');
    }
    final user = _fromApiUser(Map<String, dynamic>.from(rawUser));
    await _storeSessionTokens(data);
    _currentUser = user;
    _expiryTime = null;
    _authTimer?.cancel();
    await _cacheUserLocal(user);
    return user;
  }

  Future<void> login({required String email, required String password}) async {
    MongoApiException? apiError;
    try {
      final data = await MongoApiService.postJson('/auth/login', {
        'email': email.trim(),
        'password': password,
      }, timeout: const Duration(seconds: 10));
      final token = data['token'];
      final rawUser = data['user'];
      if (token is! String || rawUser is! Map) {
        throw StateError('Le serveur n’a pas retourné de session utilisateur.');
      }
      final user = _fromApiUser(Map<String, dynamic>.from(rawUser));
      await _storeSessionTokens(data);
      _currentUser = user;
      _expiryTime = null;
      _authTimer?.cancel();
      await _cacheUserLocal(user);
      return;
    } on MongoApiException catch (error) {
      // Fallback local uniquement si le serveur est injoignable en dev.
      if (error.statusCode != null) rethrow;
      if (kReleaseMode) rethrow;
      apiError = error;
      debugPrint('[AuthService] API inaccessible, fallback local: ${error.message}');
    }

    final user = await _dbHelper.getUserByEmail(email);
    if (user == null) {
      throw MongoApiException(
        'Serveur Sport Energy introuvable sur ${MongoApiService.baseUrl}. '
        'Vérifie que le téléphone et le PC sont sur le même Wi-Fi et lance '
        'l’app avec --dart-define=MONGO_API_URL=http://<IP_DU_PC>:3000 '
        '(erreur: ${apiError.message}).',
      );
    }
    if (!PasswordHasher.verify(password, user.motDePasse)) {
      throw Exception('Invalid password');
    }
    if (PasswordHasher.needsRehash(user.motDePasse) &&
        PasswordHasher.supportsPasswordLength(password)) {
      final upgradedHash = PasswordHasher.hash(password);
      final updatedRows = await _dbHelper.updateUserPasswordHash(
        user.idUtilisateur,
        upgradedHash,
      );
      if (updatedRows != 1) {
        throw StateError('Could not upgrade the stored password hash.');
      }
      _currentUser = user.copyWith(motDePasse: upgradedHash);
    } else {
      _currentUser = user;
    }
    _expiryTime = DateTime.now().add(const Duration(minutes: 30));
    _autoLogout();
  }

  Future<void> logout() async {
    try {
      await MongoApiService.revokeSessionOnServer();
    } finally {
      await MongoApiService.clearSession();
      _clearLocalSession();
    }
  }

  /// Déconnecte l'utilisateur de tous ses appareils (révocation de toutes ses sessions).
  Future<void> logoutAllDevices() async {
    try {
      await MongoApiService.postJson(
        '/auth/logout-all',
        const {},
        auth: true,
        timeout: const Duration(seconds: 8),
      );
    } finally {
      await MongoApiService.clearSession();
      _clearLocalSession();
    }
  }

  /// Revalide au démarrage le jeton stocké de façon sécurisée auprès de l'API.
  Future<bool> restoreSession() async {
    if (!MongoApiService.hasSession) {
      if (!MongoApiService.hasRefreshToken) return false;
      final refreshed = await MongoApiService.tryRefreshSession();
      if (!refreshed || !MongoApiService.hasSession) return false;
    }
    try {
      final data = await MongoApiService.getJson(
        '/auth/me',
        auth: true,
        timeout: const Duration(seconds: 6),
      );
      final rawUser = data['user'];
      if (rawUser is Map) {
        _currentUser = _fromApiUser(Map<String, dynamic>.from(rawUser));
        _expiryTime = null;
        await _cacheUserLocal(_currentUser!);
        return true;
      }
      return false;
    } on MongoApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        // Jeton expiré, révoqué ou compte désactivé : la session est purgée.
        await MongoApiService.clearSession();
      } else {
        // Serveur injoignable : les jetons sont conservés pour un prochain démarrage.
        MongoApiService.clearMemoryToken();
        debugPrint('[AuthService] Restauration différée: ${error.message}');
      }
      return false;
    } catch (error) {
      debugPrint('[AuthService] Restauration de session échouée: $error');
      return false;
    }
  }

  void _clearLocalSession() {
    _currentUser = null;
    _expiryTime = null;
    _authTimer?.cancel();
    _authTimer = null;
  }

  void updateCurrentUser(Utilisateur user) {
    _currentUser = user;
  }

  Future<Utilisateur?> refreshCurrentUser() async {
    if (!MongoApiService.hasSession) return _currentUser;
    try {
      final data = await MongoApiService.getJson('/auth/me', auth: true);
      final rawUser = data['user'];
      if (rawUser is Map) {
        final user = _fromApiUser(Map<String, dynamic>.from(rawUser));
        _currentUser = user;
        return user;
      }
    } on MongoApiException catch (error) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        await MongoApiService.clearSession();
        _clearLocalSession();
        return null;
      }
      debugPrint('[AuthService] refreshCurrentUser échoué: ${error.message}');
    } catch (error) {
      debugPrint('[AuthService] refreshCurrentUser échoué: $error');
    }
    return _currentUser;
  }

  Future<void> requestPasswordReset(String email) async {
    if (!_isValidEmail(email)) {
      throw ArgumentError('Invalid email format');
    }
    await MongoApiService.postJson('/auth/forgot-password', {
      'email': email.trim(),
    });
  }

  Future<void> updatePassword(String password) async {
    if (!MongoApiService.hasSession) {
      throw StateError(
        'Connecte-toi avec le lien de réinitialisation avant de changer le mot de passe.',
      );
    }
    final data = await MongoApiService.postJson(
      '/auth/update-password',
      {'password': password},
      auth: true,
    );
    // Le serveur révoque les autres sessions et renvoie une nouvelle paire de jetons.
    if (data['token'] is String && (data['token'] as String).isNotEmpty) {
      await _storeSessionTokens(data);
    }
  }

  Future<void> _storeSessionTokens(Map<String, dynamic> data) async {
    final token = data['token'];
    final refreshToken = data['refreshToken'];
    if (token is String && token.isNotEmpty) {
      await MongoApiService.setToken(token);
    }
    await MongoApiService.setRefreshToken(refreshToken is String ? refreshToken : null);
  }

  void _autoLogout() {
    _authTimer?.cancel();
    final timeToExpiry = _expiryTime!.difference(DateTime.now()).inSeconds;
    _authTimer = Timer(Duration(seconds: timeToExpiry), _clearLocalSession);
  }

  bool hasRole(String role) {
    return _currentUser?.role == role;
  }

  bool isAdmin() {
    return _currentUser?.role == 'Administrator' ||
        _currentUser?.role == 'Admin' ||
        _currentUser?.role == 'Superuser';
  }

  bool isCoach() {
    return hasRole('Coach');
  }

  bool isAthlete() {
    return hasRole('Athlete');
  }

  bool isClubManager() {
    return hasRole('Club Manager');
  }

  bool isSuperuser() {
    return hasRole('Superuser');
  }

  bool canEditWorkouts() {
    return isAdmin() || isCoach() || isSuperuser();
  }

  bool _isValidEmail(String email) {
    final regex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');
    return regex.hasMatch(email);
  }

  Utilisateur _fromApiUser(Map<String, dynamic> json) {
    final rawPreferences = json['preferences'];
    return Utilisateur(
      idUtilisateur: json['idUtilisateur']?.toString() ?? '',
      nom: json['nom']?.toString() ?? '',
      prenom: json['prenom']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      motDePasse: '',
      role: json['role']?.toString() ?? 'Athlete',
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ??
          DateTime.now(),
      isActive: json['isActive'] != false,
      preferences: rawPreferences is Map
          ? Map<String, dynamic>.from(rawPreferences)
          : const {},
      profileImage: json['profileImage'] as String?,
      bio: json['bio'] as String?,
      height: (json['height'] as num?)?.toDouble(),
      weight: (json['weight'] as num?)?.toDouble(),
      age: (json['age'] as num?)?.toInt(),
      gender: json['gender'] as String?,
    );
  }

  Future<void> _cacheUserLocal(Utilisateur user) async {
    try {
      final existing = await _dbHelper.getUserByEmail(user.email);
      if (existing == null) {
        await _dbHelper.insertUser(user);
      }
    } catch (error) {
      debugPrint('[AuthService] Cache local utilisateur ignoré: $error');
    }
  }
}
