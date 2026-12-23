import 'package:material_ui/material_ui.dart';
import 'nutritionists_page.dart';
import '../../theme/sport_energy_colors.dart';

class NutritionistDetailPage extends StatelessWidget {
  final Nutritionist nutritionist;

  const NutritionistDetailPage({super.key, required this.nutritionist});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Nutritionniste'),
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
                      backgroundImage: nutritionist.imageUrl.isNotEmpty
                          ? NetworkImage(nutritionist.imageUrl)
                          : null,
                      child: nutritionist.imageUrl.isEmpty
                          ? Text(
                              nutritionist.name.isNotEmpty
                                  ? nutritionist.name[0].toUpperCase()
                                  : '?',
                              style: const TextStyle(
                                fontSize: 40,
                                fontWeight: FontWeight.bold,
                                color: SportEnergyColors.emerald,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      nutritionist.name,
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      nutritionist.specialty,
                      style: const TextStyle(
                        fontSize: 16,
                        color: SportEnergyColors.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        _buildDetailItem('${nutritionist.rating}', 'Note', Icons.star),
                        _buildDetailItem('${nutritionist.experience}', 'Expérience', Icons.work),
                        _buildDetailItem('${nutritionist.price}€', 'Consultation', Icons.euro),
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
                    Text(nutritionist.description),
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
                      children: nutritionist.certifications.map((certification) {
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

            // Langues
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Langues parlées',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      children: nutritionist.languages.map((language) {
                        return Chip(
                          label: Text(language),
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
                      // Contacter le nutritionniste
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
                      // Prendre rendez-vous
                    },
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      side: const BorderSide(color: SportEnergyColors.lime),
                    ),
                    child: const Text(
                      'Prendre RDV',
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