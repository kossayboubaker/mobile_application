# Phase 5 — Architecture Computer Vision & 3D Fitness

Date : 24/12/2026 — Périmètre : Étapes 9 à 15 (analyse de pose, reconnaissance et
comptage, coach temps réel, anatomie 3D, vidéos, historique/analytique, backend).

## 1. Vue d'ensemble

```
Téléphone Android (Flutter)
 ├── CameraController (flux YUV, caméra arrière)
 │     └── MethodChannel sport_energy/camera_pose
 │           └── ML Kit Pose Detection (MediaPipe, natif) → 12 landmarks
 ├── PoseAnalysisEngine (Dart, heuristique_geometrique_v1)
 │     ├── lissage fenêtre 3, calibration 5 trames, confiance ≥ 0,55
 │     ├── comptage répétitions / maintien isométrique
 │     ├── amplitude, erreurs techniques, qualité estimée (si répétitions > 0)
 │     └── Phase 5 : Squat, Pompes, Curl Biceps, Développé épaules, Fente, Planche
 ├── PoseAnalysisPage (consentement, coach temps réel, comptage manuel, résumé)
 │     ├── SQLite local (pose_sessions) → toujours écrit
 │     └── POST /api/athlete/cv/sessions (live uniquement, best-effort)
 ├── CvAnalyticsPage (KPI, graphiques fl_chart, heatmap, tableau de détail)
 ├── Anatomie 3D : SportGlbAnatomyViewer (WebView Three.js r128 + GLB base64)
 └── VideoPlayerWidget (lecture, reprise, plein écran, repères textuels)

FastAPI (:8000, préfixe /api)
 ├── routers/athlete_cv.py (JWT requis via require_user)
 ├── cv/pose_service.py               (normalisation, angles, lissage)
 ├── cv/exercise_recognition_service.py
 ├── cv/movement_analysis_service.py  (phases, amplitude, erreurs, qualité)
 ├── cv/repetition_counter_service.py (comptage + maintien)
 ├── cv/anatomy_3d_service.py
 ├── cv/video_analysis_service.py     (MediaPipe Pose Landmarker lite)
 ├── cv/history_service.py            (collection MongoDB cv_sessions)
 └── cv/specs.py                      (6 exercices, seuils, libellés FR, disclaimer)

MongoDB Atlas (base sport_energy) — collection cv_sessions (données personnelles)
```

Le backend Express (:3000) reste en place (fallback), aucune double écriture n'est
introduite : l'application envoie ses requêtes CV à FastAPI via `MONGO_API_URL`.

## 2. Estimation de pose (Étape 9)

- **Mobile** : ML Kit Pose Detection en streaming, points transmis au Dart par le
  canal natif déjà présent (`CameraPoseStream`). Seuls 12 repères (épaules, coudes,
  poignets, hanches, genoux, chevilles gauche/droite) sont exploités.
- **Confiance** : une trame est valide si toutes les articulations de la chaîne
  utile dépassent `MIN_CONFIDENCE = 0.55` (les deux côtés sont évalués, le côté
  visible est privilégié).
- **Angles** : produit scalaire des vecteurs articulaires (ex. hanche-genou-cheville),
  en degrés ; lissage par moyenne glissante (fenêtre 3) ; calcul déterministe
  identique en Dart (`lib/services/pose_analysis.dart`) et en Python
  (`backend/app/cv/`).
- **Série temporelle** : chaque trame porte un horodatage ; les phases
  (`ready`, `descending`, `flexed`) sont déduites des seuils par exercice.

## 3. Reconnaissance, comptage, amplitude, erreurs (Étape 10)

Exercices suivis (mêmes identifiants côté Dart et FastAPI) :

| Id | Nom FR | Chaîne | Amplitude cible | Isométrique |
| --- | --- | --- | --- | --- |
| `squat` | Squat | Hanche-Genou-Cheville | 75° | non |
| `push_up` | Pompes | Épaule-Coude-Poignet | 70° | non |
| `biceps_curl` | Curl Biceps | Épaule-Coude-Poignet | 75° | non |
| `shoulder_press` | Développé épaules | Épaule-Coude-Poignet | 70° | non |
| `lunge` | Fentes | Hanche-Genou-Cheville | 70° | non |
| `plank` | Planche | alignement épaules-hanches-chevilles | maintien | oui |

