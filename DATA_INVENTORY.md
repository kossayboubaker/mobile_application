# DATA_INVENTORY — Sport Energy (Phase 0)

**Date :** 2026-12-24 — **Mode :** lecture seule — aucune donnée modifiée ni téléchargée.

---

## 1. Fichiers bruts (`data/raw/`)

| Fichier | Taille | SHA-256 (manifeste) | Source | Suivi Git |
|---|---|---|---|---|
| `ciqual_2025.xlsx` | 1 541 998 o | `5555c572…fbb0` | ANSES CIQUAL (dépôt recherche data.gouv) | Non (ignoré, cf. `.gitignore`) |
| `free_exercise_db.json` | 1 005 327 o | `5bb747e3…d40bf` | yuhonas/free-exercise-db | Non |
| `wger_exerciseinfo.json` | 7 307 650 o | `5ed61539…98498` | wger.de API v2 | Non |
| `wger_videos_all.json` | 121 964 o | `66196b2a…83ad2` | wger.de API v2 | Non |
| `wger_licenses.json` | 761 o | `5c0f35f4…6bdf` | wger.de API v2 | Non |
| `sources_manifest.json` | 2 496 o | — | interne | **Oui** |
| `models/pose_landmarker_lite.task` | 5 777 746 o | — | MediaPipe Pose Landmarker lite | Non |
| `videos/*.mp4` (120 fichiers) | ≈ 1,08 Go (1 082 624 067 o) | par clip dans `data/processed/video_catalog.json` | wger.de (auteur Goulart, CC-BY-SA 4.0) | Non (ignoré, `data/raw/*`) |

Vérifications : `data/manifests/data_quality_report.json` (2026-12-10) → 5 fichiers raw « verified » (taille + SHA-256) ; `data/reports/video_dataset_report.json` (2026-12-23) → 120/120 clips probe OK, 0 problème de licence, 3 clips non mappés (`802_210`, `803_234`, `1773_162`), 92 exercices couverts, durée totale 1 949,58 s, 1 auteur distinct (Goulart), tous CC-BY-SA 4.0.

## 2. Fichiers traités (`data/processed/`)

| Fichier | Taille | Contenu | Suivi Git |
|---|---|---|---|
| `exercise_catalog.json` | 1 611 483 o | 958 exercices (fusion Free Exercise DB/wger), noms FR/EN, muscles, équipement, difficulté, instructions, médias autorisés | **Oui** (~1,6 Mo dans Git) |
| `nutrition_catalog.json` | 1 699 980 o | 3 554 aliments = 3 484 CIQUAL + 70 plats curatés | **Oui** |
| `anatomy_muscles.json` | 10 170 o | 15 groupes musculaires | **Oui** |
| `cv_exercise_specs.json` | 2 964 o | 2 classes CV : `squat`, `biceps_curl` | **Oui** |
| `cv_pose_features.json` | 728 123 o | Features de pose extraites (120 clips, 24 frames/clip, 72 features) | **Oui** |
| `ml_report.json` | 16 471 o | Rapport d'entraînement/évaluation (voir §6) | **Oui** |
| `models/exercise_classifier.joblib` | 2 485 536 o | Modèle Random Forest entraîné | **Oui** |
| `video_catalog.json` | 170 791 o | Catalogue 120 clips avec URL, licence, attribution, splits, probe | **Oui** |
| `pipeline_summary.json` | 1 220 o | Synthèse pipeline (961 exercices avant filtrage final, 3 484 CIQUAL + 70 curatés, 15 groupes) | **Oui** |

Autres : `data/manifests/` (`dataset_sources.json` 18 650 o, `wger_videos_downloaded.json` 105 896 o, `data_quality_report.json`), `data/splits/exercise_splits.json` (30 438 o : train 670 / val 145 / test 146), `data/reports/video_dataset_report.json`.

**Écart à noter :** `pipeline_summary.json` indique 961 exercices / 3 484 aliments CIQUAL ; le catalogue média final exporté vers l'app et le compteur MongoDB indiquent **958 exercices** et **3 554 aliments** (3 484 + 70). L'écart de 3 exercices s'explique par l'exclusion des fiches wger liées à des vidéos dont l'auteur manque (cf. `docs/data/DATASET_LICENSES.md`). Documenter cet écart dans le registre.

## 3. Assets embarqués (`assets/`)

| Fichier | Taille | Usage |
|---|---|---|
| `assets/data/exercise_catalog.json` | 1 329 677 o | Catalogue hors-ligne (958 fiches, 40 images wger autorisées, 89 vidéos) |
| `assets/images/posters/poster_strength.jpg` | 471 321 o | Poster de secours |
| `assets/fonts/SpaceGrotesk.ttf` | 136 676 o | Police thème |
| `assets/fonts/PlusJakartaSans.ttf` | 176 288 o | Police thème |

Pas de `.glb`/`.gltf` dans le dépôt. Pas de sous-titres (`.vtt`/`.srt`). `web/sqlite3.wasm` (758 836 o) + `web/sqflite_sw.js` pour SQLite Web.

## 4. Base MongoDB Atlas — `sport_energy`

### 4.1 Collections seedées et comptées via `GET /api/health` (2026-12-24)
| Collection | Documents | Source des données |
|---|---|---|
| `exercises` | 958 | `data/processed/exercise_catalog.json` |
| `foods` | 3 554 | CIQUAL 2025 (3 484) + 70 plats tunisiens curatés |
| `videos` | 120 | `video_catalog.json` (wger CC-BY-SA 4.0) |
| `feature_content` | 1 039 | 958 fiches exercices + catégories accueil + 70 plats |
| `users` | 10 | seed (admin + comptes démo + testeurs) |
| `publications` | 0 | collection vide |

