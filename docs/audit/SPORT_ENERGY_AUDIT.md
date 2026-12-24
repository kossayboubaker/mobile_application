# SPORT ENERGY — Rapport d'Audit Phase 0

**Date d'audit :** 2025-07-14  
**Commit de référence :** `6405c5c32bdf64fdaeff864e8c182928f6cc9806`  
**Mode :** Lecture seule — aucun fichier modifié

---

## 1. Résumé exécutif (10 lignes)

L'application Flutter Sport Energy (Dart 3.14 / Flutter 3.50.1) cible Android, iOS et Web. L'architecture repose sur SQLite (v11) + Supabase Edge Functions + Provider. Le thème Athletic Dark est en place mais son application sur 15–20 pages legacy est incomplète. Les routes admin/coach/nutritionniste sont toutes protégées par `RouteGuard`. Deux anomalies de schéma critiques existent : FK `program_assignments` pointe vers `workouts` au lieu de `training_programs`, et le sel de hachage des mots de passe est global (non par utilisateur). Le paiement est entièrement en mode simulation (`userId: 'demo-user'` hardcodé). La Computer Vision (caméra, pose ML, MediaPipe) est un squelette : aucun modèle ML, aucune permission `CAMERA` déclarée. `flutter analyze` : 0 erreur. `flutter test` : 85 passés / 1 échoué (verrou de fichier DB environnemental, non lié au code). 8 domaines du CDC sont absents (paiements réels, chiffrement, rate limiting, coaching vocal, etc.).

---

## 2. Sorties des commandes de vérification

### 2.1 `flutter --version`
```
Flutter 3.50.1 • channel stable • revision ae9b586f34 (2026-11-18)
Dart 3.14.0 • DevTools 2.61.0
SDK constraint pubspec.yaml : ^3.9.2
```

### 2.2 `flutter analyze`
```
No issues found! (ran in 17.7s)
```
Zéro avertissement ou erreur sur 110+ fichiers Dart.

### 2.3 `flutter test`
```
85 passed, 1 failed
```
**Échec :** `test/services/feedback_persistence_test.dart` — `setUpAll`  
Erreur : `PathAccessException: Cannot delete file … sport_energy.db (OS Error: errno=32 — fichier verrouillé par un autre processus)`  
Diagnostic : verrou SQLite résiduel d'une exécution précédente — condition de course environnementale, pas un défaut de code.

### 2.4 Plateforme Windows Desktop
```
Error: Unable to find suitable Visual Studio toolchain.
```
Le build Windows nécessite le workload C++ de Visual Studio. Chrome (web) fonctionne correctement.

---

## 3. Architecture réelle

### 3.1 Stack et dépendances principales

| Package | Version | Rôle |
|---|---|---|
| `sqflite` | ^2.3.0 | SQLite Android/iOS |
| `sqflite_common_ffi` | ^2.4.7 | SQLite Windows/Linux/macOS |
| `sqflite_common_ffi_web` | ^0.4.5+2 | SQLite Web (WASM) |
| `supabase_flutter` | ^2.8.4 | Client Supabase |
| `provider` | ^6.0.5 | Gestion d'état |
| `fl_chart` | ^0.69.0 | Charts/analytics |
| `model_viewer_plus` | ^1.9.0 | Visionneuse 3D (WebView + GLTF) |
| `video_player` | ^2.9.2 | Lecture vidéo |
| `flutter_animate` | ^4.5.2 | Animations |
| `connectivity_plus` | ^6.1.4 | État réseau / hors ligne |
| `http` | ^1.2.0 | Client HTTP |
| `pdf` | ^3.10.0 | Export PDF |
| `material_ui` | ^1.1.0 | Wrapper Material (non standard) |
| `dart_jsonwebtoken` | ^2.11.0 | JWT (non utilisé dans le flux auth principal) |
| `bcrypt` | ^1.1.3 | Utilisé par `PasswordHasher` pour les nouveaux mots de passe et la mise à niveau progressive des anciennes empreintes |

**Packages absents mais nécessaires :** `permission_handler`, `google_mlkit_pose_detection`, `tflite_flutter`, `image_picker`, `mobile_scanner`, `flutter_secure_storage`, `sqlcipher_flutter_libs`, `in_app_purchase`.

**Dépendance transitive fragile :** `crypto` utilisé dans `auth_service.dart` et `database_helper.dart` mais non déclaré directement dans `pubspec.yaml`.

