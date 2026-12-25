import 'pose_analysis.dart';

class AnatomyGroup {
  final String id;
  final String nameFr;
  final List<String> gltfNodes;
  final String colorHex;
  final String explanation;

  const AnatomyGroup({
    required this.id,
    required this.nameFr,
    required this.gltfNodes,
    required this.colorHex,
    required this.explanation,
  });
}

class CvAnatomyData {
  static const String modelAsset = 'assets/models/anatomy_body.glb';
  static const String disclaimer =
      'Modèle anatomique simplifié à visée pédagogique : il ne représente pas une '
      'anatomie médicale exacte et ne remplace pas un avis professionnel de santé.';

  static const Map<String, String> roleColors = {
    'primary': '#B7FF35',
    'secondary': '#38BDF8',
    'stabilizer': '#A78BFA',
    'inactive': '#2C3830',
    'base': '#4B5A50',
  };

  static const Map<String, String> roleLabels = {
    'primary': 'Muscle principal',
    'secondary': 'Muscle secondaire',
    'stabilizer': 'Stabilisateur',
    'inactive': 'Peu sollicité',
  };

  static const List<AnatomyGroup> groups = [
    AnatomyGroup(
      id: 'chest',
      nameFr: 'Pectoraux',
      gltfNodes: ['pectoralis_major_left', 'pectoralis_major_right'],
      colorHex: '#B8FF36',
      explanation:
          'Pectoraux : poussée horizontale du bras (pompes, développé couché).',
    ),
    AnatomyGroup(
      id: 'back',
      nameFr: 'Dos',
      gltfNodes: [
        'latissimus_dorsi_left',
        'latissimus_dorsi_right',
        'trapezius_left',
        'trapezius_right',
        'erector_spinae_left',
        'erector_spinae_right',
      ],
      colorHex: '#DB8C73',
      explanation:
          'Dos : tiens le tronc droit et participe à la traction et à l’extension de la hanche.',
    ),
    AnatomyGroup(
      id: 'shoulders',
      nameFr: 'Épaules',
      gltfNodes: ['deltoid_left', 'deltoid_right'],
      colorHex: '#FABF40',
      explanation:
          'Épaules : élèvent le bras et stabilisent l’articulation de l’épaule.',
    ),
    AnatomyGroup(
      id: 'biceps',
      nameFr: 'Biceps',
      gltfNodes: ['biceps_brachii_left', 'biceps_brachii_right'],
      colorHex: '#73D4FA',
      explanation:
          'Biceps : fléchissent le coude et participent à la supination de l’avant-bras.',
    ),
    AnatomyGroup(
      id: 'triceps',
      nameFr: 'Triceps',
      gltfNodes: ['triceps_brachii_left', 'triceps_brachii_right'],
      colorHex: '#70A8FA',
      explanation:
          'Triceps : étendent le coude (poussée) et participent aux exercices au-dessus de la tête.',
    ),
    AnatomyGroup(
      id: 'abs',
      nameFr: 'Abdominaux',
      gltfNodes: ['rectus_abdominis', 'obliques_left', 'obliques_right'],
      colorHex: '#FAEB59',
      explanation:
          'Abdominaux : gainent le tronc et limitent la cambrure pendant les efforts.',
    ),
    AnatomyGroup(
      id: 'quadriceps',
      nameFr: 'Quadriceps',
      gltfNodes: ['quadriceps_left', 'quadriceps_right'],
      colorHex: '#8CE68C',
      explanation:
          'Quadriceps : étendent le genou (squat, fente, montée de marche).',
    ),
    AnatomyGroup(
      id: 'hamstrings',
      nameFr: 'Ischio-jambiers',
      gltfNodes: ['hamstrings_left', 'hamstrings_right'],
      colorHex: '#FA8C9E',
      explanation:
          'Ischio-jambiers : fléchissent le genou et étendent la hanche.',
    ),
    AnatomyGroup(
      id: 'glutes',
      nameFr: 'Fessiers',
      gltfNodes: ['gluteus_maximus_left', 'gluteus_maximus_right'],
      colorHex: '#B88CFA',
      explanation: 'Fessiers : étendent la hanche et stabilisent le bassin.',
    ),
    AnatomyGroup(
      id: 'calves',
      nameFr: 'Mollets',
      gltfNodes: [
        'gastrocnemius_left',
        'gastrocnemius_right',
        'soleus_left',
        'soleus_right',
      ],
      colorHex: '#6BDBC7',
      explanation:
          'Mollets : poussent le pied vers le bas et stabilisent la cheville.',
    ),
  ];

  static const Map<String, String> _legacyNames = {
    'Pectoraux': 'chest',
    'Dorsaux': 'back',
    'Épaules': 'shoulders',
    'Biceps': 'biceps',
    'Triceps': 'triceps',
    'Abdominaux': 'abs',
    'Quadriceps': 'quadriceps',
    'Ischio-jambiers': 'hamstrings',
    'Mollets': 'calves',
    'Fessiers': 'glutes',
  };

  static const Map<String, String> _legacyByGroup = {
    'chest': 'Pectoraux',
    'back': 'Dorsaux',
    'shoulders': 'Épaules',
    'biceps': 'Biceps',
    'triceps': 'Triceps',
    'abs': 'Abdominaux',
    'quadriceps': 'Quadriceps',
    'hamstrings': 'Ischio-jambiers',
    'calves': 'Mollets',
    'glutes': 'Fessiers',
  };

  static const Map<String, Map<String, String>> _roles = {
    'squat': {
      'quadriceps': 'primary',
      'glutes': 'primary',
      'hamstrings': 'secondary',
      'back': 'secondary',
      'abs': 'stabilizer',
    },
    'push_up': {
      'chest': 'primary',
      'triceps': 'primary',
      'shoulders': 'secondary',
      'abs': 'secondary',
      'glutes': 'stabilizer',
    },
    'biceps_curl': {
      'biceps': 'primary',
      'shoulders': 'stabilizer',
      'abs': 'stabilizer',
    },
    'shoulder_press': {
      'shoulders': 'primary',
      'triceps': 'primary',
      'back': 'secondary',
      'chest': 'secondary',
      'abs': 'stabilizer',
    },
    'lunge': {
      'quadriceps': 'primary',
      'glutes': 'primary',
      'hamstrings': 'secondary',
      'abs': 'stabilizer',
      'calves': 'stabilizer',
    },
    'plank': {
      'abs': 'primary',
      'shoulders': 'secondary',
      'glutes': 'secondary',
      'back': 'stabilizer',
      'quadriceps': 'stabilizer',
    },
  };

  static AnatomyGroup groupById(String id) => groups.firstWhere(
        (group) => group.id == id,
        orElse: () => groups.first,
      );

  static String groupIdForLegacyName(String name) =>
      _legacyNames[name] ?? 'chest';

  static String legacyNameForGroupId(String id) =>
      _legacyByGroup[id] ?? 'Pectoraux';

  static Map<String, String> rolesFor(String? exerciseId) {
    if (exerciseId == null) return const {};
    return Map.unmodifiable(_roles[exerciseId] ?? const {});
  }

  static List<PoseExerciseSpec> get cvExercises => PoseExerciseSpec.all;
}
