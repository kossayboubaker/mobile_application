import 'package:material_ui/material_ui.dart';
import '../../models/audit_log.dart';
import '../../services/admin_service.dart';
import '../../widgets/common/loading_indicator.dart';
import '../../theme/sport_energy_colors.dart';

class AdminAuditLogsPage extends StatefulWidget {
  const AdminAuditLogsPage({super.key});

  @override
  State<AdminAuditLogsPage> createState() => _AdminAuditLogsPageState();
}

class _AdminAuditLogsPageState extends State<AdminAuditLogsPage> {
  final AdminService _adminService = AdminService();
  final TextEditingController _userFilterController = TextEditingController();
  final TextEditingController _actionFilterController = TextEditingController();

  List<AuditLog> _allLogs = [];
  List<AuditLog> _filteredLogs = [];
  bool _isLoading = true;
  String? _errorMessage;
  bool _isRefreshing = false;

  final List<String> _actionTypes = [
    'LOGIN',
    'LOGOUT',
    'USER_CREATED',
    'USER_DELETED',
    'USER_UPDATED',
    'PROGRAM_CREATED',
    'PROGRAM_DELETED',
    'PROGRAM_UPDATED',
    'ROLE_CHANGED',
    'SETTINGS_UPDATED',
  ];

  @override
  void initState() {
    super.initState();
    _loadAuditLogs();
    _userFilterController.addListener(_filterLogs);
    _actionFilterController.addListener(_filterLogs);
  }

  @override
  void dispose() {
    _userFilterController.dispose();
    _actionFilterController.dispose();
    super.dispose();
  }

