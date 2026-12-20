import 'dart:async';
import 'dart:convert';
import 'package:crypto/crypto.dart';
import 'package:uuid/uuid.dart';

import '../models/utilisateur.dart';
import 'database_helper.dart';

/// Hash un mot de passe avec SHA-256 + sel fixe.
/// Compatible web, Android, iOS et desktop.
/// Note : pour une production sécurisée, utiliser un sel unique par utilisateur.
String _hashPassword(String password) {
  const salt = 'sport_energy_salt_v1';
  final bytes = utf8.encode(salt + password);
  return sha256.convert(bytes).toString();
}

bool _checkPassword(String password, String hash) {
  return _hashPassword(password) == hash;
}

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final DatabaseHelper _dbHelper = DatabaseHelper();

  Utilisateur? _currentUser;
  DateTime? _expiryTime;
  Timer? _authTimer;

  Utilisateur? get currentUser => _currentUser;
  bool get isAuthenticated =>
      _currentUser != null &&
      _expiryTime != null &&
      _expiryTime!.isAfter(DateTime.now());

  Future<Utilisateur> register({
    required String nom,
    required String prenom,
    required String email,
    required String password,
    String role = 'Athlete', // Default to Athlete role
    Map<String, dynamic>? preferences,
    String? profileImage,
    String? bio,
  }) async {
    // Check if user already exists
    final existingUser = await _dbHelper.getUserByEmail(email);
    if (existingUser != null) {
      throw Exception('Email already registered');
    }
    if (!_isValidEmail(email)) {
      throw Exception('Invalid email format');
    }
    final id = Uuid().v4();
    final hashed = _hashPassword(password);
    final user = Utilisateur(
      idUtilisateur: id,
      nom: nom,
      prenom: prenom,
      email: email,
      motDePasse: hashed,
      role: role,
      createdAt: DateTime.now(),
      isActive: true,
      preferences: preferences ?? {},
      profileImage: profileImage,
      bio: bio,
    );
    await _dbHelper.insertUser(user);
    return user;
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    final user = await _dbHelper.getUserByEmail(email);
    if (user == null) {
      throw Exception('User not found');
    }
    if (!_checkPassword(password, user.motDePasse)) {
      throw Exception('Invalid password');
    }
    _currentUser = user;
    _expiryTime = DateTime.now().add(const Duration(minutes: 30));
    _autoLogout();
  }

  void logout() {
    _currentUser = null;
    _expiryTime = null;
    if (_authTimer != null) {
      _authTimer!.cancel();
      _authTimer = null;
    }
  }

  void updateCurrentUser(Utilisateur user) {
    _currentUser = user;
  }

  void _autoLogout() {
    _authTimer?.cancel();
    final timeToExpiry = _expiryTime!.difference(DateTime.now()).inSeconds;
    _authTimer = Timer(Duration(seconds: timeToExpiry), logout);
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
    final regex = RegExp(r'^[\w\-.]+@([\w-]+\.)+[\w-]{2,4}$');
    return regex.hasMatch(email);
  }
}
