# Phase 0 — Audit Architecture Réelle V2

Workspace : `c:\Users\kossa\OneDrive\Desktop\mobile_application` — application Flutter **Sport Energy** (package `projetmobile`, SDK Dart `^3.9.2`). Branche courante au moment de l'audit : `phase/1-data-preparation` (base : `main` @ c032f04, + commits Phase 1 data `4fa79e5`, `5bfc3db`).

Aucune modification de code. Ce document est un constat de l'état réel du code.

---

## 1. `pubspec.yaml` — Dépendances, versions, compatibilité

- `name: projetmobile`, `version: 0.1.0`, `environment: sdk: ^3.9.2` (Dart 3.9, Flutter ≥ 3.35 compatible).
- **18 dépendances runtime** + 3 dev-dépendances.

| Package | Version | Rôle | Remarques |
|---|---|---|---|
| `flutter` (sdk) | — | Framework | — |
| `provider` | ^6.1.5 (déclaré 6.0.5) | State management | `ChangeNotifierProvider` dans `main.dart` |
| `sqflite` | ^2.3.0 | SQLite mobile | — |
| `sqflite_common_ffi` | ^2.4.7 | SQLite desktop (tests + Windows) | init dans `main.dart` et `DatabaseHelper` |
| `path` / `path_provider` | ^1.8.3 / ^2.1.0 | Chemins DB & PDF | — |
| `http` | ^1.2.0 | Appels LLM directs (GroqService) | **clé API côté client = risque** |
| `supabase_flutter` | ^2.8.4 | Backend (auth, DB, edge functions) | **NOUVEAU** — config via `--dart-define` (`SUPABASE_URL`, `SUPABASE_ANON_KEY`) |
| `connectivity_plus` | ^6.1.4 | Détection réseau | **NOUVEAU** — `ConnectivityService` |
| `model_viewer_plus` | ^1.9.0 | Rendu 3D (`<model-viewer>`, WebGL) | **NOUVEAU** — `Model3dViewer`, muscle map 3D |
| `uuid` | ^4.5.1 | IDs | — |
| `bcrypt` | ^1.1.3 | Hash mots de passe | — |
| `dart_jsonwebtoken` | ^2.11.0 | JWT local | secret `--dart-define JWT_SECRET`, défaut `dev-secret-change-in-production` |
| `pdf` | ^3.10.0 | Rapport PDF athlète | — |
| `share_plus` | ^13.3.1 | Partage PDF | — |
| `intl` | ^0.20.2 | Formatage dates | — |
| `url_launcher` | ^6.1.11 | Liens externes | — |
| `material_ui` | ^1.1.0 | Import remplace `material` dans plusieurs fichiers | ⚠ package non standard, s'il disparaît de pub, build cassé |

Dev : `flutter_test`, `flutter_lints` ^5.0.0, `webview_flutter_platform_interface` ^2.15.1 (dev, utilisé indirectement par model_viewer_plus).

Points de compatibilité / risque :
- Aucune dépendance `camera`, `video_player`, `tflite`/`mediapipe`, `fl_chart`, `go_router` : **les Phases 2/3/5/6 (vidéos, 3D avancée, Computer Vision, graphiques) n'ont aucune base technique installée**.
- `material_ui` 1.1.0 est un wrapper de Material ; usage incohérent avec `flutter/material.dart` dans le code.
- Pas de `mocktail`/`mockito` : les tests existants sont surtout des tests unitaires purs + quelques tests de services.

## 2. Cartographie des fichiers Dart

**117 fichiers Dart dans `lib/`, 18 dans `test/`**, plus 2 edge functions TypeScript dans `supabase/functions/`.

