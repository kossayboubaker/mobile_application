# SPORT ENERGY — Rapport de migration des vidéos locales

## 1. Problème identifié (audit Phase A)

Le seed historique (`server/src/seed.js`) construisait les vidéos des exercices
depuis `data/processed/video_catalog.json` : **120 entrées** référençant des
fichiers `data/raw/videos/*.mp4`.

Or :

- `data/raw/*` est **gitignoré** (`.gitignore`) et le dossier `data/raw/videos`
  est **vide** dans le dépôt ;
- aucune de ces 120 références locales n'existe sur disque → **vidéos cassées**
  dans les fiches d'exercices (`localVideo`/`local_url` pointaient vers le vide).

## 2. Source réelle des médias

Les seuls médias réellement présents et versionnés sont dans `fitness_gym_works/`
(131 fichiers, ~243,6 Mo) :

| Type | Fichiers | Dont uniques (hors doublons exacts) |
| --- | --- | --- |
| Vidéos MP4 | 112 | 85 |
| Images JPG/JPEG | 17 | 15 |
| GIF | 2 | 2 |
| **Total** | **131** | **102** |

- 29 doublons exacts détectés par empreinte SHA-256.
- **0 fichier illisible** ; durée vidéo cumulée (uniques) ≈ 2 260 s.
- Détail complet : `docs/media/fitness_gym_works_inventory.md` / `.json`.

## 3. Méthode d'identification vidéo → exercice

1. Extraction d'une miniature par vidéo unique (`scripts/media_thumbnails.py`)
   → 85/85 miniatures (`docs/media/thumbs/`).
2. Assemblage de planches-contacts étiquetées (`scripts/media_labeled_sheets.py`).
3. **Revue visuelle** de chaque planche + contrôles ponctuels à pleine
   résolution pour lever les ambiguïtés (ex. prise serrée vs large, presse
   épaules vs presse poitrine).
4. Validation : chaque `exercise_id` retenu existe bien dans
   `data/processed/exercise_catalog.json`.

Résultat : **30 correspondances vérifiées** (fichier
`data/processed/local_video_mapping.json`).

| # | Fichier (fitness_gym_works) | Exercice | Confiance |
| --- | --- | --- | --- |
| 0 | Barbell Hip Thrust … (.mp4) | ex_barbell_hip_thrust | haute |
| 2 | How to fix back pain with bench press … (.mp4) | ex_barbell_bench_press_medium_grip | haute |
| 6 | Muscu(MP4)_2.mp4 | ex_wide_grip_lat_pulldown | moyenne |
| 7 | Muscu(MP4)_3.mp4 | ex_cable_crossover | haute |
| 8 | Muscu(MP4)_4.mp4 | ex_close_grip_front_lat_pulldown | moyenne |
| 9 | Muscu(MP4)_5.mp4 | ex_dumbbell_bench_press | moyenne |
| 10 | Muscu(MP4)_6.mp4 | ex_pushups | haute |
| 11 | Muscu(MP4)_7.mp4 | ex_leg_press | haute |
| 13 | Muscu(MP4)_9.mp4 | ex_hyperextensions_back_extensions | haute |
| 15 | Pinterest-…-acheter-2003003.mp4 | ex_side_lateral_raise | haute |
| 18 | Squat Masterclass … (.mp4) | ex_barbell_squat | haute |
| 21 | fitness_gym(MP4)_1.mp4 | ex_triceps_pushdown_rope_attachment | moyenne |
| 22 | fitness_gym(MP4)_10.mp4 | ex_seated_cable_rows | moyenne |
| 24 | fitness_gym(MP4)_12.mp4 | ex_push_up_wide | moyenne |
| 25 | fitness_gym(MP4)_13.mp4 | ex_seated_side_lateral_raise | moyenne |
| 26 | fitness_gym(MP4)_14.mp4 | ex_single_leg_glute_bridge | moyenne |
| 27 | fitness_gym(MP4)_15.mp4 | ex_standing_cable_chest_press | moyenne |
| 30 | fitness_gym(MP4)_18.mp4 | ex_leverage_shoulder_press | moyenne |
| 31 | fitness_gym(MP4)_19.mp4 | ex_glute_kickback | moyenne |
| 35 | fitness_gym(MP4)_22.mp4 | ex_leverage_chest_press | moyenne |
| 38 | fitness_gym(MP4)_25.mp4 | ex_plank | haute |
| 39 | fitness_gym(MP4)_26.mp4 | ex_standing_biceps_cable_curl | moyenne |
| 45 | fitness_gym(MP4)_32.mp4 | ex_box_jump_multiple_response | moyenne |
| 46 | fitness_gym(MP4)_33.mp4 | ex_leg_extensions | haute |
| 48 | fitness_gym(MP4)_35.mp4 | ex_wger_475 | haute |
| 54 | fitness_gym(MP4)_42.mp4 | ex_seated_leg_curl | haute |
| 67 | fitness_gym(MP4)_54.mp4 | ex_rocking_standing_calf_raise | moyenne |
| 73 | fitness_gym(MP4)_6.mp4 | ex_dumbbell_flyes | moyenne |
| 77 | fitness_gym(MP4)_7.mp4 | ex_dumbbell_bicep_curl | haute |
| 84 | 🍑 Glutes or Quads…(.mp4) | ex_wger_1706 | moyenne |

