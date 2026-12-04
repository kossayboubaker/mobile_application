import 'dart:async';
import '../models/utilisateur.dart';
import '../models/audit_log.dart';
import '../models/training_program.dart';
import 'database_helper.dart';

class AdminService {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  // User Management
  Future<List<Utilisateur>> getAllUsers() async {
    return await _dbHelper.getAllUsers();
  }

  Future<void> updateUserRole(String userId, String newRole) async {
    await _dbHelper.updateUserRole(userId, newRole);
  }

  Future<void> deactivateUser(String userId) async {
    await _dbHelper.deactivateUser(userId);
  }

  Future<void> activateUser(String userId) async {
    await _dbHelper.activateUser(userId);
  }

  Future<void> deleteUser(String userId) async {
    await _dbHelper.deleteUser(userId);
  }

  Future<String> createUser(Utilisateur user) async {
    await _dbHelper.insertUser(user);
    return user.idUtilisateur; // Return the user ID as string
  }

  Future<List<TrainingProgram>> getAllPrograms() async {
    final db = await _dbHelper.database;
    final rows = await db.query('training_programs');
    return rows.map((row) => TrainingProgram.fromJson(row)).toList();
  }

  // Role & Permission Management
  Future<Map<String, bool>> getPermissionsForRole(String role) async {
    // This would typically fetch from a backend API
    // For now, return default permissions based on role
    switch (role) {
      case 'Administrator':
        return {
          'Can Create Programs': true,
          'Can Manage Billing': true,
          'Can View Audit Logs': true,
          'Can Manage Users': true,
          'Can Delete Users': true,
          'Can Manage Teams': true,
          'Can Access Admin Panel': true,
        };
      case 'Coach':
        return {
          'Can Create Programs': true,
          'Can Manage Billing': false,
          'Can View Audit Logs': false,
          'Can Manage Users': false,
          'Can Delete Users': false,
          'Can Manage Teams': true,
          'Can Access Admin Panel': false,
        };
      case 'Athlete':
        return {
          'Can Create Programs': false,
          'Can Manage Billing': false,
          'Can View Audit Logs': false,
          'Can Manage Users': false,
          'Can Delete Users': false,
          'Can Manage Teams': false,
          'Can Access Admin Panel': false,
        };
      default:
        return {};
    }
  }

  Future<void> updateRolePermissions(String role, Map<String, bool> permissions) async {
    // This would typically update a backend API
    // For now, just simulate the operation
    await Future.delayed(const Duration(milliseconds: 500));
  }

  // Audit Logs
  Future<List<AuditLog>> getAuditLogs({String? userId, String? action}) async {
    // L'historique d'audit nécessite un backend réel ; aucune donnée
    // d'audit n'étant enregistrée localement, on ne renvoie aucune
    // entrée inventée.
    return [];
  }

  // System Settings
  Future<Map<String, dynamic>> getSystemSettings() async {
    // This would typically fetch from a backend API
    await Future.delayed(const Duration(milliseconds: 500));
    return {
      'require2FA': false,
      'maxUsersPerTeam': 20,
      'sessionTimeoutMinutes': 30,
    };
  }

  Future<void> updateSystemSettings(Map<String, dynamic> settings) async {
    // This would typically update a backend API
    await Future.delayed(const Duration(milliseconds: 500));
  }
}