| Répertoire | Fichiers | Contenu / rôle |
|---|---|---|
| `lib/` (racine) | 1 | `main.dart` (MultiProvider, routes, MainNavigation, SocialNavigationPage) |
| `lib/constants/` | 1 | `app_roles.dart` (rôles) |
| `lib/data/` | 2 | `dishes_data.dart`, `tunisian_dishes_data.dart` (données statiques plats/Plats tunisiens, pour calcul calories) |
| `lib/models/` | 8 | `utilisateur`, `workout`, `exercise`, `training_program`, `meal`, `diet`, `subscription`, `audit_log` |
| `lib/pages/` (racine) | 2 | `exercise_detail_page.dart`, `subscription_page.dart` |
| `lib/pages/auth/` | 3 | login, register, forgot_password |
| `lib/pages/home/` | 1 | `home_page.dart` |
| `lib/pages/workout/` | 5 | workout_page, workout_detail, seance_detail, exercice_library, exercice_detail |
| `lib/pages/diet/` | 8 | diet, meal_plan, meal_journal, nutrition_tips, water_tracker, calories, ramadan_mode, barcode_scan |
| `lib/pages/progress/` | 3 | progress, progress_charts, body_metrics |
| `lib/pages/social/` | 8 | teams, team_detail, create_team, chat, challenges, coaches, coach_detail, nutritionists, nutritionist_detail |
| `lib/pages/coach/` | 5 | coach_team, coach_programs, create_program, assign_program (+dialog) |
| `lib/pages/admin/` | 8 | dashboard, users, roles, teams, audit, settings, programs, backend_status |
| `lib/pages/nutritionist/` | 3 | dashboard, meals, athletes |
| `lib/pages/athlete/` | 7 | active_session, workout_summary, muscle_map, pain_report, rpe_feedback, recovery_score, athlete_home_dashboard_view |
| `lib/pages/ai/` | 2 | ask_me_gym_page, calories_calculator_page |
| `lib/pages/profile/` | 2 | profile_page, athlete_profile_page |
| `lib/providers/` | 6 | voir §4 |
| `lib/services/` | 18 | voir §5 |
| `lib/routes/` | 1 | `app_routes.dart` (constantes de routes) |
| `lib/theme/` | 3 | colors, text_styles, theme (dark/anthracite/lime) |
| `lib/widgets/` | 10 + 7 sous-rép | action_button, add_edit_workout_dialog, diet_card, exercise_card, imc_card, social_button, sport_category_card, stat_card, workout_card, + admin/ (1), auth/ (1), coach/ (2), common/ (7 : connectivity_banner, error_widget, loading_indicator, model_3d_viewer, premium_guard, sport_energy_ui, sport_image) |
| `test/` | 18 | models (5 : dish, imc, imc_bounds, subscription, utilisateur), data (1), providers (2 : auth, coach_program), services (7 : ai_proxy, connectivity, groq, offline_queue, session_sync, supabase, workout_service), utils (1), widgets (2 : model_3d_viewer, workout_ui) |
| `supabase/` | 2 + README | edge functions `ai-ask`, `ai-calories` (+ deno.json, .temp/ = fichiers CLI jetables) |

Remarque : `test/utils/validation_test.dart` existe mais `lib/utils/` n'existe pas — test à vérifier (peut référencer un fichier absent → risque d'échec `flutter test`).

## 3. Routes (exhaustif)

Deux sources : `lib/routes/app_routes.dart` (constantes) et la table `routes:` de `MaterialApp` dans `main.dart`. La table contient ~55 entrées ; `AppRoutes` définit ~55 constantes, dont certaines **non enregistrées** dans `routes:`.

