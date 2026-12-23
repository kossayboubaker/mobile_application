import 'dart:async';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../models/workout.dart';
import '../../models/exercise.dart';
import '../../providers/auth_provider.dart';
import '../../services/session_sync_repository.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/sport_energy_ui.dart';
import '../../widgets/common/sport_image.dart';

class ActiveSessionPage extends StatefulWidget {
  final Workout workout;
  const ActiveSessionPage({super.key, required this.workout});

  @override
  State<ActiveSessionPage> createState() => _ActiveSessionPageState();
}

class _ActiveSessionPageState extends State<ActiveSessionPage> {
  late final Stopwatch _stopwatch;
  Timer? _timer;
  int _elapsedSeconds = 0;
  bool _sessionStarted = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _stopwatch = Stopwatch();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _stopwatch.stop();
    super.dispose();
  }

  void _startSession() {
    setState(() => _sessionStarted = true);
    _stopwatch.start();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _elapsedSeconds = _stopwatch.elapsed.inSeconds);
    });
    if (widget.workout.exercises.isNotEmpty) {
      Navigator.pushNamed(
        context,
        '/exercice/detail',
        arguments: widget.workout.exercises.first.id,
      );
    }
  }

  Future<void> _finishSession() async {
    _stopwatch.stop();
    _timer?.cancel();

    final durationMinutes = (_elapsedSeconds / 60).ceil().clamp(1, 999);
    final userId =
        Provider.of<AuthProvider>(context, listen: false).user?.idUtilisateur;
    if (userId == null) return;

    setState(() => _saving = true);

    final session = CompletedSession(
      id: const Uuid().v4(),
      athleteId: userId,
      workoutId: widget.workout.id,
      workoutName: widget.workout.name,
      completedAt: DateTime.now(),
      durationMinutes: durationMinutes,
      estimatedCalories: widget.workout.caloriesBurned,
    );

    await SessionSyncRepository().recordSession(session);

    if (!mounted) return;
    setState(() => _saving = false);

    Navigator.pushReplacementNamed(
      context,
      '/athlete/workout_summary',
      arguments: {
        'durationMinutes': durationMinutes,
        'exerciseCount': widget.workout.exercises.length,
        'estimatedCalories': widget.workout.caloriesBurned,
        'workoutName': widget.workout.name,
      },
    );
  }

  String get _elapsedFormatted {
    final m = _elapsedSeconds ~/ 60;
    final s = _elapsedSeconds % 60;
    return '${m.toString().padLeft(2, '0')}:${s.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: Text(widget.workout.name),
        actions: [
          if (_sessionStarted)
            Padding(
              padding: const EdgeInsets.only(right: 16),
              child: Center(
                child: Text(
                  _elapsedFormatted,
                  style: const TextStyle(
                    color: SportEnergyColors.lime,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            SportEnergyCard(
              elevated: true,
              padding: EdgeInsets.zero,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SportImage(
                    imageUrl: widget.workout.imageUrl,
                    height: 160,
                    width: double.infinity,
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(18),
                    ),
                    iconSize: 48,
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          widget.workout.name,
                          style: SportEnergyTextStyles.headline,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          widget.workout.description,
                          style: SportEnergyTextStyles.bodyMuted,
                        ),
                        const SizedBox(height: 12),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            _InfoChip(
                              icon: Icons.timer,
                              label: '${widget.workout.durationMinutes} min',
                            ),
                            _InfoChip(
                              icon: Icons.whatshot,
                              label: '${widget.workout.caloriesBurned} kcal',
                            ),
                            _InfoChip(
                              icon: Icons.assessment,
                              label: widget.workout.difficulty,
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            Expanded(
                              child: _saving
                                  ? const Center(
                                      child: CircularProgressIndicator(),
                                    )
                                  : _sessionStarted
                                      ? PrimaryActionButton(
                                          label: 'Terminer la séance',
                                          icon: Icons.check_circle_rounded,
                                          onPressed: _finishSession,
                                        )
                                      : PrimaryActionButton(
                                          label: "Commencer l'entraînement",
                                          icon: Icons.play_arrow_rounded,
                                          onPressed:
                                              widget.workout.exercises.isEmpty
                                                  ? null
                                                  : _startSession,
                                        ),
                            ),
                            const SizedBox(width: 10),
                            SecondaryActionButton(
                              label: 'Partager',
                              icon: Icons.share_outlined,
                              onPressed: () {
                                final summary =
                                    '${widget.workout.name} - ${widget.workout.durationMinutes}min - ${widget.workout.caloriesBurned}kcal';
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(content: Text('Résumé : $summary')),
                                );
                              },
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 22),

            const SectionHeader(title: 'Séances / Exercices'),
            const SizedBox(height: 12),
            ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              itemCount: widget.workout.exercises.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final Exercise ex = widget.workout.exercises[index];
                return SportEnergyCard(
                  padding: const EdgeInsets.all(12),
                  onTap: () => Navigator.pushNamed(
                    context,
                    '/exercice/detail',
                    arguments: ex.id,
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      SportImage(
                        imageUrl: ex.imageUrl,
                        width: 64,
                        height: 64,
                        borderRadius: BorderRadius.circular(12),
                        iconSize: 26,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(ex.name,
                                style: SportEnergyTextStyles.cardTitle),
                            const SizedBox(height: 4),
                            Text(
                              ex.description,
                              style: SportEnergyTextStyles.bodyMuted,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 8),
                            Wrap(
                              spacing: 6,
                              runSpacing: 6,
                              children: [
                                _SmallInfo(label: '${ex.duration} min'),
                                _SmallInfo(
                                    label: '${ex.sets} x ${ex.repetitions}'),
                                _SmallInfo(label: ex.difficulty),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      IconButton(
                        icon: const Icon(
                          Icons.play_circle_fill,
                          color: SportEnergyColors.lime,
                          size: 32,
                        ),
                        onPressed: () => Navigator.pushNamed(
                          context,
                          '/exercice/detail',
                          arguments: ex.id,
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),

            const SizedBox(height: 24),

            SportEnergyCard(
              padding: const EdgeInsets.all(16),
              child: const Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Conseils', style: SportEnergyTextStyles.cardTitle),
                  SizedBox(height: 8),
                  Text(
                    'Respirez correctement, gardez une posture droite et adaptez les charges à votre niveau.',
                    style: SportEnergyTextStyles.bodyMuted,
                  ),
                ],
              ),
            ),

            const SizedBox(height: 18),

            SecondaryActionButton(
              label: 'Évaluer ma séance',
              icon: Icons.star_outline_rounded,
              fullWidth: true,
              onPressed: () =>
                  Navigator.pushNamed(context, '/athlete/rpe-feedback'),
            ),

            const SizedBox(height: 36),
          ],
        ),
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: SportEnergyColors.surface,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: SportEnergyColors.outline),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 15, color: SportEnergyColors.lime),
          const SizedBox(width: 6),
          Text(
            label,
            style: const TextStyle(
              color: SportEnergyColors.textPrimary,
              fontSize: 12,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _SmallInfo extends StatelessWidget {
  final String label;
  const _SmallInfo({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: SportEnergyColors.surfaceElevated,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: SportEnergyColors.outline),
      ),
      child: Text(
        label,
        style: const TextStyle(
          fontSize: 11,
          color: SportEnergyColors.textSecondary,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
