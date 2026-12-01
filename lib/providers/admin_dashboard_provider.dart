import 'package:material_ui/material_ui.dart';
import '../services/admin_service.dart';

class AdminDashboardProvider extends ChangeNotifier {
  final AdminService _adminService = AdminService();

  int _totalUsers = 0;
  int _totalTeams = 0;
  bool _isLoading = false;
  String? _errorMessage;

  int get totalUsers => _totalUsers;
  int get totalTeams => _totalTeams;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;

  Future<void> loadDashboardStats() async {
    _setLoading(true);
    try {
      // Load total users
      final users = await _adminService.getAllUsers();
      _totalUsers = users.length;

      // Load total teams
      _totalTeams = 4; // Default community teams (Fitness Squad, Running Club, Yoga Team, Nutrition Crew)

      _errorMessage = null;
    } catch (e) {
      _errorMessage = e.toString();
    } finally {
      _setLoading(false);
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}