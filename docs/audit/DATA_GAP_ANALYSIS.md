# DATA GAP ANALYSIS — Sport Energy

**Date d'audit :** 2025-07-14  
**Commit de référence :** `6405c5c32bdf64fdaeff864e8c182928f6cc9806`  
**Mode :** Lecture seule — aucun fichier modifié

---

## 1. Tableau Fonctionnalité CDC → État actuel → Gap → Effort estimé

| Fonctionnalité CDC | État actuel | Gap identifié | Effort estimé |
|---|---|---|---|
| Base nutritionnelle CIQUAL/USDA (§6.2) | `tunisian_dishes_data.dart` : 30+ plats tunisiens, valeurs estimées non sourcées. `nutrition_catalog.json` : 3 484 entrées CIQUAL présentes dans `data/processed/` mais non intégrées in-app | Valeurs kcal calculées par LLM au lieu d'une lookup CIQUAL ; aucun accès runtime à `nutrition_catalog.json` | 3–5 j (intégration + service de lookup) |
| Calculateur calories avec portions (§6.3) | `calories_calculator_page.dart` opérationnel : slider portion, calcul `kcal = kcalPer100g × portionG / 100` | Source kcal = fallback LLM ou table hardcodée, pas CIQUAL | 2–3 j (brancher nutrition_catalog.json) |
| Output JSON structuré par plat (§6.4) | Edge Functions exigent JSON strict. `AiProxyService` opérationnel | Fallback `GroqService` Dart utilise encore lookup simpliste ; validation du schéma JSON uniquement dans Edge Functions | 1–2 j |
| Historique repas / journal (§6.5) | `meal_journal_page.dart` = DÉMO (bannière orange explicite), données hardcodées non persistées | Table `meal_analyses` présente en DB v11 ; page non branchée sur la table SQLite | 2–3 j |
| Quota utilisateur / rate limiting IA (§7.3) | Absent sur toutes les Edge Functions | CORS `*`, `--no-verify-jwt`, aucun rate limiting — quota IA consommable par quiconque connaît l'URL | 2–3 j (Supabase RLS + rate limiting) |
| Cache FAQ côté backend (§7.4) | `cached: false` hardcodé dans les Edge Functions | Aucun cache implémenté | 1–2 j |
| SQLite chiffré (§7.5) | `sqlcipher` absent de `pubspec.yaml` ; `flutter_secure_storage` absent | Données de santé (`height`, `weight`, `age`, `gender`) en clair | 3–5 j (sqlcipher + migration) |
| Paiements réels / stores (§8) | `payment_service.dart` : `[DEMO]` explicite, `Future.delayed`, URL factice ; `in_app_purchase` absent | 0 transaction effective. `userId: 'demo-user'` hardcodé dans `subscription_page.dart` lignes 27, 38, 71 | 10–15 j |
| Carte musculaire 3D — sélection réelle (§9) | `muscle_map_page.dart` existe, `Astronaut.glb` démo | Aucun GLB anatomique humain libre ; `model_viewer_plus` (WebView) ne supporte pas le raycasting | 8–12 j |
| Analyse photo repas (§10) | `meal_photo_analysis_page.dart` + `meal_analysis_service.dart` présents | `image_picker` absent de `pubspec.yaml` ; page orpheline (aucune route dans `main.dart`) | 1–2 j |
| Scan code-barres (§10) | `barcode_scan_page.dart` existe | `mobile_scanner` absent de `pubspec.yaml` ; données = 1 produit Nutella hardcodé | 2–3 j |
| Score récupération réel (§10) | `recovery_score_page.dart` = score 72 hardcodé + bannière DÉMO | Package `health` / Health Connect absent ; aucune intégration wearable | 5–8 j |
| Programme adaptatif / RPE → charge (§10) | `rpe_feedback_page.dart` collecte RPE ; données persistées en SQLite | Aucun algorithme d'adaptation du programme ; RPE collecté mais non consommé | 8–10 j |
| Coaching vocal (§10) | Absent | Aucune dépendance audio, aucune page | 5–7 j |
| Photos de progression (§10) | Absent | `image_picker` absent | 2–3 j (après ajout image_picker) |
| Rapport hebdomadaire IA PDF (§10) | `pdf_service.dart` présent | Rapport hebdomadaire IA = absent | 3–5 j |
| Hors ligne complet séances (§7.6) | File hors ligne IA OK (`offline_queue_service.dart`) ; séances Supabase : drop silencieux si hors ligne | `completed_sessions` sans fallback local (`session_sync_repository.dart` lignes 55-60) | 3–5 j |
| Reset mot de passe réel (§5) | `forgot_password_page.dart` : SnackBar fictif, aucun email | Aucun appel `SupabaseService.resetPassword` ni SMTP | 1 j (via Supabase Auth) |