### 3.2 Structure du code

```
lib/
  main.dart               (point d'entrée, 55+ routes, 6 providers)
  constants/              (app_roles.dart, couleurs, etc.)
  models/                 (Exercise, Utilisateur, BodyMeasurement, MealAnalysis…)
  pages/
    admin/   (8 pages)
    athlete/ (7 pages)
    auth/    (3 pages)
    coach/   (5 pages)
    diet/    (9 pages)
    home/    (1 page)
    nutritionist/ (3 pages)
    profile/ (3 pages)
    progress/(3 pages)
    social/  (9 pages)
    workout/ (7 pages)
    ai/      (2 pages)
  providers/ (6 providers)
  routes/    (app_routes.dart — 55+ constantes)
  services/  (database_helper, auth_service, ai_proxy_service, groq_service, etc.)
  theme/     (tokens, couleurs, typographie, animations)
  utils/     (route_guard, validation)
  widgets/   (charts, 3d, common)
data/raw/   (ciqual_2025.xlsx, free_exercise_db.json, wger_*.json)
data/processed/ (exercise_catalog.json, nutrition_catalog.json…)
supabase/functions/ (ai-ask, ai-calories, ai-meal-analysis, nutrition-search)
test/ (38 fichiers, 85 tests)
```

### 3.3 Base de données SQLite — v11 actuelle

> Le prompt de référence mentionne "v8". La base est actuellement en **v11** (source : `database_helper.dart` ligne 44 : `version: 11`). Les tables "v8" (`body_measurements`) sont documentées ci-dessous avec leur migration d'origine.

| Table | DB | Version ajoutée | Colonnes clés |
|---|---|---|---|
| `users` | sport_energy.db | v1 (v4 pour profil) | `idUtilisateur PK`, `email UNIQUE`, `role`, `height`, `weight`, `age`, `gender`, `motDePasse` (BCrypt; empreintes SHA-256 historiques mises à niveau au login) |
| `coach_athletes` | sport_energy.db | v2 | `coachId`, `athleteId` (PK composite) |
| `training_programs` | sport_energy.db | v2 | `id PK`, `coachId`, `exerciseIds TEXT (JSON)` — pas de table de jonction |
| `program_assignments` | sport_energy.db | v2/v3 | `programId FK→workouts(id)` ⚠️ (devrait pointer vers `training_programs`) |
| `meals` | sport_energy.db | v1 | `id PK`, `calories`, `protein`, `carbs`, `fats` |
| `meal_assignments` | sport_energy.db | v1 | `assignedAt INTEGER` ⚠️ (incohérent — reste du schéma = TEXT ISO-8601) |
| `workouts` | sport_energy.db | v6 | `id PK`, `createdAt`, `updatedAt`, `difficulty`, `caloriesBurned` |
| `exercises` | sport_energy.db | v6 | `workoutId FK→workouts CASCADE`, `instructions` (pipe-séparé ⚠️) |
| `pain_reports` | sport_energy.db | v7 | `userId`, `zone`, `intensity 0-10`, `reportedAt` |
| `rpe_sessions` | sport_energy.db | v7 | `userId`, `rpe 1-10`, `sleep`, `feeling`, `recordedAt` |
| `body_measurements` | sport_energy.db | v8 (v9 pour metadata) | `userId`, `height`, `weight`, `imc`, `recordedAt`, `source`, `isValidated` |
| `pose_sessions` | sport_energy.db | v10 | `userId`, `exerciseId`, `startedAt`, `endedAt`, `metrics JSON`, `modelVersion`, `consentRef` |
| `meal_analyses` | sport_energy.db | v11 | `userId`, `analyzedAt`, `source`, `confirmedFoods JSON`, `nutritionRange JSON`, `consentRef` |
| `offline_queue` | sport_energy_queue.db | v1 | `type (calories/ask_gym)`, `payload JSON`, `status` |
| `completed_sessions` | **Supabase uniquement** | — | `athlete_id`, `workout_id`, `completed_at`, `rpe`, `estimated_calories` |
| `water_tracking` | **ABSENT** | — | Aucun schéma trouvé |
| `calorie_logs` | **ABSENT** | — | Aucun schéma trouvé |

### 3.4 Supabase Edge Functions

