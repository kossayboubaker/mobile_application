"""Spécifications biomécaniques des 6 exercices suivis (heuristiques géométriques).

Aucune donnée de santé n'est inventée ; ces spécifications servent au comptage de
répétitions, à l'amplitude articulaire et à des consignes de correction générales
(non médicales). Les seuils sont des valeurs de départ de coaching à valider
ultérieurement sur un jeu annoté.
"""

LANDMARK_NAMES = (
    "leftShoulder",
    "rightShoulder",
    "leftElbow",
    "rightElbow",
    "leftWrist",
    "rightWrist",
    "leftHip",
    "rightHip",
    "leftKnee",
    "rightKnee",
    "leftAnkle",
    "rightAnkle",
)

MIN_CONFIDENCE = 0.55

DISCLAIMER = (
    "Estimation géométrique à partir des points articulaires visibles : elle ne "
    "constitue ni un diagnostic médical ni une mesure clinique validée."
)

EXERCISES: dict[str, dict] = {
    "squat": {
        "id": "squat",
        "name_fr": "Squat",
        "camera": "Profil ou trois quarts, corps entier visible",
        "description": "Flexion complète des genoux et des hanches puis retour en position debout.",
        "chain": ("Hip", "Knee", "Ankle"),
        "chain_label": "angle du genou",
        "extended_angle": 155.0,
        "movement_start": 148.0,
        "flexed_angle": 100.0,
        "target_amplitude": 75.0,
        "min_amplitude_ratio": 0.7,
        "isometric": False,
        "tempo_min_seconds": 0.8,
        "muscles": {
            "primary": ["quadriceps_femoris", "gluteus_maximus"],
            "secondary": ["hamstrings", "erector_spinae"],
            "stabilizers": ["rectus_abdominis"],
        },
        "tips": [
            "Pousse dans le sol par le milieu du pied et garde les genoux dans l'axe des orteils.",
            "Descends jusqu'à ce que les cuisses soient proches de l'horizontale si la mobilité le permet.",
        ],
        "errors": {
            "amplitude_insuffisante": "Descente trop courte : la flexion du genou reste limitée.",
            "tronc_incline": "Buste trop penché vers l'avant : redresse le tronc et recule les hanches avec contrôle.",
            "tempo_rapide": "Tempo trop rapide : contrôle la descente et marque une courte pause en bas.",
        },
    },
    "push_up": {
        "id": "push_up",
        "name_fr": "Pompes",
        "camera": "Profil, corps entier visible au sol",
        "description": "Flexion des coudes au sol en gardant le corps aligné, puis poussée vers le haut.",
        "chain": ("Shoulder", "Elbow", "Wrist"),
        "chain_label": "angle du coude",
        "extended_angle": 155.0,
        "movement_start": 142.0,
        "flexed_angle": 90.0,
        "target_amplitude": 70.0,
        "min_amplitude_ratio": 0.7,
        "isometric": False,
        "tempo_min_seconds": 0.8,
        "muscles": {
            "primary": ["pectoralis_major", "triceps_brachii"],
            "secondary": ["deltoid", "rectus_abdominis"],
            "stabilizers": ["rectus_abdominis", "gluteus_maximus"],
        },
        "tips": [
            "Mains légèrement plus larges que les épaules, corps aligné des chevilles à la tête.",
            "Descends jusqu'à ce que les coudes atteignent environ 90 degrés.",
        ],
        "errors": {
            "amplitude_insuffisante": "Descente trop courte : plie davantage les coudes.",
            "alignement_hanches": "Alignement du corps rompu (hanches qui tombent ou remontent) : gaine les abdominaux.",
            "tempo_rapide": "Tempo trop rapide : contrôle la descente.",
        },
    },
    "biceps_curl": {
        "id": "biceps_curl",
        "name_fr": "Curl Biceps",
        "camera": "Face ou trois quarts, bras visibles",
        "description": "Flexion des coudes avec charge, puis extension contrôlée vers la position de départ.",
        "chain": ("Shoulder", "Elbow", "Wrist"),
        "chain_label": "angle du coude",
        "extended_angle": 150.0,
        "movement_start": 128.0,
        "flexed_angle": 70.0,
        "target_amplitude": 75.0,
        "min_amplitude_ratio": 0.7,
        "isometric": False,
        "tempo_min_seconds": 0.75,
        "muscles": {
            "primary": ["biceps_brachii"],
            "secondary": ["forearms"],
            "stabilizers": ["deltoid", "rectus_abdominis"],
        },
        "tips": [
            "Garde les coudes fixes près du buste pendant toute la montée.",
            "Contrôle la descente sans laisser tomber la charge.",
        ],
        "errors": {
            "amplitude_insuffisante": "Flexion incomplète : monte la charge jusqu'à contracter le biceps.",
            "bras_oscillant": "Les coudes bougent : garde les bras fixes près du buste.",
            "tempo_rapide": "Tempo trop rapide : ralentis la descente.",
        },
    },
    "shoulder_press": {
        "id": "shoulder_press",
        "name_fr": "Développé épaules",
        "camera": "Face ou trois quarts, bras et épaules visibles",
        "description": "Poussée au-dessus de la tête depuis la position coudes fléchis, puis retour contrôlé.",
        "chain": ("Shoulder", "Elbow", "Wrist"),
        "chain_label": "angle du coude",
        "extended_angle": 158.0,
        "movement_start": 135.0,
        "flexed_angle": 95.0,
        "target_amplitude": 60.0,
        "min_amplitude_ratio": 0.7,
        "isometric": False,
        "tempo_min_seconds": 0.75,
        "muscles": {
            "primary": ["deltoid", "triceps_brachii"],
            "secondary": ["trapezius", "pectoralis_major"],
            "stabilizers": ["rectus_abdominis", "triceps_brachii"],
        },
        "tips": [
            "Pousse la charge au-dessus de la tête en gardant le tronc gainé.",
            "Ne creuse pas le bas du dos pendant la poussée.",
        ],
        "errors": {
            "amplitude_insuffisante": "Extension incomplète des bras au-dessus de la tête.",
            "compensation_lombaire": "Le buste se cambre : gaine les abdominaux et réduis la charge si besoin.",
            "tempo_rapide": "Tempo trop rapide : contrôle la descente.",
        },
    },
    "lunge": {
        "id": "lunge",
        "name_fr": "Fente",
        "camera": "Profil ou trois quarts, jambes visibles",
        "description": "Pas en avant avec flexion du genou avant, puis retour en position debout.",
        "chain": ("Hip", "Knee", "Ankle"),
        "chain_label": "angle du genou avant",
        "extended_angle": 160.0,
        "movement_start": 148.0,
        "flexed_angle": 95.0,
        "target_amplitude": 70.0,
        "min_amplitude_ratio": 0.7,
        "isometric": False,
        "tempo_min_seconds": 0.8,
        "muscles": {
            "primary": ["quadriceps_femoris", "gluteus_maximus"],
            "secondary": ["hamstrings", "adductors"],
            "stabilizers": ["rectus_abdominis", "gastrocnemius"],
        },
        "tips": [
            "Garde le genou avant aligné avec le pied, le buste droit.",
            "Répartis le poids entre le pied avant et l'arrière du pied arrière.",
        ],
        "errors": {
            "amplitude_insuffisante": "Fente trop courte : descends davantage en contrôlant.",
            "tronc_incline": "Buste trop penché : garde le tronc droit.",
            "tempo_rapide": "Tempo trop rapide : contrôle la descente.",
        },
    },
    "plank": {
        "id": "plank",
        "name_fr": "Gainage (Planche)",
        "camera": "Profil, corps entier visible au sol",
        "description": "Maintien isométrique du corps aligné, appui sur les avant-bras ou les mains.",
        "chain": ("Shoulder", "Elbow", "Wrist"),
        "chain_label": "angle du coude",
        "extended_angle": 155.0,
        "movement_start": 140.0,
        "flexed_angle": 95.0,
        "target_amplitude": 0.0,
        "min_amplitude_ratio": 0.0,
        "isometric": True,
        "tempo_min_seconds": 0.0,
        "muscles": {
            "primary": ["rectus_abdominis"],
            "secondary": ["deltoid", "gluteus_maximus"],
            "stabilizers": ["erector_spinae", "quadriceps_femoris"],
        },
        "tips": [
            "Aligne épaules, hanches et chevilles ; pousse le sol avec les avant-bras.",
            "Contracte les fessiers et les abdominaux, respire régulièrement.",
        ],
        "errors": {
            "alignement_hanches": "Hanches trop basses ou trop hautes : réaligne le corps.",
            "epaule_non_alignee": "Épaules mal placées au-dessus des coudes : avance ou recule légèrement.",
        },
    },
}