- **Comptage** : machine à états par zones (`extended`, `movement`, `flexed`),
  minimum 2 trames dans la zone fléchie, calibration sur 5 trames, cycle complet
  extension → flexion → extension obligatoire. Une répétition incomplète n'est
  **jamais** comptée ; elle incrémente `incompleteAttempts` et alimente l'erreur
  `amplitude_insuffisante`.
- **Amplitude** : différence entre angle étendu de référence et angle extrême du
  cycle ; moyenne par répétition (`meanRepAmplitudeDegrees`).
- **Erreurs techniques** (libellés français, jamais de diagnostic médical) :
  amplitude insuffisante, tempo rapide, tronc incliné, alignement des hanches rompu,
  coudes oscillants, compensation lombaire. Elles sont cumulées par code et comptées.
- **Qualité estimée** : `100 × (0,7 × ratio d'amplitude + 0,3 × score de posture)`
  uniquement si au moins une répétition complète existe, sinon `null` (aucun score
  fabriqué). Pour la planche : `100 × (0,75 × alignement + 0,25 × stabilité)` si le
  maintien est valide, sinon `null`.
- **Reconnaissance d'exercice** : `exercise_recognition_service` calcule des
  descripteurs (amplitudes, énergie, ratios) et propose l'exercice le plus probable
  à partir des trames ; `method = heuristique_geometrique_v1`.
- **Périmètre de mappage Flutter** : `PoseExerciseSupport.forExercise` mappe le
  catalogue vers les 6 types (ids explicites + noms français/anglais, avec exclusion
  des variantes « leg curl / ischio / nordic » pour ne pas confondre avec le curl
  biceps ; ex. `ex_ball_leg_curl` reste non analysable).

## 4. Coach temps réel (Étape 11)

`lib/pages/workout/pose_analysis_page.dart` :

1. **Consentement** : encart « Analyse locale : aucune photo ni vidéo n'est enregistrée
   ou envoyée », cadrage conseillé, disclaimer non médical, bouton Android
   « J'accepte l'analyse locale et continuer » ou « Continuer sans caméra ».
2. **Vue live** : aperçu caméra 300 dp, squelette dessiné en surimpression
   (`_PoseSkeletonPainter`, points confiance ≥ 0,55, couleur lime si calibré,
   avertissement sinon), chips nom d'exercice / temps / phase, gros compteur
   (répétitions ou secondes de maintien), tuiles Temps / Amplitude / Qualité est.,
   ligne Phase + angle, message de feedback, puces d'erreurs, conseil, confiance,
   bouton rouge « Arrêter l'analyse », action secondaire « Arrêter et continuer en
   comptage manuel ».
3. **Comptage manuel** : minuteur, compteur +/- (tooltips accessibles), note explicite
   « ni amplitude ni score de qualité », « Terminer la séance » / « Annuler sans
   sauvegarder ».
