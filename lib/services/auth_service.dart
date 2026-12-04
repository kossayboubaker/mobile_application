import 'dart:async';
import 'package:uuid/uuid.dart';
import 'package:bcrypt/bcrypt.dart';
import 'package:dart_jsonwebtoken/dart_jsonwebtoken.dart';

import '../models/utilisateur.dart';
import 'database_helper.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final DatabaseHelper _dbHelper = DatabaseHelper();

  Utilisateur? _currentUser;
  String? _token;
  DateTime? _expiryTime;
  Timer? _authTimer;

  static const String _jwtSecret = String.fromEnvironment(
    'JWT_SECRET',
    defaultValue: 'dev-secret-change-in-production',
  );

  Utilisateur? get currentUser => _currentUser;
  String? get token => _token;
  bool get isAuthenticated =>
      _token != null && _expiryTime != null && _expiryTime!.isAfter(DateTime.now());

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
    final hashed = BCrypt.hashpw(password, BCrypt.gensalt());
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

  Future<String> login({
    required String email,
    required String password,
  }) async {
    final user = await _dbHelper.getUserByEmail(email);
    if (user == null) {
      throw Exception('User not found');
    }
    if (!BCrypt.checkpw(password, user.motDePasse)) {
      throw Exception('Invalid password');
    }
    _currentUser = user;
    _generateToken(user);
    _autoLogout();
    return _token!;
  }


  void logout() {
    _token = null;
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

  void _generateToken(Utilisateur user) {
    final jwt = JWT(
      {
        'id': user.idUtilisateur,
        'role': user.role,
      },
    );
    final token = jwt.sign(
      SecretKey(_jwtSecret),
      expiresIn: Duration(minutes: 30),
    );
    _token = token;
    _expiryTime = DateTime.now().add(const Duration(minutes: 30));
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
