import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';

class MealJournalPage extends StatelessWidget {
  const MealJournalPage({super.key});

  static const List<Map<String, dynamic>> _entries = [
    {
      'date': 'Aujourd\'hui',
      'dishes': ['Couscous au poulet', 'Salade méchouia', 'Laban'],
      'kcal': 720,
    },
    {
      'date': 'Hier',
      'dishes': ['Lablabi', 'Pain complet', 'Orange'],
      'kcal': 580,
    },
    {
      'date': 'Il y a 2 jours',
      'dishes': ['Brik à l\'œuf', 'Salade tunisienne', 'Yaourt'],
      'kcal': 650,
    },
    {
      'date': 'Il y a 3 jours',
      'dishes': ['Tajine merguez', 'Riz blanc', 'Thé à la menthe'],
      'kcal': 810,
    },
    {
      'date': 'Il y a 4 jours',
      'dishes': ['Makloub', 'Salade verte', 'Eau citronnée'],
      'kcal': 690,
    },
  ];

  static const int _dailyGoal = 2000;
  static const int _todayKcal = 1650;
  static const int _weeklyTotal = 13450;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Journal nutritionnel'),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // DEMO banner
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 16),
            decoration: BoxDecoration(
              color: Colors.orange,
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Text(
              'Données de démonstration',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ),

          const SizedBox(height: 16),

          // Weekly summary card
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: SportEnergyColors.lime.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.calendar_today, color: SportEnergyColors.lime),
                  ),
                  const SizedBox(width: 14),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total semaine (DÉMO)',
                        style: TextStyle(fontSize: 13, color: SportEnergyColors.textSecondary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '$_weeklyTotal kcal',
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: SportEnergyColors.lime,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 12),

          // Daily goal progress
          Card(
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Objectif du jour',
                        style: TextStyle(fontWeight: FontWeight.bold),
                      ),
                      Text(
                        '$_todayKcal / $_dailyGoal kcal',
                        style: const TextStyle(
                          fontSize: 13,
                          color: SportEnergyColors.lime,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  LinearProgressIndicator(
                    value: _todayKcal / _dailyGoal,
                    backgroundColor: SportEnergyColors.surfaceElevated,
                    valueColor: const AlwaysStoppedAnimation<Color>(SportEnergyColors.lime),
                    minHeight: 10,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${((_todayKcal / _dailyGoal) * 100).round()}% de l\'objectif atteint',
                    style: TextStyle(fontSize: 12, color: SportEnergyColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 20),

          const Text(
            'Historique des repas',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 10),

          // Meal entries
          ...List.generate(_entries.length, (i) {
            final entry = _entries[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          entry['date'] as String,
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                          ),
                        ),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 3,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.orange.withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                'DÉMO',
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.orange[700],
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${entry['kcal']} kcal',
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                                color: SportEnergyColors.lime,
                                fontSize: 14,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    ...(entry['dishes'] as List<String>).map(
                      (dish) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Row(
                          children: [
                            const Icon(
                              Icons.restaurant,
                              size: 14,
                              color: SportEnergyColors.textSecondary,
                            ),
                            const SizedBox(width: 6),
                            Text(dish, style: const TextStyle(fontSize: 13)),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}