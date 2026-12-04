import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/database_helper.dart';
import '../../theme/sport_energy_colors.dart';

class PainReportPage extends StatefulWidget {
  const PainReportPage({super.key});

  @override
  State<PainReportPage> createState() => _PainReportPageState();
}

class _PainReportPageState extends State<PainReportPage> {
  static const Color _primary = SportEnergyColors.lime;

  String? _selectedZone;
  double _painLevel = 1;
  String? _selectedType;
  String? _selectedDuration;

  static const List<String> _zones = [
    'Epaule droite',
    'Epaule gauche',
    'Genou droit',
    'Genou gauche',
    'Dos bas',
    'Dos haut',
    'Cheville',
    'Hanche',
    'Coude',
    'Poignet',
    'Cou',
  ];

  static const List<String> _types = [
    'Brulure',
    'Elancement',
    'Douleur sourde',
    'Raideur',
    'Fatigue musculaire',
  ];

  static const List<String> _durations = [
    'moins de 24h',
    '1-3 jours',
    'plus de 3 jours',
  ];

  Color get _painColor {
    if (_painLevel <= 3) return Colors.green;
    if (_painLevel <= 6) return Colors.orange;
    return Colors.red;
  }

  String get _painLabel {
    if (_painLevel <= 3) return 'Legere';
    if (_painLevel <= 6) return 'Moderee';
    return 'Severe';
  }

  List<String> _alternativesFor(String zone) {
    final z = zone.toLowerCase();
    if (z.contains('epaule')) {
      return ['Squat', 'Velo', 'Course', 'Gainage'];
    } else if (z.contains('genou')) {
      return [
        'Natation',
        'Velo',
        'Renforcement haut du corps',
        'Yoga'
      ];
    } else if (z.contains('dos')) {
      return ['Natation', 'Velo', 'Etirements doux'];
    } else if (z.contains('cheville')) {
      return ['Natation', 'Velo', 'Renforcement haut du corps'];
    } else if (z.contains('hanche')) {
      return ['Natation', 'Exercices assis', 'Renforcement core'];
    } else if (z.contains('coude') || z.contains('poignet')) {
      return ['Cardio jambes', 'Squats', 'Course'];
    } else if (z.contains('cou')) {
      return ['Marche legere', 'Etirements doux', 'Velo'];
    }
    return ['Natation', 'Marche legere', 'Etirements'];
  }

