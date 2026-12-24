import 'package:material_ui/material_ui.dart';
import '../models/utilisateur.dart';
import '../services/auth_service.dart';
import '../services/database_helper.dart';
import '../services/mongo_api_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();

  AuthProvider() : _user = AuthService().currentUser;

  Utilisateur? _user;
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;

  Utilisateur? get user => _user;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String? get successMessage => _successMessage;
  bool get isAuthenticated => _user != null && _authService.isAuthenticated;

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
      _user = _authService.currentUser;
      _errorMessage = null;
      _successMessage = _authService.isAuthenticated
          ? null
          : 'Compte créé. Confirmez votre adresse e-mail avant de vous connecter.';
    } catch (e) {
      _errorMessage = e.toString();
      _successMessage = null;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> login({required String email, required String password}) async {
    _setLoading(true);
    try {
      await _authService.login(email: email, password: password);
      _user = _authService.currentUser;
      _errorMessage = null;
      _successMessage = null;
    } catch (e) {
      _errorMessage = e.toString();
      _successMessage = null;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> logout() async {
    try {
      await _authService.logout();
      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _user = null;
      _successMessage = null;
      notifyListeners();
    }
  }

  Future<void> requestPasswordReset({required String email}) async {
    _setLoading(true);
    try {
      await _authService.requestPasswordReset(email);
      _errorMessage = null;
      _successMessage =
          'Si cette adresse est associée à un compte, un lien de réinitialisation sera envoyé.';
    } catch (e) {
      _errorMessage = e.toString();
      _successMessage = null;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updatePassword({required String password}) async {
    _setLoading(true);
    try {
      await _authService.updatePassword(password);
      _errorMessage = null;
      _successMessage = 'Votre mot de passe a été modifié.';
    } catch (e) {
      _errorMessage = e.toString();
      _successMessage = null;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> refreshUser() async {
    try {
      if (MongoApiService.hasSession) {
        _user = await _authService.refreshCurrentUser();
      } else if (_user != null) {
        final updated = await DatabaseHelper().getUserByEmail(_user!.email);
        if (updated != null) {
          _user = updated;
          _authService.updateCurrentUser(updated);
        }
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

  bool get isDoctor =>
      _user != null &&
      (_user!.role == 'Doctor' ||
          _user!.role.toLowerCase().contains('doctor') ||
          _user!.role.toLowerCase().contains('médecin') ||
          _user!.role.toLowerCase().contains('medecin'));

  /// Whether the user can create, edit, delete, or assign workouts.
  bool get canManageWorkouts =>
      _user != null &&
      (_user!.role == 'Administrator' ||
          _user!.role == 'Superuser' ||
          _user!.role.toLowerCase().contains('coach'));
}