| Route | Écran | Enregistrée |
|---|---|---|
| `/login` (home si non auth) | LoginPage | ✅ |
| `/register` | RegisterPage | ✅ |
| `/forgot-password` | ForgotPasswordPage | ✅ |
| `/home` | MainNavigation | ✅ |
| `/profile` | AthleteProfilePage ou ProfilePage selon rôle | ✅ (builder conditionnel) |
| `/workouts` | WorkoutPage (ou HomePage si pas autorisé) | ✅ |
| `/workout/detail` | WorkoutDetailPage (args: id) | ✅ |
| `/seance/detail` | SeanceDetailPage (args: id) | ✅ |
| `/exercice/library` | ExerciceLibraryPage | ✅ |
| `/exercice/detail` | ExerciceDetailPage (args: id) | ✅ |
| `/diet`, `/meal-plan`, `/nutrition-tips`, `/water-tracker`, `/calories` | DietPage, MealPlanPage, NutritionTipsPage, WaterTrackerPage, CaloriesPage | ✅ |
| `/diet/meal-journal` | MealJournalPage | ✅ |
| `/diet/barcode-scan` | BarcodeScanPage | ✅ |
| `/progress` | ProgressPage | ✅ (via AppRoutes? non — pas dans routes: !) ⚠ |
| `/progress-charts` | ProgressChartsPage | ✅ |
| `/performance/statistiques` | ProgressChartsPage (alias) | ✅ |
| `/body-metrics` | BodyMetricsPage | ✅ |
| `/teams`, `/team-detail` (args), `/create-team`, `/chat`, `/challenges` | Pages social | ✅ |
| `/coaches`, `/coach-detail` (args: Coach), `/nutritionists`, `/nutritionist-detail` (args: Nutritionist) | Pages pros | ✅ |
| `/coach/programs`, `/coach/create_program`, `/coach/assign_program` (args), `/coach/team` | Pages coach | ✅ |
| `/admin/dashboard`, `/admin/users`, `/admin/roles`, `/admin/teams`, `/admin/audit`, `/admin/settings`, `/admin/programs` | Pages admin | ✅ |
| `/admin/backend-status` (AppRoutes.adminBackendStatus) | AdminBackendStatusPage | ✅ |
| `/athlete/calories-calculator`, `/athlete/ask-me-gym` | Pages IA | ✅ |
| `/athlete/active_session` (args: Workout) | ActiveSessionPage | ✅ |
| `/athlete/workout_summary` | WorkoutSummaryPage | ✅ |
| `/athlete/pain-report` | PainReportPage | ✅ |
| `/athlete/rpe-feedback` | RpeFeedbackPage | ✅ |
| `/athlete/recovery-score` | RecoveryScorePage | ✅ |
| `/athlete/muscle-map` (AppRoutes.muscleMap) | MuscleMapPage | ✅ |
| `/ramadan-mode` | RamadanModePage | ✅ |
| `/nutritionist/dashboard`, `/nutritionist/meals`, `/nutritionist/athletes` | Pages nutritionniste | ✅ |
| `/subscription` (AppRoutes.subscription) | SubscriptionPage | ✅ |
| `AppRoutes.progress` (`/progress`) | ProgressPage | ⚠ constante définie? non — pas de const progress dans AppRoutes ; `/progress` absent de la table `routes:` de main.dart → navigation via Navigator.push probablement |
| `AppRoutes.athletePrograms`, `AppRoutes.programDetail` | — | ⚠ constantes définies mais **aucun écran ni entrée routes:** |
| `AppRoutes.forgotPassword`, autres | — | ✅ |

Navigation secondaire : `MainNavigation` (bottom nav, 4 onglets max selon rôle : Home, Workouts, Profil, Admin) ; `SocialNavigationPage` (page "Communauté" — **widget orphelin, statistiques communautaires codées en dur : '150+ membres', '25 coachs'… = données factices**) ; navigation par `MaterialPageRoute` direct dans plusieurs pages.

## 4. Providers (6)

| Provider | Responsabilité | État |
|---|---|---|
| `AuthProvider` | Session utilisateur (register/login/logout), expose `user`, `canManageWorkouts` (rôles admin/superuser/coach) | **Réel** — délègue à AuthService (SQLite + JWT local). ⚠ Pas d'auth Supabase côté login ; Supabase initialisé mais pas utilisé pour l'auth |
| `SubscriptionProvider` | État abonnement premium | **Démo** — `loadSubscription` = `Future.delayed(200ms)` puis `Subscription.free()` (commentaire [DEMO] dans le code). Paiement Konnect/Stripe = simulation (voir PaymentService) |
| `AdminDashboardProvider` | Stats dashboard admin | **Partiel** — totalUsers réel (SQLite) ; `_totalTeams = 4` **codé en dur** (valeur fictive) |
| `CoachTeamProvider` | Liste athlètes du coach, sélection | **Réel** — via CoachService (SQLite coach_athletes) |
| `CoachProgramProvider` | CRUD programmes d'entraînement | **Réel** — via CoachService (SQLite training_programs) |
| `AthleteDashboardProvider` | Dashboard athlète (séance du jour, calories, repas assignés, PDF) | **Partiellement réel** — construit sur WorkoutService/NutritionService (SQLite), mais `goalProgress` et `workoutsThisWeek` dépendent de données de sessions ; non enregistré dans le MultiProvider de main.dart (instancié localement?) — à vérifier |

Connectivité : `ConnectivityService` (ChangeNotifier) est aussi enregistré comme provider dans `MultiProvider`.

## 5. Services (18)