### 4.2 Collections créées/écrites par le code serveur (non comptées au health)
- `sessions` (`POST /api/sessions`, index `athlete_id, completed_at`)
- `meal_logs` (`POST /api/meals`, index `userId, analyzedAt`)
- `water_tracking` (`POST /api/water`, index unique `userId, date`)
- `publication_comments` (commentaires publications)
- `password_resets` (jeton hash SHA-256, TTL 30 min, `used`)

### 4.3 Index déclarés (`server/src/db.js::ensureIndexes`)
`users.email` unique ; `exercises` (name, name_fr, category, equipment, difficulty) ; `foods` (name, source) ; `videos.exercise_id` ; `feature_content` (feature, locale, target_role, sort_order) ; `publications.createdAt` ; `sessions` (`athlete_id, completed_at`) ; `meal_logs` (`userId, analyzedAt`) ; `water_tracking` (`userId, date` unique).

### 4.4 Manquant côté MongoDB (cible spec §12)
`athlete_profiles`, `professional_profiles`, `consents`, `body_measurements` (local SQLite uniquement), `goals`, `exercise_media` (métadonnées dans exercises), `muscle_groups`, `training_programs`, `program_assignments` (SQLite), `workout_sessions`, `exercise_performances`, `pose_sessions` (SQLite), `nutrition_foods`, `recipes`, `meal_plans`, `meal_entries`, `meal_analyses`, `hydration_logs`, `appointments`, `schedules`, `attendance_events`, `competitions`, `notifications`, `notification_preferences`, `chat_conversations`, `chat_messages`, `ai_feedback`, `ml_predictions`, `model_registry`, `subscriptions`, `payment_events`, `audit_logs`, `outbox_events`.

## 5. Base locale SQLite (v13, `sport_energy.db`)

17 tables connues (création `database_helper.dart` + migrations `database_migrations.dart`) :
`users`, `coach_athletes`, `coach_notes`, `training_programs`, `program_assignments`, `workouts`, `exercises`, `meals`, `meal_assignments`, `water_tracking`, `teams`, `body_measurements`, `rpe_sessions`, `pain_reports`, `completed_sessions_local`, `pose_sessions`, `meal_analyses`.

- Migration notable : bcrypt + migration des empreintes SHA-256 legacy ; colonnes profil `height/weight/age/gender` ; métadonnées `source`/`isValidated` sur `body_measurements`.
- Le local reste la source de vérité pour workouts, équipes, mesures, feedback, eau et `completed_sessions_local` (sync Mongo opportuniste pour `sessions`, `meals`, `water`).

## 6. Modèle ML vidéo (`ml_report.json`)

- Tâche : classification de catégorie d'exercice (`arms, back, chest, legs, shoulders, strength`) à partir de landmarks de pose + mouvement pixel.
- Données : 120 clips / 92 exercices, split **groupé par `exercise_id`** (train 74 clips/64 ex., val 24/14, test 22/14).
- 72 features ; modèles comparés ; modèle retenu : **Random Forest**.
- Test clips : **accuracy 36,4 %**, macro-F1 35,4 %, weighted-F1 25,6 %.
- Test exercices (probabilités agrégées) : **accuracy 35,7 %**, macro-F1 34,2 %.
- Baseline mouvement seul : accuracy clips 59,1 %, macro-F1 37,4 % (meilleure en accuracy que le modèle retenu).
- Conclusion Phase 0 : **qualité insuffisante pour un usage produit décisionnel** ; à conserver en statut recherche / démonstration étiquetée. Ne pas afficher comme fiable dans l'app.

## 7. Données codées en dur / de démonstration

| Élément | Emplacement | Nature | Risque |
|---|---|---|---|
| Comptes démo (10 utilisateurs seedés, mot de passe par défaut) | `server/src/seed.js` | démo | À retirer/renommer en production |
| Plats tunisiens curatés (70) | `lib/data/tunisian_dishes_data.dart`, `dishes_data.dart` + `nutrition_catalog.json` | curaté avec valeurs déclarées | Provenance à documenter par recette |
| Catalogue exercices embarqué | `assets/data/exercise_catalog.json` | copie du catalogue traité | Doit rester synchronisé |
| Campagnes 3D | `feature_content` (Mongo) | seedées avec crédits CC BY | Vérifier attribution |
| Paiement simulé | `lib/services/payment_service.dart` | `[DEMO]` explicite | Ne pas activer en prod |

## 8. Données manquantes par rapport à la cible

- Mesures/objectifs/niveau athlète structurés (seuls taille/poids/âge/genre existent).
- Journal alimentaire détaillé côté serveur (`meals` actuel = documents libres, `foods`/`nutritionRange` par repas analysé).
- Consentements versionnés, historique de partage professionnel.
- Données de planification, compétitions, notifications, paiements.
- Modèle 3D GLB et registre `exercise_media` complet (licence, checksum, approbation par asset au-delà du catalogue actuel).
- Datasets non téléchargés : USDA FoodData Central, Open Food Facts (bulk), Mendeley, MM-Fit, UI-PRMD, QEVD — voir `docs/data/DATASET_SOURCE_REGISTER.md`.
