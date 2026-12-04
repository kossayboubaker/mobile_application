import 'package:material_ui/material_ui.dart';
import '../../services/admin_service.dart';
import '../../widgets/common/loading_indicator.dart';
import '../../theme/sport_energy_colors.dart';

class AdminRoleManagementPage extends StatefulWidget {
  const AdminRoleManagementPage({super.key});

  @override
  State<AdminRoleManagementPage> createState() => _AdminRoleManagementPageState();
}

class _AdminRoleManagementPageState extends State<AdminRoleManagementPage> {
  final AdminService _adminService = AdminService();

  final List<String> _roles = [
    'Administrator',
    'Coach',
    'Athlete',
    'Club Manager',
    'Nutritionist',
  ];

  Map<String, Map<String, bool>> _rolePermissions = {};
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadRolePermissions();
  }

  Future<void> _loadRolePermissions() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final permissions = <String, Map<String, bool>>{};
      for (final role in _roles) {
        permissions[role] = await _adminService.getPermissionsForRole(role);
      }
      setState(() {
        _rolePermissions = permissions;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  void _navigateToPermissionEdit(String role) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => AdminPermissionEditPage(
          role: role,
          currentPermissions: _rolePermissions[role] ?? {},
          onPermissionsUpdated: (updatedPermissions) async {
            try {
              await _adminService.updateRolePermissions(role, updatedPermissions);
              setState(() {
                _rolePermissions[role] = updatedPermissions;
              });
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Permissions pour $role mises à jour')),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Erreur lors de la mise à jour: $e')),
                );
              }
            }
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Rôles'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
      ),
      body: _isLoading
          ? const LoadingIndicator()
          : _errorMessage != null
              ? Center(child: Text('Erreur: $_errorMessage'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: _roles.length,
                  itemBuilder: (context, index) {
                    final role = _roles[index];
                    final permissions = _rolePermissions[role] ?? {};

                    return Card(
                      margin: const EdgeInsets.only(bottom: 16),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: _getRoleColor(role),
                          child: Icon(
                            _getRoleIcon(role),
                            color: SportEnergyColors.surface,
                          ),
                        ),
                        title: Text(
                          role,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const SizedBox(height: 8),
                            Text(
                              '${permissions.values.where((v) => v).length}/${permissions.length} permissions activées',
                              style: TextStyle(
                                color: SportEnergyColors.textSecondary,
                                fontSize: 14,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Wrap(
                              spacing: 4,
                              runSpacing: 4,
                              children: permissions.entries
                                  .where((entry) => entry.value)
                                  .take(3)
                                  .map((entry) => Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 8,
                                          vertical: 2,
                                        ),
                                        decoration: BoxDecoration(
                                          color: Colors.green.withValues(alpha: 0.1),
                                          borderRadius: BorderRadius.circular(12),
                                        ),
                                        child: Text(
                                          entry.key,
                                          style: const TextStyle(
                                            fontSize: 12,
                                            color: Colors.green,
                                          ),
                                        ),
                                      ))
                                  .toList(),
                            ),
                            if (permissions.entries.where((entry) => entry.value).length > 3)
                              Text(
                                '+${permissions.entries.where((entry) => entry.value).length - 3} autres...',
                                style: TextStyle(
                                  color: Colors.grey[500],
                                  fontSize: 12,
                                ),
                              ),
                          ],
                        ),
                        trailing: const Icon(Icons.chevron_right),
                        onTap: () => _navigateToPermissionEdit(role),
                      ),
                    );
                  },
                ),
    );
  }

  Color _getRoleColor(String role) {
    switch (role) {
      case 'Administrator':
        return Colors.red;
      case 'Coach':
        return Colors.blue;
      case 'Athlete':
        return Colors.green;
      case 'Club Manager':
        return Colors.orange;
      case 'Nutritionist':
        return Colors.teal;
      default:
        return SportEnergyColors.textSecondary;
    }
  }

  IconData _getRoleIcon(String role) {
    switch (role) {
      case 'Administrator':
        return Icons.admin_panel_settings;
      case 'Coach':
        return Icons.sports;
      case 'Athlete':
        return Icons.directions_run;
      case 'Club Manager':
        return Icons.business;
      case 'Nutritionist':
        return Icons.restaurant;
      default:
        return Icons.person;
    }
  }
}

class AdminPermissionEditPage extends StatefulWidget {
  final String role;
  final Map<String, bool> currentPermissions;
  final Function(Map<String, bool>) onPermissionsUpdated;

  const AdminPermissionEditPage({
    super.key,
    required this.role,
    required this.currentPermissions,
    required this.onPermissionsUpdated,
  });

  @override
  State<AdminPermissionEditPage> createState() => _AdminPermissionEditPageState();
}

class _AdminPermissionEditPageState extends State<AdminPermissionEditPage> {
  late Map<String, bool> _permissions;

  @override
  void initState() {
    super.initState();
    _permissions = Map.from(widget.currentPermissions);
  }

  void _togglePermission(String permission) {
    setState(() {
      _permissions[permission] = !_permissions[permission]!;
    });
  }

  void _savePermissions() {
    widget.onPermissionsUpdated(_permissions);
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Permissions - ${widget.role}'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
        actions: [
          TextButton(
            onPressed: _savePermissions,
            child: const Text(
              'Sauvegarder',
              style: TextStyle(color: SportEnergyColors.onLime),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.role,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${_permissions.values.where((v) => v).length}/${_permissions.length} permissions activées',
                    style: TextStyle(
                      color: SportEnergyColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Permissions',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          ..._permissions.entries.map((entry) => Card(
                child: SwitchListTile(
                  title: Text(entry.key),
                  value: entry.value,
                  onChanged: (value) => _togglePermission(entry.key),
                  activeThumbColor: SportEnergyColors.lime,
                ),
              )),
        ],
      ),
    );
  }
}