| Service | Responsabilité | État |
|---|---|---|
| `AuthService` | Register/login JWT + bcrypt sur SQLite local | **Réel** (local). ⚠ JWT secret par défaut en dur ; `motDePasse` hashé mais jamais effacé du model |
| `DatabaseHelper` | DB SQLite principale `sport_energy.db` (users, coach_athletes, training_programs, coach_notes, program_assignments) | **Réel** — v5, migrations 1→5 |
| `WorkoutDatabaseHelper` | **Même fichier DB** `sport_energy.db` (workouts, exercises) | **Réel** — ⚠ ouvre la même DB en version 2, conflit potentiel de version avec DatabaseHelper (v5) : `openDatabase` appelée avec version 2 sur un fichier déjà en v5 → risque d'erreur/schéma divergent selon l'ordre d'init |
| `WorkoutService` | CRUD workouts/exercises via WorkoutDatabaseHelper | **Réel** (données seed = 2 workouts par défaut, images Unsplash, `videoUrl: ''` → **vidéos inexistantes**) |
| `NutritionService` | CRUD meals / meal_assignments (SQLite) | **Réel** — tables créées à la volée, seed minimal |
| `CoachService` | Programmes, assignation, athlètes du coach | **Réel** (SQLite) ; fallback `coachId = 'coach-default'` si non connecté |
| `AdminService` | Gestion users/roles/programs, permissions | **Partiel** — users réels ; `getPermissionsForRole` = permissions par défaut en dur (stub) |
| `ConnectivityService` | Détection online/offline (connectivity_plus) | **Réel** |
| `OfflineQueueService` | File d'attente IA hors ligne (SQLite `sport_energy_queue.db`) | **Réel** (persistance + statuts) |
| `SyncService` | Rejoue la file au retour du réseau | **Partiel** — appelle GroqService mais **le résultat est perdu** (pas de stockage de la réponse, pas de notification utilisateur) |
| `GroqService` | Appels LLM directs OpenRouter/Groq (clés via `--dart-define`) | **Réel mais dangereux** — clé API embarquée côté client ; répond par texte/JSON brut |
| `SupabaseService` | Initialisation Supabase (URL/anon key --dart-define), client, session | **Réel** (dégradation propre si non configuré) |
| `AiProxyService` | Route calories/ask vers edge functions Supabase, fallback GroqService | **Réel** — logique de routage propre |
| `SessionSyncRepository` | Sync des séances terminées vers table Supabase `completed_sessions` | **Réel** (SQL de la table documenté dans supabase/README.md, pas de migration versionnée) |
| `PDFService` | Rapport PDF athlète (IMC calculé poids/taille) | **Réel** — IMC calculé ici en dur (formule correcte : poids/(h/100)²) |
| `PaymentService` | Paiement Konnect/Stripe | **Démo** — [DEMO] explicite, URL simulée, aucune transaction |
| `ExerciseDataService` (`exercise_data.dart`) | Catalogue d'exercices statique | **Statique** — liste en dur, `videoUrl: https://example.com/*.mp4` (liens morts) |
| `SyncService` (déjà listé) | — | — |

Bilan : ~12 réels / 3 partiels / 2 démo ou statiques (paiement, catalogue exercices), 1 à risque (GroqService clés client).

## 6. Schéma SQLite complet

### 6.1 `DatabaseHelper` — `sport_energy.db` **version 5**

| Table | Colonnes | Contraintes |
|---|---|---|
| `users` | idUtilisateur (PK TEXT), nom, prenom, email (UNIQUE), motDePasse, role (default 'Athlete'), createdAt, isActive (default 1), preferences, profileImage, bio, height REAL, weight REAL, age INTEGER, gender TEXT | colonnes height/weight/age/gender ajoutées par migration v4 (ALTER TABLE avec try/catch) |
| `coach_athletes` | coachId, athleteId | PK composite, FK vers users |
| `training_programs` | id (PK), coachId, name, goal, duration, exerciseIds (TEXT, JSON/liste), schedule (TEXT) | pas de FK |
| `coach_notes` | id (PK), coachId, athleteId, note, timestamp | pas de FK |
| `program_assignments` | programId, athleteId, coachId, assignedAt | PK composite, FK athleteId→users, programId→workouts |

Migrations : v1→2 (coach_athletes, training_programs, coach_notes, program_assignments), v2→3 (re-création défensive program_assignments), v3→4 (height/weight/age/gender), v4→5 (index). Post-init : `CREATE TABLE IF NOT EXISTS` défensif pour program_assignments, meals, meal_assignments.

