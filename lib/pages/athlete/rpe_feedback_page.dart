import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../services/database_helper.dart';
import '../../theme/sport_energy_colors.dart';

class RpeFeedbackPage extends StatefulWidget {
  final String? workoutName;
  const RpeFeedbackPage({super.key, this.workoutName});

  @override
  State<RpeFeedbackPage> createState() => _RpeFeedbackPageState();
}

class _RpeFeedbackPageState extends State<RpeFeedbackPage> {
  double _rpe = 5;
  String? _sleepQuality;
  String? _generalFeeling;
  bool _submitted = false;

  String get _rpeLabel {
    if (_rpe <= 2) return 'Très facile — augmenter l\'intensité';
    if (_rpe <= 4) return 'Facile — légère progression possible';
    if (_rpe <= 6) return 'Modéré — bonne intensité';
    if (_rpe <= 8) return 'Difficile — maintenir ce niveau';
    return 'Très difficile — réduire l\'intensité ou récupérer';
  }

  String get _recommendation {
    if (_rpe >= 8 && _sleepQuality == 'mauvais') {
      return '⚠️ Récupération prioritaire. Séance légère ou repos recommandé.';
    }
    if (_rpe >= 8 && _sleepQuality != 'mauvais') {
      return 'Bonne séance ! Maintenir l\'intensité.';
    }
    if (_rpe <= 4) {
      return 'Vous pouvez augmenter la charge de 5-10 % à la prochaine séance.';
    }
    return 'Progression régulière. Continuez ainsi !';
  }

  bool get _canSubmit => _sleepQuality != null && _generalFeeling != null;

  Future<void> _submit() async {
    final userId =
        Provider.of<AuthProvider>(context, listen: false).user?.idUtilisateur;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Utilisateur non connecté')),
      );
      return;
    }

    try {
      await DatabaseHelper().insertRpeSession(
        userId: userId,
        rpe: _rpe.round(),
        sleep: _sleepQuality,
        feeling: _generalFeeling,
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Erreur d\'enregistrement, réessayez')),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _submitted = true);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Évaluation enregistrée')),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Évaluation de la séance'),
            if (widget.workoutName != null)
              Text(
                widget.workoutName!,
                style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w400),
              ),
          ],
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // RPE Slider
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Effort perçu (RPE)',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    const Text(
                      'Comment avez-vous ressenti cette séance ?',
                      style: TextStyle(fontSize: 13, color: SportEnergyColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('1', style: TextStyle(color: SportEnergyColors.textSecondary)),
                        Text(
                          '${_rpe.round()}',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: SportEnergyColors.lime,
                          ),
                        ),
                        const Text('10', style: TextStyle(color: SportEnergyColors.textSecondary)),
                      ],
                    ),
                    Slider(
                      value: _rpe,
                      min: 1,
                      max: 10,
                      divisions: 9,
                      activeColor: SportEnergyColors.lime,
                      onChanged: _submitted
                          ? null
                          : (v) => setState(() => _rpe = v),
                    ),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: SportEnergyColors.lime.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        _rpeLabel,
                        style: const TextStyle(
                          fontSize: 13,
                          color: SportEnergyColors.lime,
                          fontWeight: FontWeight.w500,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Sleep quality
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Qualité du sommeil',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _SleepButton(
                            label: 'Mauvais 😴',
                            value: 'mauvais',
                            selected: _sleepQuality == 'mauvais',
                            enabled: !_submitted,
                            onTap: () => setState(() => _sleepQuality = 'mauvais'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SleepButton(
                            label: 'Correct 😊',
                            value: 'correct',
                            selected: _sleepQuality == 'correct',
                            enabled: !_submitted,
                            onTap: () => setState(() => _sleepQuality = 'correct'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _SleepButton(
                            label: 'Excellent 🌟',
                            value: 'excellent',
                            selected: _sleepQuality == 'excellent',
                            enabled: !_submitted,
                            onTap: () => setState(() => _sleepQuality = 'excellent'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // General feeling
            Card(
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Ressenti général',
                      style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _FeelingButton(
                            label: 'Fatigué 😓',
                            value: 'fatigue',
                            selected: _generalFeeling == 'fatigue',
                            enabled: !_submitted,
                            onTap: () => setState(() => _generalFeeling = 'fatigue'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _FeelingButton(
                            label: 'Normal 💪',
                            value: 'normal',
                            selected: _generalFeeling == 'normal',
                            enabled: !_submitted,
                            onTap: () => setState(() => _generalFeeling = 'normal'),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: _FeelingButton(
                            label: 'En forme 🚀',
                            value: 'enforme',
                            selected: _generalFeeling == 'enforme',
                            enabled: !_submitted,
                            onTap: () => setState(() => _generalFeeling = 'enforme'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 20),

            if (!_submitted)
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _canSubmit ? _submit : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SportEnergyColors.lime,
                    foregroundColor: SportEnergyColors.onLime,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Soumettre', style: TextStyle(fontSize: 16)),
                ),
              ),

            if (_submitted) ...[
              // Recommendation card
              Card(
                color: const Color(0xFFFFF8E1),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Recommandation',
                        style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        _recommendation,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.pushNamedAndRemoveUntil(
                    context,
                    '/home',
                    (r) => false,
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: SportEnergyColors.lime,
                    foregroundColor: SportEnergyColors.onLime,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: const Text('Retour au dashboard', style: TextStyle(fontSize: 16)),
                ),
              ),
            ],

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class _SleepButton extends StatelessWidget {
  final String label;
  final String value;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _SleepButton({
    required this.label,
    required this.value,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: enabled ? onTap : null,
      style: ElevatedButton.styleFrom(
        backgroundColor: selected ? SportEnergyColors.lime : SportEnergyColors.surfaceElevated,
        foregroundColor: selected ? SportEnergyColors.onLime : SportEnergyColors.textPrimary,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(label, style: const TextStyle(fontSize: 11), textAlign: TextAlign.center),
    );
  }
}

class _FeelingButton extends StatelessWidget {
  final String label;
  final String value;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  const _FeelingButton({
    required this.label,
    required this.value,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: enabled ? onTap : null,
      style: ElevatedButton.styleFrom(
        backgroundColor: selected ? SportEnergyColors.lime : SportEnergyColors.surfaceElevated,
        foregroundColor: selected ? SportEnergyColors.onLime : SportEnergyColors.textPrimary,
        elevation: 0,
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      ),
      child: Text(label, style: const TextStyle(fontSize: 11), textAlign: TextAlign.center),
    );
  }
}