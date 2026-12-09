import 'package:material_ui/material_ui.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../../models/exercise.dart';
import '../../services/exercise_data.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';
import '../../widgets/common/sport_anatomy_3d_canvas.dart';
import '../../widgets/common/sport_energy_ui.dart';
import '../../widgets/common/sport_threejs_viewer.dart';
import '../workout/exercice_detail_page.dart';

/// Page interactive d'anatomie musculaire 3D cinématique (Three.js WebGL + Natifs 60 FPS).
class MuscleMapPage extends StatefulWidget {
  const MuscleMapPage({super.key});

  @override
  State<MuscleMapPage> createState() => _MuscleMapPageState();
}

class _MuscleMapPageState extends State<MuscleMapPage> {
  String? _selectedMuscle;
  bool _useThreeJs = WebViewPlatform.instance != null;
  final GlobalKey<SportAnatomy3DCanvasState> _canvasKey = GlobalKey();
  late final List<Exercise> _catalogExercises;

  static const Map<String, _MuscleInfo> _muscleMetadata = {
    'Pectoraux': _MuscleInfo(
      zone: 'Antérieure · Haut du corps',
      secondary: ['Deltoïdes antérieurs', 'Triceps'],
      fallbackExercises: ['Pompes', 'Développé couché', 'Écarté poulie', 'Dips'],
    ),
    'Dorsaux': _MuscleInfo(
      zone: 'Postérieure · Haut du corps',
      secondary: ['Biceps', 'Trapèzes', 'Deltoïdes postérieurs'],
      fallbackExercises: ['Tractions', 'Rowing barre', 'Tirage vertical'],
    ),
    'Épaules': _MuscleInfo(
      zone: 'Antérieure / Latérale · Haut du corps',
      secondary: ['Trapèzes', 'Triceps', 'Gainage'],
      fallbackExercises: ['Développé militaire', 'Élévations latérales', 'Face pull'],
    ),
    'Biceps': _MuscleInfo(
      zone: 'Antérieure · Bras',
      secondary: ['Avant-bras', 'Brachial antérieur'],
      fallbackExercises: ['Curl barre', 'Curl haltères', 'Curl marteau'],
    ),
    'Triceps': _MuscleInfo(
      zone: 'Postérieure · Bras',
      secondary: ['Pectoraux', 'Épaules'],
      fallbackExercises: ['Dips', 'Pushdown câble', 'Extension nuque'],
    ),
    'Abdominaux': _MuscleInfo(
      zone: 'Antérieure · Tronc',
      secondary: ['Obliques', 'Lombaires', 'Fléchisseurs de hanche'],
      fallbackExercises: ['Gainage', 'Crunch', 'Russian twist', 'Mountain climbers'],
    ),
    'Quadriceps': _MuscleInfo(
      zone: 'Antérieure · Bas du corps',
      secondary: ['Fessiers', 'Ischio-jambiers', 'Mollets'],
      fallbackExercises: ['Squat', 'Presse à cuisses', 'Fente', 'Leg extension'],
    ),
    'Ischio-jambiers': _MuscleInfo(
      zone: 'Postérieure · Bas du corps',
      secondary: ['Fessiers', 'Lombaires', 'Mollets'],
      fallbackExercises: ['Soulevé de terre', 'Leg curl', 'Fentes arrière'],
    ),
    'Mollets': _MuscleInfo(
      zone: 'Postérieure · Bas du corps',
      secondary: ['Soléaire', 'Stabilisateurs de cheville'],
      fallbackExercises: ['Mollets debout', 'Mollets assis', 'Sauts à la corde'],
    ),
    'Fessiers': _MuscleInfo(
      zone: 'Postérieure · Bassin',
      secondary: ['Ischio-jambiers', 'Quadriceps', 'Lombaires'],
      fallbackExercises: ['Hip thrust', 'Squat sumo', 'Pont fessier'],
    ),
  };

  @override
  void initState() {
    super.initState();
    _catalogExercises = ExerciseDataService.getExercises();
  }

