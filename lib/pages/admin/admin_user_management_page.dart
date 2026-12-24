import 'package:material_ui/material_ui.dart';
import 'package:uuid/uuid.dart';
import '../../constants/app_roles.dart';
import '../../models/utilisateur.dart';
import '../../services/admin_service.dart';
import '../../services/password_hasher.dart';
import '../../widgets/admin/user_management_tile.dart';
import '../../widgets/common/loading_indicator.dart';
import '../../theme/sport_energy_colors.dart';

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
    final formKey = GlobalKey<FormState>();
    final nomController = TextEditingController();
    final prenomController = TextEditingController();
    final emailController = TextEditingController();
    final passwordController = TextEditingController();
    String selectedRole = kPublicSignupRoles.first;

    final created = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Créer un utilisateur'),
        content: SingleChildScrollView(
          child: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextFormField(
                  controller: prenomController,
                  decoration: const InputDecoration(labelText: 'Prénom *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Prénom requis' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: nomController,
                  decoration: const InputDecoration(labelText: 'Nom *'),
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Nom requis' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(labelText: 'Email *'),
                  validator: (v) {
                    if (v == null || v.trim().isEmpty) return 'Email requis';
                    if (!v.contains('@')) return 'Email invalide';
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: passwordController,
                  obscureText: true,
                  decoration: const InputDecoration(labelText: 'Mot de passe *'),
                  validator: (v) {
                    if (v == null || v.length < 6) {
                      return 'Minimum 6 caractères';
                    }
                    if (!PasswordHasher.supportsPasswordLength(v)) {
                      return 'Maximum 72 octets UTF-8';
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  initialValue: selectedRole,
                  decoration: const InputDecoration(labelText: 'Rôle'),
                  items: [
                    ...kPublicSignupRoles,
                    'Doctor',
                    'Administrator',
                  ].map((role) {
                    return DropdownMenuItem(
                      value: role,
                      child: Text(kRoleDisplayLabels[role] ?? role),
                    );
                  }).toList(),
                  onChanged: (v) {
                    if (v != null) selectedRole = v;
                  },
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(ctx, true);
              }
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: SportEnergyColors.lime,
              foregroundColor: SportEnergyColors.onLime,
            ),
            child: const Text('Créer'),
          ),
        ],
      ),
    );

    if (created == true) {
      try {
        final newUser = Utilisateur(
          idUtilisateur: const Uuid().v4(),
          nom: nomController.text.trim(),
          prenom: prenomController.text.trim(),
          email: emailController.text.trim(),
          motDePasse: PasswordHasher.hash(passwordController.text),
          role: selectedRole,
          createdAt: DateTime.now(),
          isActive: true,
          preferences: {},
        );
        await _adminService.createUser(newUser);
        await _loadUsers();
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Utilisateur créé avec succès')),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la création: $e')),
        );
      }
    }

    nomController.dispose();
    prenomController.dispose();
    emailController.dispose();
    passwordController.dispose();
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
    final roles = [
      ...kPublicSignupRoles,
      'Doctor',
      'Administrator',
    ];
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
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Rôle changé avec succès')),
        );
      } catch (e) {
        if (!mounted) return;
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Statut utilisateur mis à jour')),
      );
    } catch (e) {
      if (!mounted) return;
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
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Utilisateur supprimé avec succès')),
        );
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Erreur lors de la suppression: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Gestion des Utilisateurs'),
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
                fillColor: SportEnergyColors.surfaceElevated,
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
        backgroundColor: SportEnergyColors.lime,
        child: const Icon(Icons.add),
      ),
    );
  }
}