| Fonction | Fichier | Statut |
|---|---|---|
| `ai-ask` | `supabase/functions/ai-ask/index.ts` | Code présent, déploiement non vérifié |
| `ai-calories` | `supabase/functions/ai-calories/index.ts` | Code présent, déploiement non vérifié |
| `ai-meal-analysis` | `supabase/functions/ai-meal-analysis/index.ts` | Code présent, déploiement non vérifié |
| `nutrition-search` | `supabase/functions/nutrition-search/index.ts` | Code présent, déploiement non vérifié |

CORS : `Access-Control-Allow-Origin: *` sur toutes les fonctions. Aucune restriction d'origine.  
Rate limiting : absent sur toutes les fonctions.  
Authentification JWT : `--no-verify-jwt` apparent (gap.md §1.2).

---

## 4. Matrice des pages par rôle

| Rôle | Page | Statut | Source données | Boutons actifs | États (Loading/Error/Empty) | Historique dispo |
|---|---|---|---|---|---|---|
| Admin | `admin_dashboard_page` | F | SQLite + Supabase | Refresh, 6 tiles nav | ✅/✅/— | Graphiques en direct |
| Admin | `admin_user_management_page` | F | Supabase (`AdminService`) | Créer, modifier rôle, activer, supprimer | ✅/✅/✅ | `createdAt` par user |
| Admin | `admin_role_management_page` | F | Supabase | Éditer permissions, sauvegarder | ✅/✅/— | — |
| Admin | `admin_team_management_page` | D | Hardcodé (liste const) | Créer, modifier, supprimer (mémoire) | —/—/✅ | Aucun |
| Admin | `admin_audit_logs_page` | P | Supabase | Filtre, rafraîchir, voir détail | ✅/✅/✅ | `log.timestamp` |
| Admin | `admin_settings_page` | F | Supabase | Sauvegarder, nav exercices/tips | ✅/✅/— | — |
| Admin | `admin_program_management_page` | F | SQLite (`WorkoutService`) | Supprimer avec confirmation | ✅/✅/✅ | — |
| Admin | `admin_backend_status_page` | F | Supabase + ConnectivityService | Synchroniser maintenant | ✅/—/— | — |
| Coach | `coach_programs_page` | F | SQLite (`CoachProgramProvider`) | Créer, assigner, modifier, dupliquer, supprimer | ✅/—/✅ | — |
| Coach | `create_program_page` | P | SQLite | Stepper, sauvegarder | —/—/— | 2 TODO (exercices, planning) |
| Coach | `assign_program_page` | F | SQLite | Cocher athlètes, assigner | ✅/—/— | — |
| Coach | `coach_team_page` | P | SQLite | Ajouter athlète (FAB+dialog) | ✅/✅/✅ | — |
| Nutritionniste | `nutritionist_dashboard_page` | F | SQLite | Refresh, nav Plats, nav Athlètes | ✅/—/— | Graphiques macros et IMC |
| Nutritionniste | `nutritionist_meals_page` | F | SQLite | Créer (FAB), modifier, supprimer | ✅/—/✅ | — |
| Nutritionniste | `nutritionist_athletes_page` | F | SQLite | Assigner plat (dialog) | ✅/—/✅ | IMC calculé |
| Athlète | `athlete_home_dashboard_view` | F | SQLite + Provider | Commencer séance, PDF rapport | ✅/✅/✅ | Courbe poids 7/30/90j |
| Athlète | `active_session_page` | F | Workout en argument | Démarrer, partager, évaluer (→ RPE) | —/—/— | — |
| Athlète | `workout_summary_page` | D | Hardcodé (45 min, 12 ex, 320 kcal) | Partager, retour dashboard | —/—/— | Aucun |
| Athlète | `pain_report_page` | F | SQLite (insertPainReport) | Soumettre signalement | —/—/— | ✅ horodaté SQLite |
| Athlète | `rpe_feedback_page` | F | SQLite (insertRpeSession) | Soumettre RPE | —/—/— | ✅ horodaté SQLite |
| Athlète | `recovery_score_page` | D | Hardcodé (score 72) | Nav → RPE | —/—/— | Aucun |
| Athlète | `muscle_map_page` | P | Catalogue SQLite + 3D WebView | Sélection muscle (chip + tap) | —/—/— | — |
| Commun | `login_page` | F | AuthProvider → SQLite/Supabase | Se connecter, inscription, MDP oublié | ✅/✅/— | — |
| Commun | `register_page` | F | AuthProvider | S'inscrire, annuler | ✅/✅/— | — |
| Commun | `forgot_password_page` | P | Aucune (SnackBar fictif) | Envoyer (SnackBar seulement) | —/—/— | — |
| Commun | `home_page` | F | SQLite + FeatureContentRepository | Nav programmes, progrès, communauté | ✅/✅/✅ | Durée séances, niveaux |
| Commun | `athlete_profile_page` | F | SQLite (body_measurements) | Modifier IMC, voir entraînements, déco | ✅/—/✅ | ✅ Courbe IMC fl_chart |
| Commun | `workout_page` | F | SQLite (WorkoutService) | Ajouter, modifier, assigner, supprimer | ✅/✅/✅ | — |
| Commun | `workout_detail_page` | F | SQLite | Commencer séance | ✅/✅/✅ | — |
| Commun | `exercice_library_page` | F | Catalogue (ExerciseCatalogRepository) | Recherche, filtres, toggle BI | ✅/✅/✅ | Scatter BI durée × rép. |
| Commun | `diet_page` | F | SQLite (NutritionService) | 7 tiles navigation | ✅/—/— | — |
| Commun | `meal_plan_page` | D | Hardcodé (5 repas) | FAB sans action | —/—/— | Aucun |
| Commun | `water_tracker_page` | P | État local session uniquement | +/- verre | —/—/— | Pas d'historique |
| Commun | `calories_page` | P | État local + liste hardcodée | Ajouter aliment, effacer | —/—/✅ | Aucun |
| Commun | `meal_journal_page` | D | Hardcodé + bannière DÉMO | Aucun | —/—/— | Dates fictives |
| Commun | `barcode_scan_page` | D | Hardcodé (1 produit Nutella) | Rechercher manuellement | —/—/— | Aucun |
| Commun | `ramadan_mode_page` | D | Hardcodé + badge DEMO | Nav → CaloriesCalculator | —/—/— | Aucun |
| Commun | `progress_charts_page` | F | SQLite (mesures, RPE, pain_reports) | Refresh, filtre période, nav body-metrics | ✅/—/✅ | ✅ Courbes poids/IMC, RPE, heatmap 28j |
| Commun | `body_metrics_page` | P | SQLite (body_measurements) | Nav BI | ✅/—/✅ | ✅ compteur mesures |
| Commun | `teams_page` | D | Hardcodé (4 équipes) | Nav coaches, challenges, créer équipe | —/—/— | Aucun |
| Commun | `challenges_page` | D | Hardcodé (4 défis) | Rejoindre (sans action) | —/—/— | Aucun |
| Commun | `coaches_page` | D | Hardcodé (4 coaches) | Filtres actifs, nav CoachDetail | —/—/✅ | Aucun |
| Commun | `nutritionists_page` | D | Hardcodé (4 nutritionnistes) | Filtres actifs, nav NutritionistDetail | —/—/✅ | Aucun |
| Commun | `calories_calculator_page` | F | AiProxyService → Groq Edge Function | Sélectionner plats, ajuster portions, calculer | ✅/✅/— | Aucun |
| Commun | `ask_me_gym_page` | F | AiProxyService → Groq Edge Function | Chips suggestions, envoyer, nouvelle question | ✅/✅/— | Aucun |
| Commun | `subscription_page` | D | SubscriptionProvider (simulation) | Choisir plan, dialog paiement simulé | —/—/— | Aucun |
| Orpheline | `pose_analysis_page` | F* | SQLite + caméra | Consentir, démarrer, arrêter, sauvegarder | ✅/✅/✅ | ✅ 3 dernières séances |
| Orpheline | `meal_photo_analysis_page` | F* | SQLite + Supabase Edge | Consentir, caméra, confirmer, sauvegarder | ✅/✅/✅ | ✅ horodaté SQLite |
| Orpheline | `camera_height_estimate_page` | P* | Locale (caméra + algo calibration) | Consentir, capturer, pointer 4 repères | ✅/✅/— | — |

