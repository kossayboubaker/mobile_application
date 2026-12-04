import 'package:material_ui/material_ui.dart';
import '../models/utilisateur.dart';
import '../services/auth_service.dart';
import '../services/database_helper.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  Utilisateur? _user;
  String? _token;
  bool _isLoading = false;
  String? _errorMessage;

  Utilisateur? get user => _user;
  String? get token => _token;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get isAuthenticated => _authService.isAuthenticated;

  Future<void> register({
    required String nom,
    required String prenom,
    required String email,
    required String password,
    String role = 'Athlete', // Default to Athlete role
    Map<String, dynamic>? preferences,
    String? profileImage,
    String? bio,
  }) async {
    _setLoading(true);
    try {
      // Register user
      await _authService.register(
        nom: nom,
        prenom: prenom,
        email: email,
        password: password,
        role: role,
        preferences: preferences,
        profileImage: profileImage,
        bio: bio,
      );
      // Auto-login after registration
      final jwt = await _authService.login(email: email, password: password);
      _token = jwt;
      _user = _authService.currentUser;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  Future<void> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      final jwt = await _authService.login(email: email, password: password);
      _token = jwt;
      _user = _authService.currentUser;
      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _setLoading(false);
    }
  }


  void logout() {
    _authService.logout();
    _user = null;
    _token = null;
    notifyListeners();
  }

  Future<void> refreshUser() async {
    try {
      if (_user == null) return;
      final updated = await DatabaseHelper().getUserByEmail(_user!.email);
      if (updated != null) {
        _user = updated;
        _authService.updateCurrentUser(updated);
      }
      notifyListeners();
    } catch (e) {
      _errorMessage = e.toString();
      notifyListeners();
    }
  }

void _setLoading(bool value) {
  _isLoading = value;
  notifyListeners();
}

  bool get isAdmin =>
      _user != null &&
      (_user!.role == 'Administrator' ||
          _user!.role == 'Superuser' ||
          _user!.role == 'Admin');

/// Whether the user can create, edit, delete, or assign workouts
bool get canManageWorkouts =>
    _user != null &&
    (_user!.role == 'Administrator' ||
     _user!.role == 'Superuser' ||
     _user!.role.toLowerCase().contains('coach'));

}