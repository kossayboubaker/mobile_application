import 'package:material_ui/material_ui.dart';
import '../../services/supabase_service.dart';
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

  Future<void> _synchronize() async {
    setState(() => _syncing = true);
    try {
      await SyncService().sync();
    } finally {
      setState(() => _syncing = false);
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
          Expanded(
            child: Text(
              value,
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final configured = SupabaseService.isConfigured;
    final hasSession = SupabaseService.hasSession;
    final isOnline = ConnectivityService().isOnline;

    // Build URL display
    const supabaseUrl = String.fromEnvironment('SUPABASE_URL', defaultValue: '');
    final urlDisplay = configured
        ? (supabaseUrl.length > 20
            ? '${supabaseUrl.substring(0, 20)}...'
            : supabaseUrl)
        : 'Non configurée';

    return Scaffold(
      appBar: AppBar(
        title: const Text('Statut Backend & IA'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Card 1 — Supabase
            _buildCard('Supabase', [
              _infoRow(
                'URL configurée:',
                urlDisplay,
              ),
              _infoRow(
                'Statut:',
                configured ? 'Configuré ✅' : 'Non configuré ⚠️',
              ),
              _infoRow(
                'Session:',
                hasSession ? 'Utilisateur connecté' : 'Non connecté',
              ),
            ]),

            // Card 2 — IA
            _buildCard('Groq / IA', [
              _infoRow(
                'Mode:',
                configured ? 'Proxy Supabase' : 'Direct (dev)',
              ),
              Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  configured
                      ? 'Clé Groq côté serveur si proxy actif'
                      : 'Clé Groq utilisée directement (développement uniquement)',
                  style: TextStyle(
                    color: SportEnergyColors.textSecondary,
                    fontSize: 12,
                  ),
                ),
              ),
            ]),

            // Card 3 — Connectivité
            _buildCard('Connectivité', [
              _infoRow(
                'État:',
                isOnline ? 'En ligne 🟢' : 'Hors ligne 🔴',
              ),
            ]),

            // Button — Synchroniser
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

            // Footer note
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