# Phase 5 — Rapport d'implémentation

Date : 24/12/2026 — Branche : `phase/complete-remaining-work` (travail non commité).

## 1. Périmètre livré

- Étape 8 : recherche datasets / modèles / licences → `PHASE_5_DATASET_RESEARCH.md`.
- Étape 9 : estimation de pose (12 points, confiance, angles, séries temporelles).
- Étape 10 : 6 exercices (Squat, Pompes, Curl Biceps, Développé épaules, Fentes,
  Planche), comptage, amplitude, erreurs, qualité estimée.
- Étape 11 : coach temps réel (squelette, compteur, temps, amplitude, qualité,
  conseils, arrêt immédiat, consentement, mode manuel).
- Étape 12 : anatomie 3D GLB interactive (10 groupes, rotation 360°, zoom, animation,
  sélection de muscle, coloration par exercice).
- Étape 13 : expérience vidéo (lecture, reprise, plein écran, repères textuels,
  crédits, erreurs fréquentes).
- Étape 14 : historique et analytique CV (local SQLite + MongoDB `cv_sessions`,
  graphiques, heatmap, comparaison de périodes).
- Étape 15 : modules FastAPI CV versionnés, sécurisés et testés.
- Étape 16 : tests et validation (voir `PHASE_5_TEST_REPORT.md`).

La Phase 4 (IA nutrition avancée) reste différée, conformément au prompt maître.

## 2. Modifications Flutter

### Analyse et moteur
- `lib/services/pose_analysis.dart`
  - Moteur `PoseAnalysisEngine` : lissage, calibration, comptage, maintien planche,
    erreurs, qualité conditionnelle, `resetSession`, calcul d'angle par 3 points.
  - `PoseExerciseSpec` pour les 6 exercices (seuils, libellés FR, conseils, erreurs,
    chaîne articulaire, durée minimale de tempo).
  - `PoseExerciseSupport.forExercise` élargi : Squat (id ou nom « squat »), Curl
    (id ou noms `curl|biceps|marteau`, **hors** variantes `leg|jamb|ischio|nordic`),
    Pompes, Développé épaules, Fentes, Planche. `Curls marteau` est désormais
    analysable ; `Ball Leg Curl` reste non supporté.

### Coach temps réel
- `lib/pages/workout/pose_analysis_page.dart` (réécrit)
  - Consentement local, démarrage caméra arrière basse résolution, flux natif ML Kit.
  - Squelette surimprimé, chips, compteur, tuiles, phase/angle, feedback, erreurs,
    conseil, confiance, arrêt immédiat.
  - Minuteur basé sur l'horloge de démarrage (plus sur le nombre de trames).
  - Mode comptage manuel (sans amplitude ni qualité).
  - Résumé honnête, sauvegarde SQLite systématique, synchronisation FastAPI
    best-effort pour les séances caméra (snackbar « synchronisée » ou note locale).
  - Historique récent + accès direct à « Statistiques CV ».
  - Correctif de mise en page 360 dp : ligne `Phase` / `angle du coude` rendue
    flexible avec ellipse (suppression du dépassement `RIGHT OVERFLOWED BY 12 PIXELS`).

### Analytique CV
- `lib/services/pose_cv_analytics.dart` : parsing des lignes SQLite (`PoseCvSession`
  tolérant aux lignes invalides), périodes, deltas, distribution d'erreurs ;
  aucune métrique inventée.
- `lib/pages/workout/cv_analytics_page.dart` : KPI (séances, répétitions, qualité
  moyenne, amplitude moyenne), graphiques répétitions / amplitude / jauge qualité /
  donut erreurs / heatmap 28 jours / progression qualité, tableau de comparaison,
  tableau de détail, états vide / erreur / chargement.
  - Correctif 360 dp : grille KPI passée en `mainAxisExtent` (126 dp sans sparkline,
    160 dp avec) pour supprimer les dépassements `BOTTOM OVERFLOWED BY 8.4 PIXELS` ;
    largeurs de colonnes du tableau de comparaison ajustées (« Précédente » sur une
    ligne).

### Anatomie 3D
- `lib/services/cv_anatomy_data.dart` : 10 groupes, explications, rôles et couleurs,
  correspondances anciens noms.
- `lib/widgets/common/sport_glb_anatomy_viewer.dart` : viewer GLB (Three.js r128
  embarqué, GLB base64), vues Face/Dos/Reset, animation, sélection de muscle.
