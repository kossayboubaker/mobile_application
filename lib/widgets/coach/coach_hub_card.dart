// lib/widgets/coach/coach_hub_card.dart

import 'package:material_ui/material_ui.dart';
import '../../routes/app_routes.dart';

class CoachHubCard extends StatelessWidget {
  const CoachHubCard({super.key});

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 4,
      margin: const EdgeInsets.symmetric(vertical: 16),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Coach Hub',
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(context, AppRoutes.coachTeam);
                    },
                    icon: const Icon(Icons.group),
                    label: const Text('My Team'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(context, AppRoutes.coachPrograms);
                    },
                    icon: const Icon(Icons.list_alt),
                    label: const Text('My Programs'),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () {
                      Navigator.pushNamed(context, AppRoutes.progressCharts);
                    },
                    icon: const Icon(Icons.bar_chart),
                    label: const Text('Athlete Stats'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}