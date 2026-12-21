# DATASET ACQUISITION PLAN — Sport Energy

**Date d'audit :** 2025-07-14  
**Commit de référence :** `6405c5c32bdf64fdaeff864e8c182928f6cc9806`  
**Mode :** Lecture seule — aucun fichier modifié  
**Sources :** `data/manifests/dataset_sources.json`, `data/manifests/data_quality_report.json`, drafts `data.md` Phase 0

---

## 1. CIQUAL 2025 (ANSES)

| Attribut | Valeur |
|---|---|
| **Statut** | ✅ **Présent** — `data/raw/ciqual_2025.xlsx` (1 541 998 bytes, ~1,5 MB) ; traité dans `data/processed/nutrition_catalog.json` (3 484 aliments) |
| **URL exacte** | https://entrepot.recherche.data.gouv.fr/api/access/datafile/666260 (DOI : https://doi.org/10.57745/RDMHWY) |
| **Licence** | Licence Ouverte / Open Licence 2.0 (Etalab) |
| **Statut licence** | ⚠️ Partiel — Etalab 2.0 identifiée dans les manifests ; page DOI protégée contre les bots lors de la vérification. Attribution "ANSES Table CIQUAL 2025" requise in-app |
| **Utilité** | Composition nutritionnelle de référence pour 3 484 aliments génériques — base principale pour `meal_analyses` et calcul IA calories |
| **Taille estimée** | ~1,5 MB (fichier brut) ; `nutrition_catalog.json` traité disponible dans `data/processed/` |
| **Action requise** | 1. Confirmer la licence sur la page DOI officielle. 2. Enregistrer la date de récupération (actuellement "unknown — legacy file" dans le manifest). 3. Déclarer `assets/data/nutrition_catalog.json` dans `pubspec.yaml`. 4. Créer un service de lookup nutritionnel pour remplacer les estimations LLM |
| **Phase bloquée** | Aucune phase bloquée (données présentes). Mais l'intégration in-app est bloquée par l'absence de déclaration dans `pubspec.yaml` |

---

## 2. USDA FoodData Central

| Attribut | Valeur |
|---|---|
| **Statut** | ❌ **Absent** — non téléchargé |
| **URL exacte** | https://fdc.nal.usda.gov/download-datasets/ (API : https://api.nal.usda.gov/fdc/v1/) |
| **Licence** | CC0 1.0 / domaine public |
| **Statut licence** | ✅ Vérifié depuis le guide API USDA — usage commercial autorisé, aucune restriction |
| **Utilité** | Étend la couverture nutritionnelle avec des profils détaillés et aliments de marque — complète CIQUAL pour les aliments internationaux et les produits packagés |
| **Taille estimée** | Variable selon les catégories sélectionnées ; dump complet = multi-GB. Un sous-ensemble filtré par catégorie est faisable via l'API |
| **Action requise** | 1. Sélectionner les catégories d'aliments cibles (ex. fruits, légumes, céréales, produits laitiers). 2. Obtenir une clé API USDA (côté serveur uniquement, ne jamais committer dans le repo). 3. Télécharger un sous-ensemble filtré. 4. Intégrer dans `nutrition_catalog.json` ou créer un service API séparé |
| **Phase bloquée** | Phase 2 (complétude IA nutritionnelle pour aliments non français) — non bloquant si CIQUAL seul suffit pour la cible marché francophone |

---

## 3. Open Food Facts (OFF)

| Attribut | Valeur |
|---|---|
| **Statut** | ❌ **Absent** — non téléchargé |
| **URL exacte** | https://world.openfoodfacts.org/ / https://static.openfoodfacts.org/data/ |
| **Licence** | Base de données : ODbL 1.0 ; faits individuels : Database Contents License ; images produits : CC BY-SA 3.0 |
| **Statut licence** | ⚠️ Obligations ODbL share-alike pour les bases dérivées — revoir avant toute redistribution. Les images nécessitent une vérification séparée des droits avant bundling |
| **Utilité** | Produits packagés avec codes-barres, marques, ingrédients — requis pour la fonctionnalité de scan code-barres (`barcode_scan_page.dart`) |
| **Taille estimée** | Dump complet = plusieurs GB ; appels API par code-barres = faisable en développement |
| **Action requise** | 1. Utiliser l'API par code-barres plutôt que le dump complet. 2. Revoir les obligations ODbL share-alike pour le modèle de redistribution de l'app. 3. Ne pas bundler les images sans vérification des droits. 4. Ajouter `mobile_scanner` dans `pubspec.yaml` pour activer la caméra de scan |
| **Phase bloquée** | Phase 2 (fonctionnalité scan code-barres) — bloquant |

---

## 4. Mendeley — Seven Fitness Exercises (Good/Bad Form)

