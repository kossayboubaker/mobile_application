import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';

class AdminTeam {
  final String id;
  String name;
  String category;
  int memberCount;
  String description;
  String coachName;
  final DateTime createdAt;

  AdminTeam({
    required this.id,
    required this.name,
    required this.category,
    required this.memberCount,
    required this.description,
    required this.coachName,
    required this.createdAt,
  });
}

class AdminTeamManagementPage extends StatefulWidget {
  const AdminTeamManagementPage({super.key});

  @override
  State<AdminTeamManagementPage> createState() => _AdminTeamManagementPageState();
}

class _AdminTeamManagementPageState extends State<AdminTeamManagementPage> {
  final TextEditingController _searchController = TextEditingController();
  String _selectedCategory = 'Toutes';

  final List<String> _categories = [
    'Toutes',
    'Musculation',
    'Course à pied',
    'Bien-être',
    'Nutrition',
  ];

  final List<AdminTeam> _teams = [
    AdminTeam(
      id: '1',
      name: 'Fitness Squad',
      category: 'Musculation',
      memberCount: 12,
      description: 'Groupe pour les passionnés de musculation et de force athlétique.',
      coachName: 'Marc Dupont',
      createdAt: DateTime.now().subtract(const Duration(days: 90)),
    ),
    AdminTeam(
      id: '2',
      name: 'Running Club',
      category: 'Course à pied',
      memberCount: 8,
      description: 'Sorties régulières en extérieur et préparation aux marathons.',
      coachName: 'Thomas Leroy',
      createdAt: DateTime.now().subtract(const Duration(days: 60)),
    ),
    AdminTeam(
      id: '3',
      name: 'Yoga Team',
      category: 'Bien-être',
      memberCount: 6,
      description: 'Sessions de relaxation, mobilité, souplesse et méditation guidée.',
      coachName: 'Sarah Martin',
      createdAt: DateTime.now().subtract(const Duration(days: 45)),
    ),
    AdminTeam(
      id: '4',
      name: 'Nutrition Crew',
      category: 'Nutrition',
      memberCount: 10,
      description: 'Partage de recettes équilibrées, conseils macros et suivi de régimes.',
      coachName: 'Laura Petit',
      createdAt: DateTime.now().subtract(const Duration(days: 30)),
    ),
  ];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<AdminTeam> get _filteredTeams {
    final query = _searchController.text.toLowerCase().trim();
    return _teams.where((team) {
      final matchesQuery = query.isEmpty ||
          team.name.toLowerCase().contains(query) ||
          team.description.toLowerCase().contains(query) ||
          team.coachName.toLowerCase().contains(query);
      final matchesCategory = _selectedCategory == 'Toutes' ||
          team.category.toLowerCase() == _selectedCategory.toLowerCase();
      return matchesQuery && matchesCategory;
    }).toList();
  }