  Widget _buildRecommendation() {
    if (_selectedZone == null) return const SizedBox.shrink();

    final level = _painLevel.round();

    if (level >= 7) {
      return _buildRecommendationCard(
        color: Colors.red,
        icon: Icons.warning_amber_rounded,
        message:
            'Douleur severe. Arretez l\'exercice et consultez un medecin ou kinesitherapeute.',
      );
    }

    if (level >= 4 && level <= 6 && _selectedDuration == 'plus de 3 jours') {
      return _buildRecommendationCard(
        color: Colors.orange,
        icon: Icons.medical_services_outlined,
        message:
            'Consultez un professionnel de sante avant de reprendre l\'entrainement.',
      );
    }

    if (level <= 3) {
      final alternatives = _alternativesFor(_selectedZone!);
      return Card(
        color: const Color(0xFFE8F5E9),
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(Icons.check_circle, color: Colors.green),
                  const SizedBox(width: 8),
                  const Text(
                    'Exercices alternatifs recommandes',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: Colors.green,
                      fontSize: 14,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 6,
                children: alternatives
                    .map(
                      (a) => Chip(
                        label: Text(a,
                            style: const TextStyle(fontSize: 12)),
                        backgroundColor:
                            Colors.green.withValues(alpha: 0.1),
                        side: const BorderSide(color: Colors.green),
                      ),
                    )
                    .toList(),
              ),
            ],
          ),
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildRecommendationCard({
    required Color color,
    required IconData icon,
    required String message,
  }) {
    return Card(
      color: color.withValues(alpha: 0.1),
      shape:
          RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, color: color, size: 28),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w600,
                  fontSize: 14,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (_selectedZone == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Veuillez sélectionner une zone douloureuse')),
      );
      return;
    }

    final userId =
        Provider.of<AuthProvider>(context, listen: false).user?.idUtilisateur;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Utilisateur non connecté')),
      );
      return;
    }

    try {
      await DatabaseHelper().insertPainReport(
        userId: userId,
        zone: _selectedZone!,
        intensity: _painLevel.round(),
        type: _selectedType,
        duration: _selectedDuration,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur d\'enregistrement, réessayez')),
      );
      return;
    }

    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Signalement enregistré')),
    );
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: _primary,
        title: const Text(
          'Signalement de douleur',
          style: TextStyle(color: Colors.white),
        ),
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Zone selector ──────────────────────────────────────
            const Text(
              'Zone douloureuse',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _zones
                  .map(
                    (zone) => ChoiceChip(
                      label: Text(zone),
                      selected: _selectedZone == zone,
                      onSelected: (selected) {
                        setState(() {
                          _selectedZone = selected ? zone : null;
                        });
                      },
                      selectedColor:
                          _primary.withValues(alpha: 0.2),
                      checkmarkColor: _primary,
                      labelStyle: TextStyle(
                        color: _selectedZone == zone
                            ? _primary
                            : SportEnergyColors.textPrimary,
                        fontWeight: _selectedZone == zone
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 24),

            // ── Pain level slider ──────────────────────────────────
            Row(
              children: [
                const Text(
                  'Niveau de douleur : ',
                  style: TextStyle(
                      fontSize: 16, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${_painLevel.round()} — $_painLabel',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: _painColor,
                  ),
                ),
              ],
            ),
            Slider(
              value: _painLevel,
              min: 1,
              max: 10,
              divisions: 9,
              activeColor: _painColor,
              label: '${_painLevel.round()}',
              onChanged: (val) => setState(() => _painLevel = val),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('1',
                    style: TextStyle(color: Colors.grey[600])),
                Text('10',
                    style: TextStyle(color: Colors.grey[600])),
              ],
            ),
            const SizedBox(height: 24),

            // ── Pain type ──────────────────────────────────────────
            const Text(
              'Type de douleur',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _types
                  .map(
                    (type) => ChoiceChip(
                      label: Text(type),
                      selected: _selectedType == type,
                      onSelected: (selected) {
                        setState(() {
                          _selectedType = selected ? type : null;
                        });
                      },
                      selectedColor:
                          _primary.withValues(alpha: 0.2),
                      checkmarkColor: _primary,
                      labelStyle: TextStyle(
                        color: _selectedType == type
                            ? _primary
                            : SportEnergyColors.textPrimary,
                        fontWeight: _selectedType == type
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 24),

            // ── Duration ──────────────────────────────────────────
            const Text(
              'Duree de la douleur',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: _durations
                  .map(
                    (dur) => ChoiceChip(
                      label: Text(dur),
                      selected: _selectedDuration == dur,
                      onSelected: (selected) {
                        setState(() {
                          _selectedDuration = selected ? dur : null;
                        });
                      },
                      selectedColor:
                          _primary.withValues(alpha: 0.2),
                      checkmarkColor: _primary,
                      labelStyle: TextStyle(
                        color: _selectedDuration == dur
                            ? _primary
                            : SportEnergyColors.textPrimary,
                        fontWeight: _selectedDuration == dur
                            ? FontWeight.bold
                            : FontWeight.normal,
                      ),
                    ),
                  )
                  .toList(),
            ),
            const SizedBox(height: 24),

            // ── Recommendation card ────────────────────────────────
            if (_selectedZone != null) ...[
              const Text(
                'Recommandation',
                style: TextStyle(
                    fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              _buildRecommendation(),
              const SizedBox(height: 16),
            ],

            const SizedBox(height: 8),

            // ── Submit ─────────────────────────────────────────────
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: SportEnergyColors.lime,
                  foregroundColor: SportEnergyColors.onLime,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text('Envoyer le signalement',
                    style: TextStyle(fontSize: 16)),
              ),
            ),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