---

## 2. Tables DB v11 → KPI → Historique → Données manquantes

| Table | KPI disponibles | Historique activé | Données manquantes / Gaps |
|---|---|---|---|
| `users` | Nb utilisateurs actifs, répartition par rôle, distribution IMC | `createdAt` TEXT ISO-8601 ✅ | Données de santé en clair (P0-1) ; sel de hachage fixe (P0-9) ; seed admin hardcodé (P0-5) |
| `coach_athletes` | Athlètes par coach, charge coach | Aucune colonne date | Date d'assignation absente → impossible de tracer l'évolution des relations |
| `training_programs` | Programmes par coach, répartition par objectif | Aucune colonne date | Date de création absente ; `exerciseIds` en JSON sans intégrité référentielle |
| `program_assignments` | Assignations par athlète, timeline | `assignedAt` TEXT ISO-8601 ✅ | FK pointe vers `workouts(id)` au lieu de `training_programs(id)` — anomalie de schéma (P1-14) |
| `meals` | Distribution macros, densité calorique | Aucune colonne date | Valeurs nutritionnelles = estimées, non sourcées CIQUAL |
| `meal_assignments` | Repas par athlète, taux d'assignation | `assignedAt` INTEGER (epoch) ⚠️ | Incohérence de type avec le reste du schéma (TEXT ISO-8601) → bugs de tri/comparaison |
| `workouts` | Répartition par difficulté, durée moyenne, calories brûlées | `createdAt`, `updatedAt` ✅ | `videoUrl = ''` pour tous les seeds (P1-9) |
| `exercises` | Distribution par catégorie, sets × reps | Aucune colonne date | `instructions` pipe-séparé sans échappement — corruption si `\|` dans le texte |
| `body_measurements` | Tendance IMC, progression poids, source de mesure | `recordedAt` TEXT ISO-8601 ✅ | Pas de FK explicite vers `users` ; `isValidated` non consommé par l'UI |
| `pain_reports` | Fréquence par zone, tendance intensité | `reportedAt` TEXT ISO-8601 ✅ | Pas d'envoi au coach (`pain_report_page.dart` : formulaire local uniquement — P1-3) |
| `rpe_sessions` | RPE moyen par semaine, risque surentraînement | `recordedAt` TEXT ISO-8601 ✅ | RPE collecté mais non consommé par l'algorithme adaptatif (CDC §10) |
| `pose_sessions` | Qualité des répétitions, évolution confiance | `startedAt`, `endedAt` ✅ | Aucun modèle ML — `modelVersion` = stub ; `CameraPoseValidationService` = MethodChannel sans handler natif |
| `meal_analyses` | Apport calorique, tendance macros, ratio photo/manuel | `analyzedAt` TEXT ISO-8601 ✅ | `meal_photo_analysis_page` orpheline (aucune route) ; `image_picker` absent |
| `offline_queue` | Profondeur file, taux d'échec, type (calories/ask_gym) | `createdAt` TEXT ISO-8601 ✅ | Couverture limitée à l'IA — séances offline non couvertes |
| `completed_sessions` (Supabase) | Fréquence d'entraînement, durée, RPE post-séance | `completed_at` TEXT ISO-8601 ✅ | Drop silencieux si hors ligne ; `workout_summary_page` DÉMO (données non transmises) |
| `water_tracking` | **ABSENT** — aucune table | — | Schéma, service et modèle manquants — `water_tracker_page` utilise état local uniquement |
| `calorie_logs` | **ABSENT** — aucune table | — | Schéma, service et modèle manquants — `calories_page` utilise état local uniquement |

---

## 3. Datasets requis par phase avec statut