  IconData _getCategoryIcon(String category) {
    switch (category.toLowerCase()) {
      case 'musculation':
        return Icons.fitness_center;
      case 'course à pied':
      case 'course':
        return Icons.directions_run;
      case 'bien-être':
      case 'yoga':
        return Icons.self_improvement;
      case 'nutrition':
        return Icons.restaurant;
      default:
        return Icons.groups;
    }
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'musculation':
        return const Color(0xFF4285F4);
      case 'course à pied':
      case 'course':
        return const Color(0xFFEA4335);
      case 'bien-être':
      case 'yoga':
        return const Color(0xFF9C27B0);
      case 'nutrition':
        return const Color(0xFF34A853);
      default:
        return const Color(0xFFFF9800);
    }
  }

  void _showAddTeamDialog() {
    final nameController = TextEditingController();
    final descController = TextEditingController();
    final coachController = TextEditingController();
    String category = _categories[1]; // Musculation

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: const Text('Créer une nouvelle équipe'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: "Nom de l'équipe *",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(
                      labelText: 'Catégorie',
                      border: OutlineInputBorder(),
                    ),
                    items: _categories
                        .where((c) => c != 'Toutes')
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => category = val);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: coachController,
                    decoration: const InputDecoration(
                      labelText: 'Coach responsable',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Annuler'),
              ),
              ElevatedButton(
                onPressed: () {
                  final name = nameController.text.trim();
                  if (name.isEmpty) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text("Le nom de l'équipe est requis")),
                    );
                    return;
                  }
                  setState(() {
                    _teams.add(
                      AdminTeam(
                        id: DateTime.now().millisecondsSinceEpoch.toString(),
                        name: name,
                        category: category,
                        memberCount: 1,
                        description: descController.text.trim(),
                        coachName: coachController.text.trim().isEmpty
                            ? 'Non assigné'
                            : coachController.text.trim(),
                        createdAt: DateTime.now(),
                      ),
                    );
                  });
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Équipe "$name" créée avec succès !')),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: SportEnergyColors.lime,
                  foregroundColor: SportEnergyColors.onLime,
                ),
                child: const Text('Créer'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showEditTeamDialog(AdminTeam team) {
    final nameController = TextEditingController(text: team.name);
    final descController = TextEditingController(text: team.description);
    final coachController = TextEditingController(text: team.coachName);
    String category = _categories.contains(team.category) ? team.category : _categories[1];

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, setDialogState) {
          return AlertDialog(
            title: Text('Modifier ${team.name}'),
            content: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: nameController,
                    decoration: const InputDecoration(
                      labelText: "Nom de l'équipe *",
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    initialValue: category,
                    decoration: const InputDecoration(
                      labelText: 'Catégorie',
                      border: OutlineInputBorder(),
                    ),
                    items: _categories
                        .where((c) => c != 'Toutes')
                        .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                        .toList(),
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() => category = val);
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: coachController,
                    decoration: const InputDecoration(
                      labelText: 'Coach responsable',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx),
                child: const Text('Annuler'),
              ),
              ElevatedButton(
                onPressed: () {
                  final name = nameController.text.trim();
                  if (name.isEmpty) return;
                  setState(() {
                    team.name = name;
                    team.category = category;
                    team.description = descController.text.trim();
                    team.coachName = coachController.text.trim().isEmpty
                        ? 'Non assigné'
                        : coachController.text.trim();
                  });
                  Navigator.pop(ctx);
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Équipe modifiée avec succès')),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: SportEnergyColors.lime,
                  foregroundColor: SportEnergyColors.onLime,
                ),
                child: const Text('Enregistrer'),
              ),
            ],
          );
        },
      ),
    );
  }

  void _showDeleteConfirmation(AdminTeam team) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Supprimer l\'équipe'),
        content: Text(
          'Êtes-vous sûr de vouloir supprimer l\'équipe "${team.name}" ?\nCette action est irréversible.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          ElevatedButton(
            onPressed: () {
              setState(() {
                _teams.removeWhere((t) => t.id == team.id);
              });
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(content: Text('Équipe "${team.name}" supprimée')),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFFEA4335),
              foregroundColor: Colors.white,
            ),
            child: const Text('Supprimer'),
          ),
        ],
      ),
    );
  }

  void _showMembersDialog(AdminTeam team) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Row(
          children: [
            Icon(Icons.people, color: _getCategoryColor(team.category)),
            const SizedBox(width: 8),
            Expanded(child: Text('Membres - ${team.name}')),
          ],
        ),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Total: ${team.memberCount} membres',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(
                  backgroundColor: SportEnergyColors.lime,
                  child: Icon(Icons.star, color: SportEnergyColors.onLime, size: 18),
                ),
                title: Text(team.coachName),
                subtitle: const Text('Coach Responsable'),
              ),
              const Divider(),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(child: Text('A1')),
                title: const Text('Alexandre Martin'),
                subtitle: const Text('Athlète • Actif'),
              ),
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const CircleAvatar(child: Text('S2')),
                title: const Text('Sophie Bernard'),
                subtitle: const Text('Athlète • Actif'),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Fermer'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final filtered = _filteredTeams;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Gestion des Équipes'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
        actions: [
          IconButton(
            icon: const Icon(Icons.add),
            tooltip: 'Ajouter une équipe',
            onPressed: _showAddTeamDialog,
          ),
        ],
      ),
      body: Column(
        children: [
          // Search & Filter header
          Container(
            color: SportEnergyColors.surface,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                TextField(
                  controller: _searchController,
                  decoration: InputDecoration(
                    hintText: 'Rechercher une équipe, un coach...',
                    prefixIcon: const Icon(Icons.search),
                    suffixIcon: _searchController.text.isNotEmpty
                        ? IconButton(
                            icon: const Icon(Icons.clear),
                            onPressed: () {
                              _searchController.clear();
                              setState(() {});
                            },
                          )
                        : null,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                  ),
                  onChanged: (_) => setState(() {}),
                ),
                const SizedBox(height: 12),
                SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: _categories.map((cat) {
                      final isSelected = _selectedCategory == cat;
                      return Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: FilterChip(
                          label: Text(cat),
                          selected: isSelected,
                          onSelected: (selected) {
                            setState(() {
                              _selectedCategory = cat;
                            });
                          },
                          selectedColor: const Color(0xFFB7FF35).withValues(alpha: 0.2),
                          checkmarkColor: const Color(0xFFB7FF35),
                          labelStyle: TextStyle(
                            color: isSelected
                                ? const Color(0xFFB7FF35)
                                : Theme.of(context).colorScheme.onSurface,
                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ],
            ),
          ),

          // Total count badge
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  '${filtered.length} équipe(s) trouvée(s)',
                  style: TextStyle(
                    color: SportEnergyColors.textSecondary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                Text(
                  'Total global: ${_teams.length}',
                  style: TextStyle(
                    color: SportEnergyColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),

          // Team list
          Expanded(
            child: filtered.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.groups_outlined, size: 64, color: SportEnergyColors.textSecondary),
                        const SizedBox(height: 16),
                        Text(
                          'Aucune équipe trouvée',
                          style: TextStyle(
                            fontSize: 16,
                            color: SportEnergyColors.textSecondary,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: filtered.length,
                    itemBuilder: (context, index) {
                      final team = filtered[index];
                      final catColor = _getCategoryColor(team.category);

                      return Card(
                        margin: const EdgeInsets.only(bottom: 14),
                        elevation: 2,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  CircleAvatar(
                                    radius: 24,
                                    backgroundColor: catColor.withValues(alpha: 0.15),
                                    child: Icon(
                                      _getCategoryIcon(team.category),
                                      color: catColor,
                                      size: 26,
                                    ),
                                  ),
                                  const SizedBox(width: 14),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          team.name,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                        const SizedBox(height: 4),
                                        Row(
                                          children: [
                                            Container(
                                              padding: const EdgeInsets.symmetric(
                                                horizontal: 8,
                                                vertical: 2,
                                              ),
                                              decoration: BoxDecoration(
                                                color: catColor.withValues(alpha: 0.12),
                                                borderRadius: BorderRadius.circular(6),
                                              ),
                                              child: Text(
                                                team.category,
                                                style: TextStyle(
                                                  color: catColor,
                                                  fontSize: 12,
                                                  fontWeight: FontWeight.bold,
                                                ),
                                              ),
                                            ),
                                            const SizedBox(width: 8),
                                            Icon(Icons.person, size: 14, color: SportEnergyColors.textSecondary),
                                            const SizedBox(width: 2),
                                            Text(
                                              '${team.memberCount} membres',
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: SportEnergyColors.textSecondary,
                                              ),
                                            ),
                                          ],
                                        ),
                                      ],
                                    ),
                                  ),
                                  PopupMenuButton<String>(
                                    onSelected: (val) {
                                      if (val == 'members') {
                                        _showMembersDialog(team);
                                      } else if (val == 'edit') {
                                        _showEditTeamDialog(team);
                                      } else if (val == 'delete') {
                                        _showDeleteConfirmation(team);
                                      }
                                    },
                                    itemBuilder: (ctx) => [
                                      const PopupMenuItem(
                                        value: 'members',
                                        child: Row(
                                          children: [
                                            Icon(Icons.people, size: 18),
                                            SizedBox(width: 8),
                                            Text('Voir membres'),
                                          ],
                                        ),
                                      ),
                                      const PopupMenuItem(
                                        value: 'edit',
                                        child: Row(
                                          children: [
                                            Icon(Icons.edit, size: 18),
                                            SizedBox(width: 8),
                                            Text('Modifier'),
                                          ],
                                        ),
                                      ),
                                      const PopupMenuItem(
                                        value: 'delete',
                                        child: Row(
                                          children: [
                                            Icon(Icons.delete, color: Colors.red, size: 18),
                                            SizedBox(width: 8),
                                            Text('Supprimer', style: TextStyle(color: Colors.red)),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                              if (team.description.isNotEmpty) ...[
                                const SizedBox(height: 12),
                                Text(
                                  team.description,
                                  style: TextStyle(
                                    fontSize: 14,
                                    color: SportEnergyColors.textSecondary,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 12),
                              Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  Row(
                                    children: [
                                      Icon(Icons.sports, size: 16, color: SportEnergyColors.textSecondary),
                                      const SizedBox(width: 4),
                                      Text(
                                        'Coach: ${team.coachName}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: SportEnergyColors.textSecondary,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                    ],
                                  ),
                                  TextButton.icon(
                                    onPressed: () => _showMembersDialog(team),
                                    icon: const Icon(Icons.visibility, size: 16),
                                    label: const Text('Détails'),
                                    style: TextButton.styleFrom(
                                      foregroundColor: SportEnergyColors.lime,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddTeamDialog,
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
        tooltip: 'Créer une équipe',
        child: const Icon(Icons.add),
      ),
    );
  }
}