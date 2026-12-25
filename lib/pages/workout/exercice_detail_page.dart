import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import '../../models/exercise.dart';
import '../../models/media_models.dart';
import '../../providers/auth_provider.dart';
import '../../routes/app_routes.dart';
import '../../services/exercise_data.dart';
import '../../services/media_playback_service.dart';
import '../../services/mongo_api_service.dart';
import '../../services/pose_analysis.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/sport_energy_ui.dart';
import '../../widgets/common/sport_image.dart';
import '../../widgets/common/video_player_widget.dart';
import '../../widgets/media/cloud_video_player.dart';
import 'pose_analysis_page.dart';

class ExerciceDetailPage extends StatelessWidget {
  final String exerciceId;
  final Exercise? initialExercise;

  const ExerciceDetailPage({
    super.key,
    required this.exerciceId,
    this.initialExercise,
  });

  @override
  Widget build(BuildContext context) {
    final exercise = initialExercise ??
        ExerciseDataService.getExercises().firstWhere(
          (e) => e.id == exerciceId,
          orElse: () => Exercise(
            id: exerciceId,
            name: 'Exercice inconnu',
            category: '',
            description: '',
            imageUrl: '',
            videoUrl: '',
            difficulty: '',
            duration: 0,
            repetitions: 0,
            sets: 0,
            instructions: [],
          ),
        );

    final poseType = PoseExerciseSupport.forExercise(exercise);
    final poseSpec = poseType == null ? null : PoseExerciseSpec.forType(poseType);
    final credits = [
      if ((exercise.metadataSource ?? '').trim().isNotEmpty)
        'Source : ${exercise.metadataSource!.trim()}',
      if ((exercise.metadataAuthor ?? '').trim().isNotEmpty)
        'Auteur : ${exercise.metadataAuthor!.trim()}',
      if ((exercise.metadataLicense ?? '').trim().isNotEmpty)
        'Licence : ${exercise.metadataLicense!.trim()}',
    ].join(' • ');

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: Text(exercise.name),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                children: [
                  const Positioned.fill(
                    child: ColoredBox(color: Color(0xFFE9EEE6)),
                  ),
                  if (exercise.imageUrl.trim().startsWith('http'))
                    SportImage(
                      imageUrl: exercise.imageUrl,
                      height: 190,
                      width: double.infinity,
                      iconSize: 56,
                    )
                  else
                    Image.asset(
                      'assets/images/posters/poster_strength.jpg',
                      height: 190,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => SportImage(
                        imageUrl: exercise.imageUrl,
                        height: 190,
                        width: double.infinity,
                        iconSize: 56,
                      ),
                    ),
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            Colors.transparent,
                            SportEnergyColors.background.withValues(alpha: 0.72),
                          ],
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            SportEnergyCard(
              elevated: true,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (exercise.category.isNotEmpty) ...[
                    StatusBadge(
                      label: exercise.category,
                      icon: Icons.category_outlined,
                      color: SportEnergyColors.lime,
                    ),
                    const SizedBox(height: 10),
                  ],
                  if (exercise.description.isNotEmpty) ...[
                    Text(exercise.description, style: SportEnergyTextStyles.body),
                    const SizedBox(height: 16),
                  ],
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      StatusBadge(
                        icon: Icons.signal_cellular_alt,
                        label: exercise.difficulty.isNotEmpty ? exercise.difficulty : 'N/A',
                        color: SportEnergyColors.difficultyColor(exercise.difficulty),
                      ),
                      if (exercise.duration > 0)
                        StatusBadge(
                          icon: Icons.timer_outlined,
                          label: '${exercise.duration} s',
                          color: SportEnergyColors.lime,
                        ),
                      if (exercise.repetitions > 0)
                        StatusBadge(
                          icon: Icons.repeat,
                          label: '${exercise.repetitions} rép',
                          color: SportEnergyColors.info,
                        ),
                      if (exercise.sets > 0)
                        StatusBadge(
                          icon: Icons.fitness_center,
                          label: '${exercise.sets} séries',
                          color: SportEnergyColors.warning,
                        ),
                    ],
                  ),
                  if (credits.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Text(
                      credits,
                      style: SportEnergyTextStyles.caption,
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (exercise.muscleGroups.isNotEmpty || exercise.equipment.isNotEmpty) ...[
              const SectionHeader(title: 'Muscles sollicités'),
              const SizedBox(height: 10),
              SportEnergyCard(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final muscle in exercise.muscleGroups)
                      StatusBadge(
                        label: muscle,
                        icon: Icons.accessibility_new,
                        color: SportEnergyColors.lime,
                      ),
                    if (exercise.equipment.isNotEmpty)
                      StatusBadge(
                        label: exercise.equipment,
                        icon: Icons.construction,
                        color: SportEnergyColors.info,
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],
            _ExerciseVideoSection(exercise: exercise),
            const SizedBox(height: 20),
            const SectionHeader(title: 'Instructions'),
            const SizedBox(height: 10),
            SportEnergyCard(
              padding: const EdgeInsets.all(16),
              child: exercise.instructions.isEmpty
                  ? const Text(
                      'Aucune instruction enregistrée.',
                      style: SportEnergyTextStyles.bodyMuted,
                    )
                  : Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        for (var i = 0; i < exercise.instructions.length; i++)
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                CircleAvatar(
                                  radius: 12,
                                  backgroundColor: SportEnergyColors.lime.withValues(alpha: 0.16),
                                  child: Text(
                                    '${i + 1}',
                                    style: const TextStyle(
                                      fontSize: 11,
                                      fontWeight: FontWeight.bold,
                                      color: SportEnergyColors.lime,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text(
                                    exercise.instructions[i],
                                    style: SportEnergyTextStyles.body,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ),
            ),
            if (poseSpec != null && poseSpec.errorLabels.isNotEmpty) ...[
              const SizedBox(height: 20),
              const SectionHeader(title: 'Erreurs fréquentes'),
              const SizedBox(height: 10),
              SportEnergyCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final error in poseSpec.errorLabels.values)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 5),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Icon(
                              Icons.warning_amber_rounded,
                              size: 18,
                              color: SportEnergyColors.warning,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                error,
                                style: SportEnergyTextStyles.body,
                              ),
                            ),
                          ],
                        ),
                      ),
                    const SizedBox(height: 6),
                    const Text(
                      'Détectées pendant l’analyse caméra lorsque les repères '
                      'articulaires sont visibles.',
                      style: SportEnergyTextStyles.caption,
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 24),
            _AthleteActions(exercise: exercise),
          ],
        ),
      ),
    );
  }
}