  Future<void> _loadAuditLogs() async {
    if (_isRefreshing) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final logs = await _adminService.getAuditLogs();
      setState(() {
        _allLogs = logs;
        _filteredLogs = logs;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _refreshLogs() async {
    setState(() => _isRefreshing = true);
    await _loadAuditLogs();
    setState(() => _isRefreshing = false);
  }

  void _filterLogs() {
    final userFilter = _userFilterController.text.toLowerCase();
    final actionFilter = _actionFilterController.text.toLowerCase();

    setState(() {
      _filteredLogs = _allLogs.where((log) {
        final matchesUser = userFilter.isEmpty ||
            log.userEmail.toLowerCase().contains(userFilter);
        final matchesAction = actionFilter.isEmpty ||
            log.action.toLowerCase().contains(actionFilter) ||
            log.actionDisplayName.toLowerCase().contains(actionFilter);
        return matchesUser && matchesAction;
      }).toList();
    });
  }

  void _clearFilters() {
    _userFilterController.clear();
    _actionFilterController.clear();
  }

  void _showLogDetails(AuditLog log) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(log.actionDisplayName),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Utilisateur: ${log.userEmail}'),
            Text('Action: ${log.action}'),
            Text('Date: ${log.timestamp.toString()}'),
            if (log.details != null) Text('Détails: ${log.details}'),
            if (log.ipAddress != null) Text('IP: ${log.ipAddress}'),
            if (log.userAgent != null) Text('Navigateur: ${log.userAgent}'),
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

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Logs d\'Audit'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list_off),
            onPressed: _clearFilters,
            tooltip: 'Effacer les filtres',
          ),
        ],
      ),
      body: Column(
        children: [
          // Filters
          Container(
            padding: const EdgeInsets.all(16),
            color: SportEnergyColors.surface,
            child: Column(
              children: [
                Column(
                  children: [
                    TextField(
                      controller: _userFilterController,
                      decoration: InputDecoration(
                        hintText: 'Filtrer par utilisateur...',
                        prefixIcon: const Icon(Icons.person),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        filled: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                    const SizedBox(height: 8),
                    DropdownButtonFormField<String>(
                      initialValue: _actionFilterController.text.isEmpty
                          ? null
                          : _actionFilterController.text,
                      items: [
                        const DropdownMenuItem(
                          value: null,
                          child: Text('Toutes les actions'),
                        ),
                        ..._actionTypes.map((action) => DropdownMenuItem(
                              value: action,
                              child: Text(action),
                            )),
                      ],
                      onChanged: (value) {
                        _actionFilterController.text = value ?? '';
                      },
                      decoration: InputDecoration(
                        hintText: 'Filtrer par action...',
                        prefixIcon: const Icon(Icons.category),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                        filled: true,
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 12,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${_filteredLogs.length} log(s) trouvé(s)',
                  style: const TextStyle(
                    fontSize: 14,
                    color: SportEnergyColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),

          // Logs list
          Expanded(
            child: _isLoading
                ? const LoadingIndicator()
                : _errorMessage != null
                    ? Center(child: Text('Erreur: $_errorMessage'))
                    : _filteredLogs.isEmpty
                        ? Center(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: const [
                                Icon(Icons.hourglass_empty,
                                    size: 48, color: SportEnergyColors.textSecondary),
                                SizedBox(height: 12),
                                Text(
                                  'Historique non disponible',
                                  style: TextStyle(
                                    fontWeight: FontWeight.bold,
                                    fontSize: 16,
                                    color: SportEnergyColors.textSecondary,
                                  ),
                                ),
                                SizedBox(height: 8),
                                Text(
                                  'Aucune donnée d\'audit réelle n\'est enregistrée pour le moment.',
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: SportEnergyColors.textSecondary,
                                  ),
                                ),
                              ],
                            ),
                          )
                        : RefreshIndicator(
                            onRefresh: _refreshLogs,
                            child: ListView.builder(
                              padding: const EdgeInsets.all(16),
                              itemCount: _filteredLogs.length,
                              itemBuilder: (context, index) {
                                final log = _filteredLogs[index];
                                return Card(
                                  margin: const EdgeInsets.only(bottom: 8),
                                  child: ListTile(
                                    leading: CircleAvatar(
                                      backgroundColor: _getActionColor(log.action),
                                      child: Icon(
                                        _getActionIcon(log.action),
                                        color: SportEnergyColors.surface,
                                        size: 20,
                                      ),
                                    ),
                                    title: Text(log.actionDisplayName),
                                    subtitle: Column(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Text(log.userEmail),
                                        Text(
                                          log.formattedTimestamp,
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: SportEnergyColors.textSecondary,
                                          ),
                                        ),
                                      ],
                                    ),
                                    trailing: const Icon(Icons.chevron_right),
                                    onTap: () => _showLogDetails(log),
                                  ),
                                );
                              },
                            ),
                          ),
          ),
        ],
      ),
    );
  }

  Color _getActionColor(String action) {
    switch (action) {
      case 'LOGIN':
        return Colors.green;
      case 'LOGOUT':
        return Colors.blue;
      case 'USER_CREATED':
        return Colors.teal;
      case 'USER_DELETED':
        return Colors.red;
      case 'USER_UPDATED':
        return Colors.orange;
      case 'PROGRAM_CREATED':
        return Colors.purple;
      case 'PROGRAM_DELETED':
        return Colors.red;
      case 'PROGRAM_UPDATED':
        return Colors.amber;
      case 'ROLE_CHANGED':
        return Colors.indigo;
      case 'SETTINGS_UPDATED':
        return Colors.cyan;
      default:
        return SportEnergyColors.textSecondary;
    }
  }

  IconData _getActionIcon(String action) {
    switch (action) {
      case 'LOGIN':
        return Icons.login;
      case 'LOGOUT':
        return Icons.logout;
      case 'USER_CREATED':
        return Icons.person_add;
      case 'USER_DELETED':
        return Icons.person_remove;
      case 'USER_UPDATED':
        return Icons.edit;
      case 'PROGRAM_CREATED':
        return Icons.add_circle;
      case 'PROGRAM_DELETED':
        return Icons.remove_circle;
      case 'PROGRAM_UPDATED':
        return Icons.update;
      case 'ROLE_CHANGED':
        return Icons.security;
      case 'SETTINGS_UPDATED':
        return Icons.settings;
      default:
        return Icons.info;
    }
  }
}