| Attribut | Valeur |
|---|---|
| **Statut** | ❌ **Absent** — accès requis |
| **URL exacte** | https://data.mendeley.com/datasets/kgbb3yn47p (DOI : 10.17632/kgbb3yn47p.3) |
| **Licence** | CC BY 4.0 |
| **Statut licence** | ⚠️ CC BY 4.0 identifiée. Les droits à la vie privée / publicité des participants ne sont pas couverts par la licence seule — vérifier la documentation de consentement avant déploiement commercial |
| **Utilité** | Vidéos annotées de 7 exercices (bonne/mauvaise forme) pour 26 participants — dataset principal pour entraîner le modèle de classification de qualité de forme |
| **Taille estimée** | Non confirmée ; 26 participants × 7 exercices × plusieurs angles de caméra |
| **Action requise** | 1. Télécharger et inspecter le contenu. 2. Vérifier la documentation de consentement des participants. 3. Confirmer que le déploiement commercial est couvert. 4. Vérifier la capacité de stockage disponible. 5. Ne pas stocker dans le repo git — utiliser `data/raw/` avec `.gitignore` |
| **Phase bloquée** | **Phase 3 (modèle CV de classification de forme) — BLOQUANT** |

---

## 5. MM-Fit (Zenodo)

| Attribut | Valeur |
|---|---|
| **Statut** | ❌ **Absent** — accès requis |
| **URL exacte** | https://zenodo.org/records/7607736 |
| **Licence** | CC BY 4.0 |
| **Statut licence** | ⚠️ CC BY 4.0 identifiée. Droits des participants à vérifier séparément |
| **Utilité** | Données multimodales (RGB/profondeur + capteurs portables) d'entraînement — signal d'entraînement plus riche pour le comptage de répétitions et l'analyse de forme avancée |
| **Taille estimée** | **40,8 GB** (confirmé dans le registre Zenodo) |
| **Action requise** | 1. Évaluer la capacité disque et bande passante avant téléchargement. 2. Vérifier le consentement des participants. 3. Non recommandé pour téléchargement sans stockage dédié confirmé. 4. Évaluer si Mendeley suffit pour le POC |
| **Phase bloquée** | Phase 3 (CV avancé) — non bloquant si Mendeley suffit pour la démonstration initiale |

---

## 6. MediaPipe Pose Landmarker (Google)

| Attribut | Valeur |
|---|---|
| **Statut** | ❌ **Modèle task absent** de `assets/` — SDK à intégrer, pas un dataset à télécharger |
| **URL exacte** | https://developers.google.com/edge/mediapipe/solutions/vision/pose_landmarker |
| **Licence** | Apache 2.0 |
| **Statut licence** | ✅ Vérifié — open source, usage commercial autorisé |
| **Utilité** | Estimation de pose en temps réel sur 33 landmarks — moteur d'inférence principal pour `pose_sessions` ; remplace l'heuristique d'angles actuelle dans `pose_analysis.dart` |
| **Taille estimée** | Modèle Lite ~5 MB, Full ~25 MB, Heavy ~95 MB |
| **Action requise** | 1. Ajouter `google_mlkit_pose_detection` ou le package `mediapipe` Flutter dans `pubspec.yaml`. 2. Télécharger le fichier modèle task (ne pas committer dans git — trop volumineux). 3. Déclarer le modèle dans `pubspec.yaml` assets. 4. Documenter la version du modèle dans `pose_sessions.modelVersion`. 5. Déclarer `CAMERA` dans `AndroidManifest.xml` et `NSCameraUsageDescription` dans `ios/Runner/Info.plist`. 6. Supprimer ou implémenter `CameraPoseValidationService` (MethodChannel sans handler natif actuel = crash garanti) |
| **Phase bloquée** | **Phase 3 (analyse pose live) — BLOQUANT** |

---

## 7. Free Exercise DB (yuhonas)

| Attribut | Valeur |
|---|---|
| **Statut** | ✅ **Présent et vérifié** — `data/raw/free_exercise_db.json` (1 005 327 bytes, ~1 MB, 876 exercices) ; traité dans `data/processed/exercise_catalog.json` |
| **URL exacte** | https://raw.githubusercontent.com/yuhonas/free-exercise-db/main/dist/exercises.json |
| **Licence** | The Unlicense (domaine public pour le contenu du repo) |
| **Statut licence** | ✅ Catalogue vérifié. ⚠️ Les droits des images liées/embarquées nécessitent une vérification séparée par image avant bundling |
| **Utilité** | 876 exercices — noms, muscles sollicités, équipement, instructions, références d'images |
| **Taille** | ~1 MB ; 876 enregistrements |
| **Action requise** | 1. Ne pas supposer que les URLs d'images sont libres. 2. Déclarer `assets/data/exercise_catalog.json` dans `pubspec.yaml` (actuellement absent — P1-13). 3. Vérifier les droits individuels des images avant bundling |
| **Phase bloquée** | Aucune phase bloquée (données présentes). Intégration runtime bloquée par `pubspec.yaml` |

---

## 8. wger Exercise Metadata