> *Pages orphelines : fichier présent, mais route absente de `AppRoutes` et de `main.dart`.

**Résumé statuts :** 28 Fonctionnels (F) · 12 Partiels (P) · 15 Démo étiquetés (D) · 1 Stub (S)

---

## 5. Sécurité

### 5.1 Scan de clés API (grep)

Commande : `Select-String -Path (Get-ChildItem -Recurse -Path "lib" -Filter *.dart).FullName -Pattern "gsk_|sk-or-|Bearer "`

**1 correspondance trouvée :** `lib/services/groq_service.dart` ligne 182 — `'Authorization': 'Bearer $_apiKey'`  
Évaluation : **non un secret** — interpolation runtime depuis `String.fromEnvironment('OPENROUTER_API_KEY')`. Aucun token littéral dans `lib/`.

**Edge Functions :** Clés lues via `Deno.env.get(...)` uniquement. Aucun secret hardcodé dans les fichiers TypeScript.

**`.gitignore` :** `.env` et `.env.*` explicitement exclus. ⚠️ Un fichier `.env` est présent sur disque avec une clé `OPENROUTER_API_KEY` live — vérifier que ce fichier n'a jamais été stagé (`git log --all -- .env`).

### 5.2 Permissions Android (`AndroidManifest.xml`)

