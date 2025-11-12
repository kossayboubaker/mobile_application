import 'package:flutter/material.dart';
import '../../models/utilisateur.dart';
import '../../services/admin_service.dart';
import '../../widgets/admin/user_management_tile.dart';
import '../../widgets/common/loading_indicator.dart';

class AdminUserManagementPage extends StatefulWidget {
  const AdminUserManagementPage({super.key});

  @override
  State<AdminUserManagementPage> createState() => _AdminUserManagementPageState();
}

class _AdminUserManagementPageState extends State<AdminUserManagementPage> {
  final AdminService _adminService = AdminService();
  final TextEditingController _searchController = TextEditingController();

  List<Utilisateur> _allUsers = [];
  List<Utilisateur> _filteredUsers = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadUsers();
    _searchController.addListener(_filterUsers);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadUsers() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final users = await _adminService.getAllUsers();
      setState(() {
        _allUsers = users;
        _filteredUsers = users;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  void _filterUsers() {
    final query = _searchController.text.toLowerCase();
    setState(() {
      _filteredUsers = _allUsers.where((user) {
        return user.nom.toLowerCase().contains(query) ||
               user.prenom.toLowerCase().contains(query) ||
               user.email.toLowerCase().contains(query) ||
               user.role.toLowerCase().contains(query);
      }).toList();
    });
  }

  Future<void> _showCreateUserDialog() async {
    // TODO: Implement create user dialog
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Fonctionnalité de création d\'utilisateur à implémenter')),
    );
  }

  Future<void> _showUserDetails(Utilisateur user) async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('${user.prenom} ${user.nom}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Email: ${user.email}'),
            Text('Rôle: ${user.role}'),
            Text('Statut: ${user.isActive ? 'Actif' : 'Inactif'}'),
            Text('Créé le: ${user.createdAt.toString().split(' ')[0]}'),
            if (user.bio != null) Text('Bio: ${user.bio}'),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  Future<void> _showChangeRoleDialog(Utilisateur user) async {
    final roles = ['Athlete', 'Coach', 'Club Manager', 'Administrator'];
    String selectedRole = user.role;

    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Changer le rôle'),
        content: DropdownButtonFormField<String>(
          initialValue: roles.contains(selectedRole) ? selectedRole : null,
          items: roles.map((role) => DropdownMenuItem(
            value: role,
            child: Text(role),
          )).toList(),
          onChanged: (value) {
            if (value != null) {
              selectedRole = value;
            }
          },
          decoration: const InputDecoration(
            labelText: 'Nouveau rôle',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, selectedRole),
            child: const Text('Confirmer'),
          ),
        ],
      ),
    );

    if (result != null && result != user.role) {
      try {
        await _adminService.updateUserRole(user.idUtilisateur, result);
        await _loadUsers();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Rôle changé avec succès')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors du changement de rôle: $e')),
        );
      }
    }
  }

  Future<void> _toggleUserStatus(Utilisateur user) async {
    try {
      if (user.isActive) {
        await _adminService.deactivateUser(user.idUtilisateur);
      } else {
        await _adminService.activateUser(user.idUtilisateur);
      }
      await _loadUsers();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Statut utilisateur mis à jour')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la mise à jour du statut: $e')),
      );
    }
  }

  Future<void> _showDeleteConfirmation(Utilisateur user) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirmer la suppression'),
        content: Text('Êtes-vous sûr de vouloir supprimer ${user.prenom} ${user.nom} ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Supprimer', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _adminService.deleteUser(user.idUtilisateur);
        await _loadUsers();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Utilisateur supprimé avec succès')),
        );
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la suppression: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Utilisateurs'),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          // Search bar
          Padding(
            padding: const EdgeInsets.all(16),
            child: TextField(
              controller: _searchController,
              decoration: InputDecoration(
                hintText: 'Rechercher par nom, email ou rôle...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                filled: true,
                fillColor: Colors.grey[50],
              ),
            ),
          ),

          // User count
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Text(
              '${_filteredUsers.length} utilisateur(s)',
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),

          // User list
          Expanded(
            child: _isLoading
                ? const LoadingIndicator()
                : _errorMessage != null
                    ? Center(child: Text('Erreur: $_errorMessage'))
                    : _filteredUsers.isEmpty
                        ? const Center(child: Text('Aucun utilisateur trouvé'))
                        : RefreshIndicator(
                            onRefresh: _loadUsers,
                            child: ListView.builder(
                              itemCount: _filteredUsers.length,
                              itemBuilder: (context, index) {
                                final user = _filteredUsers[index];
                                return UserManagementTile(
                                  user: user,
                                  onTap: () => _showUserDetails(user),
                                  onChangeRole: () => _showChangeRoleDialog(user),
                                  onToggleStatus: () => _toggleUserStatus(user),
                                  onDelete: () => _showDeleteConfirmation(user),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showCreateUserDialog,
        backgroundColor: const Color(0xFF2E7D32),
        child: const Icon(Icons.add),
      ),
    );
  }
}