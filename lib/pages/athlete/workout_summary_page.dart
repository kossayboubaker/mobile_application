import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';
import '../../theme/sport_energy_colors.dart';

class WorkoutSummaryPage extends StatelessWidget {
  const WorkoutSummaryPage({super.key});

  @override
  Widget build(BuildContext context) {
    // Accept real data passed as a Map via route arguments
    final args = ModalRoute.of(context)?.settings.arguments;
    final Map<String, dynamic> data =
        (args is Map<String, dynamic>) ? args : {};

    final int durationMinutes = data['durationMinutes'] as int? ?? 0;
    final int exerciseCount = data['exerciseCount'] as int? ?? 0;
    final int estimatedCalories = data['estimatedCalories'] as int? ?? 0;
    final String workoutName = data['workoutName'] as String? ?? 'Séance';

    final durationLabel = durationMinutes > 0 ? '$durationMinutes min' : '—';
    final exerciseLabel = exerciseCount > 0 ? '$exerciseCount' : '—';
    final caloriesLabel =
        estimatedCalories > 0 ? '$estimatedCalories kcal' : '—';

    return Scaffold(
      appBar: AppBar(
        title: const Text("Résumé d'entraînement"),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // Summary card
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [SportEnergyColors.lime, SportEnergyColors.limeMuted],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.green.withValues(alpha: 0.3),
                    blurRadius: 10,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.emoji_events,
                    size: 60,
                    color: SportEnergyColors.onLime,
                  ),
                  const SizedBox(height: 12),
                  const Text(
                    'Entraînement terminé !',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: SportEnergyColors.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    workoutName,
                    style: const TextStyle(
                      fontSize: 16,
                      color: SportEnergyColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),

            // Stats row
            Row(
              children: [
                Expanded(
                  child: _StatCard(
                    icon: Icons.timer,
                    label: 'Durée',
                    value: durationLabel,
                    color: const Color(0xFF4285F4),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.fitness_center,
                    label: 'Exercices',
                    value: exerciseLabel,
                    color: const Color(0xFFFF9800),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _StatCard(
                    icon: Icons.local_fire_department,
                    label: 'Calories',
                    value: caloriesLabel,
                    color: const Color(0xFFEA4335),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 32),

            // Share button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.share),
                label: const Text(
                  'Partager',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
                onPressed: () {
                  SharePlus.instance.share(
                    ShareParams(
                      text:
                          "J'ai terminé $workoutName ! $durationLabel, $exerciseLabel exercices, $caloriesLabel brûlées 💪 #SportEnergy",
                    ),
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4285F4),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 12),

            // Return to dashboard button
            SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () {
                  Navigator.pushNamedAndRemoveUntil(
                    context,
                    '/home',
                    (route) => false,
                  );
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: SportEnergyColors.lime,
                  foregroundColor: SportEnergyColors.onLime,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Retour au Dashboard',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: SportEnergyColors.surface,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: SportEnergyColors.outline.withValues(alpha: 0.15),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: color,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: const TextStyle(
              fontSize: 12,
              color: SportEnergyColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }
}
