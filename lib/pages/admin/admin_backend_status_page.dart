import 'package:material_ui/material_ui.dart';
import '../../services/mongo_api_service.dart';
import '../../services/connectivity_service.dart';
import '../../services/sync_service.dart';
import '../../theme/sport_energy_colors.dart';

class AdminBackendStatusPage extends StatefulWidget {
  const AdminBackendStatusPage({super.key});

  @override
  State<AdminBackendStatusPage> createState() => _AdminBackendStatusPageState();
}

class _AdminBackendStatusPageState extends State<AdminBackendStatusPage> {
  bool _syncing = false;
  bool _loadingHealth = true;
  Map<String, dynamic>? _health;
  String? _healthError;

  @override
  void initState() {
    super.initState();
    _loadHealth();
  }

  Future<void> _loadHealth() async {
    if (!mounted) return;
    setState(() {
      _loadingHealth = true;
      _healthError = null;
    });
    try {
      final data = await MongoApiService.health();
      if (!mounted) return;
      setState(() {
        _health = data;
        _loadingHealth = false;
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        _healthError = error.toString();
        _loadingHealth = false;
      });
    }
  }

  Future<void> _synchronize() async {
    setState(() => _syncing = true);
    try {
      await SyncService().sync();
    } finally {
      if (mounted) setState(() => _syncing = false);
    }
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Synchronisation terminée')),
      );
    }
  }

  Widget _buildCard(String title, List<Widget> children) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              title,
              style: const TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: SportEnergyColors.lime,
              ),
            ),
            const Divider(height: 16),
            ...children,
          ],
        ),
      ),
    );
  }

  Widget _infoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          const SizedBox(width: 4),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  String _formatNumber(Object? value) {
    final number = value is num ? value.toInt() : null;
    return number?.toString() ?? '-';
  }

  @override
  Widget build(BuildContext context) {
    final isOnline = ConnectivityService().isOnline;
    final hasSession = MongoApiService.hasSession;
    final health = _health;
    final collections =
        health?['collections'] is Map ? health!['collections'] as Map : null;
    final ai = health?['ai'] is Map ? health!['ai'] as Map : null;
    final ml = health?['ml'] is Map ? health!['ml'] as Map : null;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statut Backend & IA'),
        actions: [
          IconButton(
            tooltip: 'Rafraîchir',
            onPressed: _loadingHealth ? null : _loadHealth,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildCard('API MongoDB', [
              _infoRow('URL:', MongoApiService.baseUrl),
              _infoRow(
                'Statut:',
                _loadingHealth
                    ? 'Vérification...'
                    : (_healthError == null ? 'Connecté' : 'Indisponible'),
              ),
              if (_healthError != null) _infoRow('Erreur:', _healthError!),
              _infoRow(
                'Base de données:',
                health?['database']?.toString() ?? '-',
              ),
              _infoRow(
                'Session:',
                hasSession ? 'Utilisateur connecté' : 'Non connecté',
              ),
              _infoRow(
                'Exercices / Aliments / Vidéos:',
                '${_formatNumber(collections?['exercises'])} / '
                    '${_formatNumber(collections?['foods'])} / '
                    '${_formatNumber(collections?['videos'])}',
              ),
              _infoRow(
                'Publications / Utilisateurs:',
                '${_formatNumber(collections?['publications'])} / '
                    '${_formatNumber(collections?['users'])}',
              ),
            ]),
            _buildCard('Fournisseur IA (OpenRouter)', [
              _infoRow(
                'Modèle:',
                ai?['model']?.toString() ?? 'openai/gpt-4o-mini',
              ),
              _infoRow(
                'Clé configurée:',
                ai?['configured'] == true ? 'Oui' : 'Non (fallback local RAG)',
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  "La clé reste côté serveur. Sans crédits fournisseur, les réponses "
                  "utilisent le RAG déterministe et les calculs CIQUAL 2025.",
                  style: TextStyle(
                    color: SportEnergyColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
            ]),
            _buildCard('Modèle IA / Vision (Pose + ML)', [
              _infoRow(
                'Disponible:',
                ml?['available'] == true ? 'Oui' : 'Non',
              ),
              _infoRow(
                'Modèle:',
                ml?['model']?.toString() ?? '-',
              ),
              _infoRow(
                'Vidéos analysées:',
                _formatNumber(ml?['clips_total']),
              ),
              _infoRow(
                'Précision clips (test):',
                ml?['test_clip_accuracy'] == null
                    ? '-'
                    : '${((ml!['test_clip_accuracy'] as num) * 100).toStringAsFixed(1)}% '
                        '(F1 ${((ml['test_clip_macro_f1'] as num? ?? 0) * 100).toStringAsFixed(1)}%)',
              ),
              _infoRow(
                'Précision exercices (test):',
                ml?['test_exercise_accuracy'] == null
                    ? '-'
                    : '${((ml!['test_exercise_accuracy'] as num) * 100).toStringAsFixed(1)}% '
                        '(F1 ${((ml['test_exercise_macro_f1'] as num? ?? 0) * 100).toStringAsFixed(1)}%)',
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  'Classification MediaPipe Pose + Random Forest sur 120 vidéos wger '
                  '(licence CC-BY-SA 4). Métriques indicatives, labels issus de wger.',
                  style: TextStyle(
                    color: SportEnergyColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
            ]),
            _buildCard('Connectivité', [
              _infoRow('État:', isOnline ? 'En ligne' : 'Hors ligne'),
            ]),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _syncing ? null : _synchronize,
                style: ElevatedButton.styleFrom(
                  backgroundColor: SportEnergyColors.lime,
                  foregroundColor: SportEnergyColors.onLime,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: _syncing
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: SportEnergyColors.onLime,
                        ),
                      )
                    : const Text(
                        'Synchroniser maintenant',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 24),
            Center(
              child: Text(
                'Cette page est visible uniquement par les administrateurs.',
                style: TextStyle(
                  color: SportEnergyColors.textSecondary,
                  fontStyle: FontStyle.italic,
                  fontSize: 12,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
