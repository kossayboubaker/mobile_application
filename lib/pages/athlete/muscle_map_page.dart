import 'package:material_ui/material_ui.dart';
import '../../widgets/common/model_3d_viewer.dart';

/// Page prototype de la carte musculaire 3D.
/// CDC §9 : évaluation de model_viewer_plus avant décision de production.
class MuscleMapPage extends StatefulWidget {
  const MuscleMapPage({super.key});

  @override
  State<MuscleMapPage> createState() => _MuscleMapPageState();
}

class _MuscleMapPageState extends State<MuscleMapPage> {
  String? _selectedMuscle;

  static const Map<String, List<String>> _muscleExercises = {
    'Pectoraux': ['Pompes', 'Développé couché', 'Écarté poulie', 'Dips'],
    'Dorsaux': ['Tractions', 'Rowing barre', 'Tirage vertical', 'Rowing haltères'],
    'Épaules': ['Développé militaire', 'Élévations latérales', 'Face pull', 'Arnold press'],
    'Biceps': ['Curl barre', 'Curl haltères', 'Curl marteau', 'Curl câble'],
    'Triceps': ['Dips', 'Pushdown câble', 'Extension nuque', 'Kickback'],
    'Abdominaux': ['Gainage', 'Crunch', 'Russian twist', 'Leg raises', 'Mountain climbers'],
    'Quadriceps': ['Squat', 'Presse à cuisses', 'Fente', 'Leg extension'],
    'Ischio-jambiers': ['Soulevé de terre', 'Leg curl', 'Fentes arrière', 'Bonne nuit'],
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
    'Fessiers': '🍑',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Carte Musculaire 3D 🫀'),
        backgroundColor: const Color(0xFF2E7D32),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Sous-titre
            const Text(
              'Touchez un muscle pour voir les exercices associés',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 12),
            // Bandeau PROTOTYPE
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                border: Border.all(color: Colors.amber.shade300),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Row(
                children: [
                  Icon(Icons.science, color: Colors.amber, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Prototype d\'évaluation — Modèle 3D interactif en développement',
                      style: TextStyle(fontSize: 12, color: Colors.brown),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            // Viewer 3D
            const Model3DViewer(
              modelSrc:
                  'https://modelviewer.dev/shared-assets/models/Astronaut.glb',
              title: 'Modèle de démonstration 3D',
              height: 350,
              autoPlay: true,
            ),
            const SizedBox(height: 8),
            // Note de source
            const Text(
              'Modèle de démonstration. Le modèle anatomique final proviendra d\'une source sous licence libre vérifiée.',
              style: TextStyle(fontSize: 10, color: Colors.grey, fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 20),
            // Titre sélection musculaire
            const Text(
              'Groupes musculaires',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            // Grille de boutons
            GridView.builder(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                childAspectRatio: 2.8,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
              ),
              itemCount: _muscleExercises.length,
              itemBuilder: (context, index) {
                final muscle = _muscleExercises.keys.elementAt(index);
                final emoji = _muscleEmojis[muscle] ?? '💪';
                final isSelected = _selectedMuscle == muscle;
                return GestureDetector(
                  onTap: () => setState(() => _selectedMuscle =
                      isSelected ? null : muscle),
                  child: Container(
                    decoration: BoxDecoration(
                      color: isSelected
                          ? const Color(0xFF2E7D32)
                          : Colors.grey[100],
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(
                        color: isSelected
                            ? const Color(0xFF2E7D32)
                            : Colors.grey[300]!,
                      ),
                    ),
                    child: Center(
                      child: Text(
                        '$emoji $muscle',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: isSelected ? Colors.white : Colors.black87,
                        ),
                      ),
                    ),
                  ),
                );
              },
            ),
            // Résultat exercices
            if (_selectedMuscle != null) ...[
              const SizedBox(height: 16),
              Card(
                elevation: 2,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Exercices — $_selectedMuscle',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 15,
                          color: Color(0xFF2E7D32),
                        ),
                      ),
                      const SizedBox(height: 10),
                      ...(_muscleExercises[_selectedMuscle] ?? []).map(
                        (ex) => Padding(
                          padding: const EdgeInsets.symmetric(vertical: 4),
                          child: Row(
                            children: [
                              const Icon(Icons.fitness_center,
                                  size: 16, color: Color(0xFF2E7D32)),
                              const SizedBox(width: 8),
                              Text(ex, style: const TextStyle(fontSize: 14)),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
            const SizedBox(height: 20),
            // Évaluation développeur CDC §9
            Card(
              color: Colors.grey[50],
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
                side: BorderSide(color: Colors.grey[300]!),
              ),
              child: const Padding(
                padding: EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '🔬 Évaluation technique (CDC §9)',
                      style: TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 13),
                    ),
                    SizedBox(height: 8),
                    Text(
                      '✅ Avantages : GLB natif, rotation/zoom, léger à intégrer, support WebGL',
                      style: TextStyle(fontSize: 12),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '⚠️ Limites : WebView (pas de natif), sélection de zones 3D non triviale, besoin d\'un modèle anatomique sous licence libre',
                      style: TextStyle(fontSize: 12),
                    ),
                    SizedBox(height: 4),
                    Text(
                      '📋 Verdict : adapter en production avec un modèle GLB anatomique libre et une couche de hot-spots pour la sélection musculaire',
                      style: TextStyle(fontSize: 12, color: Colors.brown),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 20),
          ],
        ),
      ),
    );
  }
}