Index : `idx_users_email`, `idx_users_role`, `idx_program_assignments_athlete`, `idx_program_assignments_program`, `idx_coach_athletes_coach`, `idx_coach_athletes_athlete`.

Seed : admin par défaut `admin@admin.com` / `123456` (BCrypt), id `admin-uuid`, rôle `Superuser` — ⚠ identifiants de prod en clair dans le code.

### 6.2 `WorkoutDatabaseHelper` — même fichier `sport_energy.db`, déclaré **version 2**

| Table | Colonnes |
|---|---|
| `workouts` | id (PK), name, description, imageUrl, totalDuration, difficulty, caloriesBurned, createdAt, updatedAt |
| `exercises` | id (PK), workoutId (FK → workouts ON DELETE CASCADE), name, category, description, imageUrl, videoUrl, difficulty, duration, repetitions, sets, instructions (TEXT, séparateur `\|`) |

Index : `idx_workouts_difficulty`, `idx_exercises_workout`. Seed : 2 workouts (Cardio Débutant, Musculation) + 3 exercices ; `videoUrl: ''`.

⚠ **Conflit de version** : DatabaseHelper ouvre `sport_energy.db` en v5, WorkoutDatabaseHelper en v2. Selon lequel initie en premier, `onDowngrade`/échec de `openDatabase` est possible (sqflite rejette une version inférieure). Ce double helper sur la même DB est le principal risque d'intégrité.

### 6.3 `OfflineQueueService` — `sport_energy_queue.db` version 1

Table `offline_queue` : id (PK), type, payload, createdAt, status (default 'pending').

### 6.4 Tables nutrition (créées à la volée)

- `meals` : id (PK), name, description, calories, protein, carbs, fats, imageUrl.
- `meal_assignments` : id (PK AUTOINCREMENT), mealId, athleteId, assignedAt (INTEGER).

### 6.5 Schéma distant Supabase (documenté, pas versionné)

Table `completed_sessions` (SQL dans `supabase/README.md`) : id, athlete_id, workout_id, workout_name, completed_at, duration_minutes, rpe (CHECK 1-10), estimated_calories, created_at — RLS activée, policy "Users see own sessions" (`auth.uid() = athlete_id`).

## 7. Edge Functions Supabase

| Function | Fichier | Fonction |
|---|---|---|
| `ai-calories` | `supabase/functions/ai-calories/index.ts` | Reçoit `{dishes: [{name, portionG}]}`, prompt expert nutrition, exige réponse **JSON strict** (plats, kcal, protéines/glucides/lipides, total), renvoie `{result, cached, tokens_used, provider}`. Provider : OpenRouter (`baidu/ernie-5.5-flash-preview:free`) si `OPENROUTER_API_KEY`, sinon Groq (`llama-3.3-70b-versatile`). CORS `*`, déployée avec `--no-verify-jwt` (⚠ pas d'auth sur l'endpoint) |
| `ai-ask` | `supabase/functions/ai-ask/index.ts` | Q&A coach sportif : garde-fous médicaux (blessure/douleur/trouble alimentaire → consulter un pro), max 300 mots, français. Même routage OpenRouter/Groq. `--no-verify-jwt` également |

Limites notées : pas de rate limiting, pas de cache réel (`cached: false` en dur), clés dans les secrets Supabase (bien), mais endpoint ouvert sans JWT.

---

## Risques transverses (pour les phases suivantes)

1. Double `*_database_helper` sur la même DB avec versions contradictoires (v5 vs v2).
2. Aucune dépendance vidéo/caméra/ML : Phases 2, 3, 5, 6 partent de zéro techniquement.
3. GroqService : clé LLM côté client (le fallback d'AiProxyService contredit l'objectif sécurité de l'edge function).
4. Données factices persistantes : équipes "4", stats communauté "150+", permissions par défaut, SubscriptionProvider démo, PaymentService démo.
5. `material_ui` en dépendance non standard.
6. Admin seed `admin@admin.com/123456` en clair.
7. `AppRoutes.athletePrograms`/`programDetail` sans écran ; `test/utils/validation_test.dart` sans `lib/utils/`.
8. Edge functions déployées `--no-verify-jwt`.
