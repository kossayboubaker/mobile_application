import 'dart:async';
import '../models/utilisateur.dart';
import '../models/audit_log.dart';
import '../models/training_program.dart';
import 'database_helper.dart';
import 'mongo_api_service.dart';

class AdminService {
  final DatabaseHelper _dbHelper = DatabaseHelper();

  // User Management (MongoDB when a session is active, local SQLite otherwise)
  Future<List<Utilisateur>> getAllUsers() async {
    if (MongoApiService.hasSession) {
      try {
        final data = await MongoApiService.getJson('/users', auth: true);
        final items = data['items'];
        if (items is List) {
          return items
              .whereType<Map>()
              .map((json) =>
                  Utilisateur.fromApiJson(Map<String, dynamic>.from(json)))
              .toList();
        }
      } on MongoApiException {
        rethrow;
      }
    }
    return await _dbHelper.getAllUsers();
  }

  Future<void> updateUserRole(String userId, String newRole) async {
    if (MongoApiService.hasSession) {
      await MongoApiService.patchJson(
        '/users/$userId/role',
        {'role': newRole},
        auth: true,
      );
      return;
    }
    await _dbHelper.updateUserRole(userId, newRole);
  }

  Future<void> deactivateUser(String userId) async {
    if (MongoApiService.hasSession) {
      await MongoApiService.patchJson(
        '/users/$userId/status',
        {'isActive': false},
        auth: true,
      );
      return;
    }
    await _dbHelper.deactivateUser(userId);
  }

  Future<void> activateUser(String userId) async {
    if (MongoApiService.hasSession) {
      await MongoApiService.patchJson(
        '/users/$userId/status',
        {'isActive': true},
        auth: true,
      );
      return;
    }
    await _dbHelper.activateUser(userId);
  }

  Future<void> deleteUser(String userId) async {
    if (MongoApiService.hasSession) {
      await MongoApiService.deleteJson('/users/$userId', auth: true);
      return;
    }
    await _dbHelper.deleteUser(userId);
  }

  Future<String> createUser(Utilisateur user) async {
    if (MongoApiService.hasSession) {
      final data = await MongoApiService.postJson(
        '/users',
        {
          'nom': user.nom,
          'prenom': user.prenom,
          'email': user.email,
          'passwordHash': user.motDePasse,
          'role': user.role,
        },
        auth: true,
      );
      final raw = data['user'];
      if (raw is Map) {
        return Map<String, dynamic>.from(raw)['idUtilisateur']?.toString() ??
            user.idUtilisateur;
      }
      return user.idUtilisateur;
    }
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
      case 'Nutritionist':
      case 'Nutritionniste':
        return {
          'Can Create Programs': false,
          'Can Manage Billing': false,
          'Can View Audit Logs': false,
          'Can Manage Users': false,
          'Can Delete Users': false,
          'Can Manage Teams': false,
          'Can Access Admin Panel': false,
          'Can Manage Nutrition Plans': true,
        };
      case 'Doctor':
        return {
          'Can Create Programs': false,
          'Can Manage Billing': false,
          'Can View Audit Logs': false,
          'Can Manage Users': false,
          'Can Delete Users': false,
          'Can Manage Teams': false,
          'Can Access Admin Panel': false,
          'Can Access Medical Records': true,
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