| Attribut | Valeur |
|---|---|
| **Statut** | ✅ **Présent et vérifié** — `data/raw/wger_exerciseinfo.json` (7 307 650 bytes, ~7,3 MB, 979 exercices multilingues) |
| **URL exacte** | https://wger.de/api/v2/exerciseinfo/?limit=100 |
| **Licence** | Par enregistrement : CC0 1.0, CC BY-SA 3.0 ou CC BY-SA 4.0 |
| **Statut licence** | ⚠️ 821 enregistrements CC BY-SA 4.0 ✅ ; 132 CC BY-SA 3.0 ✅ ; 26 CC0 ✅ ; **95 enregistrements sans `license_author`** — ces 95 enregistrements ne peuvent pas être utilisés en production sans résolution de l'attribution |
| **Utilité** | 979 traductions multilingues (FR/EN) + associations musculaires — catalogue d'exercices avec metadata riche |
| **Taille** | ~7,3 MB ; 979 enregistrements |
| **Action requise** | 1. Identifier et marquer les 95 enregistrements sans `license_author`. 2. Contacter wger.de pour résoudre les attributions manquantes. 3. Exclure ces 95 enregistrements de la production jusqu'à résolution |
| **Phase bloquée** | Phase 2 (catalogue d'exercices multilingue) — blocage partiel pour 95 enregistrements |

---

## 9. wger Vidéos (métadonnées)

| Attribut | Valeur |
|---|---|
| **Statut** | ✅ **Métadonnées présentes** — `data/raw/wger_videos_all.json` (121 964 bytes) ; **aucun fichier vidéo téléchargé** |
| **URL exacte** | https://wger.de/api/v2/video/?limit=100 |
| **Licence** | CC BY-SA 4.0 par vidéo ; attribution à l'auteur "Goulart" requise |
| **Statut licence** | ⚠️ Métadonnées vérifiées. Droits individuels des MP4s à confirmer avant diffusion in-app. Conformité ShareAlike pour les œuvres dérivées à vérifier |
| **Utilité** | 176 démonstrations vidéo d'exercices (MP4, ~1,6 GB total déclaré) |
| **Taille estimée** | ~1,6 GB pour tous les fichiers vidéo |
| **Action requise** | 1. Télécharger uniquement après confirmation : (a) attribution par vidéo affichable in-app ; (b) conformité ShareAlike pour tout dérivé ; (c) droits d'apparence des tiers. 2. Les URLs `videoUrl` actuellement vides pour les 14 seeds (P1-9) pourront être alimentées après téléchargement |
| **Phase bloquée** | Phase 2 (démonstrations vidéo d'exercices) |

---

## 10. UI-PRMD

| Attribut | Valeur |
|---|---|
| **Statut** | ❌ **Absent** — planifié |
| **URL exacte** | https://www.idahofallshighered.org/vakanski/ui-prmd.html |
| **Licence** | PDDL 1.0 (domaine public) |
| **Statut licence** | ✅ Déclaré par les auteurs |
| **Utilité** | Données de mouvement de rééducation (Vicon/Kinect) — pertinence limitée pour les exercices de salle courants |
| **Taille estimée** | ~258 MB |
| **Action requise** | Évaluer si les mouvements de rééducation s'alignent avec le catalogue d'exercices de l'app avant téléchargement |
| **Phase bloquée** | Priorité basse — aucune phase actuelle bloquée |

---

## 11. Qualcomm QEVD

| Attribut | Valeur |
|---|---|
| **Statut** | ❌ **Rejeté** |
| **URL exacte** | https://www.qualcomm.com/developer/software/qevd-dataset |
| **Licence** | Qualcomm Data Research License (2025-02-25) |
| **Statut licence** | ❌ **Usage commercial interdit** — licence recherche uniquement |
| **Utilité** | Évaluation vidéo d'exercices |
| **Taille estimée** | Inconnue |
| **Action requise** | Aucune — rejeté. Ne pas utiliser dans un produit commercial |
| **Phase bloquée** | N/A |

---

## 12. Tableau de synthèse — Priorité d'acquisition

| Priorité | Dataset | Action immédiate | Phase |
|---|---|---|---|
| 🔴 Critique | `assets/data/exercise_catalog.json` dans `pubspec.yaml` | Déclarer dans `pubspec.yaml` (1 ligne) | P1-13 — débloque dès maintenant |
| 🔴 Critique | `assets/data/nutrition_catalog.json` dans `pubspec.yaml` | Déclarer dans `pubspec.yaml` + créer service lookup | Débloque calcul IA calories |
| 🔴 Critique | MediaPipe Pose Landmarker | Ajouter package Flutter + fichier modèle | Phase 3 CV |
| 🟠 Haute | Mendeley 7 Fitness Exercises | Télécharger + vérifier consentement | Phase 3 CV classification |
| 🟠 Haute | Open Food Facts (API) | Intégrer API + ajouter `mobile_scanner` | Phase 2 barcode |
| 🟡 Moyenne | wger vidéos MP4 | Télécharger après confirmation droits | Phase 2 vidéos |
| 🟡 Moyenne | wger 95 enregistrements sans auteur | Résoudre attribution | Phase 2 multilangue |
| 🟢 Basse | USDA FoodData Central | Sélectionner catégories + API key serveur | Phase 2 international |
| 🟢 Basse | MM-Fit | Évaluer stockage 40,8 GB | Phase 3 avancée |
| 🟢 Basse | UI-PRMD | Évaluer pertinence | Phase 3 basse priorité |
| ⛔ Rejeté | Qualcomm QEVD | Aucune action | — |