# Groupes musculaires exposés en anatomie 3D (10 groupes demandés).
ANATOMY_GROUPS = [
    {
        "id": "chest",
        "name_fr": "Pectoraux",
        "muscle_ids": ["pectoralis_major"],
        "gltf_nodes": ["pectoralis_major_left", "pectoralis_major_right"],
    },
    {
        "id": "back",
        "name_fr": "Dos",
        "muscle_ids": ["latissimus_dorsi", "trapezius", "erector_spinae"],
        "gltf_nodes": [
            "latissimus_dorsi_left",
            "latissimus_dorsi_right",
            "trapezius_left",
            "trapezius_right",
            "erector_spinae_left",
            "erector_spinae_right",
        ],
    },
    {
        "id": "shoulders",
        "name_fr": "Épaules",
        "muscle_ids": ["deltoid"],
        "gltf_nodes": ["deltoid_left", "deltoid_right"],
    },
    {
        "id": "biceps",
        "name_fr": "Biceps",
        "muscle_ids": ["biceps_brachii"],
        "gltf_nodes": ["biceps_brachii_left", "biceps_brachii_right"],
    },
    {
        "id": "triceps",
        "name_fr": "Triceps",
        "muscle_ids": ["triceps_brachii"],
        "gltf_nodes": ["triceps_brachii_left", "triceps_brachii_right"],
    },
    {
        "id": "abs",
        "name_fr": "Abdominaux",
        "muscle_ids": ["rectus_abdominis"],
        "gltf_nodes": ["rectus_abdominis", "obliques_left", "obliques_right"],
    },
    {
        "id": "quadriceps",
        "name_fr": "Quadriceps",
        "muscle_ids": ["quadriceps_femoris"],
        "gltf_nodes": ["quadriceps_left", "quadriceps_right"],
    },
    {
        "id": "hamstrings",
        "name_fr": "Ischio-jambiers",
        "muscle_ids": ["hamstrings"],
        "gltf_nodes": ["hamstrings_left", "hamstrings_right"],
    },
    {
        "id": "glutes",
        "name_fr": "Fessiers",
        "muscle_ids": ["gluteus_maximus"],
        "gltf_nodes": ["gluteus_maximus_left", "gluteus_maximus_right"],
    },
    {
        "id": "calves",
        "name_fr": "Mollets",
        "muscle_ids": ["gastrocnemius"],
        "gltf_nodes": [
            "gastrocnemius_left",
            "gastrocnemius_right",
            "soleus_left",
            "soleus_right",
        ],
    },
]


def exercise_ids() -> list[str]:
    return list(EXERCISES.keys())


def get_spec(exercise_id: str) -> dict | None:
    if not exercise_id:
        return None
    key = exercise_id.strip().lower().replace("-", "_").replace(" ", "_")
    aliases = {
        "pushup": "push_up",
        "pushups": "push_up",
        "pompes": "push_up",
        "curl": "biceps_curl",
        "biceps": "biceps_curl",
        "shoulderpress": "shoulder_press",
        "developpe_epaules": "shoulder_press",
        "fente": "lunge",
        "planche": "plank",
        "gainage": "plank",
    }
    return EXERCISES.get(aliases.get(key, key))
