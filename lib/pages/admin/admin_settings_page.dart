import 'package:flutter/material.dart';
import '../../services/admin_service.dart';
import '../../widgets/common/loading_indicator.dart';

class AdminSettingsPage extends StatefulWidget {
  const AdminSettingsPage({super.key});

  @override
  State<AdminSettingsPage> createState() => _AdminSettingsPageState();
}

class _AdminSettingsPageState extends State<AdminSettingsPage> {
  final AdminService _adminService = AdminService();

  Map<String, dynamic> _settings = {};
  bool _isLoading = true;
  String? _errorMessage;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final settings = await _adminService.getSystemSettings();
      setState(() {
        _settings = settings;
        _isLoading = false;
      });
    } catch (e) {
      setState(() {
        _errorMessage = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _saveSettings() async {
    setState(() => _isSaving = true);

    try {
      await _adminService.updateSystemSettings(_settings);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Paramètres sauvegardés avec succès')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erreur lors de la sauvegarde: $e')),
      );
    } finally {
      setState(() => _isSaving = false);
    }
  }

  void _navigateToExerciseLibrary() {
    // TODO: Navigate to existing exercise library with admin permissions
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Navigation vers la bibliothèque d\'exercices')),
    );
  }

  void _navigateToKnowledgeBase() {
    // TODO: Navigate to knowledge base management
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Navigation vers la base de connaissances')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Paramètres Système'),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
        actions: [
          if (!_isLoading && !_isSaving)
            TextButton(
              onPressed: _saveSettings,
              child: const Text(
                'Sauvegarder',
                style: TextStyle(color: Colors.white),
              ),
            ),
        ],
      ),
      body: _isLoading
          ? const LoadingIndicator()
          : _errorMessage != null
              ? Center(child: Text('Erreur: $_errorMessage'))
              : SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Security Settings
                      const Text(
                        'Sécurité',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: Column(
                          children: [
                            SwitchListTile(
                              title: const Text('Authentification à deux facteurs obligatoire'),
                              subtitle: const Text(
                                'Tous les utilisateurs devront activer la 2FA'
                              ),
                              value: _settings['require2FA'] ?? false,
                              onChanged: _isSaving
                                  ? null
                                  : (value) {
                                      setState(() {
                                        _settings['require2FA'] = value;
                                      });
                                    },
                              activeThumbColor: const Color(0xFF2E7D32),
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Team Settings
                      const Text(
                        'Équipes',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Taille maximale des équipes',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                initialValue: (_settings['maxUsersPerTeam'] ?? 20).toString(),
                                keyboardType: TextInputType.number,
                                enabled: !_isSaving,
                                decoration: const InputDecoration(
                                  border: OutlineInputBorder(),
                                  hintText: 'Nombre maximum d\'utilisateurs par équipe',
                                ),
                                onChanged: (value) {
                                  final intValue = int.tryParse(value);
                                  if (intValue != null) {
                                    setState(() {
                                      _settings['maxUsersPerTeam'] = intValue;
                                    });
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Session Settings
                      const Text(
                        'Session',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Timeout de session (minutes)',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                              const SizedBox(height: 8),
                              TextFormField(
                                initialValue: (_settings['sessionTimeoutMinutes'] ?? 30).toString(),
                                keyboardType: TextInputType.number,
                                enabled: !_isSaving,
                                decoration: const InputDecoration(
                                  border: OutlineInputBorder(),
                                  hintText: 'Durée avant déconnexion automatique',
                                ),
                                onChanged: (value) {
                                  final intValue = int.tryParse(value);
                                  if (intValue != null) {
                                    setState(() {
                                      _settings['sessionTimeoutMinutes'] = intValue;
                                    });
                                  }
                                },
                              ),
                            ],
                          ),
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Content Management
                      const Text(
                        'Gestion du Contenu',
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Card(
                        child: Column(
                          children: [
                            ListTile(
                              leading: const Icon(Icons.fitness_center),
                              title: const Text('Gérer la Bibliothèque d\'Exercices'),
                              subtitle: const Text('Ajouter, modifier ou supprimer des exercices'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: _navigateToExerciseLibrary,
                            ),
                            const Divider(),
                            ListTile(
                              leading: const Icon(Icons.library_books),
                              title: const Text('Gérer la Base de Connaissances'),
                              subtitle: const Text('Modèles et documents partagés'),
                              trailing: const Icon(Icons.chevron_right),
                              onTap: _navigateToKnowledgeBase,
                            ),
                          ],
                        ),
                      ),

                      const SizedBox(height: 32),

                      // Save Button
                      if (_isSaving)
                        const Center(
                          child: Padding(
                            padding: EdgeInsets.all(16),
                            child: LoadingIndicator(),
                          ),
                        ),
                    ],
                  ),
                ),
    );
  }
}