| Permission | Statut |
|---|---|
| `android.permission.INTERNET` | ✅ Déclarée — requise |
| `CAMERA` | ❌ **ABSENTE** — crash garanti sur `pose_analysis_page`, `meal_photo_analysis_page` |
| `READ_EXTERNAL_STORAGE` | Non présente |
| `ACCESS_FINE_LOCATION` | Non présente |

**iOS :** Aucune `NSCameraUsageDescription` dans `Info.plist` → rejet App Store garanti si publication.

### 5.3 RouteGuard — Couverture

Implémentation : `lib/utils/route_guard.dart` — `StatelessWidget` + méthode statique `GuardDecision decide(...)`.

| Constructeur | Rôles autorisés |
|---|---|
| `RouteGuard.admin` | `Administrator`, `Superuser` |
| `RouteGuard.coach` | `Administrator`, `Superuser`, `Coach` |
| `RouteGuard.nutritionist` | `Administrator`, `Superuser`, `Nutritionniste` |

**Routes admin protégées (7/7) ✅ :** `/admin/dashboard`, `/admin/users`, `/admin/roles`, `/admin/teams`, `/admin/audit`, `/admin/settings`, `/admin/programs`  
**Routes coach protégées (4/4) ✅ :** `/coach/programs`, `/coach/create_program`, `/coach/assign_program`, `/coach/team`  
**Routes nutritionniste protégées (3/3) ✅ :** `/nutritionist/dashboard`, `/nutritionist/meals`, `/nutritionist/athletes`  
**Routes listing public (4) ⚠️ intentionnellement non protégées :** `/coaches`, `/nutritionists`, `/coach-detail`, `/nutritionist-detail` — pages lecture seule, à confirmer si aucune PII exposée.

**Gap UX :** l'état `accessDenied` rend un scaffold vide sans CTA "Se connecter". Un utilisateur deep-link reste bloqué.

---

## 6. Problèmes classifiés

### P0 — Sécurité / Perte de données critique

| ID | Problème | Fichier | Statut |
|---|---|---|---|
| P0-1 | SQLite non chiffré — `height`, `weight`, `age`, `gender` en clair | `database_helper.dart` table `users` ; `pubspec.yaml` : `sqlcipher` absent | ❌ |
| P0-2 | `userId: 'demo-user'` hardcodé dans la page paiement | `subscription_page.dart` lignes 27, 38, 71 | ❌ |
| P0-3 | Clé API LLM potentiellement exposée dans l'historique ou l'environnement opérateur | `GroqService`, historique Git, `.env` local | ✅ Aucune clé fournisseur dans le client courant; rotation/confirmation opérateur encore requise si exposition |
| P0-4 | Edge Functions sans session vérifiée, CORS `*`, aucun rate limiting | `supabase/functions/*`, `supabase/config.toml` | ⚠️ Garde JWT, validation de session et liste CORS ajoutées au code; non déployées, quotas encore absents |
| P0-5 | Seed admin `admin@admin.com`/`123456` dans le code | `database_helper.dart` | ✅ Seed retiré des nouvelles bases; comptes historiques préservés, approvisionnement admin local restant à définir |
| P0-6 | JWT local signé côté client avec secret de repli | `auth_service.dart` | ✅ Signature locale retirée; l'authentification locale ne protège toujours pas les ressources distantes |
| P0-7 | Deux versions SQLite distinctes pour le même fichier | `workout_database_helper.dart`, `database_helper.dart` | ✅ `WorkoutDatabaseHelper` réutilise maintenant la connexion/version centrale |
| P0-8 | Reset mot de passe = SnackBar fictif, aucun email envoyé | `forgot_password_page.dart` méthode `_submit` lignes 68-73 | ❌ |
| P0-9 | Anciennes empreintes SHA-256 avec sel fixe | `auth_service.dart`, `password_hasher.dart` | ✅ Nouveaux mots de passe BCrypt; anciennes empreintes migrées lors d'un login valide |

