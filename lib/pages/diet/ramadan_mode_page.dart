import 'package:material_ui/material_ui.dart';
import '../../routes/app_routes.dart';
import '../../theme/sport_energy_colors.dart';

class RamadanModePage extends StatelessWidget {
  const RamadanModePage({super.key});

  static const Color _primary = SportEnergyColors.lime;
  static const Color _accent = Color(0xFFFF9800);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _primary,
        title: const Text(
          'Mode Ramadan',
          style: TextStyle(color: SportEnergyColors.textPrimary),
        ),
        iconTheme: const IconThemeData(color: SportEnergyColors.textPrimary),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Header banner ──────────────────────────────────────
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: _primary,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  const Icon(Icons.nightlight_round,
                      color: Colors.white, size: 40),
                  const SizedBox(width: 16),
                  const Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Mode Ramadan',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                            color: SportEnergyColors.textPrimary,
                          ),
                        ),
                        SizedBox(height: 6),
                        Text(
                          'Entrainement et nutrition adaptes au jeune',
                          style: TextStyle(
                            fontSize: 14,
                            color: SportEnergyColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Horaires section ───────────────────────────────────
            Card(
              elevation: 3,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          width: 4,
                          height: 20,
                          decoration: BoxDecoration(
                            color: _accent,
                            borderRadius: BorderRadius.circular(2),
                          ),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'Horaires',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _buildTimeRow(
                      Icons.wb_twilight,
                      'Suhoor (Sahour)',
                      '04h30',
                      'Repas avant l\'aube',
                    ),
                    const SizedBox(height: 10),
                    _buildTimeRow(
                      Icons.wb_sunny,
                      'Iftar',
                      '19h15',
                      'Rupture du jeune',
                    ),
                    const SizedBox(height: 14),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFF9C4),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(Icons.info_outline,
                              color: Color(0xFFF9A825), size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Horaires indicatifs — adaptez selon votre lieu et l\'annee en cours',
                              style: const TextStyle(
                                fontSize: 12,
                                color: Color(0xFF5D4037),
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFFEE58),
                              borderRadius: BorderRadius.circular(4),
                            ),
                            child: const Text(
                              'DEMO',
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: Color(0xFF5D4037),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),

            // ── Training recommendations ───────────────────────────
            const Text(
              'Recommandations d\'entrainement',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            _buildTrainingCard(
              icon: Icons.directions_run,
              title: 'Entrainement leger',
              timing: 'Avant l\'Iftar (60-90 min avant)',
              details: 'Cardio leger, marche, etirements.',
              color: const Color(0xFF42A5F5),
            ),
            const SizedBox(height: 10),
            _buildTrainingCard(
              icon: Icons.fitness_center,
              title: 'Seance principale',
              timing: 'Apres l\'Iftar (2h apres le repas)',
              details: 'Musculation, HIIT modere.',
              color: _primary,
            ),
            const SizedBox(height: 10),
            _buildTrainingCard(
              icon: Icons.wb_sunny_outlined,
              title: 'Nuit tardive',
              timing: 'Avant le Suhoor',
              details: 'Seances legeres si emploi du temps le permet.',
              color: const Color(0xFF8D6E63),
            ),
            const SizedBox(height: 20),

            // ── Nutrition advice ───────────────────────────────────
            const Text(
              'Conseils nutritionnels',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildNutritionCard(
                    emoji: '🌙',
                    title: 'Suhoor',
                    advice:
                        'Favoriser proteines + glucides complexes (oeufs, flocons d\'avoine, legumineuses). Bien s\'hydrater.',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildNutritionCard(
                    emoji: '🌅',
                    title: 'Iftar',
                    advice:
                        'Commencer par dattes + eau, eviter de trop manger, preferer soupe legere + plat equilibre.',
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _buildNutritionCard(
                    emoji: '💧',
                    title: 'Hydratation',
                    advice: 'Objectif 2.5L d\'eau entre Iftar et Suhoor.',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 28),

            // ── Bottom button ──────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: () => Navigator.pushNamed(
                    context, AppRoutes.caloriesCalculator),
                icon: const Icon(Icons.calculate),
                label: const Text('Calculer mes calories Ramadan'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primary,
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  Widget _buildTimeRow(
      IconData icon, String label, String time, String subtitle) {
    return Row(
      children: [
        Icon(icon, color: _accent, size: 22),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 14)),
              Text(subtitle,
                  style: const TextStyle(
                      fontSize: 12, color: SportEnergyColors.textSecondary)),
            ],
          ),
        ),
        Container(
          padding:
              const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: _accent.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            time,
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: _accent,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildTrainingCard({
    required IconData icon,
    required String title,
    required String timing,
    required String details,
    required Color color,
  }) {
    return Card(
      elevation: 2,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, color: color, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 15)),
                  const SizedBox(height: 2),
                  Text(timing,
                      style: TextStyle(
                          fontSize: 12,
                          color: color,
                          fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(details,
                      style: const TextStyle(
                          fontSize: 12, color: SportEnergyColors.textSecondary)),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNutritionCard({
    required String emoji,
    required String title,
    required String advice,
  }) {
    return Card(
      elevation: 2,
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(emoji, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 6),
            Text(title,
                style: const TextStyle(
                    fontWeight: FontWeight.bold, fontSize: 13)),
            const SizedBox(height: 4),
            Text(advice,
                style:
                    const TextStyle(fontSize: 11, color: SportEnergyColors.textSecondary)),
          ],
        ),
      ),
    );
  }
}