class _AthleteActions extends StatelessWidget {
  final Exercise exercise;

  const _AthleteActions({required this.exercise});

  @override
  Widget build(BuildContext context) {
    final user = Provider.of<AuthProvider>(context, listen: false).user;
    final isAthlete =
        user?.role.toLowerCase().contains('athlete') ?? false;
    if (!isAthlete) return const SizedBox.shrink();
    final poseType = PoseExerciseSupport.forExercise(exercise);
    return Column(
      children: [
        if (poseType != null) ...[
          GradientActionButton(
            label: 'Analyser avec la caméra (IA)',
            icon: Icons.videocam_outlined,
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => PoseAnalysisPage(
                  exercise: exercise,
                  exerciseType: poseType,
                  userId: user!.idUtilisateur,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
        ],
        GradientActionButton(
          label: 'Ajouter à ma séance',
          icon: Icons.add,
          onPressed: () => Navigator.pushNamed(context, AppRoutes.workouts),
        ),
      ],
    );
  }
}

/// Combine la vidéo locale existante et la vidéo cloud approuvée.
/// En l'absence de média cloud autorisé, le comportement local est inchangé.
class _ExerciseVideoSection extends StatefulWidget {
  final Exercise exercise;

  const _ExerciseVideoSection({required this.exercise});

  @override
  State<_ExerciseVideoSection> createState() => _ExerciseVideoSectionState();
}

class _ExerciseVideoSectionState extends State<_ExerciseVideoSection> {
  bool _checking = false;
  CloudMediaCatalogItem? _cloudItem;

  @override
  void initState() {
    super.initState();
    _loadCloud();
  }

  Future<void> _loadCloud() async {
    if (!MongoApiService.hasSession) return;
    if (!mounted) return;
    setState(() => _checking = true);
    try {
      final item =
          await MediaPlaybackService.getDetail(widget.exercise.id);
      if (!mounted) return;
      setState(() {
        _cloudItem = item;
        _checking = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _checking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final exercise = widget.exercise;
    final cloud = _cloudItem;
    if (cloud != null) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Démonstration cloud'),
          const SizedBox(height: 10),
          CloudVideoPlayer(
            exerciseId: cloud.exerciseId,
            mediaId: cloud.mediaId,
            textCues: exercise.instructions,
          ),
          const SizedBox(height: 8),
          Text(
            [
              if (cloud.category.isNotEmpty) cloud.category,
              if (cloud.difficulty.isNotEmpty) cloud.difficulty,
              if (cloud.durationSeconds != null)
                '${cloud.durationSeconds} s',
              if (cloud.resolution != null) cloud.resolution!,
            ].join(' • '),
            style: SportEnergyTextStyles.caption,
          ),
        ],
      );
    }
    if (exercise.videoUrl.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionHeader(title: 'Démonstration'),
          const SizedBox(height: 10),
          VideoPlayerWidget(
            videoUrl: exercise.videoUrl,
            textCues: exercise.instructions,
          ),
        ],
      );
    }
    if (_checking) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 40),
        decoration: BoxDecoration(
          color: SportEnergyColors.surface,
          borderRadius: BorderRadius.circular(18),
        ),
        child: const Center(
          child: SizedBox(
            width: 26,
            height: 26,
            child: CircularProgressIndicator(
              strokeWidth: 2.5,
              color: SportEnergyColors.lime,
            ),
          ),
        ),
      );
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 28),
      decoration: BoxDecoration(
        color: SportEnergyColors.surface,
        borderRadius: BorderRadius.circular(18),
      ),
      child: const Column(
        children: [
          Icon(
            Icons.play_circle_outline,
            size: 48,
            color: SportEnergyColors.lime,
          ),
          SizedBox(height: 10),
          Text(
            'Vidéo disponible dans une prochaine mise à jour',
            textAlign: TextAlign.center,
            style: SportEnergyTextStyles.bodyMuted,
          ),
        ],
      ),
    );
  }
}
