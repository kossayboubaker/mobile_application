import 'package:material_ui/material_ui.dart';
import '../../theme/sport_energy_colors.dart';
import '../../theme/sport_energy_text_styles.dart';
import '../../widgets/common/model_3d_viewer.dart';
import '../../widgets/common/sport_energy_ui.dart';

/// Page prototype de la carte musculaire 3D.
/// En attente d'un fichier .glb anatomique multi-meshes sous licence libre pour
/// le raycasting individuel (interactive_3d / Three.js WebView).
class MuscleMapPage extends StatefulWidget {
  const MuscleMapPage({super.key});

  @override
  State<MuscleMapPage> createState() => _MuscleMapPageState();
}

class _MuscleMapPageState extends State<MuscleMapPage> {
  String? _selectedMuscle;
  int _viewerKeySeed = 0;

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

  static const Map<String, String> _muscleEmojis = {
    'Pectoraux': '💪',
    'Dorsaux': '🏋️',
    'Épaules': '🤸',
    'Biceps': '💪',
    'Triceps': '💪',
    'Abdominaux': '🏃',
    'Quadriceps': '🦵',
    'Ischio-jambiers': '🦵',
    'Mollets': '🦵',
    'Fessiers': '🔥',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SportEnergyColors.background,
      appBar: AppBar(
        title: const Text('Anatomie 3D'),
        actions: [
          IconButton(
            icon: const Icon(Icons.center_focus_strong_outlined, color: SportEnergyColors.lime),
            tooltip: 'Réinitialiser la caméra',
            onPressed: () => setState(() => _viewerKeySeed++),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Sélectionnez un groupe musculaire pour afficher les exercices associés.',
              style: SportEnergyTextStyles.bodyMuted,
            ),
            const SizedBox(height: 12),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: SportEnergyColors.warning.withValues(alpha: 0.12),
                border: Border.all(
                  color: SportEnergyColors.warning.withValues(alpha: 0.4),
                ),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.science_outlined, color: SportEnergyColors.warning, size: 18),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Prototype 3D — Modèle de démonstration en attente d\'un fichier .glb anatomique multi-meshes pour la sélection directe sur maillage.',
                      style: TextStyle(fontSize: 12, color: SportEnergyColors.textPrimary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Model3DViewer(
              key: ValueKey('muscle_viewer_$_viewerKeySeed'),
              modelSrc:
                  'https://modelviewer.dev/shared-assets/models/Astronaut.glb',
              title: 'Modèle de démonstration 3D',
              height: 320,
              autoPlay: true,
            ),
            const SizedBox(height: 8),
            const Text(
              'Glissez pour pivoter • Pincez pour zoomer • Icône haut-droite pour réinitialiser la caméra.',
              style: TextStyle(
                fontSize: 11,
                color: SportEnergyColors.textSecondary,
              ),
            ),
            const SizedBox(height: 20),
            const SectionHeader(title: 'Groupes musculaires'),
            const SizedBox(height: 10),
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
                final emoji = _muscleEmojis[muscle] ?? '💪';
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
                  child: Center(
                    child: Text(
                      '$emoji $muscle',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: isSelected
                            ? SportEnergyColors.lime
                            : SportEnergyColors.textPrimary,
                      ),
                    ),
                  ),
                );
              },
            ),
            if (_selectedMuscle != null) ...[
              const SizedBox(height: 16),
              SportEnergyCard(
                elevated: true,
                borderColor: SportEnergyColors.lime.withValues(alpha: 0.45),
                padding: const EdgeInsets.all(16),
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