  List<Exercise> _matchingCatalogExercises(String muscle) {
    final lower = muscle.toLowerCase();
    return _catalogExercises.where((ex) {
      final inMuscles = ex.muscleGroups.any(
        (m) => m.toLowerCase().contains(lower) || lower.contains(m.toLowerCase()),
      );
      final inCat = ex.category.toLowerCase().contains(lower) ||
          ex.name.toLowerCase().contains(lower);
      return inMuscles || inCat;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final info =
        _selectedMuscle != null ? _muscleMetadata[_selectedMuscle!] : null;
    final catalogMatches = _selectedMuscle != null
        ? _matchingCatalogExercises(_selectedMuscle!)
        : const <Exercise>[];

    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Anatomie 3D Interactive'),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.center_focus_strong_outlined,
              color: SportEnergyColors.lime,
            ),
            tooltip: 'Réinitialiser la caméra',
            onPressed: () {
              setState(() => _selectedMuscle = null);
              _canvasKey.currentState?.resetCamera();
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(SportEnergySpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Pivotez à 360°, zoomez et touchez directement un muscle sur le modèle 3D.',
              style: SportEnergyTextStyles.bodyMuted,
            ),
            const SizedBox(height: SportEnergySpacing.sm),
            if (WebViewPlatform.instance != null) ...[
              Row(
                children: [
                  ChoiceChip(
                    label: const Text('Three.js WebGL 3D'),
                    selected: _useThreeJs,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _useThreeJs = true),
                  ),
                  const SizedBox(width: 8),
                  ChoiceChip(
                    label: const Text('Natifs 3D (60 FPS)'),
                    selected: !_useThreeJs,
                    showCheckmark: false,
                    onSelected: (_) => setState(() => _useThreeJs = false),
                  ),
                ],
              ),
              const SizedBox(height: SportEnergySpacing.sm),
            ],
            if (_useThreeJs)
              SportThreeJsViewer(
                selectedMuscle: _selectedMuscle,
                height: 365,
                onMuscleSelected: (muscle) {
                  setState(() {
                    _selectedMuscle = _selectedMuscle == muscle ? null : muscle;
                  });
                },
              )
            else
              SportAnatomy3DCanvas(
                key: _canvasKey,
                selectedMuscle: _selectedMuscle,
                height: 365,
                enableAmbientParticles: true,
                onMuscleSelected: (muscle) {
                  setState(() {
                    _selectedMuscle = _selectedMuscle == muscle ? null : muscle;
                  });
                },
              ),
            const SizedBox(height: SportEnergySpacing.xl),
            const SectionHeader(title: 'Groupes musculaires'),
            const SizedBox(height: SportEnergySpacing.md),
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 2.8,
                crossAxisSpacing: 10,
                mainAxisSpacing: 10,
              ),
              itemCount: _muscleMetadata.length,
              itemBuilder: (context, index) {
                final muscle = _muscleMetadata.keys.elementAt(index);
                final isSelected = _selectedMuscle == muscle;
                return SportEnergyCard(
                  onTap: () => setState(
                    () => _selectedMuscle = isSelected ? null : muscle,
                  ),
                  elevated: isSelected,
                  borderRadius: 12,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  borderColor: isSelected
                      ? SportEnergyColors.lime
                      : SportEnergyColors.outline,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.accessibility_new_rounded,
                        size: 16,
                        color: isSelected
                            ? SportEnergyColors.lime
                            : SportEnergyColors.emerald,
                      ),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          muscle,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: SportEnergyTextStyles.displayFont,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w700,
                            color: isSelected
                                ? SportEnergyColors.lime
                                : SportEnergyColors.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
            if (_selectedMuscle != null && info != null) ...[
              const SizedBox(height: SportEnergySpacing.lg),
              SportEnergyCard(
                elevated: true,
                borderColor: SportEnergyColors.lime.withValues(alpha: 0.45),
                padding: const EdgeInsets.all(SportEnergySpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _selectedMuscle!,
                                style: SportEnergyTextStyles.headline.copyWith(
                                  color: SportEnergyColors.lime,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                info.zone,
                                style: SportEnergyTextStyles.caption,
                              ),
                            ],
                          ),
                        ),
                        StatusBadge(
                          label: catalogMatches.isNotEmpty
                              ? '${catalogMatches.length} catalogue'
                              : '${info.fallbackExercises.length} ex.',
                          color: SportEnergyColors.lime,
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'Muscles secondaires',
                      style: SportEnergyTextStyles.label,
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: info.secondary
                          .map((m) => StatusBadge(
                                label: m,
                                color: SportEnergyColors.emerald,
                              ))
                          .toList(),
                    ),
                    const SizedBox(height: 14),
                    const Text(
                      'Exercices correspondants',
                      style: SportEnergyTextStyles.label,
                    ),
                    const SizedBox(height: 8),
                    if (catalogMatches.isNotEmpty)
                      ...catalogMatches.map(
                        (ex) => ListTile(
                          dense: true,
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(
                            Icons.fitness_center_rounded,
                            size: 18,
                            color: SportEnergyColors.lime,
                          ),
                          title: Text(ex.name, style: SportEnergyTextStyles.body),
                          subtitle: Text(
                            '${ex.difficulty} • ${ex.sets} séries',
                            style: SportEnergyTextStyles.caption,
                          ),
                          trailing: const Icon(
                            Icons.arrow_forward_ios_rounded,
                            size: 14,
                            color: SportEnergyColors.textSecondary,
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) =>
                                  ExerciceDetailPage(exerciceId: ex.id),
                            ),
                          ),
                        ),
                      )
                    else
                      ...info.fallbackExercises.map(
                        (exName) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 5),
                          child: Row(
                            children: [
                              const Icon(
                                Icons.fitness_center,
                                size: 16,
                                color: SportEnergyColors.lime,
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Text(
                                  exName,
                                  style: SportEnergyTextStyles.body,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}

class _MuscleInfo {
  final String zone;
  final List<String> secondary;
  final List<String> fallbackExercises;

  const _MuscleInfo({
    required this.zone,
    required this.secondary,
    required this.fallbackExercises,
  });
}