`#` = index dans la liste des vidéos uniques (`docs/media/thumbs/index.json`).

## 4. Stratégie d'intégration (aucune URL distante inventée)

Les vidéos (~243 Mo) sont **trop volumineuses pour être embarquées en assets
Flutter** (APK inutilisable). La stratégie retenue est *locale au projet* :
Express sert les fichiers **versionnés** de `fitness_gym_works/` en HTTP.

1. **URLs locales normalisées** (`data/processed/local_video_mapping.json`) :
   `/media/videos/<nom-encodé-RFC3986>` ; le champ `url` se décode exactement
   vers `fitness_gym_works/<nom>`.
2. **Service statique Express** (`server/src/server.js`) :
   `/media/videos` sert d'abord `data/raw/videos` (fallback brut) puis
   `fitness_gym_works/` (`config.fitnessMediaDir`) ; un fichier absent renvoie le
   404 JSON applicatif.
3. **Seed** (`server/src/seed.js` + `server/src/catalog_payload.js`) :
   - collection `exercises` → `local_video` = `{path, file, sha256, bytes, durée,
     dimensions, attribution}` ;
   - collection `feature_content` (feature `exercise_catalog`) → `payload.localVideo`
     (c'est **ce champ que consomme l'application Flutter** via
     `ExerciseCatalogRepository.parseExercise`, cf. `lib/services/exercise_catalog_repository.dart`).
   - Les références cassées de `video_catalog.json` (collection `videos`) sont
     **nulles** (`local_url: null`) lorsque le fichier n'existe pas.
4. **Tests FastAPI** (`backend/tests/conftest.py`) : le seed mock reproduit le
   même `local_video` pour assurer la parité Express ↔ FastAPI.

Côté Flutter, `VideoPlayerWidget` (`lib/widgets/common/video_player_widget.dart`)
assure déjà lecture/pause, scrubbing, plein écran, gestion du chargement et état
d'erreur avec bouton « Réessayer » ; `exercice_detail_page.dart` l'affiche dès
que `exercise.videoUrl` est non vide.

## 5. Vérifications réelles effectuées

| Vérification | Résultat |
| --- | --- |
| Syntaxe Node (`node --check`) | OK (seed.js, server.js, config.js, catalog_payload.js) |
| `npm run payload:test` (contrat de payload, sans DB) | **6/6 PASS** |
| `pytest backend/tests/test_local_media.py` | **7/7 PASS** |
| Service HTTP réel d'une vidéo (`GET /media/videos/...`) | **200 `video/mp4`, 1 377 195 octets** (taille = mapping) |
| Fichier média absent | **404 JSON** |

## 6. Limitations de packaging (documentées)

- L'APK ne contient **aucune** vidéo : la lecture dépend du serveur média
  Express (`/media/videos`) accessible depuis l'appareil (émulateur Android →
  `http://10.0.2.2:3000` via `MongoApiService.baseUrl`).
- En production, `data/raw/videos` peut recevoir des fichiers bruts sans
  modifier le code (servis en priorité).
- Les vidéos non mappées (55 uniques) restent disponibles comme médias du projet
  mais ne sont pas encore associées à un exercice (voir §7).

## 7. Fichiers non mappés / points ouverts

- 55 vidéos uniques non mappées (noms génériques `fitness_gym(MP4)_N.mp4`,
  extraits marketing « À acheter », coach, etc.) : à associer lors d'un passage
  ultérieur (les planches `docs/media/thumbs/` permettent de poursuivre).
- Les images JPG et GIF ne sont pas des illustrations anatomiques par exercice ;
  voir `docs/media/IMAGE_SOURCES_AND_LICENSES.md`.
- **Licences** : les médias proviennent de sources tierces fournies par le
  propriétaire (Pinterest, Instagram) ; la licence n'est pas documentée dans le
  dépôt. Statut « à vérifier » consigné dans `docs/media/media_licenses.csv`.