4. **Résumé** : 3 tuiles, durée, message honnête si aucune répétition complète
   (« le score de qualité n'est pas calculé »), erreurs, conseils, « Sauvegarder le
   résumé local » ou « Quitter sans sauvegarder ».

## 5. Anatomie 3D (Étape 12)

- Modèle GLB original généré par le projet : 41 nœuds, groupes musculaires nommés
  selon `data/processed/anatomy_muscles.json`.
- 10 groupes : Pectoraux, Dorsaux, Épaules, Biceps, Triceps, Abdominaux,
  Quadriceps, Ischio-jambiers, Fessiers, Mollets.
- `lib/services/cv_anatomy_data.dart` (groupes, explications FR, rôles par exercice,
  couleurs primaire/secondaire/stabilisateur, correspondance anciens noms FR).
- `SportGlbAnatomyViewer` : WebView Three.js r128 (`GLTFLoader`), GLB embarqué en
  base64 (aucun téléchargement réseau du modèle), rotation 360°, zoom, vues Face/Dos/
  Reset, animation « Mouvement » par pivots articulaires (`pivot.attach`), sélection
  d'un muscle par toucher avec rôle et explication. Un fallback 2.5D canvas existe
  uniquement si WebView/WebGL est indisponible (jamais présenté comme 3D).

## 6. Expérience vidéo (Étape 13)

`lib/widgets/common/video_player_widget.dart` :

- Vendeur : `video_player` + contrôles lecture/pause, barre de progression, muet,
  reprise automatique de la position par URL (`_resumePositions`), puce « Reprise à
  mm:ss » + « Recommencer », plein écran paysage immersif (`_FullscreenVideoPage`,
  même contrôleur partagé), bouton et surimpression des consignes textuelles
  (`textCues`, étiquetées « REPÈRES TEXTE • non synchronisés »).
- Fiche exercice : crédits image/vidéo (`metadataSource`, `metadataAuthor`,
  `metadataLicense`), section « Erreurs fréquentes » issue de `PoseExerciseSpec`,
  bouton « Analyser avec la caméra (IA) » si l'exercice est supporté.

## 7. Historique et analytique (Étape 14)

- **Local (SQLite)** : table `pose_sessions` écrite à chaque sauvegarde
  (source `live` ou `manual`, métriques JSON, erreurs JSON, durée, exercice).
  Toujours disponible hors-ligne.
- **Serveur (MongoDB `cv_sessions`)** : POST pour les séances caméra si une session
  est ouverte ; échec réseau non bloquant (la séance locale reste enregistrée).
  Isolation par utilisateur (`uid`), suppression et lecture filtrées par propriétaire.
- **Analytique** (`pose_cv_analytics.dart` + `CvAnalyticsPage`) : KPI séances /
  répétitions / qualité / amplitude avec sparklines ; graphiques répétitions par
  séance, amplitude dans le temps, jauge de qualité, répartition des erreurs (donut),
  heatmap de régularité 28 jours, tableau de comparaison de périodes (7J/30J/90J/1 an/
  tout), tableau de détail ; filtres de période ; aucune extrapolation des séances
  manuelles.

## 8. API FastAPI (Étape 15)

Toutes les routes sont sous `/api/athlete/cv/...` et exigent un JWT valide
(`require_user`) ; les erreurs renvoient `{"error": "message français"}`.

| Méthode | Route | Rôle |
| --- | --- | --- |
| GET | `/athlete/cv/exercises` | 6 spécifications, méthode, disclaimer, disponibilité analyse vidéo |
| GET | `/athlete/cv/anatomy` et `/athlete/cv/anatomy/{exercise_id}` | groupes musculaires, rôles, couleur, exercices |
| POST | `/athlete/cv/analyze` | analyse d'une séquence de trames (≤ 6000 trames, cadence 1–120 i/s) |
| POST | `/athlete/cv/analyze-video` | vidéo ≤ 25 Mo, ≤ 60 s, extensions contrôlées, fichier temporaire supprimé |
| GET / POST | `/athlete/cv/sessions` | liste paginée / création (201) des séances |
| GET / DELETE | `/athlete/cv/sessions/{id}` | lecture / suppression propriétaire |
| GET | `/athlete/cv/analytics` | agrégats par période (actuelle / précédente), erreurs, heatmap |

Limites et protections : taille maximale d'upload, nombre de trames borné, validation
stricte des nombres et dates, vidéos jamais conservées sur le serveur, aucun accès
public aux séances ou vidéos.

## 9. Sécurité et vie privée

- Aucune image ni vidéo n'est stockée par l'application mobile : traitement local
  temps réel, seul un résumé agrégé est conservé.
- Consentement explicite avant caméra ; l'utilisateur peut refuser et utiliser le
  comptage manuel.
- Les séances serveur sont liées à l'utilisateur authentifié, supprimables, et ne
  sont jamais exposées publiquement.
- Aucun secret ni donnée personnelle dans les rapports ou les logs.