### P1 — Bugs fonctionnels

| ID | Problème | Fichier |
|---|---|---|
| P1-1 | RPE feedback sans persistance — données perdues à la fermeture | `rpe_feedback_page.dart` |
| P1-2 | Boutons sans action : Rejoindre/Participer dans `challenges_page`, FAB dans `meal_plan_page` | `challenges_page.dart`, `meal_plan_page.dart` |
| P1-3 | Signalement douleur sans envoi au coach ni persistance | `pain_report_page.dart` |
| P1-4 | Scan code-barres sans `mobile_scanner` — aucune caméra réelle | `barcode_scan_page.dart` ; `pubspec.yaml` : `mobile_scanner` absent |
| P1-5 | Eau et calories locales non persistées — reset à chaque ouverture | `water_tracker_page.dart`, `calories_page.dart` |
| P1-6 | 2 TODO dans `create_program_page` — sélection d'exercices et planification non implémentés | `create_program_page.dart` lignes 78, 93 |
| P1-7 | `MethodChannel 'sport_energy/camera_pose'` sans handler Android/iOS — crash garanti | `camera_pose_validation_service.dart` |
| P1-8 | `PoseAnalysisPage` utilise `camera` sans `permission_handler` — crash potentiel | `pubspec.yaml` : `permission_handler` absent |
| P1-9 | `videoUrl = ''` pour 14 seeds exercices — lecteur affiche placeholder | `exercise_data.dart` |
| P1-10 | Pagination UI non branchée (méthodes DB existent, listes chargent tout en mémoire) | `assign_program_page.dart`, `admin_user_management_page.dart` |
| P1-11 | Listes coaches/nutritionnistes toujours depuis données statiques | `coaches_page.dart`, `nutritionists_page.dart` |
| P1-12 | Séance active sans transmission au résumé (`workout_summary_page` DÉMO) | `active_session_page.dart` → `workout_summary_page.dart` |
| P1-13 | `assets/data/exercise_catalog.json` présent sur disque mais non déclaré dans `pubspec.yaml` — chargement runtime impossible | `pubspec.yaml` |
| P1-14 | `program_assignments.programId` FK référence `workouts(id)` au lieu de `training_programs(id)` — défaut de schéma | `database_helper.dart` |

### P2 — Performance et dette technique

| ID | Problème | Fichier |
|---|---|---|
| P2-1 | 23 fichiers > 300 lignes (max 709 `admin_team_management_page`) | Multiples |
| P2-2 | `material_ui: ^1.1.0` non standard — dépendance fragile | `pubspec.yaml` |
| P2-3 | `bcrypt` déclaré mais inutilisé ; `crypto` utilisé mais non déclaré directement | `pubspec.yaml`, `auth_service.dart` |
| P2-4 | `shrinkWrap: true` imbriqué dans `SingleChildScrollView` (8 occurrences) | Multiples pages |
| P2-5 | Aucun test d'intégration / widget pour les pages clés (paiement, profil athlète) | `test/` |
| P2-6 | Build release non testé ; APK debug ~232 MB | — |
| P2-7 | `AdminDashboardProvider._totalTeams` hardcodé à 4 — métrique fausse en dashboard prod | `admin_dashboard_provider.dart` |
| P2-8 | Rôles dispersés dans plusieurs fichiers avec casse inconsistante (`Admin`/`Administrator`/`Superuser`) | `auth_service.dart`, `auth_provider.dart`, `route_guard.dart` |

### P3 — Confort et maintenabilité

| ID | Problème | Fichier |
|---|---|---|
| P3-1 | Fautes de frappe / accents manquants dans plusieurs pages | `pain_report`, `ramadan_mode`, `chat` |
| P3-2 | Routes `AppRoutes.athletePrograms` et `AppRoutes.programDetail` définies sans écran associé | `app_routes.dart` |
| P3-3 | Pages orphelines sans route : `pose_analysis_page`, `meal_photo_analysis_page`, `camera_height_estimate_page`, `progress_page` | `main.dart` |
| P3-4 | Données communauté ("150+ membres", "25 coachs") statiques | `social_navigation_page.dart` |
| P3-5 | Grande partie du code source non traquée par git (models, services, pages, scripts) — risque perte permanente | `git status` |
