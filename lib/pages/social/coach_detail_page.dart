import 'package:material_ui/material_ui.dart';
import 'coaches_page.dart';
import '../../theme/sport_energy_colors.dart';

class CoachDetailPage extends StatelessWidget {
  final Coach coach;

  const CoachDetailPage({super.key, required this.coach});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Coach'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Header
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    CircleAvatar(
                      radius: 60,
                      backgroundColor: SportEnergyColors.surface,
                      backgroundImage: coach.imageUrl.isNotEmpty
                          ? NetworkImage(coach.imageUrl)
                          : null,
                      child: coach.imageUrl.isEmpty
                          ? Text(
                              coach.name.isNotEmpty
                                  ? coach.name[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.bold,
                                color: SportEnergyColors.lime,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      coach.name,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      coach.specialty,
                      style: const TextStyle(
                        fontSize: 16,
                        color: SportEnergyColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildDetailItem('${coach.rating}', 'Note', Icons.star),
                        _buildDetailItem('${coach.experience}', 'Expérience', Icons.work),
                        _buildDetailItem('${coach.price}€', 'Heure', Icons.euro),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Description
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'À propos',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(coach.description),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Certifications
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Certifications',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: coach.certifications.map((certification) {
                        return Chip(
                          label: Text(certification),
                          backgroundColor: SportEnergyColors.lime,
                          labelStyle: const TextStyle(color: SportEnergyColors.onLime),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Boutons d'action
            Row(
              children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () {
                      // Contacter le coach
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: SportEnergyColors.lime,
                      foregroundColor: SportEnergyColors.onLime,
                      padding: const EdgeInsets.symmetric(vertical: 16),
                    ),
                    child: const Text('Contacter'),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: OutlinedButton(
                    onPressed: () {
                      // Réserver une séance
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: SportEnergyColors.lime),
                    ),
                    child: const Text(
                      'Réserver',
                      style: TextStyle(color: SportEnergyColors.lime),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailItem(String value, String label, IconData icon) {
    return Column(
      children: [
        Icon(icon, color: SportEnergyColors.lime),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: SportEnergyColors.textSecondary,
          ),
        ),
      ],
    );
  }
}