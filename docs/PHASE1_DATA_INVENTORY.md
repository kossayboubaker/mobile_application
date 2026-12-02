# Phase 1 — Inventaire des Sources, Licences et Pipeline de Préparation des Données

**Branche Git :** `phase/1-data-preparation`  
**Date :** 2 décembre 2026  
**Pipeline reproductible :** `scripts/data_pipeline/download_sources.py` → `scripts/data_pipeline/prepare_datasets.py`

---

## 1. Inventaire des Sources & Analyse Juridique / Commerciale

| Domaine | Source vérifiée | Format | Volume vérifié | Licence exacte | Exploitation commerciale | Contraintes / Actions requises |
|---|---|---|---|---|---|---|
| **Catalogue d'exercices & miniatures** | [yuhonas/free-exercise-db](https://github.com/yuhonas/free-exercise-db) | JSON + JPG | **876** exercices | **The Unlicense** (Domaine public) | **Autorisée sans restriction** | Aucune obligation d'attribution ; usage commercial direct sûr |
| **Vidéos d'exercices HD** | [wger REST API v2](https://wger.de/api/v2/video/) & [exerciseinfo](https://wger.de/api/v2/exerciseinfo/) | MP4 H.264 (1080p) + JSON | **176** vidéos couvrant **92** exercices uniques | **CC-BY-SA 4.0** (toutes les 176 vidéos) / CC-BY-SA 3.0 & 4.0 (textes) | **Conditionnelle** | Attribution obligatoire à `license_author` ; toute vidéo modifiée doit rester en CC-BY-SA 4.0. Pour une app propriétaire fermée, privilégier le streaming sans redistribution dérivée ou remplacer progressivement par des vidéos CC0/propriétaires |
| **Base nutritionnelle officielle** | [ANSES — Table CIQUAL 2025](https://entrepot.recherche.data.gouv.fr/dataset.xhtml?persistentId=doi:10.57745/RDMHWY) (`Table Ciqual 2025_FR_2025_11_03.xlsx`) | XLSX → JSON | **3 484** aliments | **Etalab Licence Ouverte 2.0** (`etalab-2.0`) | **Autorisée** | Mention de source obligatoire : *ANSES — Table de composition nutritionnelle des aliments Ciqual 2025* |
| **Plats tunisiens & maghrébins** | `lib/data/dishes_data.dart` + `tunisian_dishes_data.dart` | Dart → JSON | **70** plats (0 doublon) | Curated interne | **Autorisée** | Valeurs nutritionnelles non vérifiées (`nutrition_verified: false`) : à mapper avec CIQUAL 2025 / table INNTA Tunisie en Phase 6 |
| **Code-barres nutrition (API)** | [Open Food Facts API v2](https://world.openfoodfacts.org/) | JSON | Vérifié (`3017624010701` -> HTTP 200) | **ODbL** (Open Database License) | **Conditionnelle** | Attribution obligatoire ; les enrichissements de la base de données partagée relèvent du partage à l'identique (ODbL) |
| **Anatomie 3D humaine** | [BodyParts3D (DBCLS)](https://github.com/Kevin-Mattheus-Moerman/BodyParts3D) / [Z-Anatomy](https://github.com/LluisV/Z-Anatomy) | BLEND / OBJ → **GLB optimisé** | Multi-meshes anatomiques | Code repo MIT ; maillages DBCLS **CC-BY-SA 2.1 JP** / Z-Anatomy **CC-BY-SA 4.0** | **Conditionnelle** | Attribution obligatoire ; ShareAlike sur tout modèle 3D dérivé `.glb` (prévoir validation Blender + Khronos glTF Validator + `gltf-transform` en Phase 3) |
| **Modèle CV — Option 1** | [Google MediaPipe Pose Landmarker](https://github.com/google-ai-edge/mediapipe) | TFLite `.task` | **33** landmarks 2D + 3D monde (`lite`/`full`/`heavy`) | **Apache License 2.0** | **Autorisée** | Notice Apache 2.0 à conserver dans l'application |
| **Modèle CV — Option 2** | [TensorFlow MoveNet](https://github.com/tensorflow/models) | TFLite (`Lightning` INT8 / `Thunder` FP16) | **17** keypoints 2D | **Apache License 2.0** | **Autorisée** | Notice Apache 2.0 à conserver dans l'application |
| **Dataset CV mouvement (référence)** | [MM-Fit](https://mmfit.github.io/) (`KDMStromback/mm-fit`) / [RepDetect](https://github.com/giaongo/RepDetect) | RGB-D + Pose 2D/3D | Squats, biceps curls, push-ups, etc. | Code starter MIT / Apache 2.0 ; vérifier licence spécifique du dataset MM-Fit avant entraînement | À vérifier avant entraînement | Pour un entraînement ML maison en Phase 5, valider les conditions d'usage commercial de l'archive MM-Fit ou enregistrer un jeu interne annoté |

---

## 2. Pipeline de Préparation Implémenté (`scripts/data_pipeline/`)

1. **Téléchargement autorisé (`download_sources.py`)**
   - Vérification HTTP `200`, écriture brute dans `data/raw/`, calcul SHA-256 et horodatage dans `data/raw/sources_manifest.json`.
2. **Nettoyage (`prepare_datasets.py`)**
   - Suppression des balises HTML (`strip_html`), normalisation Unicode/espaces, conversion stricte des formats CIQUAL français (`"4,41"` → `4.41`, `"< 0,5"` → `0.5`, `"traces"` → `0.01`, `"-"` → `null`).
   - Lecture exacte par référence de colonne Excel (`_col_ref_to_index`) pour éviter tout décalage sur cellules vides.
3. **Normalisation**
   - Taxonomie musculaire unifiée vers **15 groupes anatomiques canoniques** (`anatomy_muscles.json`) alignés avec les noms de nœuds Blender/glTF (`pectoralis_major_left/right`, `biceps_brachii_left/right`, `quadriceps_left/right`, etc.).
   - Normalisation des niveaux (`debutant`, `intermediaire`, `avance`) et équipements (`bodyweight`, `dumbbell`, `barbell`, `cable`, `machine`, `kettlebell`, `bands`, `other`).
4. **Déduplication & Fusion**
   - Fusion par slug canonique entre `free-exercise-db` (`876`) et les `92` exercices vidéo `wger` → **`961` exercices uniques** (`92` avec vidéo MP4 vérifiée et attribution complète).
   - Extraction et déduplication des **`70` plats** existants + **`3 484` aliments CIQUAL 2025**.
5. **Annotation**
   - Annotation biomécanique (`cv_exercise_specs.json`) pour **Squat** (`64` exercices tagués CV au total avec les variantes curl biceps) : triplets d'articulations MediaPipe (33 pts) & MoveNet (17 pts), seuils angulaires, phases FSM, tempo cible et seuil de confiance minimal (`0.55`).
6. **Séparation Train / Validation / Test (`data/splits/exercise_splits.json`)**
   - Découpage stratifié reproductible (`seed = 42`) selon `(category, difficulty)` :
     - **Train :** `670` (`69.7%`)
     - **Validation :** `145` (`15.1%`)
     - **Test :** `146` (`15.2%`)
     - **Total :** `961` (recouvrement nul entre partitions).

---

## 3. Livrables générés sur disque

- `scripts/data_pipeline/download_sources.py`
- `scripts/data_pipeline/prepare_datasets.py`
- `scripts/data_pipeline/test_pipeline.py` (8 tests `unittest` tous passés)
- `data/raw/sources_manifest.json`
- `data/processed/exercise_catalog.json`
- `data/processed/nutrition_catalog.json`
- `data/processed/anatomy_muscles.json`
- `data/processed/cv_exercise_specs.json`
- `data/processed/pipeline_summary.json`
- `data/splits/exercise_splits.json`