| Phase | Dataset | Statut sur disque | Statut dans app | Bloque la phase ? |
|---|---|---|---|---|
| **Phase 0 (audit)** | — | — | — | Non |
| **Phase 1 (fondations)** | CIQUAL 2025 (ANSES) | ✅ Présent — `data/raw/ciqual_2025.xlsx` (1,5 MB, 3 484 aliments) ; traité dans `data/processed/nutrition_catalog.json` | ❌ Non intégré in-app — `nutrition_catalog.json` absent de `pubspec.yaml` assets | Oui (lookup nutritionnel) |
| **Phase 1** | Free Exercise DB (yuhonas) | ✅ Présent — `data/raw/free_exercise_db.json` (1 MB, 876 exercices) ; traité dans `data/processed/exercise_catalog.json` | ⚠️ Partiel — `assets/data/exercise_catalog.json` présent mais non déclaré dans `pubspec.yaml` | Oui (catalogue exercices) |
| **Phase 2 (nutrition IA)** | USDA FoodData Central | ❌ Absent — non téléchargé | ❌ Absent | Non (CIQUAL couvre marché français ; USDA pour aliments internationaux) |
| **Phase 2** | Open Food Facts | ❌ Absent — non téléchargé | ❌ Absent | Oui (fonctionnalité scan code-barres) |
| **Phase 2** | wger exercise metadata | ✅ Présent — `data/raw/wger_exerciseinfo.json` (7,3 MB, 979 exercices multilingues) | ❌ Non intégré | ⚠️ Partiel (95 enregistrements sans `license_author` bloquent l'utilisation prod) |
| **Phase 2** | wger vidéos (métadonnées) | ✅ Métadonnées — `data/raw/wger_videos_all.json` (122 KB) | ❌ Aucun fichier MP4 téléchargé | Oui (démonstrations vidéo d'exercices) |
| **Phase 3 (CV — analyse posture)** | Mendeley "Seven Fitness Exercises" | ❌ Absent — accès requis | ❌ Absent | **Oui — bloque modèle de classification forme** |
| **Phase 3** | MM-Fit (Zenodo) | ❌ Absent — 40,8 GB, accès requis | ❌ Absent | Non-bloquant pour POC si Mendeley suffit |
| **Phase 3** | MediaPipe Pose Landmarker | ❌ Modèle task absent de `assets/` | ❌ Absent | **Oui — bloque inference pose ML** |
| **Phase 3** | UI-PRMD | ❌ Absent — planifié | ❌ Absent | Non (mouvements rééducation, priorité basse) |
| **Rejeté** | Qualcomm QEVD | — | — | Licence recherche uniquement, usage commercial interdit |
| **Phase 2** | RepDB Free | ❌ Absent — planifié | ❌ Absent | Non-bloquant (complément Free Exercise DB) |

### Résumé datasets

| Statut | Nombre | Datasets |
|---|---|---|
| ✅ Présent et traité | 3 | CIQUAL 2025, Free Exercise DB, wger metadata |
| ✅ Métadonnées seulement | 1 | wger vidéos |
| ❌ Absent (à acquérir) | 5 | USDA FDC, Open Food Facts, Mendeley, MM-Fit, UI-PRMD |
| ❌ Absent (SDK, non dataset) | 1 | MediaPipe Pose Landmarker |
| ❌ Rejeté | 1 | Qualcomm QEVD |

---

## 4. Données fictives non étiquetées restantes

| Page / Fichier | Type de données | Étiquetage actuel | Action requise |
|---|---|---|---|
| `meal_journal_page.dart` | Total semaine (DÉMO) | ✅ Bannière "Données de démonstration" | — |
| `workout_summary_page.dart` | 45 min, 12 exercices, 320 kcal | ✅ Bannière présente | — |
| `body_metrics_page.dart` | IMC 23.7, masse grasse | ✅ Bannière "DÉMO — aucune donnée réelle" | — |
| `recovery_score_page.dart` | Score 72 codé | ✅ Bannière DÉMO | — |
| `barcode_scan_page.dart` | 1 produit Nutella | ⚠️ **Non étiqueté** — l'UI dit "Pointez votre caméra" (trompeur) | Ajouter bannière DÉMO |
| `subscription_page.dart` | userId 'demo-user', transaction DEMO_ | ✅ Bannière DEMO visible | — |
| `tunisian_dishes_data.dart` kcal | Valeurs estimées, source non CIQUAL | ⚠️ **Non signalé** à l'utilisateur | Brancher sur `nutrition_catalog.json` ou afficher avertissement source |
| `challenges_page.dart` | 3 défis statiques | ⚠️ **Non étiqueté** comme DÉMO | Ajouter bannière DÉMO |
| `coaches_page.dart`, `nutritionists_page.dart` | Profils statiques | ⚠️ **Non étiquetés** comme fictifs | Ajouter bannière ou brancher sur données réelles |
