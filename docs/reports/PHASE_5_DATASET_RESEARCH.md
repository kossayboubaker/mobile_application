# Phase 5 — Recherche datasets, modèles et licences (CV Fitness)

Date : 24/12/2026 — Statut : recherche terminée, aucun téléchargement de ressource incompatible.

## 1. Objectif

Identifier les briques de vision par ordinateur utilisables pour l'analyse de mouvements
(Étapes 8 à 16) sans introduire de dépendance à licence incompatible avec une application
commerciale, sans simuler de résultat et sans dupliquer les vidéos wger déjà présentes
dans MongoDB Atlas.

## 2. Modèles d'estimation de pose évalués

| Technologie | Source | Licence | Format / sortie | Points clés | Décision |
| --- | --- | --- | --- | --- | --- |
| MediaPipe Pose Landmarker (BlazePose) | Google / MediaPipe | Apache-2.0 (code et modèle `pose_landmarker_lite.task`) | `.task` (TFLite), 33 landmarks 2D/3D normalisés + visibilité | Léger, temps réel mobile et Python, lite/heavy | **Retenu** : ML Kit Pose Detection (MediaPipe, embarqué Android) côté téléphone + `pose_landmarker_lite.task` côté FastAPI pour les vidéos enregistrées |
| MoveNet (SinglePose Lightning/Thunder) | Google / TensorFlow Hub | Apache-2.0 | SavedModel / TF.js / TFLite, 17 keypoints COCO | Très rapide, écosystème TensorFlow | Non retenu : pas de pipeline TFLite Flutter déjà en place, MediaPipe couvre mobile + serveur |
| OpenPose | Carnegie Mellon University | Licence de recherche non commerciale (licence commerciale séparée requise) | Caffe/OpenPose, 18 ou 25 keypoints BODY_25 | Référence académique multi-personnes | **Écarté** : licence incompatible avec une diffusion commerciale sans accord |
| MMPose (OpenMMLab) | OpenMMLab | Code Apache-2.0, poids pré-entraînés à licences hétérogènes | PyTorch, multiples architectures (RTMPose, etc.) | Très riche, très précis | Non retenu : dépendance lourde (PyTorch/GPU), audit de licence des poids requis ; les heuristiques géométriques suffisent pour les 6 exercices |
| COCO Keypoints | COCO Consortium | Annotations CC-BY 4.0, images sous licences Flickr variables (certaines non commerciales) | 17 keypoints, ~200k images annotées | Standard de benchmark | Utilisé uniquement comme référence de nomenclature des keypoints ; aucune image téléchargée |

## 3. Datasets d'analyse d'exercices évalués

| Dataset | Contenu | Licence / accès | Limites | Décision |
| --- | --- | --- | --- | --- |
| wger (exercices, images, vidéos) | 958 fiches exercices multilingues, médias | CC-BY-SA 4.0 (attribution obligatoire, partage à l'identique) | Peu de vidéos par exercice, pas de vérité terrain de répétitions | **Retenu** : déjà seedé dans MongoDB (`exercises` 958, `videos` 120 clips, `feature_content`), attribution affichée sur les fiches |
| Fitness-AQA | Dataset de recherche sur l'évaluation automatique de qualité d'exercices (répétitions, erreurs) | Accès recherche / conditions académiques | Téléchargement et redistribution encadrés, pas de licence commerciale claire | Non téléchargé ; utilisé comme référence méthodologique uniquement |
| Human3.6M | 3,6 M d'images, 11 sujets, 17 articulations 3D | Licence de recherche non commerciale, accord individuel obligatoire | Interdit d'usage commercial, pas de fitness spécifique | **Écarté** |

## 4. Ressources effectivement intégrées au dépôt

- `data/raw/models/pose_landmarker_lite.task` — MediaPipe Pose Landmarker lite (Apache-2.0),
  utilisé uniquement côté serveur FastAPI pour `/api/athlete/cv/analyze-video`.
- ML Kit Pose Detection côté Android (dépendance Gradle embarquée), streaming caméra
  natif via le canal `sport_energy/camera_pose` (12 points : épaules, coudes, poignets,
  hanches, genoux, chevilles, avec `x`, `y`, `confidence`).
- `assets/models/anatomy_body.glb` — modèle 3D **généré par le projet**
  (`scripts/data_pipeline/generate_anatomy_glb.py`), glTF 2.0, 115 828 octets, 41 nœuds,
  aucune ressource tierce, aucune restriction de licence.
- `data/processed/anatomy_muscles.json`, `cv_exercise_specs.json`, `cv_pose_features.json`
  — données internes déterministes dérivées du catalogue et du projet.
- Médias wger : servis avec attribution (auteur, source, licence) sur les fiches
  exercices et les vidéos.

## 5. Aucun téléchargement incompatible

Aucun modèle ou dataset à licence non commerciale (OpenPose, Human3.6M, Fitness-AQA)
n'a été téléchargé ou intégré. Les seules ressources tierces sont Apache-2.0 (MediaPipe /
ML Kit) ou CC-BY-SA 4.0 (wger, attribution conservée). Le GLB d'anatomie est original.

## 6. Conséquence pour la validation

Aucun dataset annoté de répétitions (vérité terrain) n'étant disponible sous licence
compatible, la Phase 5 ne revendique ni Précision, ni Rappel, ni F1 sur des mouvements
réels : les tests unitaires utilisent des séries synthétiques déterministes et les
validations téléphone portent sur le fonctionnement de l'interface, de la caméra et de
la persistance (voir `PHASE_5_TEST_REPORT.md`).