- `assets/models/anatomy_body.glb` généré par `scripts/data_pipeline/generate_anatomy_glb.py`.

### Vidéos et fiche exercice
- `lib/widgets/common/video_player_widget.dart` : reprise par URL, puce de reprise,
  plein écran paysage immersif, contrôleur partagé, repères textuels non synchronisés.
- `lib/pages/workout/exercice_detail_page.dart` : crédits image/vidéo, section
  « Erreurs fréquentes », bouton « Analyser avec la caméra (IA) » quand supporté.

### Dépendances et configuration
- `pubspec.yaml` : `assets/models/`, caméra, video_player, webview_flutter, etc.
  (déjà présents ou complétés selon le cas ; aucune nouvelle dépendance tierce non
  auditée).
- Build appareil : `flutter build apk --debug --dart-define=MONGO_API_URL=http://192.168.1.116:8000`.

## 3. Modifications Backend FastAPI

- `backend/app/routers/athlete_cv.py` : routes `/api/athlete/cv/...` (exercices,
  anatomie, analyse de séquence, analyse vidéo, sessions, analytique), toutes
  protégées par JWT.
- `backend/app/cv/specs.py` : 6 exercices, 12 landmarks, seuils, libellés FR,
  disclaimer non médical.
- `backend/app/cv/pose_service.py` : parsing des points, angles, lissage.
- `backend/app/cv/exercise_recognition_service.py` : descripteurs et reconnaissance
  d'exercice (`heuristique_geometrique_v1`).
- `backend/app/cv/repetition_counter_service.py` : comptage et maintien.
- `backend/app/cv/movement_analysis_service.py` : phases, amplitude, erreurs, qualité.
- `backend/app/cv/video_analysis_service.py` : MediaPipe Pose Landmarker lite
  (`pose_landmarker_lite.task`), limites 25 Mo / 60 s / 600 trames, fichier temporaire
  supprimé, 503 explicite si indisponible.
- `backend/app/cv/anatomy_3d_service.py` : anatomie, rôles, couleurs, exercices.
- `backend/app/cv/history_service.py` : persistance MongoDB `cv_sessions` avec
  isolation utilisateur, listes paginées, analytique par période.
- `backend/app/main.py` : enregistrement du routeur CV.
- `backend/requirements.txt` : dépendances nécessaires (MediaPipe/OpenCV selon runtime).
- `backend/tests/test_cv_api.py` : 10 tests d'API CV.

## 4. Validation sur téléphone (Infinix HOT 20, Android, 720×1640)

- Anatomie 3D : chargement du GLB (mention « MODÈLE 3D GLB • GLTF 2.0 »), coloration
  Squat (quadriceps/fessiers primaires, ischio/dorsaux secondaires, abdos
  stabilisateurs), animation « Mouvement », vue « Dos », sélection d'un muscle
  (Abdominaux → explication et rôle).
- Vidéo : « Curls marteau » (wger, 10 s, crédits Everkinetic CC-BY-SA 3), lecture
  réelle, contrôles, repères textuels, plein écran paysage, pause, reprise de lecture.
- Fiche exercice : crédits, « Erreurs fréquentes », bouton d'analyse caméra.
- Analyse caméra : consentement, aperçu caméra, calibration, amplitude et angle
  détectés (126°, 141° puis 177°), erreurs techniques affichées, arrêt immédiat,
  résumé honnête sans score si aucune répétition complète.
- Sauvegarde caméra : « Séance enregistrée et synchronisée avec l'historique CV. »,
  `POST /api/athlete/cv/sessions` → **201 Created** côté FastAPI.
- Comptage manuel : +5 répétitions, « Sauvegarder le résumé local » → « Séance
  enregistrée sur cet appareil. » (pas de synchronisation, source manuelle).
- Statistiques CV : état vide, puis état peuplé (2 séances, 5 répétitions, amplitude
  177,2°, jauge/erreurs/heatmap/tableaux), sans dépassement de mise en page après
  reconstruction.

## 5. Points de vigilance

- Aucune migration destructive : Express reste en place ; MongoDB n'a reçu que la
  collection additive `cv_sessions`.
- Les seuils biomécaniques sont des valeurs de départ de coaching, non cliniques.
- Une seule morphologie a été observée en conditions réelles de caméra ; la
  validation multi-morphologies/éclairages reste à planifier.
