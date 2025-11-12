import 'package:flutter/material.dart';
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

      // Load total teams (placeholder - implement when team service is available)
      _totalTeams = 0; // TODO: Implement team counting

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