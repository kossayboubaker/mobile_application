import 'dart:math' as math;
import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';

class RecoveryScorePage extends StatelessWidget {
  const RecoveryScorePage({super.key});

  static const int _score = 72;

  Color get _scoreColor {
    if (_score <= 40) return Colors.red;
    if (_score <= 70) return Colors.orange;
    return Colors.green;
  }

  String get _scoreLabel {
    if (_score <= 40) return 'Récupération insuffisante';
    if (_score <= 70) return 'Récupération partielle';
    return 'Bien récupéré';
  }

  String get _recommendation {
    if (_score < 40) return 'Repos actif, marche légère, étirements';
    if (_score <= 70) return 'Séance modérée, éviter le HIIT';
    return 'Séance complète possible';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Score de récupération'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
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
                'Score estimé — données de démonstration',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: 28),

            // Circular score indicator
            SizedBox(
              width: 200,
              height: 200,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 200,
                    height: 200,
                    child: CustomPaint(
                      painter: _ArcPainter(
                        score: _score,
                        color: _scoreColor,
                      ),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$_score',
                        style: TextStyle(
                          fontSize: 52,
                          fontWeight: FontWeight.bold,
                          color: _scoreColor,
                        ),
                      ),
                      Text(
                        '/ 100',
                        style: TextStyle(
                          fontSize: 16,
                          color: SportEnergyColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            const SizedBox(height: 8),

            Text(
              _scoreLabel,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: _scoreColor,
              ),
            ),

            const SizedBox(height: 28),

            // Sub-score cards
            Row(
              children: [
                Expanded(
                  child: _SubScoreCard(
                    icon: '💤',
                    label: 'Sommeil',
                    value: '7/10',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SubScoreCard(
                    icon: '💪',
                    label: 'Charge récente',
                    value: '3 séances',
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: _SubScoreCard(
                    icon: '😊',
                    label: 'Ressenti',
                    value: 'Neutre',
                  ),
                ),
              ],
            ),

            const SizedBox(height: 20),

            // Recommendation card
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              color: _scoreColor.withValues(alpha: 0.08),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    Icon(Icons.recommend, color: _scoreColor, size: 28),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Recommandation',
                            style: TextStyle(
                              fontWeight: FontWeight.bold,
                              color: _scoreColor,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            _recommendation,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            // Note text
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: SportEnergyColors.surface,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: SportEnergyColors.outline),
              ),
              child: const Text(
                'Score estimé — Pour une mesure précise, connectez un capteur de fréquence cardiaque',
                style: TextStyle(fontSize: 12, color: SportEnergyColors.textSecondary),
                textAlign: TextAlign.center,
              ),
            ),

            const SizedBox(height: 24),

            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: () => Navigator.pushNamed(context, '/athlete/rpe-feedback'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: SportEnergyColors.lime,
                  foregroundColor: SportEnergyColors.onLime,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Mettre à jour mon ressenti', style: TextStyle(fontSize: 16)),
              ),
            ),

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _SubScoreCard extends StatelessWidget {
  final String icon;
  final String label;
  final String value;

  const _SubScoreCard({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 8),
        child: Column(
          children: [
            Text(icon, style: const TextStyle(fontSize: 24)),
            const SizedBox(height: 6),
            Text(
              label,
              style: const TextStyle(fontSize: 11, color: SportEnergyColors.textSecondary),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              value,
              style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _ArcPainter extends CustomPainter {
  final int score;
  final Color color;

  _ArcPainter({required this.score, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 12;
    const strokeWidth = 14.0;

    // Background arc
    final bgPaint = Paint()
      ..color = Colors.grey[200]!
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(center, radius, bgPaint);

    // Foreground arc
    final fgPaint = Paint()
      ..color = color
      ..strokeWidth = strokeWidth
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final sweepAngle = 2 * math.pi * (score / 100);
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweepAngle,
      false,
      fgPaint,
    );
  }

  @override
  bool shouldRepaint(_ArcPainter oldDelegate) =>
      oldDelegate.score != score || oldDelegate.color != color;
}