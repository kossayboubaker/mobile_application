import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../theme/sport_energy_tokens.dart';
import '../../widgets/common/sport_anatomy_3d_canvas.dart';
import '../../widgets/common/sport_energy_ui.dart';

/// Page interactive de carte musculaire 3D.
/// Permet de pivoter à 360°, basculer Face/Dos et toucher directement un muscle en 3D.
class MuscleMapPage extends StatefulWidget {
  const MuscleMapPage({super.key});

  @override
  State<MuscleMapPage> createState() => _MuscleMapPageState();
}

class _MuscleMapPageState extends State<MuscleMapPage> {
  String? _selectedMuscle;
  final GlobalKey<SportAnatomy3DCanvasState> _canvasKey = GlobalKey();

  static const Map<String, List<String>> _muscleExercises = {
    'Pectoraux': ['Pompes', 'Développé couché', 'Écarté poulie', 'Dips'],
    'Dorsaux': ['Tractions', 'Rowing barre', 'Tirage vertical', 'Rowing haltères'],
    'Épaules': ['Développé militaire', 'Élévations latérales', 'Face pull', 'Arnold press'],
    'Biceps': ['Curl barre', 'Curl haltères', 'Curl marteau', 'Curl câble'],
    'Triceps': ['Dips', 'Pushdown câble', 'Extension nuque', 'Kickback'],
    'Abdominaux': ['Gainage', 'Crunch', 'Russian twist', 'Leg raises', 'Mountain climbers'],
    'Quadriceps': ['Squat', 'Presse à cuisses', 'Fente', 'Leg extension'],
    'Ischio-jambiers': ['Soulevé de terre', 'Leg curl', 'Fentes arrière', 'Good morning'],
    'Mollets': ['Mollets debout', 'Mollets assis', 'Sauts à la corde'],
    'Fessiers': ['Hip thrust', 'Squat sumo', 'Kick-back', 'Pont fessier'],
  };

  @override
  Widget build(BuildContext context) {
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
              'Faites pivoter le modèle 3D et touchez directement un groupe musculaire ou utilisez la liste ci-dessous.',
              style: SportEnergyTextStyles.bodyMuted,
            ),
            const SizedBox(height: SportEnergySpacing.md),
            SportAnatomy3DCanvas(
              key: _canvasKey,
              selectedMuscle: _selectedMuscle,
              height: 360,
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
              itemCount: _muscleExercises.length,
              itemBuilder: (context, index) {
                final muscle = _muscleExercises.keys.elementAt(index);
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
            if (_selectedMuscle != null) ...[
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
                        Text(
                          'Exercices — $_selectedMuscle',
                          style: SportEnergyTextStyles.cardTitle.copyWith(
                            color: SportEnergyColors.lime,
                          ),
                        ),
                        StatusBadge(
                          label: '${(_muscleExercises[_selectedMuscle] ?? []).length}',
                          color: SportEnergyColors.lime,
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    ...(_muscleExercises[_selectedMuscle] ?? []).map(
                      (ex) => Padding(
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
                              child: Text(ex, style: SportEnergyTextStyles.body),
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
