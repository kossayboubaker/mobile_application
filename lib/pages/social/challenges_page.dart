import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';

class ChallengesPage extends StatelessWidget {
  const ChallengesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Défis'),
        backgroundColor: SportEnergyColors.lime,
        foregroundColor: SportEnergyColors.onLime,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // En-tête
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [SportEnergyColors.lime, SportEnergyColors.limeMuted],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
              ),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Défis Communautaires',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: SportEnergyColors.onLime,
                    ),
                  ),
                  SizedBox(height: 8),
                  Text(
                    'Relevez des défis et gagnez des récompenses',
                    style: TextStyle(
                      fontSize: 16,
                      color: SportEnergyColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            // Liste des défis
            Expanded(
              child: ListView(
                children: [
                  _buildChallengeCard(
                    'Défi Running Janvier',
                    'Parcourez 50km ce mois-ci',
                    Icons.directions_run,
                    '15/30 participants',
                    const Color(0xFF4285F4),
                  ),
                  _buildChallengeCard(
                    'Défi Yoga 30 Jours',
                    'Une séance de yoga par jour',
                    Icons.self_improvement,
                    '25/50 participants',
                    const Color(0xFF34A853),
                  ),
                  _buildChallengeCard(
                    'Défi Force',
                    'Soulevez 10,000kg cette semaine',
                    Icons.fitness_center,
                    '8/20 participants',
                    const Color(0xFFEA4335),
                  ),
                  _buildChallengeCard(
                    'Défi Hydratation',
                    'Buvez 2L d\'eau par jour pendant 7 jours',
                    Icons.water_drop,
                    '45/60 participants',
                    const Color(0xFF4FC3F7),
                  ),
                ],
              ),
            ),

            // Bouton rejoindre
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () {},
                style: ElevatedButton.styleFrom(
                  backgroundColor: SportEnergyColors.lime,
                  foregroundColor: SportEnergyColors.onLime,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                ),
                child: const Text('Voir Tous les Défis'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildChallengeCard(String title, String description, IconData icon, String participants, Color color) {
    return Card(
      margin: const EdgeInsets.only(bottom: 16),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: color, size: 30),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(description),
                  const SizedBox(height: 8),
                  Text(
                    participants,
                    style: const TextStyle(
                      color: SportEnergyColors.textSecondary,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            ElevatedButton(
              onPressed: () {},
              style: ElevatedButton.styleFrom(
                backgroundColor: SportEnergyColors.lime,
                foregroundColor: SportEnergyColors.onLime,
              ),
              child: const Text('Rejoindre'),
            ),
          ],
        ),
      ),
    );
  }
}